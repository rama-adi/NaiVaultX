import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class BulkIngestViewModel {
    struct ImageFile: Identifiable {
        let id = UUID()
        let url: URL
        let name: String
        let createdAt: Int64?
        var thumbnail: NSImage?
        var metadata: NovelAICommentMetadata?
        var metadataJSON: String?

        var hasMetadata: Bool { metadataJSON != nil }
    }

    let store: VaultStore
    var onImagesIngested: (() -> Void)?

    var hasStarted = false
    var uploadFolderURL: URL?
    var imageFiles: [ImageFile] = []
    var isLoading = false
    var selectedCategories: Set<String> = []
    var isIngesting = false
    var ingestProgress = 0

    init(store: VaultStore, onImagesIngested: (() -> Void)? = nil) {
        self.store = store
        self.onImagesIngested = onImagesIngested
    }

    var validImageCount: Int {
        imageFiles.filter(\.hasMetadata).count
    }

    func startBulkIngest() {
        let tempDir = FileManager.default.temporaryDirectory
        let uploadFolder = tempDir.appendingPathComponent("UPLOAD IMAGES HERE", isDirectory: true)

        do {
            if FileManager.default.fileExists(atPath: uploadFolder.path) {
                try FileManager.default.removeItem(at: uploadFolder)
            }

            try FileManager.default.createDirectory(at: uploadFolder, withIntermediateDirectories: true)
            uploadFolderURL = uploadFolder
            hasStarted = true
            NSWorkspace.shared.open(uploadFolder)
        } catch {
            print("ERROR: Failed to create upload folder: \(error.localizedDescription)")
        }
    }

    func openUploadFolder() {
        guard let uploadFolderURL else { return }
        NSWorkspace.shared.open(uploadFolderURL)
    }

    func refreshImages() {
        guard let folderURL = uploadFolderURL else { return }

        isLoading = true
        imageFiles = []

        Task {
            let fileURLs = recursiveImageURLs(in: folderURL)

            var loadedFiles: [ImageFile] = []
            for fileURL in fileURLs {
                let (metadata, metadataJSON) = ImageImportSupport.extractNovelAIMetadata(from: fileURL)
                let imageData = try? Data(contentsOf: fileURL)
                let thumbnail = imageData.flatMap { ImageImportSupport.generateNSImageThumbnail(from: $0) }
                let displayName = fileURL.path.replacingOccurrences(of: folderURL.path + "/", with: "")

                loadedFiles.append(
                    ImageFile(
                        url: fileURL,
                        name: displayName,
                        createdAt: ImageImportSupport.extractCreationTimestamp(from: fileURL),
                        thumbnail: thumbnail,
                        metadata: metadata,
                        metadataJSON: metadataJSON
                    )
                )
            }

            imageFiles = loadedFiles
            isLoading = false
        }
    }

    private func recursiveImageURLs(in folderURL: URL) -> [URL] {
        let allowedExtensions: Set<String> = ["png", "jpg", "jpeg", "webp", "gif", "bmp", "tiff", "heic", "heif"]
        let resourceKeys: [URLResourceKey] = [.isRegularFileKey, .isDirectoryKey]
        guard let enumerator = FileManager.default.enumerator(
            at: folderURL,
            includingPropertiesForKeys: resourceKeys,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var files: [URL] = []
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(forKeys: Set(resourceKeys))
            guard values?.isRegularFile == true else { continue }
            guard allowedExtensions.contains(fileURL.pathExtension.lowercased()) else { continue }
            files.append(fileURL)
        }

        return files.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }

    func ingestImages() {
        

        let imagesToIngest = imageFiles.filter(\.hasMetadata)
        guard !imagesToIngest.isEmpty else { return }

        isIngesting = true
        ingestProgress = 0

        Task {
            for (index, imageFile) in imagesToIngest.enumerated() {
                do {
                    let imageData = try Data(contentsOf: imageFile.url)

                    guard let thumbnailData = ImageImportSupport.generatePNGThumbnail(from: imageData) else {
                        print("ERROR: Failed to generate thumbnail for \(imageFile.name)")
                        continue
                    }

                    guard let metadataJSON = imageFile.metadataJSON else { continue }

                    let input = NaiVaultImageInput(
                        createdAt: imageFile.createdAt,
                        metadataJSON: metadataJSON,
                        imageType: "png",
                        imageData: imageData,
                        thumbnailData: thumbnailData
                    )

                    let imageID = try await store.insertImage(input)

                    if !selectedCategories.isEmpty {
                        for categoryID in selectedCategories {
                            try await store.assignImageToCategory(imageID: imageID, categoryID: categoryID)
                        }
                    }

                    ingestProgress = index + 1
                } catch {
                    print("ERROR: Failed to ingest \(imageFile.name): \(error.localizedDescription)")
                }
            }

            isIngesting = false
            ingestProgress = 0
            imageFiles = []
            store.loadCaptions()
            onImagesIngested?()
            cleanupUploadFolder()
        }
    }

    func cleanupUploadFolder() {
        guard let uploadFolderURL else { return }

        do {
            if FileManager.default.fileExists(atPath: uploadFolderURL.path) {
                try FileManager.default.removeItem(at: uploadFolderURL)
            }
            self.uploadFolderURL = nil
        } catch {
            print("ERROR: Failed to cleanup upload folder: \(error.localizedDescription)")
        }
    }

    func toggleCategory(_ categoryID: String) {
        if selectedCategories.contains(categoryID) {
            selectedCategories.remove(categoryID)
        } else {
            selectedCategories.insert(categoryID)
        }
    }

    func selectAllCategories() {
        selectedCategories = Set(store.categories.map(\.id))
    }

    func clearSelectedCategories() {
        selectedCategories.removeAll()
    }
}
