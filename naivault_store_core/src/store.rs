use rusqlite::{Connection, params};
use serde::Serialize;
use sha2::{Digest, Sha256};
use std::time::{SystemTime, UNIX_EPOCH};
use uuid::Uuid;

use crate::crypto::{
    VAULT_KEY_LEN, decrypt_with_key, derive_kek, encrypt_with_key, new_salt, new_vault_key,
};
use crate::error::StoreError;
use crate::metadata::{
    CommentMetadata, ImageInput, extract_base_caption, extract_chara_payload, split_caption_tokens,
};
use crate::schema::{get_meta, initialize_schema, read_fixed_meta, read_u32_meta, set_meta};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LockMode {
    Open,
    MasterPassword,
}

impl LockMode {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Open => "open",
            Self::MasterPassword => "masterPassword",
        }
    }

    pub fn parse(value: &str) -> Result<Self, StoreError> {
        match value {
            "open" => Ok(Self::Open),
            "masterPassword" => Ok(Self::MasterPassword),
            _ => Err(StoreError::InvalidMetadata("unknown lock mode")),
        }
    }
}

#[derive(Debug, Clone, Copy)]
pub struct KdfParams {
    pub memory_cost_kib: u32,
    pub time_cost: u32,
    pub parallelism: u32,
}

impl Default for KdfParams {
    fn default() -> Self {
        Self {
            memory_cost_kib: 64 * 1024,
            time_cost: 3,
            parallelism: 1,
        }
    }
}

pub struct VaultStore {
    conn: Connection,
    vault_key: [u8; VAULT_KEY_LEN],
}

#[derive(Debug, Clone, Serialize)]
pub struct CaptionRecord {
    pub id: String,
    pub text: String,
    pub caption_type: String,
    pub created_at: i64,
}

#[derive(Debug, Clone, Serialize)]
pub struct CategoryRecord {
    pub id: String,
    pub title: String,
    pub created_at: i64,
}

#[derive(Debug, Clone, Serialize)]
pub struct ThumbnailRecord {
    pub id: String,
    pub base_caption: String,
    pub charas_caption: String,
    pub thumbnail_base64: String,
    pub created_at: i64,
    pub captions: Vec<CaptionRecord>,
    pub categories: Vec<CategoryRecord>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ThumbnailPage {
    pub items: Vec<ThumbnailRecord>,
    pub total: usize,
    pub next_offset: Option<usize>,
}

#[derive(Debug, Clone, Serialize)]
pub struct FullImageRecord {
    pub id: String,
    pub image_type: String,
    pub image_base64: String,
    pub created_at: i64,
}

impl VaultStore {
    pub fn create(
        conn: Connection,
        lock_mode: LockMode,
        master_password: Option<&str>,
    ) -> Result<Self, StoreError> {
        Self::create_with_kdf(conn, lock_mode, master_password, KdfParams::default())
    }

    pub fn create_with_kdf(
        conn: Connection,
        lock_mode: LockMode,
        master_password: Option<&str>,
        kdf: KdfParams,
    ) -> Result<Self, StoreError> {
        match (lock_mode, master_password) {
            (LockMode::Open, Some(_)) => return Err(StoreError::UnexpectedPassword),
            (LockMode::MasterPassword, None) => return Err(StoreError::MissingPassword),
            _ => {}
        }

        initialize_schema(&conn)?;
        let vault_key = new_vault_key();

        set_meta(&conn, "lock_mode", lock_mode.as_str().as_bytes())?;
        match lock_mode {
            LockMode::Open => {
                set_meta(&conn, "vault_key_plain", &vault_key)?;
            }
            LockMode::MasterPassword => {
                let password = master_password.ok_or(StoreError::MissingPassword)?;
                let salt = new_salt();
                let kek = derive_kek(password, salt, kdf)?;
                let wrapped = encrypt_with_key(&kek, &vault_key)?;

                set_meta(&conn, "kdf_salt", &salt)?;
                set_meta(
                    &conn,
                    "kdf_memory_cost_kib",
                    &kdf.memory_cost_kib.to_le_bytes(),
                )?;
                set_meta(&conn, "kdf_time_cost", &kdf.time_cost.to_le_bytes())?;
                set_meta(&conn, "kdf_parallelism", &kdf.parallelism.to_le_bytes())?;
                set_meta(&conn, "vault_key_wrapped", &wrapped)?;
            }
        }

        Ok(Self { conn, vault_key })
    }

