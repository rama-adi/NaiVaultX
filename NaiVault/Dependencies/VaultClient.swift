import Dependencies
import Foundation

struct VaultSession: Sendable {
    var close: @Sendable () async -> Void
    var insertImage: @Sendable (NaiVaultImageInput) async throws -> String
    var deleteImage: @Sendable (String) async throws -> Bool
    var addCategory: @Sendable (String) async throws -> String
    var deleteCategory: @Sendable (String) async throws -> Bool
    var assignImageToCategory: @Sendable (String, String) async throws -> Void
    var loadThumbnails: @Sendable (Int, Int) async throws -> NaiVaultThumbnailPage
    var loadThumbnailsByCategoryID: @Sendable (String, Int, Int) async throws -> NaiVaultThumbnailPage
    var loadCategories: @Sendable () async throws -> [NaiVaultCategory]
    var loadCaptions: @Sendable () async throws -> [NaiVaultCaption]
    var loadFullImage: @Sendable (String) async throws -> NaiVaultFullImage
}

struct VaultClient: Sendable {
    var create: @Sendable (_ sqlitePath: String, _ lockMode: NaiVaultLockMode, _ masterPassword: String?) async throws -> VaultSession
    var unlock: @Sendable (_ sqlitePath: String, _ masterPassword: String?) async throws -> VaultSession
}

extension VaultClient: DependencyKey {
    static var liveValue: VaultClient {
        VaultClient(
            create: { sqlitePath, lockMode, masterPassword in
                let actor = try NaiVaultActor(createAt: sqlitePath, lockMode: lockMode, masterPassword: masterPassword)
                return await VaultSession.live(actor)
            },
            unlock: { sqlitePath, masterPassword in
                let actor = try NaiVaultActor(unlockAt: sqlitePath, masterPassword: masterPassword)
                return await VaultSession.live(actor)
            }
        )
    }

    static var previewValue: VaultClient {
        VaultClient.mock(state: .unlockedEmpty)
    }

    static var testValue: VaultClient {
        VaultClient.mock(state: .unlockedEmpty)
    }
}

extension DependencyValues {
    var vaultClient: VaultClient {
        get { self[VaultClient.self] }
        set { self[VaultClient.self] = newValue }
    }
}

extension VaultSession {
    static func live(_ actor: NaiVaultActor) -> Self {
        Self(
            close: {
                await actor.close()
            },
            insertImage: { input in
                try await actor.insertImage(input)
            },
            deleteImage: { id in
                try await actor.deleteImage(id: id)
            },
            addCategory: { title in
                try await actor.addCategory(title: title)
            },
            deleteCategory: { id in
                try await actor.deleteCategory(id: id)
            },
            assignImageToCategory: { imageID, categoryID in
                try await actor.assignImageToCategory(imageID: imageID, categoryID: categoryID)
            },
            loadThumbnails: { limit, offset in
                try await actor.loadThumbnails(limit: limit, offset: offset)
            },
            loadThumbnailsByCategoryID: { categoryID, limit, offset in
                try await actor.loadThumbnailsByCategoryID(categoryID, limit: limit, offset: offset)
            },
            loadCategories: {
                try await actor.loadCategories()
            },
            loadCaptions: {
                try await actor.loadCaptions()
            },
            loadFullImage: { id in
                try await actor.loadFullImage(id: id)
            }
        )
    }
}

extension VaultClient {
    enum MockState: Sendable {
        case locked
        case unlockedEmpty
        case unlockedSeeded
    }

    static func mock(state: MockState) -> Self {
        Self(
            create: { _, _, _ in
                let backend = MockVaultBackend.make(state: state)
                return await VaultSession.mock(backend)
            },
            unlock: { _, _ in
                switch state {
                case .locked:
                    throw NaiVaultActorError.store("Mock vault is locked")
                case .unlockedEmpty, .unlockedSeeded:
                    let backend = MockVaultBackend.make(state: state)
                    return await VaultSession.mock(backend)
                }
            }
        )
    }
}

