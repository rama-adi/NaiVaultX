
# How I want to store the data in SQLITE:

Given this metadata:
```swift
import Foundation

/// Typed representation of the NovelAI Comment JSON metadata.
///
/// This structure captures all generation parameters stored in the `Comment` field
/// of NovelAI-generated images, including V4 prompt structures, reference images,
/// and advanced sampling settings.
public struct NovelAICommentMetadata: Codable, Sendable, Equatable {
    // MARK: - Basic Generation Parameters

    /// The main prompt text used for generation.
    public var prompt: String?

    /// Number of sampling steps.
    public var steps: Int?

    /// Image height in pixels.
    public var height: Int?

    /// Image width in pixels.
    public var width: Int?

    /// CFG (Classifier-Free Guidance) scale.
    public var scale: Double?

    /// Unconditional scale value.
    public var uncondScale: Double?

    /// CFG rescale value for dynamic thresholding.
    public var cfgRescale: Double?

    /// Generation seed for reproducibility.
    public var seed: UInt64?

    /// Number of samples to generate.
    public var nSamples: Int?

    /// Noise schedule type (e.g., "karras", "native", "exponential").
    public var noiseSchedule: String?

    /// Whether legacy V3 extend mode is enabled.
    public var legacyV3Extend: Bool?

    // MARK: - Reference Images

    /// Base64-encoded reference images (for Vibe Transfer).
    public var referenceImageMultiple: [String]?

    /// Extracted information from reference images.
    public var referenceInformationExtractedMultiple: [Double]?

    /// Strength values for each reference image.
    public var referenceStrengthMultiple: [Double]?

    // MARK: - Director References

    /// Director reference configuration objects.
    public var directorReferences: [DirectorReference]?

    /// Strength values for director references.
    public var directorReferenceStrengths: [Double]?

    /// Base64-encoded director reference images.
    public var directorReferenceImages: [String]?

    /// Text descriptions for director references.
    public var directorReferenceDescriptions: [String]?

    /// Extracted information from director references.
    public var directorReferenceInformationExtracted: [Double]?

    /// Secondary strength values for director references.
    public var directorReferenceSecondaryStrengths: [Double]?

    // MARK: - V4 Prompts

    /// V4 positive prompt structure with character captions and coordinates.
    public var v4Prompt: V4Prompt?

    /// V4 negative prompt structure.
    public var v4NegativePrompt: V4Prompt?

    // MARK: - Sampler Configuration

    /// Sampler type (e.g., "k_euler_ancestral", "k_euler", "k_dpmpp_2m").
    public var sampler: String?

    /// Whether dynamic thresholding is enabled.
    public var dynamicThresholding: Bool?

    /// Percentile for dynamic thresholding.
    public var dynamicThresholdingPercentile: Double?

    /// Mimic scale for dynamic thresholding.
    public var dynamicThresholdingMimicScale: Double?

    /// Whether SMEA (Self-Matching Euler Ancestral) is enabled.
    public var sm: Bool?

    /// Whether SMEA DYN variant is enabled.
    public var smDyn: Bool?

    /// Skip CFG above this sigma value.
    public var skipCfgAboveSigma: Double?

    /// Skip CFG below this sigma value.
    public var skipCfgBelowSigma: Double?

    // MARK: - ControlNet

    /// ControlNet strength multiplier.
    public var controlnetStrength: Double?

    /// ControlNet model identifier.
    public var controlnetModel: String?

    // MARK: - LoRA

    /// LoRA weights for the UNet.
    public var loraUnetWeights: [String: Double]?

    /// LoRA weights for the CLIP encoder.
    public var loraClipWeights: [String: Double]?

    // MARK: - Advanced Settings

    /// Enables deliberate Euler ancestral bug for compatibility.
    public var deliberateEulerAncestralBug: Bool?

    /// Prefer Brownian tree noise generation.
    public var preferBrownian: Bool?

    /// CFG schedule eligibility mode.
    public var cfgSchedEligibility: String?

    /// Fine detail enhancement mode.
    public var explikeFineDetail: Bool?

    /// Minimize sigma infinity behavior.
    public var minimizeSigmaInf: Bool?

    /// Apply unconditional per-vibe.
    public var uncondPerVibe: Bool?

    /// Use wonky vibe correlation.
    public var wonkyVibeCorrelation: Bool?

    // MARK: - Streaming & Version

    /// Stream format (e.g., "msgpack").
    public var stream: String?

    /// Metadata version.
    public var version: Int?

    /// Negative prompt / unconditional prompt text.
    public var uc: String?

    /// Request type identifier.
    public var requestType: String?

    /// Ed25519 signature hash (Base64).
    public var signedHash: String?

    // MARK: - Extra Passthrough Testing

    /// Additional experimental/debug parameters.
    public var extraPassthroughTesting: ExtraPassthroughTesting?

    // MARK: - Coding Keys

    enum CodingKeys: String, CodingKey {
        case prompt
        case steps
        case height
        case width
        case scale
        case uncondScale = "uncond_scale"
        case cfgRescale = "cfg_rescale"
        case seed
        case nSamples = "n_samples"
        case noiseSchedule = "noise_schedule"
        case legacyV3Extend = "legacy_v3_extend"
        case referenceImageMultiple = "reference_image_multiple"
        case referenceInformationExtractedMultiple = "reference_information_extracted_multiple"
        case referenceStrengthMultiple = "reference_strength_multiple"
        case directorReferences = "director_references"
        case directorReferenceStrengths = "director_reference_strengths"
        case directorReferenceImages = "director_reference_images"
        case directorReferenceDescriptions = "director_reference_descriptions"
        case directorReferenceInformationExtracted = "director_reference_information_extracted"
        case directorReferenceSecondaryStrengths = "director_reference_secondary_strengths"
        case v4Prompt = "v4_prompt"
        case v4NegativePrompt = "v4_negative_prompt"
        case sampler
        case dynamicThresholding = "dynamic_thresholding"
        case dynamicThresholdingPercentile = "dynamic_thresholding_percentile"
        case dynamicThresholdingMimicScale = "dynamic_thresholding_mimic_scale"
        case sm
        case smDyn = "sm_dyn"
        case skipCfgAboveSigma = "skip_cfg_above_sigma"
        case skipCfgBelowSigma = "skip_cfg_below_sigma"
        case controlnetStrength = "controlnet_strength"
        case controlnetModel = "controlnet_model"
        case loraUnetWeights = "lora_unet_weights"
        case loraClipWeights = "lora_clip_weights"
        case deliberateEulerAncestralBug = "deliberate_euler_ancestral_bug"
        case preferBrownian = "prefer_brownian"
        case cfgSchedEligibility = "cfg_sched_eligibility"
        case explikeFineDetail = "explike_fine_detail"
        case minimizeSigmaInf = "minimize_sigma_inf"
        case uncondPerVibe = "uncond_per_vibe"
        case wonkyVibeCorrelation = "wonky_vibe_correlation"
        case stream
        case version
        case uc
        case requestType = "request_type"
        case signedHash = "signed_hash"
        case extraPassthroughTesting = "extra_passthrough_testing"
    }
}

// MARK: - V4 Prompt Structure

/// V4 prompt structure with character captions and coordinates.
public struct V4Prompt: Codable, Sendable, Equatable {
    /// The caption configuration.
    public var caption: V4Caption?

    /// Whether to use coordinate information.
    public var useCoords: Bool?

    /// Whether to use ordering information.
    public var useOrder: Bool?

    /// Whether to use legacy unconditional mode.
    public var legacyUc: Bool?

    enum CodingKeys: String, CodingKey {
        case caption
        case useCoords = "use_coords"
        case useOrder = "use_order"
        case legacyUc = "legacy_uc"
    }
}

/// V4 caption configuration containing base and character-specific prompts.
public struct V4Caption: Codable, Sendable, Equatable {
    /// The base caption text (scene/background).
    public var baseCaption: String?

    /// Character-specific captions with positioning.
    public var charCaptions: [CharacterCaption]?

    enum CodingKeys: String, CodingKey {
        case baseCaption = "base_caption"
        case charCaptions = "char_captions"
    }
}

/// Character-specific caption with center coordinates.
public struct CharacterCaption: Codable, Sendable, Equatable {
    /// The character's caption/prompt text.
    public var charCaption: String?

    /// Center coordinate(s) for the character placement.
    public var centers: [CharacterCenter]?

    enum CodingKeys: String, CodingKey {
        case charCaption = "char_caption"
        case centers
    }
}

/// 2D coordinate for character placement.
public struct CharacterCenter: Codable, Sendable, Equatable {
    /// X coordinate (0.0 to 1.0, left to right).
    public var x: Double?

    /// Y coordinate (0.0 to 1.0, top to bottom).
    public var y: Double?
}

// MARK: - Director Reference

/// Director reference configuration for style/composition guidance.
public struct DirectorReference: Codable, Sendable, Equatable {
    /// Base64-encoded reference image.
    public var image: String?

    /// Description of the reference.
    public var description: String?

    /// Strength of the reference influence.
    public var strength: Double?

    /// Secondary strength value.
    public var secondaryStrength: Double?

    /// Extracted information from the reference.
    public var informationExtracted: Double?

    enum CodingKeys: String, CodingKey {
        case image
        case description
        case strength
        case secondaryStrength = "secondary_strength"
        case informationExtracted = "information_extracted"
    }
}

// MARK: - Extra Passthrough Testing

/// Experimental/debug parameters passed through for testing.
public struct ExtraPassthroughTesting: Codable, Sendable, Equatable {
    /// Override prompt (null uses main prompt).
    public var prompt: String?

    /// Override unconditional prompt.
    public var uc: String?

    /// Hide debug overlay in output.
    public var hideDebugOverlay: Bool?

    /// R parameter.
    public var r: Double?

    /// Eta parameter for stochastic sampling.
    public var eta: Double?

    /// Negative momentum value.
    public var negativeMomentum: Double?

    /// Director reference images for testing.
    public var directorReferenceImages: [String]?

    /// Director reference descriptions for testing.
    public var directorReferenceDescriptions: [String]?

    /// Extracted information from director references.
    public var directorReferenceInformationExtracted: [Double]?

    /// Director reference strengths for testing.
    public var directorReferenceStrengths: [Double]?

    /// Director reference secondary strengths for testing.
    public var directorReferenceSecondaryStrengths: [Double]?

    enum CodingKeys: String, CodingKey {
        case prompt
        case uc
        case hideDebugOverlay = "hide_debug_overlay"
        case r
        case eta
        case negativeMomentum = "negative_momentum"
        case directorReferenceImages = "director_reference_images"
        case directorReferenceDescriptions = "director_reference_descriptions"
        case directorReferenceInformationExtracted = "director_reference_information_extracted"
        case directorReferenceStrengths = "director_reference_strengths"
        case directorReferenceSecondaryStrengths = "director_reference_secondary_strengths"
    }
}

// MARK: - Parsing Extensions

extension NovelAICommentMetadata {
    /// Parses the Comment JSON string into a typed `NovelAICommentMetadata` instance.
    ///
    /// - Parameter jsonString: The raw JSON string from the Comment field.
    /// - Returns: A parsed `NovelAICommentMetadata` instance.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from jsonString: String) throws -> NovelAICommentMetadata {
        guard let data = jsonString.data(using: .utf8) else {
            throw NovelaiImageMetadataParserError.commentJSONInvalid
        }
        return try parse(from: data)
    }

    /// Parses JSON data into a typed `NovelAICommentMetadata` instance.
    ///
    /// - Parameter data: The raw JSON data.
    /// - Returns: A parsed `NovelAICommentMetadata` instance.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from data: Data) throws -> NovelAICommentMetadata {
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(NovelAICommentMetadata.self, from: data)
        } catch {
            throw NovelaiImageMetadataParserError.commentJSONInvalid
        }
    }

    /// Parses the Comment field from extracted metadata into a typed instance.
    ///
    /// - Parameter metadata: The metadata dictionary from `extractMetadata`.
    /// - Returns: A parsed `NovelAICommentMetadata` instance, or `nil` if no Comment field.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from metadata: [String: Any]) throws -> NovelAICommentMetadata? {
        guard let comment = metadata["Comment"] as? String else { return nil }
        return try parse(from: comment)
    }
}
```

