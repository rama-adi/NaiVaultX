//
//  NaiVaultActor.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import Foundation
import NaiVaultStoreCore

/// Vault lock mode used when creating a new vault.
public enum NaiVaultLockMode: Int32, Sendable {
    /// Keeps the vault unlocked with no master password.
    case open = 0
    /// Encrypts the vault key behind a master password.
    case masterPassword = 1
}

/// Input payload used to insert an image into the vault.
public struct NaiVaultImageInput: Sendable {
    /// Optional caller-provided image ID. If omitted, Rust generates one.
    public var imageID: String?
    /// Optional creation timestamp (unix seconds) for the image.
    /// If nil, the store will default to "now".
    public var createdAt: Int64?
    /// The original metadata JSON (typically NovelAI comment JSON).
    public var metadataJSON: String
    /// The image type/format (for example `"png"`).
    public var imageType: String
    /// Full-size image bytes.
    public var imageData: Data
    /// Thumbnail image bytes.
    public var thumbnailData: Data

    public nonisolated init(
        imageID: String? = nil,
        createdAt: Int64? = nil,
        metadataJSON: String,
        imageType: String = "png",
        imageData: Data,
        thumbnailData: Data
    ) {
        self.imageID = imageID
        self.createdAt = createdAt
        self.metadataJSON = metadataJSON
        self.imageType = imageType
        self.imageData = imageData
        self.thumbnailData = thumbnailData
    }
}

/// Caption row for UI display.
public struct NaiVaultCaption: Codable, Sendable {
    /// Caption ID.
    public let id: String
    /// Decrypted caption text.
    public let text: String
    /// Caption category (`generic`, `chara`, etc).
    public let captionType: String
    /// Creation timestamp (unix seconds).
    public let createdAt: Int64

    enum CodingKeys: String, CodingKey {
        case id
        case text
        case captionType = "caption_type"
        case createdAt = "created_at"
    }
}

/// Category row for UI display.
public struct NaiVaultCategory: Codable, Sendable {
    /// Category ID.
    public let id: String
    /// Decrypted category title.
    public let title: String
    /// Creation timestamp (unix seconds).
    public let createdAt: Int64
    
    enum CodingKeys: String, CodingKey {
        case id = "id"
        case title = "title"
        case createdAt = "created_at"
    }

    public nonisolated init(id: String, title: String, createdAt: Int64 = Int64(Date().timeIntervalSince1970)) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
    }
}

/// Thumbnail item returned from paginated image loading.
public struct NaiVaultThumbnail: Sendable {
    /// Image ID.
    public let id: String
    /// Base caption as a direct decrypted string.
    public let baseCaption: String
    /// Chara caption payload as a direct decrypted string.
    public let charasCaption: String
    /// Decrypted thumbnail bytes.
    public let thumbnailData: Data
    /// Creation timestamp (unix seconds).
    public let createdAt: Int64
    /// Captions linked to the image.
    public let captions: [NaiVaultCaption]
    /// Categories linked to the image.
    public let categories: [NaiVaultCategory]

    enum CodingKeys: String, CodingKey {
        case id
        case baseCaption = "base_caption"
        case charasCaption = "charas_caption"
        case thumbnailBase64 = "thumbnail_base64"
        case createdAt = "created_at"
        case captions
        case categories
    }
}

extension NaiVaultThumbnail: Decodable {
    nonisolated public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        baseCaption = try container.decode(String.self, forKey: .baseCaption)
        charasCaption = try container.decode(String.self, forKey: .charasCaption)
        createdAt = try container.decode(Int64.self, forKey: .createdAt)
        let base64 = try container.decode(String.self, forKey: .thumbnailBase64)
        guard let data = Data(base64Encoded: base64) else {
            throw NaiVaultActorError.invalidPayload("invalid thumbnail_base64")
        }
        thumbnailData = data
        captions = try container.decode([NaiVaultCaption].self, forKey: .captions)
        categories = try container.decode([NaiVaultCategory].self, forKey: .categories)
    }
}

/// Paginated thumbnails response.
public struct NaiVaultThumbnailPage: Sendable {
    /// Current page items.
    public let items: [NaiVaultThumbnail]
    /// Total images available.
    public let total: Int
    /// Offset for the next page, or `nil` when no more pages exist.
    public let nextOffset: Int?

    enum CodingKeys: String, CodingKey {
        case items
        case total
        case nextOffset = "next_offset"
    }
}

extension NaiVaultThumbnailPage: Decodable {
    nonisolated public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = try container.decode([NaiVaultThumbnail].self, forKey: .items)
        total = try container.decode(Int.self, forKey: .total)
        nextOffset = try container.decodeIfPresent(Int.self, forKey: .nextOffset)
    }
}