extension VaultSession {
    fileprivate static func mock(_ backend: MockVaultBackend) -> Self {
        Self(
            close: {
                await backend.close()
            },
            insertImage: { input in
                try await backend.insertImage(input)
            },
            deleteImage: { id in
                try await backend.deleteImage(id: id)
            },
            addCategory: { title in
                try await backend.addCategory(title: title)
            },
            deleteCategory: { id in
                try await backend.deleteCategory(id: id)
            },
            assignImageToCategory: { imageID, categoryID in
                try await backend.assignImageToCategory(imageID: imageID, categoryID: categoryID)
            },
            loadThumbnails: { limit, offset in
                try await backend.loadThumbnails(limit: limit, offset: offset)
            },
            loadThumbnailsByCategoryID: { categoryID, limit, offset in
                try await backend.loadThumbnailsByCategoryID(categoryID: categoryID, limit: limit, offset: offset)
            },
            loadCategories: {
                await backend.loadCategories()
            },
            loadCaptions: {
                await backend.loadCaptions()
            },
            loadFullImage: { id in
                try await backend.loadFullImage(id: id)
            }
        )
    }
}

fileprivate actor MockVaultBackend {
    private struct StoredImage: Sendable {
        var id: String
        var input: NaiVaultImageInput
        var createdAt: Int64
        var categoryIDs: Set<String>
        var captions: [NaiVaultCaption]
    }

    private var categories: [NaiVaultCategory]
    private var captions: [NaiVaultCaption]
    private var images: [StoredImage]
    private var isClosed = false

    private init(categories: [NaiVaultCategory] = [], captions: [NaiVaultCaption] = [], images: [StoredImage] = []) {
        self.categories = categories
        self.captions = captions
        self.images = images
    }

    static func make(state: VaultClient.MockState) -> MockVaultBackend {
        switch state {
        case .locked, .unlockedEmpty:
            return MockVaultBackend()
        case .unlockedSeeded:
            let now = Int64(Date().timeIntervalSince1970)
            let category = NaiVaultCategory(id: "cat-1", title: "Favorites", createdAt: now)
            let caption = NaiVaultCaption(id: "caption-1", text: "masterpiece, scenic lighting", captionType: "generic", createdAt: now)
            let imageData = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/a6sAAAAASUVORK5CYII=") ?? Data()
            let input = NaiVaultImageInput(
                imageID: "img-1",
                metadataJSON: "{\"prompt\":\"masterpiece, scenic lighting\"}",
                imageType: "png",
                imageData: imageData,
                thumbnailData: imageData
            )
            let image = StoredImage(
                id: "img-1",
                input: input,
                createdAt: now,
                categoryIDs: [category.id],
                captions: [caption]
            )
            return MockVaultBackend(categories: [category], captions: [caption], images: [image])
        }
    }

    func close() {
        isClosed = true
    }

    func addCategory(title: String) throws -> String {
        try ensureOpen()

        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NaiVaultActorError.invalidArgument("category title must not be empty")
        }

        let id = "cat-\(UUID().uuidString)"
        categories.append(.init(id: id, title: trimmed, createdAt: Int64(Date().timeIntervalSince1970)))
        return id
    }

    func loadCategories() -> [NaiVaultCategory] {
        categories
    }

    func loadCaptions() -> [NaiVaultCaption] {
        captions
    }

    func deleteCategory(id: String) throws -> Bool {
        try ensureOpen()

        let originalCount = categories.count
        categories.removeAll { $0.id == id }
        guard categories.count != originalCount else { return false }

        for index in images.indices {
            images[index].categoryIDs.remove(id)
        }

        return true
    }

    func insertImage(_ input: NaiVaultImageInput) async throws -> String {
        try ensureOpen()

        let id = input.imageID ?? "img-\(UUID().uuidString)"
        let now = Int64(Date().timeIntervalSince1970)

        let parsedMetadata = try? await MainActor.run {
            try NovelAICommentMetadata.parse(from: input.metadataJSON)
        }
        let prompt = parsedMetadata?.prompt?.trimmingCharacters(in: .whitespacesAndNewlines)
        let captionText = (prompt?.isEmpty == false ? prompt! : "Imported image")

        let caption = NaiVaultCaption(
            id: "caption-\(UUID().uuidString)",
            text: captionText,
            captionType: "generic",
            createdAt: now
        )

        captions.append(caption)

        images.append(
            StoredImage(
                id: id,
                input: NaiVaultImageInput(
                    imageID: id,
                    metadataJSON: input.metadataJSON,
                    imageType: input.imageType,
                    imageData: input.imageData,
                    thumbnailData: input.thumbnailData
                ),
                createdAt: now,
                categoryIDs: [],
                captions: [caption]
            )
        )

        return id
    }
    
    func deleteImage(id: String) throws -> Bool {
        try ensureOpen()
        let originalCount = images.count
        images.removeAll { $0.id == id }
        guard images.count != originalCount else { return false }
        
        let usedCaptionIDs = Set(images.flatMap { image in
            image.captions.map(\.id)
        })
        captions.removeAll { !usedCaptionIDs.contains($0.id) }
        return true
    }

    func assignImageToCategory(imageID: String, categoryID: String) throws {
        try ensureOpen()

        guard categories.contains(where: { $0.id == categoryID }) else {
            throw NaiVaultActorError.store("Category not found")
        }

        guard let index = images.firstIndex(where: { $0.id == imageID }) else {
            throw NaiVaultActorError.store("Image not found")
        }

        images[index].categoryIDs.insert(categoryID)
    }

    func loadThumbnails(limit: Int, offset: Int) throws -> NaiVaultThumbnailPage {
        try ensureOpen()
        return pagedThumbnails(from: images, limit: limit, offset: offset)
    }

    func loadThumbnailsByCategoryID(categoryID: String, limit: Int, offset: Int) throws -> NaiVaultThumbnailPage {
        try ensureOpen()
        let filtered = images.filter { $0.categoryIDs.contains(categoryID) }
        return pagedThumbnails(from: filtered, limit: limit, offset: offset)
    }

    func loadFullImage(id: String) throws -> NaiVaultFullImage {
        try ensureOpen()

        guard let image = images.first(where: { $0.id == id }) else {
            throw NaiVaultActorError.store("Image not found")
        }

        return NaiVaultFullImage(id: image.id, imageType: image.input.imageType, imageData: image.input.imageData, createdAt: image.createdAt)
    }

    private func pagedThumbnails(from source: [StoredImage], limit: Int, offset: Int) -> NaiVaultThumbnailPage {
        let safeLimit = max(limit, 1)
        let safeOffset = max(offset, 0)
        let pageItems = source.dropFirst(safeOffset).prefix(safeLimit)

        let thumbnails = pageItems.map { item in
            let linkedCategories = categories.filter { item.categoryIDs.contains($0.id) }
            let baseCaption = item.captions.first(where: { $0.captionType == "generic" })?.text ?? ""
            let charasCaption = item.captions.first(where: { $0.captionType == "chara" })?.text ?? ""

            return NaiVaultThumbnail(
                id: item.id,
                baseCaption: baseCaption,
                charasCaption: charasCaption,
                thumbnailData: item.input.thumbnailData,
                createdAt: item.createdAt,
                captions: item.captions,
                categories: linkedCategories
            )
        }

        let nextOffset: Int?
        let candidate = safeOffset + thumbnails.count
        nextOffset = candidate < source.count ? candidate : nil

        return NaiVaultThumbnailPage(items: thumbnails, total: source.count, nextOffset: nextOffset)
    }

    private func ensureOpen() throws {
        if isClosed {
            throw NaiVaultActorError.closed
        }
    }
}