    pub fn unlock(conn: Connection, master_password: Option<&str>) -> Result<Self, StoreError> {
        initialize_schema(&conn)?;
        let mode_raw = get_meta(&conn, "lock_mode")?
            .ok_or(StoreError::InvalidMetadata("lock_mode missing"))?;
        let mode = LockMode::parse(
            std::str::from_utf8(&mode_raw)
                .map_err(|_| StoreError::InvalidMetadata("lock_mode utf8"))?,
        )?;

        let mut vault_key = [0_u8; VAULT_KEY_LEN];
        match mode {
            LockMode::Open => {
                if master_password.is_some() {
                    return Err(StoreError::PasswordNotExpected);
                }
                let raw = get_meta(&conn, "vault_key_plain")?
                    .ok_or(StoreError::InvalidMetadata("vault_key_plain missing"))?;
                if raw.len() != VAULT_KEY_LEN {
                    return Err(StoreError::InvalidMetadata("vault_key_plain length"));
                }
                vault_key.copy_from_slice(&raw);
            }
            LockMode::MasterPassword => {
                let password = master_password.ok_or(StoreError::MissingPassword)?;
                let salt = read_fixed_meta::<16>(&conn, "kdf_salt")?;
                let memory_cost_kib = read_u32_meta(&conn, "kdf_memory_cost_kib")?;
                let time_cost = read_u32_meta(&conn, "kdf_time_cost")?;
                let parallelism = read_u32_meta(&conn, "kdf_parallelism")?;
                let wrapped = get_meta(&conn, "vault_key_wrapped")?
                    .ok_or(StoreError::InvalidMetadata("vault_key_wrapped missing"))?;
                let kek = derive_kek(
                    password,
                    salt,
                    KdfParams {
                        memory_cost_kib,
                        time_cost,
                        parallelism,
                    },
                )?;
                let plain = decrypt_with_key(&kek, &wrapped)?;
                if plain.len() != VAULT_KEY_LEN {
                    return Err(StoreError::InvalidMetadata("vault_key length"));
                }
                vault_key.copy_from_slice(&plain);
            }
        }

        Ok(Self { conn, vault_key })
    }

    pub fn lock_mode(&self) -> Result<LockMode, StoreError> {
        let mode = get_meta(&self.conn, "lock_mode")?
            .ok_or(StoreError::InvalidMetadata("lock_mode missing"))?;
        LockMode::parse(
            std::str::from_utf8(&mode)
                .map_err(|_| StoreError::InvalidMetadata("lock_mode utf8"))?,
        )
    }

    pub fn insert_image(&self, input: ImageInput<'_>) -> Result<String, StoreError> {
        let parsed: CommentMetadata = serde_json::from_str(input.metadata_comment_json)?;
        let image_id = match input.id {
            Some(id) => id.to_string(),
            None => Uuid::new_v4().to_string(),
        };
        let created_at = input
            .created_at
            .filter(|v| *v > 0)
            .unwrap_or_else(unix_timestamp_now);

        let base_caption = extract_base_caption(&parsed);
        let char_payload = extract_chara_payload(&parsed);
        let char_payload_json = serde_json::to_string(&char_payload)?;

        let encrypted_base = self.encrypt_string(&base_caption)?;
        let encrypted_chara = self.encrypt_string(&char_payload_json)?;
        let encrypted_image = self.encrypt_bytes(input.image_bytes)?;
        let encrypted_thumbnail = self.encrypt_bytes(input.thumbnail_bytes)?;

        self.conn.execute(
            "INSERT INTO images (id, base_caption, charas_caption, type, image, thumbnail, created_at)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
            params![
                image_id,
                encrypted_base,
                encrypted_chara,
                input.image_type,
                encrypted_image,
                encrypted_thumbnail,
                created_at
            ],
        )?;

        for token in split_caption_tokens(&base_caption) {
            let caption_id = self.find_or_create_caption(&token, "generic")?;
            self.conn.execute(
                "INSERT OR IGNORE INTO image_captions (image_id, caption_id, chara_idx)
                 VALUES (?1, ?2, NULL)",
                params![image_id, caption_id],
            )?;
        }

        for (idx, row) in char_payload.iter().enumerate() {
            for token in split_caption_tokens(&row.captions) {
                let caption_id = self.find_or_create_caption(&token, "chara")?;
                self.conn.execute(
                    "INSERT OR IGNORE INTO image_captions (image_id, caption_id, chara_idx)
                     VALUES (?1, ?2, ?3)",
                    params![image_id, caption_id, idx as i64],
                )?;
            }
        }

        Ok(image_id)
    }