The table would look like:

Images:
    - id (string)
    - base_caption (encrypted) <- extracted base captions
    - charas_caption (encrypted, JSON object array) <- extracted charas captions
        - chara_id
        - captions
    - type (png for now)
    - image (encrypted) <- full sized image, no compression straight put the image
    - thumbnail (encrypted) <- small thumbnail

Captions:
    - id (string)
    - text (encrypted)
    - type (string) <- could be "generic", "chara", etc
    - parent_id (string, nullable)

Image Captions:
    - image_id (string)
    - caption_id (string)
    - chara_idx (int, for index, nullable)

Category:
    - id (string)
    - title (encrypted)

Category Image:
    - image_id (string)
    - category_id (string)


Captions are split from comma (,) and trimmed, then lowercased, then checked if exist in the Captions table. if so, put it in image captions with the caption id and image ID. the reason for storing the base and charas caption is to preserve original formatting cause commas and stuff might cause different img even with same seed

Image Captions is for filtering in the UI and for taxonomy later (parent-child linking for synonyms etc)

Category is for high level grouping later.

Security

Copy and adjust this security note:
Use **envelope encryption**:

* Generate a random 32-byte symmetric **`VaultKey`**.
* Encrypt all sensitive user data with `VaultKey` using an **AEAD cipher**.
* Keep `VaultKey` **only in memory while the vault is unlocked**.
* Persist only an encrypted (or wrapped) form of `VaultKey`.