/// Full-size image payload loaded by image ID.
public struct NaiVaultFullImage: Sendable {
    /// Image ID.
    public let id: String
    /// Stored image type/format.
    public let imageType: String
    /// Decrypted full-size image bytes.
    public let imageData: Data
    /// Creation timestamp (unix seconds).
    public let createdAt: Int64

    enum CodingKeys: String, CodingKey {
        case id
        case imageType = "image_type"
        case imageBase64 = "image_base64"
        case createdAt = "created_at"
    }

    public nonisolated init(id: String, imageType: String, imageData: Data, createdAt: Int64) {
        self.id = id
        self.imageType = imageType
        self.imageData = imageData
        self.createdAt = createdAt
    }
}

extension NaiVaultFullImage: Decodable {
    nonisolated public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        imageType = try container.decode(String.self, forKey: .imageType)
        createdAt = try container.decode(Int64.self, forKey: .createdAt)
        let base64 = try container.decode(String.self, forKey: .imageBase64)
        guard let data = Data(base64Encoded: base64) else {
            throw NaiVaultActorError.invalidPayload("invalid image_base64")
        }
        imageData = data
    }
}

/// Errors thrown by `NaiVaultActor`.
public enum NaiVaultActorError: Error, Sendable {
    /// Error returned by the Rust store core.
    case store(String)
    /// Operation attempted after the actor was closed.
    case closed
    /// Rust returned a non-UTF8 string pointer.
    case invalidReturnedString
    /// API argument validation failed before FFI call.
    case invalidArgument(String)
    /// Rust JSON payload could not be decoded/validated.
    case invalidPayload(String)
}