    pub fn add_category(&self, title: &str) -> Result<String, StoreError> {
        let category_id = Uuid::new_v4().to_string();
        let created_at = unix_timestamp_now();
        let encrypted_title = self.encrypt_string(title)?;
        self.conn.execute(
            "INSERT INTO categories (id, title, created_at) VALUES (?1, ?2, ?3)",
            params![category_id, encrypted_title, created_at],
        )?;
        Ok(category_id)
    }
    
    pub fn delete_image(&self, image_id: &str) -> Result<bool, StoreError> {
        self.conn.execute(
            "DELETE FROM category_images WHERE image_id = ?1",
            params![image_id],
        )?;
        self.conn.execute(
            "DELETE FROM image_captions WHERE image_id = ?1",
            params![image_id],
        )?;
        let deleted_images = self
            .conn
            .execute("DELETE FROM images WHERE id = ?1", params![image_id])?;
        if deleted_images == 0 {
            return Ok(false);
        }
        
        self.conn.execute(
            "DELETE FROM captions
             WHERE id NOT IN (SELECT DISTINCT caption_id FROM image_captions)",
            [],
        )?;
        Ok(true)
    }

    pub fn assign_image_to_category(
        &self,
        image_id: &str,
        category_id: &str,
    ) -> Result<(), StoreError> {
        self.conn.execute(
            "INSERT OR IGNORE INTO category_images (image_id, category_id)
             VALUES (?1, ?2)",
            params![image_id, category_id],
        )?;
        Ok(())
    }

    pub fn delete_category(&self, category_id: &str) -> Result<bool, StoreError> {
        // Remove only category links + the category itself. Images must remain intact.
        self.conn.execute(
            "DELETE FROM category_images WHERE category_id = ?1",
            params![category_id],
        )?;
        let deleted_categories = self
            .conn
            .execute("DELETE FROM categories WHERE id = ?1", params![category_id])?;
        Ok(deleted_categories > 0)
    }

    pub fn load_thumbnails(
        &self,
        limit: usize,
        offset: usize,
    ) -> Result<ThumbnailPage, StoreError> {
        let limit = limit.clamp(1, 200);
        let total_i64: i64 = self
            .conn
            .query_row("SELECT COUNT(*) FROM images", [], |row| row.get(0))?;
        let total = total_i64.max(0) as usize;

        let mut stmt = self.conn.prepare(
            "SELECT id, base_caption, charas_caption, thumbnail, created_at
             FROM images
             ORDER BY created_at DESC, rowid DESC
             LIMIT ?1 OFFSET ?2",
        )?;
        let rows = stmt.query_map(params![limit as i64, offset as i64], |row| {
            let id: String = row.get(0)?;
            let base_encrypted: Vec<u8> = row.get(1)?;
            let charas_encrypted: Vec<u8> = row.get(2)?;
            let thumbnail_encrypted: Vec<u8> = row.get(3)?;
            let created_at: i64 = row.get(4)?;
            Ok((
                id,
                base_encrypted,
                charas_encrypted,
                thumbnail_encrypted,
                created_at,
            ))
        })?;

        let mut items = Vec::new();
        for row in rows {
            let (id, base_encrypted, charas_encrypted, thumbnail_encrypted, created_at) = row?;
            let base_caption = self.decrypt_string(&base_encrypted)?;
            let charas_caption = self.decrypt_string(&charas_encrypted)?;
            let thumbnail_base64 = encode_base64(&self.decrypt_bytes(&thumbnail_encrypted)?);
            let captions = self.load_image_captions(&id)?;
            let categories = self.load_image_categories(&id)?;
            items.push(ThumbnailRecord {
                id,
                base_caption,
                charas_caption,
                thumbnail_base64,
                created_at,
                captions,
                categories,
            });
        }

        let next_offset = if offset + items.len() < total {
            Some(offset + items.len())
        } else {
            None
        };

        Ok(ThumbnailPage {
            items,
            total,
            next_offset,
        })
    }