This separates **data encryption** from **password-based key derivation** and allows password changes without re-encrypting all vault data.

---

## 3.2 Lock Modes

`lock_mode` controls how the `VaultKey` is stored.

### `open`

* No password required to unlock.
* `VaultKey` is stored **unwrapped** in metadata.
* Intended for portability, testing, and low-risk use cases.
* Storage format remains identical to password mode (everything still encrypted with `VaultKey`).

### `masterPassword`

* Vault requires a password to unlock.
* `VaultKey` is wrapped using a **KEK derived via Argon2id** from the master password.

---

## 3.3 Cryptographic Primitives

### 3.3.1 Data Encryption (Vault Contents)

Use an **AEAD (Authenticated Encryption with Associated Data)** cipher.

Preferred:

* **AES-256-GCM**

Alternative:

* **ChaCha20-Poly1305** (good default on platforms without AES hardware acceleration)

Requirements:

* Generate a **unique 96-bit nonce** per encryption using a CSPRNG.
* Store the nonce alongside the ciphertext.
* Authentication tag must be stored and verified on decrypt.

Recommended Rust crates:

* `aes-gcm`
* `chacha20poly1305`

---

### 3.3.2 Master Password Key Derivation

Use **Argon2id** to derive a **Key Encryption Key (KEK)**.

