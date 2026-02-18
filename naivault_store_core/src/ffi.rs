use std::ffi::{CStr, CString};
use std::os::raw::{c_char, c_int};
use std::ptr;
use std::sync::Mutex;

use rusqlite::Connection;

use crate::metadata::ImageInput;
use crate::store::{LockMode, VaultStore};

pub const LOCK_MODE_OPEN: c_int = 0;
pub const LOCK_MODE_MASTER_PASSWORD: c_int = 1;

pub struct VaultHandle {
    inner: Mutex<VaultStore>,
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_create(
    sqlite_path: *const c_char,
    lock_mode: c_int,
    master_password: *const c_char,
    error_out: *mut *mut c_char,
) -> *mut VaultHandle {
    match create_store(sqlite_path, lock_mode, master_password) {
        Ok(store) => Box::into_raw(Box::new(VaultHandle {
            inner: Mutex::new(store),
        })),
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_unlock(
    sqlite_path: *const c_char,
    master_password: *const c_char,
    error_out: *mut *mut c_char,
) -> *mut VaultHandle {
    match unlock_store(sqlite_path, master_password) {
        Ok(store) => Box::into_raw(Box::new(VaultHandle {
            inner: Mutex::new(store),
        })),
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_insert_image(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    metadata_json: *const c_char,
    image_type: *const c_char,
    image_bytes: *const u8,
    image_len: usize,
    thumbnail_bytes: *const u8,
    thumbnail_len: usize,
    created_at: i64,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match insert_image(
        handle,
        image_id,
        metadata_json,
        image_type,
        image_bytes,
        image_len,
        thumbnail_bytes,
        thumbnail_len,
        created_at,
    ) {
        Ok(image_id) => match CString::new(image_id) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode image id");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_delete_image(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    error_out: *mut *mut c_char,
) -> bool {
    match delete_image(handle, image_id) {
        Ok(deleted) => deleted,
        Err(message) => {
            write_error(error_out, &message);
            false
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_add_category(
    handle: *mut VaultHandle,
    title: *const c_char,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match add_category(handle, title) {
        Ok(category_id) => match CString::new(category_id) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode category id");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_assign_image_to_category(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    category_id: *const c_char,
    error_out: *mut *mut c_char,
) -> bool {
    match assign_image_to_category(handle, image_id, category_id) {
        Ok(()) => true,
        Err(message) => {
            write_error(error_out, &message);
            false
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_delete_category(
    handle: *mut VaultHandle,
    category_id: *const c_char,
    error_out: *mut *mut c_char,
) -> bool {
    match delete_category(handle, category_id) {
        Ok(deleted) => deleted,
        Err(message) => {
            write_error(error_out, &message);
            false
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_thumbnails(
    handle: *mut VaultHandle,
    limit: usize,
    offset: usize,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match load_thumbnails(handle, limit, offset) {
        Ok(payload) => match CString::new(payload) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode thumbnail payload");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_thumbnails_by_category_id(
    handle: *mut VaultHandle,
    category_id: *const c_char,
    limit: usize,
    offset: usize,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match load_thumbnails_by_category_id(handle, category_id, limit, offset) {
        Ok(payload) => match CString::new(payload) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode thumbnail payload");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_categories(
    handle: *mut VaultHandle,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match load_categories(handle) {
        Ok(payload) => match CString::new(payload) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode categories payload");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_captions(
    handle: *mut VaultHandle,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match load_captions(handle) {
        Ok(payload) => match CString::new(payload) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode captions payload");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_full_image(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    error_out: *mut *mut c_char,
) -> *mut c_char {
    match load_full_image(handle, image_id) {
        Ok(payload) => match CString::new(payload) {
            Ok(c_string) => c_string.into_raw(),
            Err(_) => {
                write_error(error_out, "failed to encode full image payload");
                ptr::null_mut()
            }
        },
        Err(message) => {
            write_error(error_out, &message);
            ptr::null_mut()
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_load_full_image_bytes(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    image_type_out: *mut *mut c_char,
    image_bytes_out: *mut *mut u8,
    image_len_out: *mut usize,
    created_at_out: *mut i64,
    error_out: *mut *mut c_char,
) -> bool {
    if image_type_out.is_null()
        || image_bytes_out.is_null()
        || image_len_out.is_null()
        || created_at_out.is_null()
    {
        write_error(error_out, "null output pointer");
        return false;
    }

    match load_full_image_bytes(handle, image_id) {
        Ok((image_type, mut image_bytes, created_at)) => {
            let image_type_c = match CString::new(image_type) {
                Ok(v) => v,
                Err(_) => {
                    write_error(error_out, "failed to encode image type");
                    return false;
                }
            };
            let image_len = image_bytes.len();
            let image_ptr = image_bytes.as_mut_ptr();
            std::mem::forget(image_bytes);

            unsafe {
                *image_type_out = image_type_c.into_raw();
                *image_bytes_out = image_ptr;
                *image_len_out = image_len;
                *created_at_out = created_at;
            }
            true
        }
        Err(message) => {
            write_error(error_out, &message);
            false
        }
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_store_close(handle: *mut VaultHandle) {
    if handle.is_null() {
        return;
    }
    unsafe {
        drop(Box::from_raw(handle));
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_string_free(value: *mut c_char) {
    if value.is_null() {
        return;
    }
    unsafe {
        drop(CString::from_raw(value));
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn naivault_bytes_free(value: *mut u8, len: usize) {
    if value.is_null() {
        return;
    }
    unsafe {
        drop(Vec::from_raw_parts(value, len, len));
    }
}

fn create_store(
    sqlite_path: *const c_char,
    lock_mode: c_int,
    master_password: *const c_char,
) -> Result<VaultStore, String> {
    let path = required_cstr(sqlite_path, "sqlite_path")?;
    let password = optional_cstr(master_password)?;
    let mode = parse_lock_mode(lock_mode)?;

    let conn = Connection::open(path).map_err(|e| format!("open db failed: {e}"))?;
    VaultStore::create(conn, mode, password.as_deref()).map_err(|e| e.to_string())
}

fn unlock_store(
    sqlite_path: *const c_char,
    master_password: *const c_char,
) -> Result<VaultStore, String> {
    let path = required_cstr(sqlite_path, "sqlite_path")?;
    let password = optional_cstr(master_password)?;
    let conn = Connection::open(path).map_err(|e| format!("open db failed: {e}"))?;
    VaultStore::unlock(conn, password.as_deref()).map_err(|e| e.to_string())
}

#[allow(clippy::too_many_arguments)]
fn insert_image(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    metadata_json: *const c_char,
    image_type: *const c_char,
    image_bytes: *const u8,
    image_len: usize,
    thumbnail_bytes: *const u8,
    thumbnail_len: usize,
    created_at: i64,
) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let metadata = required_cstr(metadata_json, "metadata_json")?;
    let image_type = required_cstr(image_type, "image_type")?;
    let image_id = optional_cstr(image_id)?;

    let image = bytes_from_raw(image_bytes, image_len, "image_bytes")?;
    let thumbnail = bytes_from_raw(thumbnail_bytes, thumbnail_len, "thumbnail_bytes")?;

    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard
        .insert_image(ImageInput {
            id: image_id.as_deref(),
            metadata_comment_json: &metadata,
            image_type: &image_type,
            image_bytes: image,
            thumbnail_bytes: thumbnail,
            created_at: (created_at > 0).then_some(created_at),
        })
        .map_err(|e| e.to_string())
}

fn add_category(handle: *mut VaultHandle, title: *const c_char) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let title = required_cstr(title, "title")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard.add_category(&title).map_err(|e| e.to_string())
}

fn delete_image(handle: *mut VaultHandle, image_id: *const c_char) -> Result<bool, String> {
    let handle = handle_ref(handle)?;
    let image_id = required_cstr(image_id, "image_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard.delete_image(&image_id).map_err(|e| e.to_string())
}

fn assign_image_to_category(
    handle: *mut VaultHandle,
    image_id: *const c_char,
    category_id: *const c_char,
) -> Result<(), String> {
    let handle = handle_ref(handle)?;
    let image_id = required_cstr(image_id, "image_id")?;
    let category_id = required_cstr(category_id, "category_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard
        .assign_image_to_category(&image_id, &category_id)
        .map_err(|e| e.to_string())
}

fn delete_category(handle: *mut VaultHandle, category_id: *const c_char) -> Result<bool, String> {
    let handle = handle_ref(handle)?;
    let category_id = required_cstr(category_id, "category_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard
        .delete_category(&category_id)
        .map_err(|e| e.to_string())
}

fn load_thumbnails(
    handle: *mut VaultHandle,
    limit: usize,
    offset: usize,
) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    let payload = guard
        .load_thumbnails(limit, offset)
        .map_err(|e| e.to_string())?;
    serde_json::to_string(&payload).map_err(|e| format!("serialize thumbnails failed: {e}"))
}

fn load_thumbnails_by_category_id(
    handle: *mut VaultHandle,
    category_id: *const c_char,
    limit: usize,
    offset: usize,
) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let category_id = required_cstr(category_id, "category_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    let payload = guard
        .load_thumbnails_by_category_id(&category_id, limit, offset)
        .map_err(|e| e.to_string())?;
    serde_json::to_string(&payload).map_err(|e| format!("serialize thumbnails failed: {e}"))
}

fn load_categories(handle: *mut VaultHandle) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    let payload = guard.load_categories().map_err(|e| e.to_string())?;
    serde_json::to_string(&payload).map_err(|e| format!("serialize categories failed: {e}"))
}

fn load_captions(handle: *mut VaultHandle) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    let payload = guard.load_captions().map_err(|e| e.to_string())?;
    serde_json::to_string(&payload).map_err(|e| format!("serialize captions failed: {e}"))
}

fn load_full_image(handle: *mut VaultHandle, image_id: *const c_char) -> Result<String, String> {
    let handle = handle_ref(handle)?;
    let image_id = required_cstr(image_id, "image_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    let payload = guard
        .load_full_image(&image_id)
        .map_err(|e| e.to_string())?;
    serde_json::to_string(&payload).map_err(|e| format!("serialize full image failed: {e}"))
}

fn load_full_image_bytes(
    handle: *mut VaultHandle,
    image_id: *const c_char,
) -> Result<(String, Vec<u8>, i64), String> {
    let handle = handle_ref(handle)?;
    let image_id = required_cstr(image_id, "image_id")?;
    let guard = handle
        .inner
        .lock()
        .map_err(|_| String::from("vault mutex poisoned"))?;
    guard
        .load_full_image_bytes(&image_id)
        .map_err(|e| e.to_string())
}

fn parse_lock_mode(raw: c_int) -> Result<LockMode, String> {
    match raw {
        LOCK_MODE_OPEN => Ok(LockMode::Open),
        LOCK_MODE_MASTER_PASSWORD => Ok(LockMode::MasterPassword),
        _ => Err(String::from("invalid lock_mode")),
    }
}

fn handle_ref<'a>(handle: *mut VaultHandle) -> Result<&'a VaultHandle, String> {
    if handle.is_null() {
        return Err(String::from("null handle"));
    }
    let handle_ref = unsafe { handle.as_ref() }.ok_or_else(|| String::from("null handle"))?;
    Ok(handle_ref)
}

fn required_cstr(value: *const c_char, field: &str) -> Result<String, String> {
    if value.is_null() {
        return Err(format!("null {field}"));
    }
    let c_str = unsafe { CStr::from_ptr(value) };
    c_str
        .to_str()
        .map(|s| s.to_string())
        .map_err(|_| format!("invalid utf8 in {field}"))
}

fn optional_cstr(value: *const c_char) -> Result<Option<String>, String> {
    if value.is_null() {
        return Ok(None);
    }
    let c_str = unsafe { CStr::from_ptr(value) };
    c_str
        .to_str()
        .map(|s| Some(s.to_string()))
        .map_err(|_| String::from("invalid utf8"))
}

fn bytes_from_raw<'a>(ptr_bytes: *const u8, len: usize, field: &str) -> Result<&'a [u8], String> {
    if len == 0 {
        return Ok(&[]);
    }
    if ptr_bytes.is_null() {
        return Err(format!("null {field}"));
    }
    let bytes = unsafe { std::slice::from_raw_parts(ptr_bytes, len) };
    Ok(bytes)
}

fn write_error(error_out: *mut *mut c_char, message: &str) {
    if error_out.is_null() {
        return;
    }
    let c_message = CString::new(message).unwrap_or_else(|_| {
        CString::new("unexpected interior null in error message")
            .expect("static message is valid c-string")
    });
    unsafe {
        *error_out = c_message.into_raw();
    }
}