    pub fn load_thumbnails_by_category_id(
        &self,
        category_id: &str,
        limit: usize,
        offset: usize,
    ) -> Result<ThumbnailPage, StoreError> {
        let limit = limit.clamp(1, 200);
        let total_i64: i64 = self.conn.query_row(
            "SELECT COUNT(DISTINCT i.id)
             FROM images i
             INNER JOIN category_images ci ON ci.image_id = i.id
             WHERE ci.category_id = ?1",
            params![category_id],
            |row| row.get(0),
        )?;
        let total = total_i64.max(0) as usize;

        let mut stmt = self.conn.prepare(
            "SELECT i.id, i.base_caption, i.charas_caption, i.thumbnail, i.created_at
             FROM images i
             INNER JOIN category_images ci ON ci.image_id = i.id
             WHERE ci.category_id = ?1
             ORDER BY i.created_at DESC, i.rowid DESC
             LIMIT ?2 OFFSET ?3",
        )?;
        let rows = stmt.query_map(params![category_id, limit as i64, offset as i64], |row| {
            let id: String = row.get(0)?;
            let base_encrypted: Vec<u8> = row.get(1)?;
            let charas_encrypted: Vec<u8> = row.get(2)?;
            let thumbnail_encrypted: Vec<u8> = row.get(3)?;
            let created_at: i64 = row.get(4)?;
            Ok((
                id,
                base_encrypted,
                charas_encrypted,
                thumbnail_encrypted,
                created_at,
            ))
        })?;

        let mut items = Vec::new();
        for row in rows {
            let (id, base_encrypted, charas_encrypted, thumbnail_encrypted, created_at) = row?;
            let base_caption = self.decrypt_string(&base_encrypted)?;
            let charas_caption = self.decrypt_string(&charas_encrypted)?;
            let thumbnail_base64 = encode_base64(&self.decrypt_bytes(&thumbnail_encrypted)?);
            let captions = self.load_image_captions(&id)?;
            let categories = self.load_image_categories(&id)?;
            items.push(ThumbnailRecord {
                id,
                base_caption,
                charas_caption,
                thumbnail_base64,
                created_at,
                captions,
                categories,
            });
        }

        let next_offset = if offset + items.len() < total {
            Some(offset + items.len())
        } else {
            None
        };

        Ok(ThumbnailPage {
            items,
            total,
            next_offset,
        })
    }

    pub fn load_categories(&self) -> Result<Vec<CategoryRecord>, StoreError> {
        let mut stmt = self.conn.prepare(
            "SELECT id, title, created_at FROM categories ORDER BY created_at DESC, rowid DESC",
        )?;
        let rows = stmt.query_map([], |row| {
            let id: String = row.get(0)?;
            let encrypted_title: Vec<u8> = row.get(1)?;
            let created_at: i64 = row.get(2)?;
            Ok((id, encrypted_title, created_at))
        })?;

        let mut out = Vec::new();
        for row in rows {
            let (id, encrypted_title, created_at) = row?;
            out.push(CategoryRecord {
                id,
                title: self.decrypt_string(&encrypted_title)?,
                created_at,
            });
        }
        Ok(out)
    }