**Output length:** 32 bytes
**Purpose:** Wrap/unwrap the `VaultKey`

#### Baseline Parameters (tune per device class)

| Parameter   | Recommended Range | Purpose                |
| ----------- | ----------------- | ---------------------- |
| Memory cost | 64–128 MiB        | Primary GPU resistance |
| Time cost   | 2–4 iterations    | CPU hardness           |
| Parallelism | 1–4 lanes         | Matches CPU cores      |
| Salt        | ≥16 random bytes  | Unique per vault       |

Target derivation time: **~250–500 ms** on the lowest-end supported device.

Rust crate:

* `argon2` (RustCrypto)

All Argon2 parameters must be stored with the vault.

---

### 3.3.3 VaultKey Wrapping

When `lock_mode = masterPassword`:

```
KEK = Argon2id(password, kdf_salt, kdf_params)
wrapped_vault_key = AEAD_Encrypt(KEK, VaultKey, wrap_nonce)
```

Store:

* Wrapped VaultKey ciphertext
* AEAD nonce used for wrapping

---

### 3.3.4 Password Verifier (Fast Failure)

To avoid running full unwrap attempts on incorrect passwords:

1. Derive a **verifier key** using Argon2id with a **separate salt** and **lower cost parameters**
2. Encrypt a constant string (e.g., `"vault-verifier"`)
3. Store the result as `password_verifier`

On unlock:

