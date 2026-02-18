import Foundation
import Observation

@Observable
@MainActor
final class VaultStore {
    private var session: VaultSession?
    private let vaultClient: VaultClient
    private var allThumbnailsCache: [NaiVaultThumbnail]?

    var lockMode: NaiVaultLockMode = .open
    var masterPassword = ""
    var categoryTitle = ""
    var lastCategoryID = ""
    var statusMessage = "Vault closed."
    var isBusy = false
    var vaultURL: URL?
    var categories: [NaiVaultCategory] = []
    var captions: [NaiVaultCaption] = []

    init(vaultClient: VaultClient = .liveValue) {
        self.vaultClient = vaultClient
    }

    var isVaultOpen: Bool {
        session != nil
    }

    var vaultPath: String {
        if let vaultURL {
            return vaultURL.path
        }

        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent("naivault.naivl").path
    }

    func selectVaultURL(_ url: URL) {
        vaultURL = url
        statusMessage = "Selected vault file: \(url.lastPathComponent)."
    }

    func createVault(at url: URL) {
        vaultURL = url
        createVault()
    }

    func createVault() {
        let password = lockMode == .masterPassword ? masterPassword : nil
        if lockMode == .masterPassword, (password ?? "").isEmpty {
            statusMessage = "Provide a master password before creating the vault."
            return
        }

        isBusy = true
        statusMessage = "Creating vault..."

        let selectedURL = vaultURL
        let defaultPath = defaultVaultPath
        let mode = lockMode
        let vaultClient = self.vaultClient

        Task { [password] in
            do {
                let path: String
                if let selectedURL {
                    let didAccess = selectedURL.startAccessingSecurityScopedResource()
                    defer {
                        if didAccess {
                            selectedURL.stopAccessingSecurityScopedResource()
                        }
                    }
                    path = selectedURL.path
                } else {
                    path = defaultPath
                }

                let createdSession = try await vaultClient.create(path, mode, password)

                self.session = createdSession
                self.invalidateThumbnailCache()
                self.statusMessage = "Vault created at \(path)."
                self.isBusy = false
            } catch {
                self.statusMessage = "Create failed: \(error)"
                self.isBusy = false
            }
        }
    }

    func unlockVault() {
        let password = lockMode == .masterPassword ? masterPassword : nil
        if lockMode == .masterPassword, (password ?? "").isEmpty {
            statusMessage = "Provide a master password before unlocking."
            return
        }

        isBusy = true
        statusMessage = "Unlocking vault..."

        let selectedURL = vaultURL
        let defaultPath = defaultVaultPath
        let vaultClient = self.vaultClient

        Task { [password] in
            do {
                let path: String
                if let selectedURL {
                    let didAccess = selectedURL.startAccessingSecurityScopedResource()
                    defer {
                        if didAccess {
                            selectedURL.stopAccessingSecurityScopedResource()
                        }
                    }
                    path = selectedURL.path
                } else {
                    path = defaultPath
                }

                let unlockedSession = try await vaultClient.unlock(path, password)
                self.session = unlockedSession
                self.invalidateThumbnailCache()
                self.statusMessage = "Vault unlocked from \(path)."
                self.isBusy = false
            } catch {
                self.statusMessage = "Unlock failed: \(error)"
                self.isBusy = false
            }
        }
    }

    func closeVault() {
        let session = self.session
        self.session = nil
        vaultURL = nil
        masterPassword = ""
        categoryTitle = ""
        lastCategoryID = ""
        categories = []
        captions = []
        invalidateThumbnailCache()
        statusMessage = "Vault closed."

        if let session {
            Task {
                await session.close()
            }
        }
    }

    private var defaultVaultPath: String {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent("naivault.naivl").path
    }

    func addCategory() {
        guard let session else {
            statusMessage = "Open the vault before adding a category."
            return
        }

        let title = categoryTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            statusMessage = "Enter a category title."
            return
        }

        isBusy = true
        statusMessage = "Adding category..."