    pub fn load_captions(&self) -> Result<Vec<CaptionRecord>, StoreError> {
        let mut stmt = self.conn.prepare(
            "SELECT DISTINCT c.id, c.text, c.type, c.created_at
             FROM captions c
             INNER JOIN image_captions ic ON ic.caption_id = c.id
             ORDER BY c.type ASC, c.created_at DESC, c.rowid DESC",
        )?;
        let rows = stmt.query_map([], |row| {
            let id: String = row.get(0)?;
            let encrypted_text: Vec<u8> = row.get(1)?;
            let caption_type: String = row.get(2)?;
            let created_at: i64 = row.get(3)?;
            Ok((id, encrypted_text, caption_type, created_at))
        })?;

        let mut out = Vec::new();
        for row in rows {
            let (id, encrypted_text, caption_type, created_at) = row?;
            out.push(CaptionRecord {
                id,
                text: self.decrypt_string(&encrypted_text)?,
                caption_type,
                created_at,
            });
        }
        Ok(out)
    }

    pub fn load_full_image(&self, image_id: &str) -> Result<FullImageRecord, StoreError> {
        let (id, image_type, encrypted_image, created_at): (String, String, Vec<u8>, i64) =
            self.conn.query_row(
                "SELECT id, type, image, created_at FROM images WHERE id = ?1",
                params![image_id],
                |row| Ok((row.get(0)?, row.get(1)?, row.get(2)?, row.get(3)?)),
            )?;
        let image_base64 = encode_base64(&self.decrypt_bytes(&encrypted_image)?);
        Ok(FullImageRecord {
            id,
            image_type,
            image_base64,
            created_at,
        })
    }
    pub fn decrypt_caption_text(&self, caption_id: &str) -> Result<String, StoreError> {
        let encrypted: Vec<u8> = self.conn.query_row(
            "SELECT text FROM captions WHERE id = ?1",
            params![caption_id],
            |row| row.get(0),
        )?;
        self.decrypt_string(&encrypted)
    }

    fn load_image_captions(&self, image_id: &str) -> Result<Vec<CaptionRecord>, StoreError> {
        let mut stmt = self.conn.prepare(
            "SELECT DISTINCT c.id, c.text, c.type, c.created_at
             FROM captions c
             INNER JOIN image_captions ic ON ic.caption_id = c.id
             WHERE ic.image_id = ?1
             ORDER BY c.type ASC, c.created_at DESC, c.rowid DESC",
        )?;
        let rows = stmt.query_map(params![image_id], |row| {
            let id: String = row.get(0)?;
            let encrypted_text: Vec<u8> = row.get(1)?;
            let caption_type: String = row.get(2)?;
            let created_at: i64 = row.get(3)?;
            Ok((id, encrypted_text, caption_type, created_at))
        })?;

        let mut out = Vec::new();
        for row in rows {
            let (id, encrypted_text, caption_type, created_at) = row?;
            out.push(CaptionRecord {
                id,
                text: self.decrypt_string(&encrypted_text)?,
                caption_type,
                created_at,
            });
        }
        Ok(out)
    }

    fn load_image_categories(&self, image_id: &str) -> Result<Vec<CategoryRecord>, StoreError> {
        let mut stmt = self.conn.prepare(
            "SELECT DISTINCT cat.id, cat.title, cat.created_at
             FROM categories cat
             INNER JOIN category_images ci ON ci.category_id = cat.id
             WHERE ci.image_id = ?1
             ORDER BY cat.created_at DESC, cat.rowid DESC",
        )?;
        let rows = stmt.query_map(params![image_id], |row| {
            let id: String = row.get(0)?;
            let encrypted_title: Vec<u8> = row.get(1)?;
            let created_at: i64 = row.get(2)?;
            Ok((id, encrypted_title, created_at))
        })?;

        let mut out = Vec::new();
        for row in rows {
            let (id, encrypted_title, created_at) = row?;
            out.push(CategoryRecord {
                id,
                title: self.decrypt_string(&encrypted_title)?,
                created_at,
            });
        }
        Ok(out)
    }

    fn find_or_create_caption(&self, text: &str, caption_type: &str) -> Result<String, StoreError> {
        let lookup = self.caption_lookup_hash(text);
        let id = Uuid::new_v4().to_string();
        let encrypted = self.encrypt_string(text)?;
        let created_at = unix_timestamp_now();
        self.conn.execute(
            "INSERT INTO captions (id, text, type, parent_id, lookup_hash, created_at)
             VALUES (?1, ?2, ?3, NULL, ?4, ?5)
             ON CONFLICT(lookup_hash) DO UPDATE SET
                text = excluded.text,
                type = excluded.type",
            params![id, encrypted, caption_type, lookup, created_at],
        )?;
        
        let resolved_id: String = self.conn.query_row(
            "SELECT id FROM captions WHERE lookup_hash = ?1",
            params![lookup],
            |row| row.get(0),
        )?;
        Ok(resolved_id)
    }