* Derive verifier key
* Attempt to decrypt verifier blob
* Fail fast if authentication fails

---

## 3.4 Parameter Auto-Upgrade

### When password is changed or added

* Derive KEK using **latest Argon2id parameters**
* Re-wrap `VaultKey`
* Update stored KDF parameters and salts

### When unlocking with old parameters

If stored parameters are weaker than current recommendations:

1. Derive KEK with old params
2. Unwrap `VaultKey`
3. Re-derive KEK with new params
4. Re-wrap `VaultKey`
5. Update metadata

This enables **gradual security strengthening** without full vault re-encryption.

---

# 4. SQLite Data Model

## 4.1 `vault_metadata`

A flexible metadata table replaces fixed columns.

### Schema

| Column  | Type             | Notes                               |
| ------- | ---------------- | ----------------------------------- |
| `key`   | TEXT PRIMARY KEY | Metadata identifier                 |
| `value` | BLOB             | Raw stored value                    |
| `type`  | TEXT             | `int`, `text`, `blob`, `json`, etc. |

There must logically be **one vault**, but many metadata entries.

---

## 4.2 Required Metadata Keys

### Core

| Key                    | Type | Description               |
| ---------------------- | ---- | ------------------------- |
| `vault.id`             | text | UUID                      |
| `vault.schema_version` | int  | For migrations            |
| `vault.created_at`     | int  | Timestamp                 |
| `vault.updated_at`     | int  | Timestamp                 |
| `vault.lock_mode`      | text | `open` | `masterPassword` |

---

### Argon2 KDF (for KEK)

| Key             | Type | Description                                        |
| --------------- | ---- | -------------------------------------------------- |
| `kdf.algorithm` | text | `"argon2id"`                                       |
| `kdf.params`    | json | `{ memory_kib, iterations, parallelism, version }` |
| `kdf.salt`      | blob | Salt for KEK derivation                            |

Example JSON:

```json
{
  "memory_kib": 131072,
  "iterations": 3,
  "parallelism": 2,
  "version": 19
}
```

---

### Vault Key Storage

| Key                    | Type | Description                                   |
| ---------------------- | ---- | --------------------------------------------- |
| `vault_key.wrapped`    | blob | Raw key if `open`, otherwise AEAD-wrapped     |
| `vault_key.wrap_nonce` | blob | Nonce used when wrapping (nullable in `open`) |

---

### Password Verifier

| Key                            | Type | Description              |
| ------------------------------ | ---- | ------------------------ |
| `password_verifier.ciphertext` | blob | Encrypted verifier blob  |
| `password_verifier.salt`       | blob | Salt for verifier KDF    |
| `password_verifier.params`     | json | Lower-cost Argon2 params |

---

### Settings

| Key                          | Type | Description |
| ---------------------------- | ---- | ----------- |
| `settings.auto_lock_seconds` | int  | Nullable    |
| `settings.last_unlock_at`    | int  | Nullable    |

---

## Final Architecture Summary

| Layer               | Mechanism                           |
| ------------------- | ----------------------------------- |
| Data encryption     | AEAD (AES-GCM or ChaCha20-Poly1305) |
| Root secret         | 32-byte random `VaultKey`           |
| Password protection | Argon2id → KEK → wrapped `VaultKey` |
| GPU resistance      | Memory-hard KDF                     |
| Upgrade path        | Transparent Argon2 parameter rewrap |

This design reflects **current best practice for password-protected local vault encryption in Rust systems**.

while the DB uses K-V-Type, we should hydrate and dehydrate this to a struct for easier work

What you need to do:
- Add SQLite ORM
- Implement the DB loading from file (given a file path)
- Implement DB creation to file (given a file path) and bootstrapping empty tables, and the metadata table
- Saving to DB given:
    - full image
    - thumbnail image
    - base caption (string)
    - chara caption (sorted array of strings)
    - category_id nullable
- Store the raw values to the Images table
- Split and trim the captions (comma separated), lowercased
- Find matching tags from the table, and sync (add by id or create new and add by ID)
- Add it to the category

That's it for now, loadings can be done later. This should work with the highest concurrency setting on swift, and can be awaited so UI doesn't freeze. Feel free to install packages
