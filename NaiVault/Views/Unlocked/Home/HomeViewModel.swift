import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    enum SidebarSelection: Hashable {
        case items
        case bulkIngest
        case tags
        case categoriesManage
        case vaultSettings
        case category(String)
    }

    struct ImageImportData: Identifiable {
        let id: UUID
        let imageData: Data
        let metadata: NovelAICommentMetadata?
        let metadataJSON: String?
        let createdAt: Int64?
    }

    let store: VaultStore
    private let uuidGenerator: () -> UUID

    var selectedSidebarItem: SidebarSelection?
    var isShowingFileImporter = false
    var imageImportPreviewData: ImageImportData?
    var galleryRefreshToken = 0

    init(store: VaultStore, uuidGenerator: @escaping () -> UUID = UUID.init) {
        self.store = store
        self.uuidGenerator = uuidGenerator
    }

    var shouldShowUploadAction: Bool {
        store.isVaultOpen && selectedSidebarItem == .items
    }

    func onAppear() {
        refreshVaultDataIfNeeded()
    }

    func onVaultOpenChanged(_ isOpen: Bool) {
        if isOpen {
            refreshVaultDataIfNeeded()
        } else {
            selectedSidebarItem = nil
            imageImportPreviewData = nil
        }
    }

    func openImageImporter() {
        guard store.isVaultOpen else { return }
        isShowingFileImporter = true
    }

    func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            importImage(from: url)
        case .failure(let error):
            print("ERROR: File import failed: \(error.localizedDescription)")
        }
    }

    func imageSavedToVault() {
        store.loadCaptions()
        galleryRefreshToken &+= 1
    }

    private func refreshVaultDataIfNeeded() {
        guard store.isVaultOpen else { return }
        store.loadCategories()
        store.loadCaptions()
    }

    private func importImage(from url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            print("ERROR: Failed to access security-scoped resource")
            return
        }

        defer { url.stopAccessingSecurityScopedResource() }

        do {
            let imageData = try Data(contentsOf: url)
            let (metadata, metadataJSON) = ImageImportSupport.extractNovelAIMetadata(from: url)

            guard metadataJSON != nil else {
                print("WARNING: No metadata found in image")
                return
            }

            imageImportPreviewData =
                ImageImportData(
                    id: uuidGenerator(),
                    imageData: imageData,
                    metadata: metadata,
                    metadataJSON: metadataJSON,
                    createdAt: ImageImportSupport.extractCreationTimestamp(from: url)
                )
        } catch {
            print("ERROR: Failed to read image data: \(error.localizedDescription)")
        }
    }
}