    fn caption_lookup_hash(&self, normalized: &str) -> Vec<u8> {
        let mut hasher = Sha256::new();
        hasher.update(self.vault_key);
        hasher.update(normalized.as_bytes());
        hasher.finalize().to_vec()
    }

    fn encrypt_string(&self, value: &str) -> Result<Vec<u8>, StoreError> {
        self.encrypt_bytes(value.as_bytes())
    }

    fn decrypt_string(&self, value: &[u8]) -> Result<String, StoreError> {
        let bytes = self.decrypt_bytes(value)?;
        String::from_utf8(bytes).map_err(|_| StoreError::InvalidMetadata("utf8 decode"))
    }

    fn encrypt_bytes(&self, plain: &[u8]) -> Result<Vec<u8>, StoreError> {
        encrypt_with_key(&self.vault_key, plain)
    }

    fn decrypt_bytes(&self, cipher: &[u8]) -> Result<Vec<u8>, StoreError> {
        decrypt_with_key(&self.vault_key, cipher)
    }
}

fn encode_base64(bytes: &[u8]) -> String {
    const TABLE: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut out = String::with_capacity(bytes.len().div_ceil(3) * 4);

    for chunk in bytes.chunks(3) {
        let b0 = chunk[0];
        let b1 = if chunk.len() > 1 { chunk[1] } else { 0 };
        let b2 = if chunk.len() > 2 { chunk[2] } else { 0 };
        let n = ((b0 as u32) << 16) | ((b1 as u32) << 8) | b2 as u32;

        out.push(TABLE[((n >> 18) & 0x3f) as usize] as char);
        out.push(TABLE[((n >> 12) & 0x3f) as usize] as char);
        if chunk.len() > 1 {
            out.push(TABLE[((n >> 6) & 0x3f) as usize] as char);
        } else {
            out.push('=');
        }
        if chunk.len() > 2 {
            out.push(TABLE[(n & 0x3f) as usize] as char);
        } else {
            out.push('=');
        }
    }

    out
}

fn unix_timestamp_now() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_metadata() -> String {
        serde_json::json!({
            "prompt": "unused fallback",
            "prompt_structure": {
                "caption": {
                    "base_caption": "A Cat,  Blue Sky,   soft light",
                    "char_captions": [
                        { "char_caption": "cat ears, white dress" },
                        { "char_caption": "sword, blue sky" }
                    ]
                }
            }
        })
        .to_string()
    }

    #[test]
    fn creates_open_vault_and_indexes_captions() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(conn, LockMode::Open, None).expect("open vault create");

        let image_id = store
            .insert_image(ImageInput {
                id: Some("img-1"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image",
                thumbnail_bytes: b"thumb",
                created_at: None,
            })
            .expect("insert image");
        assert_eq!(image_id, "img-1");

        let captions_count: i64 = store
            .conn
            .query_row("SELECT COUNT(*) FROM captions", [], |row| row.get(0))
            .expect("count captions");
        assert_eq!(captions_count, 6);

        let links_count: i64 = store
            .conn
            .query_row("SELECT COUNT(*) FROM image_captions", [], |row| row.get(0))
            .expect("count links");
        assert_eq!(links_count, 7);
    }

    #[test]
    fn wraps_and_unlocks_master_password_vault_key() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(
            conn,
            LockMode::MasterPassword,
            Some("correct horse battery staple"),
        )
        .expect("password vault create");

        let image_id = store
            .insert_image(ImageInput {
                id: None,
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"secure-image",
                thumbnail_bytes: b"secure-thumb",
                created_at: None,
            })
            .expect("insert image");