/// Swift concurrency-safe facade over the Rust NaiVault store.
public actor NaiVaultActor {
    private struct StoreHandle: @unchecked Sendable {
        let pointer: OpaquePointer
    }

    private static let jsonDecoder = JSONDecoder()

    private var handle: StoreHandle?

    /// Creates a new vault at the SQLite path.
    /// - Parameters:
    ///   - sqlitePath: Destination `.sqlite3` path.
    ///   - lockMode: Vault lock mode.
    ///   - masterPassword: Required when `lockMode == .masterPassword`.
    public init(
        createAt sqlitePath: String,
        lockMode: NaiVaultLockMode,
        masterPassword: String? = nil
    ) throws {
        var createdHandle: OpaquePointer?
        try sqlitePath.withCString { pathPtr in
            try withOptionalCString(masterPassword) { passwordPtr in
                createdHandle = try Self.callStorePointer { errorOut in
                    naivault_store_create(pathPtr, Int32(lockMode.rawValue), passwordPtr, errorOut)
                }
            }
        }
        self.handle = createdHandle.map(StoreHandle.init(pointer:))
    }

    /// Unlocks an existing vault at the SQLite path.
    /// - Parameters:
    ///   - sqlitePath: Existing vault `.sqlite3` path.
    ///   - masterPassword: Master password for password-protected vaults.
    public init(unlockAt sqlitePath: String, masterPassword: String? = nil) throws {
        var unlockedHandle: OpaquePointer?
        try sqlitePath.withCString { pathPtr in
            try withOptionalCString(masterPassword) { passwordPtr in
                unlockedHandle = try Self.callStorePointer { errorOut in
                    naivault_store_unlock(pathPtr, passwordPtr, errorOut)
                }
            }
        }
        self.handle = unlockedHandle.map(StoreHandle.init(pointer:))
    }

    deinit {
        if let handle {
            naivault_store_close(handle.pointer)
        }
    }

    /// Closes the underlying Rust vault handle.
    public func close() {
        guard let handle else { return }
        naivault_store_close(handle.pointer)
        self.handle = nil
    }

    /// Inserts an image and indexes captions from metadata.
    /// - Parameter input: Image payload and metadata.
    /// - Returns: The inserted image ID.
    public func insertImage(_ input: NaiVaultImageInput) throws -> String {
        let handle = try requireHandle()
        let createdAt = input.createdAt ?? 0
        return try input.metadataJSON.withCString { metadataPtr in
            try input.imageType.withCString { imageTypePtr in
                try withOptionalCString(input.imageID) { imageIDPtr in
                    try input.imageData.withUnsafeBytes { imageRawBuffer in
                        let imageBase = imageRawBuffer.baseAddress?.assumingMemoryBound(to: UInt8.self)
                        return try input.thumbnailData.withUnsafeBytes { thumbnailRawBuffer in
                            let thumbnailBase = thumbnailRawBuffer.baseAddress?.assumingMemoryBound(to: UInt8.self)
                            return try Self.callStoreString { errorOut in
                                naivault_store_insert_image(
                                    handle,
                                    imageIDPtr,
                                    metadataPtr,
                                    imageTypePtr,
                                    imageBase,
                                    input.imageData.count,
                                    thumbnailBase,
                                    input.thumbnailData.count,
                                    createdAt,
                                    errorOut
                                )
                            }
                        }
                    }
                }
            }
        }
    }
    
    /// Deletes an image by ID.
    /// - Parameter id: Image ID to delete.
    /// - Returns: `true` if an image row was deleted, `false` otherwise.
    public func deleteImage(id: String) throws -> Bool {
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NaiVaultActorError.invalidArgument("image id must not be empty")
        }
        
        let handle = try requireHandle()
        return try trimmed.withCString { imageIDPtr in
            try Self.callStoreBoolValue { errorOut in
                naivault_store_delete_image(handle, imageIDPtr, errorOut)
            }
        }
    }

    /// Creates a category row and returns the created category object.
    /// - Parameter title: Category title.
    /// - Returns: Newly created category.
    public func createCategory(title: String) throws -> NaiVaultCategory {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NaiVaultActorError.invalidArgument("category title must not be empty")
        }

        let id = try addCategory(title: trimmed)
        return NaiVaultCategory(id: id, title: trimmed)
    }

    /// Adds a category row and returns only the category ID.
    /// - Parameter title: Category title.
    /// - Returns: Category ID.
    public func addCategory(title: String) throws -> String {
        let handle = try requireHandle()
        return try title.withCString { titlePtr in
            try Self.callStoreString { errorOut in
                naivault_store_add_category(handle, titlePtr, errorOut)
            }
        }
    }

    /// Deletes a category by ID.
    /// - Parameter id: Category ID to delete.
    /// - Returns: `true` if a category was deleted, `false` if no row matched.
    public func deleteCategory(id: String) throws -> Bool {
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NaiVaultActorError.invalidArgument("category id must not be empty")
        }

        let handle = try requireHandle()
        return try trimmed.withCString { categoryIDPtr in
            try Self.callStoreBoolValue { errorOut in
                naivault_store_delete_category(handle, categoryIDPtr, errorOut)
            }
        }
    }

    /// Assigns an image to a category.
    /// - Parameters:
    ///   - imageID: Existing image ID.
    ///   - categoryID: Existing category ID.
    public func assignImageToCategory(imageID: String, categoryID: String) throws {
        let handle = try requireHandle()
        try imageID.withCString { imageIDPtr in
            try categoryID.withCString { categoryIDPtr in
                try Self.callStoreBool { errorOut in
                    naivault_store_assign_image_to_category(handle, imageIDPtr, categoryIDPtr, errorOut)
                }
            }
        }
    }

    /// Loads paginated thumbnails and linked captions/categories for UI display.
    /// - Parameters:
    ///   - limit: Maximum page size (must be greater than zero).
    ///   - offset: Record offset (must be non-negative).
    /// - Returns: A page with `items`, `total`, and `nextOffset`.
    public func loadThumbnails(limit: Int = 60, offset: Int = 0) throws -> NaiVaultThumbnailPage {
        guard limit > 0 else {
            throw NaiVaultActorError.invalidArgument("limit must be > 0")
        }
        guard offset >= 0 else {
            throw NaiVaultActorError.invalidArgument("offset must be >= 0")
        }

        let handle = try requireHandle()
        let json = try Self.callStoreString { errorOut in
            naivault_store_load_thumbnails(handle, limit, offset, errorOut)
        }
        return try Self.decodeJSON(json, as: NaiVaultThumbnailPage.self)
    }

    /// Loads paginated thumbnails filtered by category ID.
    /// - Parameters:
    ///   - categoryID: Category ID to filter by.
    ///   - limit: Maximum page size (must be greater than zero).
    ///   - offset: Record offset (must be non-negative).
    /// - Returns: A page with `items`, `total`, and `nextOffset`.
    public func loadThumbnailsByCategoryID(
        _ categoryID: String,
        limit: Int = 60,
        offset: Int = 0
    ) throws -> NaiVaultThumbnailPage {
        let trimmedCategoryID = categoryID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCategoryID.isEmpty else {
            throw NaiVaultActorError.invalidArgument("categoryID must not be empty")
        }
        guard limit > 0 else {
            throw NaiVaultActorError.invalidArgument("limit must be > 0")
        }
        guard offset >= 0 else {
            throw NaiVaultActorError.invalidArgument("offset must be >= 0")
        }

        let handle = try requireHandle()
        return try trimmedCategoryID.withCString { categoryIDPtr in
            let json = try Self.callStoreString { errorOut in
                naivault_store_load_thumbnails_by_category_id(
                    handle,
                    categoryIDPtr,
                    limit,
                    offset,
                    errorOut
                )
            }
            return try Self.decodeJSON(json, as: NaiVaultThumbnailPage.self)
        }
    }

    /// Loads all categories for UI display.
    public func loadCategories() throws -> [NaiVaultCategory] {
        let handle = try requireHandle()
        let json = try Self.callStoreString { errorOut in
            naivault_store_load_categories(handle, errorOut)
        }
        return try Self.decodeJSON(json, as: [NaiVaultCategory].self)
    }

    /// Loads all captions for UI display.
    public func loadCaptions() throws -> [NaiVaultCaption] {
        let handle = try requireHandle()
        let json = try Self.callStoreString { errorOut in
            naivault_store_load_captions(handle, errorOut)
        }
        return try Self.decodeJSON(json, as: [NaiVaultCaption].self)
    }

    /// Loads a full-size image by ID.
    /// - Parameter id: Image ID.
    /// - Returns: Decrypted full-size image payload.
    public func loadFullImage(id: String) throws -> NaiVaultFullImage {
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NaiVaultActorError.invalidArgument("image id must not be empty")
        }

        let handle = try requireHandle()
        return try trimmed.withCString { imageIDPtr in
            var errorPtr: UnsafeMutablePointer<CChar>?
            var imageTypePtr: UnsafeMutablePointer<CChar>?
            var imageBytesPtr: UnsafeMutablePointer<UInt8>?
            var imageLen: Int = 0
            var createdAt: Int64 = 0

            let ok = naivault_store_load_full_image_bytes(
                handle,
                imageIDPtr,
                &imageTypePtr,
                &imageBytesPtr,
                &imageLen,
                &createdAt,
                &errorPtr
            )

            if errorPtr != nil {
                throw Self.mapErrorPointer(errorPtr)
            }
            guard ok else {
                throw NaiVaultActorError.store("store operation failed")
            }
            guard let imageTypePtr else {
                throw NaiVaultActorError.invalidPayload("missing image_type")
            }
            defer { naivault_string_free(imageTypePtr) }
            guard let imageType = String(validatingUTF8: imageTypePtr) else {
                throw NaiVaultActorError.invalidReturnedString
            }

            let imageData: Data
            if imageLen > 0 {
                guard let imageBytesPtr else {
                    throw NaiVaultActorError.invalidPayload("missing image bytes")
                }
                imageData = Data(bytes: imageBytesPtr, count: imageLen)
                naivault_bytes_free(imageBytesPtr, imageLen)
            } else {
                imageData = Data()
            }

            return NaiVaultFullImage(
                id: trimmed,
                imageType: imageType,
                imageData: imageData,
                createdAt: createdAt
            )
        }
    }

    private func requireHandle() throws -> OpaquePointer {
        guard let handle else { throw NaiVaultActorError.closed }
        return handle.pointer
    }

    nonisolated private static func decodeJSON<T: Decodable>(_ raw: String, as type: T.Type) throws -> T {
        do {
            return try jsonDecoder.decode(type, from: Data(raw.utf8))
        } catch {
            throw NaiVaultActorError.invalidPayload("JSON decode failed: \(error)")
        }
    }

    private static func callStorePointer<T>(
        _ body: (UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> T?
    ) throws -> T {
        var errorPtr: UnsafeMutablePointer<CChar>?
        guard let value = body(&errorPtr) else {
            throw mapErrorPointer(errorPtr)
        }
        if errorPtr != nil {
            throw mapErrorPointer(errorPtr)
        }
        return value
    }

    private static func callStoreBool(
        _ body: (UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Bool
    ) throws {
        var errorPtr: UnsafeMutablePointer<CChar>?
        let ok = body(&errorPtr)
        if errorPtr != nil {
            throw mapErrorPointer(errorPtr)
        }
        if !ok {
            throw NaiVaultActorError.store("store operation failed")
        }
    }

    private static func callStoreBoolValue(
        _ body: (UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Bool
    ) throws -> Bool {
        var errorPtr: UnsafeMutablePointer<CChar>?
        let value = body(&errorPtr)
        if errorPtr != nil {
            throw mapErrorPointer(errorPtr)
        }
        return value
    }

    private static func callStoreString(
        _ body: (UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> UnsafeMutablePointer<CChar>?
    ) throws -> String {
        let raw = try callStorePointer(body)
        defer { naivault_string_free(raw) }
        guard let value = String(validatingUTF8: raw) else {
            throw NaiVaultActorError.invalidReturnedString
        }
        return value
    }

    private static func mapErrorPointer(_ errorPtr: UnsafeMutablePointer<CChar>?) -> NaiVaultActorError {
        guard let errorPtr else { return .store("unknown store error") }
        defer { naivault_string_free(errorPtr) }
        if let message = String(validatingUTF8: errorPtr) {
            return .store(message)
        }
        return .store("store error (invalid UTF-8)")
    }
}

nonisolated private func withOptionalCString<T>(
    _ value: String?,
    _ body: (UnsafePointer<CChar>?) throws -> T
) rethrows -> T {
    guard let value else { return try body(nil) }
    return try value.withCString { ptr in
        try body(ptr)
    }
}