        Task {
            do {
                let categoryID = try await session.addCategory(title)
                let loadedCategories = try await session.loadCategories()

                self.lastCategoryID = categoryID
                self.categoryTitle = ""
                self.categories = loadedCategories
                self.statusMessage = "Category added with ID \(categoryID)."
                self.isBusy = false
            } catch {
                self.statusMessage = "Add category failed: \(error)"
                self.isBusy = false
            }
        }
    }

    func loadCategories() {
        guard let session else {
            statusMessage = "Open the vault before loading categories."
            return
        }

        Task {
            do {
                self.categories = try await session.loadCategories()
            } catch {
                self.statusMessage = "Load categories failed: \(error)"
            }
        }
    }

    func loadCaptions() {
        guard let session else {
            statusMessage = "Open the vault before loading captions."
            return
        }

        Task {
            do {
                self.captions = try await session.loadCaptions()
            } catch {
                self.statusMessage = "Load captions failed: \(error)"
            }
        }
    }
    
    @discardableResult
    func loadCaptionsNow() async throws -> [NaiVaultCaption] {
        guard let session else { throw NaiVaultActorError.closed }
        let loadedCaptions = try await session.loadCaptions()
        self.captions = loadedCaptions
        return loadedCaptions
    }

    func deleteCategory(id: String) {
        guard let session else {
            statusMessage = "Open the vault before deleting a category."
            return
        }

        isBusy = true
        statusMessage = "Deleting category..."

        Task {
            do {
                let wasDeleted = try await session.deleteCategory(id)
                self.categories = try await session.loadCategories()
                self.invalidateThumbnailCache()

                self.statusMessage = wasDeleted ? "Category deleted successfully." : "Category not found."
                self.isBusy = false
            } catch {
                self.statusMessage = "Delete category failed: \(error)"
                self.isBusy = false
            }
        }
    }

    func insertImage(_ input: NaiVaultImageInput) async throws -> String {
        guard let session else { throw NaiVaultActorError.closed }
        let id = try await session.insertImage(input)
        invalidateThumbnailCache()
        return id
    }
    
    func deleteImage(id: String) async throws -> Bool {
        guard let session else { throw NaiVaultActorError.closed }
        let deleted = try await session.deleteImage(id)
        if deleted {
            invalidateThumbnailCache()
        }
        return deleted
    }

    func assignImageToCategory(imageID: String, categoryID: String) async throws {
        guard let session else { throw NaiVaultActorError.closed }
        try await session.assignImageToCategory(imageID, categoryID)
        invalidateThumbnailCache()
    }

    func loadThumbnails(limit: Int = 60, offset: Int = 0) async throws -> NaiVaultThumbnailPage {
        guard let session else { throw NaiVaultActorError.closed }
        return try await session.loadThumbnails(limit, offset)
    }

    func loadThumbnailsByCategoryID(_ categoryID: String, limit: Int = 60, offset: Int = 0) async throws -> NaiVaultThumbnailPage {
        guard let session else { throw NaiVaultActorError.closed }
        return try await session.loadThumbnailsByCategoryID(categoryID, limit, offset)
    }

    func cachedThumbnails(categoryID: String?) -> [NaiVaultThumbnail]? {
        guard let all = allThumbnailsCache else { return nil }
        guard let categoryID else { return all }
        return all.filter { thumbnail in
            thumbnail.categories.contains { $0.id == categoryID }
        }
    }

    func loadAllThumbnails(pageSize: Int = 1000, forceRefresh: Bool = false) async throws -> [NaiVaultThumbnail] {
        guard let session else { throw NaiVaultActorError.closed }
        if !forceRefresh, let cached = allThumbnailsCache {
            return cached
        }

        var all: [NaiVaultThumbnail] = []
        var offset = 0
        var total = Int.max

        while offset < total {
            let page = try await session.loadThumbnails(pageSize, offset)
            total = page.total
            all.append(contentsOf: page.items)
            offset += page.items.count
            if page.items.isEmpty { break }
        }

        allThumbnailsCache = all
        return all
    }

    func loadAllThumbnailsByCategoryID(_ categoryID: String, pageSize: Int = 1000, forceRefresh: Bool = false) async throws -> [NaiVaultThumbnail] {
        let all = try await loadAllThumbnails(pageSize: pageSize, forceRefresh: forceRefresh)
        return all.filter { thumbnail in
            thumbnail.categories.contains { $0.id == categoryID }
        }
    }

    func loadFullImage(id: String) async throws -> NaiVaultFullImage {
        guard let session else { throw NaiVaultActorError.closed }
        return try await session.loadFullImage(id)
    }

    func setAllThumbnailsCache(_ thumbnails: [NaiVaultThumbnail]) {
        allThumbnailsCache = thumbnails
    }

    private func invalidateThumbnailCache() {
        allThumbnailsCache = nil
    }
}