        let conn = store.conn;
        let reopened =
            VaultStore::unlock(conn, Some("correct horse battery staple")).expect("unlock");
        let image_count: i64 = reopened
            .conn
            .query_row(
                "SELECT COUNT(*) FROM images WHERE id = ?1",
                params![image_id],
                |row| row.get(0),
            )
            .expect("count image");
        assert_eq!(image_count, 1);
    }

    #[test]
    fn deleting_category_only_removes_links_not_images() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(conn, LockMode::Open, None).expect("open vault create");

        let image_id = store
            .insert_image(ImageInput {
                id: Some("img-keep"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image",
                thumbnail_bytes: b"thumb",
                created_at: None,
            })
            .expect("insert image");
        let category_id = store.add_category("to-delete").expect("add category");
        store
            .assign_image_to_category(&image_id, &category_id)
            .expect("assign image to category");

        let deleted = store
            .delete_category(&category_id)
            .expect("delete category should succeed");
        assert!(deleted);

        let image_count: i64 = store
            .conn
            .query_row(
                "SELECT COUNT(*) FROM images WHERE id = ?1",
                params![image_id],
                |row| row.get(0),
            )
            .expect("count image");
        assert_eq!(image_count, 1);

        let category_count: i64 = store
            .conn
            .query_row(
                "SELECT COUNT(*) FROM categories WHERE id = ?1",
                params![category_id],
                |row| row.get(0),
            )
            .expect("count category");
        assert_eq!(category_count, 0);

        let link_count: i64 = store
            .conn
            .query_row("SELECT COUNT(*) FROM category_images", [], |row| row.get(0))
            .expect("count links");
        assert_eq!(link_count, 0);
    }

    #[test]
    fn loads_thumbnails_filtered_by_category_id() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(conn, LockMode::Open, None).expect("open vault create");

        let image_a = store
            .insert_image(ImageInput {
                id: Some("img-a"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image-a",
                thumbnail_bytes: b"thumb-a",
                created_at: None,
            })
            .expect("insert image a");
        let image_b = store
            .insert_image(ImageInput {
                id: Some("img-b"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image-b",
                thumbnail_bytes: b"thumb-b",
                created_at: None,
            })
            .expect("insert image b");

        let cat_a = store.add_category("cat-a").expect("add category a");
        let cat_b = store.add_category("cat-b").expect("add category b");
        store
            .assign_image_to_category(&image_a, &cat_a)
            .expect("assign image a");
        store
            .assign_image_to_category(&image_b, &cat_b)
            .expect("assign image b");

        let page = store
            .load_thumbnails_by_category_id(&cat_a, 20, 0)
            .expect("load thumbnails by category");
        assert_eq!(page.total, 1);
        assert_eq!(page.items.len(), 1);
        assert_eq!(page.items[0].id, image_a);
    }

    #[test]
    fn load_captions_excludes_orphan_rows() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(conn, LockMode::Open, None).expect("open vault create");

        store
            .insert_image(ImageInput {
                id: Some("img-1"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image",
                thumbnail_bytes: b"thumb",
                created_at: None,
            })
            .expect("insert image");

        store
            .conn
            .execute("DELETE FROM image_captions", [])
            .expect("delete all caption links");

        let captions = store.load_captions().expect("load captions");
        assert!(captions.is_empty());
    }

    #[test]
    fn caption_upsert_reuses_existing_tags() {
        let conn = Connection::open_in_memory().expect("in-memory db");
        let store = VaultStore::create(conn, LockMode::Open, None).expect("open vault create");

        store
            .insert_image(ImageInput {
                id: Some("img-1"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image",
                thumbnail_bytes: b"thumb",
                created_at: None,
            })
            .expect("insert image 1");
        store
            .insert_image(ImageInput {
                id: Some("img-2"),
                metadata_comment_json: &sample_metadata(),
                image_type: "png",
                image_bytes: b"image2",
                thumbnail_bytes: b"thumb2",
                created_at: None,
            })
            .expect("insert image 2");

        let captions_count: i64 = store
            .conn
            .query_row("SELECT COUNT(*) FROM captions", [], |row| row.get(0))
            .expect("count captions");
        let links_count: i64 = store
            .conn
            .query_row("SELECT COUNT(*) FROM image_captions", [], |row| row.get(0))
            .expect("count links");

        assert_eq!(captions_count, 6);
        assert_eq!(links_count, 14);
    }
}
