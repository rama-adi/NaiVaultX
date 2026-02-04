//
//  HomeView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI
import CoreImage
import UniformTypeIdentifiers
import ImageIO

struct HomeView: View {
    @Bindable var store: VaultStore
    @State private var selectedCategory: String?
    @State private var showingFilePicker = false
    @State private var imageImportData: ImageImportData?
    @State private var thumbnails: [NaiVaultThumbnail] = []
    @State private var selectedThumbnail: NaiVaultThumbnail?
    @State private var isLoadingThumbnails = false
    @State private var viewMode: ViewMode = .thumbnail
    @State private var selectedThumbnailIndex: Int = 0
    @State private var fullSizeImage: NSImage?
    @State private var fullSizeImageID: String?
    @State private var isLoadingFullImage = false
    @Namespace private var glassNamespace
    
    enum ViewMode: String, CaseIterable {
        case thumbnail
        case gallery
    }
    
    // MARK: - Sheet Data Model
    
    struct ImageImportData: Identifiable {
        let id = UUID()
        let imageData: Data
        let metadata: NovelAICommentMetadata?
        let metadataJSON: String?
    }
    
    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(selection: $selectedCategory) {
                Section("Vault") {
                    NavigationLink(value: "items") {
                        Label("All Items", systemImage: "doc.text.fill")
                    }
                    
                    
                }
                
                Section("Categories") {
                    ForEach(store.categories, id: \.id) { category in
                        NavigationLink(value: "category-\(category.id)") {
                            Label(category.title, systemImage: "folder")
                        }
                    }
                }
                
                Section("Tags") {
                    NavigationLink(value: "tags") {
                        Label("All Tags", systemImage: "tag.fill")
                    }
                }
                
                Section("Settings") {
                    NavigationLink(value: "categories-manage") {
                        Label("Manage Categories", systemImage: "folder.badge.gear")
                    }
                    
                    NavigationLink(value: "vault-settings") {
                        Label("Vault Settings", systemImage: "gear")
                    }
                }
            }
            .navigationTitle("NaiVault")
            .navigationSubtitle("NAI")
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
            .disabled(!store.isVaultOpen)
        } detail: {
            detailContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .toolbar {
                    // Status indicator - always visible when vault is open
                    
                    
                    // View mode and upload - only on items view
                    if selectedCategory == "items" && store.isVaultOpen {
                        ToolbarItem(placement: .secondaryAction) {
                            Picker("View Mode", selection: $viewMode) {
                                Image(systemName: "square.grid.3x3")
                                    .tag(ViewMode.thumbnail)
                                
                                Image(systemName: "photo.on.rectangle")
                                    .tag(ViewMode.gallery)
                            }
                            .pickerStyle(.segmented)
                        }
                        
                        ToolbarItem(placement: .primaryAction) {
                            uploadButton
                        }
                    }
                }
                .ignoresSafeArea(edges: .top)
        }
        
        
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.png],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .sheet(item: $imageImportData) { importData in
            ImagePreviewSheet(
                importData: importData,
                store: store,
                onImageSaved: {
                    store.loadCaptions()
                    loadThumbnails()
                }
            )
        }
        .onAppear {
            if store.isVaultOpen {
                store.loadCategories()
                store.loadCaptions()
                loadThumbnails()
            }
        }
        .onChange(of: store.isVaultOpen) { _, isOpen in
            if isOpen {
                store.loadCategories()
                store.loadCaptions()
                loadThumbnails()
            }
        }
    }
    
    @ViewBuilder
    private var detailContent: some View {
        if !store.isVaultOpen {
            emptyStateView
        } else {
            switch selectedCategory {
            case "categories-manage":
                CategoriesView(store: store)
            case "items":
                if viewMode == .thumbnail {
                    allItemsGridView
                } else {
                    galleryView
                }
            case "tags":
                TagsView(store: store)
            case "vault-settings":
                VaultSettingsView(store: store)
            default:
                if let selected = selectedCategory, selected.hasPrefix("category-") {
                    let categoryID = String(selected.dropFirst("category-".count))
                    if let category = store.categories.first(where: { $0.id == categoryID }) {
                        placeholderView(title: category.title, icon: "folder")
                    } else {
                        welcomeView
                    }
                } else {
                    welcomeView
                }
            }
        }
    }
    
    // MARK: - Toolbar Components
    
    @ViewBuilder
    private var uploadButton: some View {
        if #available(macOS 26, *) {
            Button(action: {
                showingFilePicker = true
            }) {
                Label("Upload Image", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.glassProminent)
            .disabled(!store.isVaultOpen)
        } else {
            Button(action: {
                showingFilePicker = true
            }) {
                Label("Upload Image", systemImage: "square.and.arrow.up")
            }
            .disabled(!store.isVaultOpen)
        }
    }
    
    
    
    @ViewBuilder
    private var emptyStateView: some View {
        if #available(macOS 26, *) {
            VStack(spacing: 24) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.secondary)
                
                Text("Vault Locked")
                    .font(.title.bold())
                
                Text("Please unlock your vault to access its contents")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(40)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 24) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.secondary)
                
                Text("Vault Locked")
                    .font(.title.bold())
                
                Text("Please unlock your vault to access its contents")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    @ViewBuilder
    private var welcomeView: some View {
        if #available(macOS 26, *) {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.green)
                
                Text("Vault Unlocked")
                    .font(.title.bold())
                
                Text("Select an option from the sidebar to get started")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(40)
            .glassEffect(.regular.tint(.green), in: .rect(cornerRadius: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.green)
                
                Text("Vault Unlocked")
                    .font(.title.bold())
                
                Text("Select an option from the sidebar to get started")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    private var allItemsGridView: some View {
        VStack(spacing: 0) {
            if isLoadingThumbnails {
                loadingStateView
            } else if thumbnails.isEmpty {
                noImagesStateView
            } else {
                ThumbnailGridViewRepresentable(
                    thumbnails: thumbnails,
                    onThumbnailSelected: { thumbnail in
                        selectedThumbnail = thumbnail
                        print("Selected thumbnail: \(thumbnail.id)")
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var galleryView: some View {
        VStack(spacing: 0) {
            if isLoadingThumbnails {
                loadingStateView
            } else if thumbnails.isEmpty {
                noImagesStateView
            } else {
                GalleryViewRepresentable(
                    thumbnails: thumbnails,
                    onLoadFullImage: { imageID in
                        loadFullSizeImage(imageID: imageID)
                    },
                    fullSizeImage: fullSizeImage,
                    fullSizeImageID: fullSizeImageID,
                    isLoadingFullImage: isLoadingFullImage
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    @ViewBuilder
    private var loadingStateView: some View {
        if #available(macOS 26, *) {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading images...")
                    .foregroundStyle(.secondary)
            }
            .padding(32)
            .glassEffect(.regular, in: .rect(cornerRadius: 16))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Loading images...")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    @ViewBuilder
    private var noImagesStateView: some View {
        if #available(macOS 26, *) {
            VStack(spacing: 24) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 64))
                    .foregroundStyle(.secondary)
                
                Text("No Images Yet")
                    .font(.title.bold())
                
                Text("Upload your first image to get started")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(40)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 24) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 64))
                    .foregroundStyle(.secondary)
                
                Text("No Images Yet")
                    .font(.title.bold())
                
                Text("Upload your first image to get started")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    @ViewBuilder
    private func placeholderView(title: String, icon: String) -> some View {
        if #available(macOS 26, *) {
            VStack(spacing: 24) {
                Image(systemName: icon)
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)
                
                Text(title)
                    .font(.title.bold())
                
                Text("This feature is coming soon")
                    .foregroundStyle(.secondary)
            }
            .padding(40)
            .glassEffect(.regular.tint(.blue), in: .rect(cornerRadius: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 24) {
                Image(systemName: icon)
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)
                
                Text(title)
                    .font(.title.bold())
                
                Text("This feature is coming soon")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            guard url.startAccessingSecurityScopedResource() else {
                print("ERROR: Failed to access security-scoped resource")
                return
            }
            
            defer {
                url.stopAccessingSecurityScopedResource()
            }
            
            do {
                let imageData = try Data(contentsOf: url)
                let (metadata, metadataJSON) = extractMetadata(from: url)
                
                if metadataJSON != nil {
                    imageImportData = ImageImportData(
                        imageData: imageData,
                        metadata: metadata,
                        metadataJSON: metadataJSON
                    )
                } else {
                    print("WARNING: No metadata found in image")
                }
            } catch {
                print("ERROR: Failed to read image data: \(error.localizedDescription)")
            }
            
        case .failure(let error):
            print("ERROR: File import failed: \(error.localizedDescription)")
        }
    }
    
    private func extractMetadata(from url: URL) -> (NovelAICommentMetadata?, String?) {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
              let imageProperties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] else {
            return (nil, nil)
        }
        
        var metadataJSON: String?
        var metadata: NovelAICommentMetadata?
        
        // Check PNG dictionary for Comment
        if let pngDict = imageProperties[kCGImagePropertyPNGDictionary as String] as? [String: Any] {
            if let comment = pngDict["Comment"] as? String {
                metadataJSON = comment
                metadata = try? NovelAICommentMetadata.parse(from: comment)
            } else if let description = pngDict[kCGImagePropertyPNGDescription as String] as? String {
                metadataJSON = description
                metadata = try? NovelAICommentMetadata.parse(from: description)
            }
        }
        
        return (metadata, metadataJSON)
    }
    
    private func loadThumbnails() {
        guard let actor = store.actor else {
            print("ERROR: No actor available")
            return
        }
        
        Task {
            await MainActor.run {
                isLoadingThumbnails = true
            }
            
            do {
                // Load thumbnails sorted by created_at (newest first)
                let page = try await actor.loadThumbnails(limit: 1000, offset: 0)
                
                await MainActor.run {
                    // The sorting by created_at (newest first) is done in ThumbnailGridView
                    self.thumbnails = page.items
                    isLoadingThumbnails = false
                    print("✓ Loaded \(page.items.count) thumbnails (total: \(page.total))")
                }
            } catch {
                await MainActor.run {
                    isLoadingThumbnails = false
                }
                print("ERROR: Failed to load thumbnails: \(error.localizedDescription)")
            }
        }
    }
    
    private func loadFullSizeImage(imageID: String) {
        // Don't reload if this image is already loaded
        guard fullSizeImageID != imageID else {
            print("Image \(imageID) already loaded, skipping")
            return
        }
        
        guard let actor = store.actor else {
            print("ERROR: No actor available")
            return
        }
        
        Task {
            await MainActor.run {
                isLoadingFullImage = true
                fullSizeImage = nil
                fullSizeImageID = nil
            }
            
            do {
                let fullImage = try await actor.loadFullImage(id: imageID)
                
                await MainActor.run {
                    if let nsImage = NSImage(data: fullImage.imageData) {
                        self.fullSizeImage = nsImage
                        self.fullSizeImageID = imageID
                        print("✓ Loaded full-size image: \(imageID)")
                    } else {
                        print("ERROR: Failed to create NSImage from data")
                    }
                    isLoadingFullImage = false
                }
            } catch {
                await MainActor.run {
                    isLoadingFullImage = false
                }
                print("ERROR: Failed to load full-size image: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Image Preview Sheet

struct ImagePreviewSheet: View {
    let importData: HomeView.ImageImportData
    let store: VaultStore
    var onImageSaved: (() -> Void)?
    
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    
    private var imageData: Data { importData.imageData }
    private var metadata: NovelAICommentMetadata? { importData.metadata }
    private var metadataJSON: String? { importData.metadataJSON }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    imagePreview
                    metadataSection
                }
                .padding()
            }
            .navigationTitle("Import Image")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    cancelButton
                }
                ToolbarItem(placement: .confirmationAction) {
                    saveButton
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func save() async {
        guard let actor = store.actor,
              let metadataJSON = metadataJSON else { return }
        
        isSaving = true
        
        do {
            guard let thumbnailData = generateThumbnail(from: imageData) else {
                print("ERROR: Failed to generate thumbnail")
                isSaving = false
                return
            }
            
            let input = NaiVaultImageInput(
                metadataJSON: metadataJSON,
                imageType: "png",
                imageData: imageData,
                thumbnailData: thumbnailData
            )
            
            let imageID = try await actor.insertImage(input)
            print("Successfully saved image with ID: \(imageID)")
            
            await MainActor.run {
                onImageSaved?()
                dismiss()
            }
        } catch {
            print("ERROR: Failed to save image: \(error.localizedDescription)")
            isSaving = false
        }
    }
    
    private func generateThumbnail(from imageData: Data, maxDimension: CGFloat = 300) -> Data? {
        guard let ciImage = CIImage(data: imageData) else { return nil }
        
        let imageSize = ciImage.extent.size
        let scale = min(maxDimension / max(imageSize.width, imageSize.height), 1.0)
        
        let filter = CIFilter(name: "CILanczosScaleTransform")!
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(scale, forKey: kCIInputScaleKey)
        filter.setValue(1.0, forKey: kCIInputAspectRatioKey)
        
        guard let outputImage = filter.outputImage else { return nil }
        
        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else { return nil }
        
        let nsImage = NSImage(cgImage: cgImage, size: outputImage.extent.size)
        
        guard let tiffData = nsImage.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData) else { return nil }
        
        return bitmapImage.representation(using: .png, properties: [.compressionFactor: 0.7])
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private var imagePreview: some View {
        if let nsImage = NSImage(data: imageData) {
            if #available(macOS 26, *) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 400)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .glassEffect(.regular, in: .rect(cornerRadius: 12))
            } else {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 400)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
            }
        }
    }
    
    @ViewBuilder
    private var metadataSection: some View {
        if let metadata = metadata {
            metadataContent(metadata)
        } else if metadataJSON != nil {
            rawMetadataWarning
        } else {
            noMetadataWarning
        }
    }
    
    @ViewBuilder
    private func metadataContent(_ metadata: NovelAICommentMetadata) -> some View {
        let content = VStack(alignment: .leading, spacing: 12) {
            Text("NovelAI Metadata")
                .font(.headline)
            
            if let prompt = metadata.prompt {
                MetadataRow(label: "Prompt", value: prompt)
            }
            
            if let uc = metadata.uc {
                MetadataRow(label: "Negative Prompt", value: uc)
            }
            
            HStack {
                if let seed = metadata.seed {
                    MetadataRow(label: "Seed", value: "\(seed)")
                }
                if let steps = metadata.steps {
                    MetadataRow(label: "Steps", value: "\(steps)")
                }
            }
            
            HStack {
                if let width = metadata.width {
                    MetadataRow(label: "Width", value: "\(width)")
                }
                if let height = metadata.height {
                    MetadataRow(label: "Height", value: "\(height)")
                }
            }
            
            if let sampler = metadata.sampler {
                MetadataRow(label: "Sampler", value: sampler)
            }
            
            if let scale = metadata.scale {
                MetadataRow(label: "CFG Scale", value: String(format: "%.1f", scale))
            }
        }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: 12))
        } else {
            content
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
        }
    }
    
    @ViewBuilder
    private var rawMetadataWarning: some View {
        let content = VStack(alignment: .leading, spacing: 8) {
            Text("Raw Metadata")
                .font(.headline)
            Text("Metadata found but couldn't be parsed as NovelAI format")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        
        if #available(macOS 26, *) {
            content.glassEffect(.regular.tint(.orange), in: .rect(cornerRadius: 12))
        } else {
            content
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
        }
    }
    
    @ViewBuilder
    private var noMetadataWarning: some View {
        let content = VStack(alignment: .leading, spacing: 8) {
            Text("No Metadata")
                .font(.headline)
            Text("This image doesn't contain NovelAI metadata")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        
        if #available(macOS 26, *) {
            content.glassEffect(.regular.tint(.red), in: .rect(cornerRadius: 12))
        } else {
            content
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
        }
    }
    
    @ViewBuilder
    private var cancelButton: some View {
        if #available(macOS 26, *) {
            Button("Cancel") { dismiss() }
                .buttonStyle(.glass)
                .disabled(isSaving)
        } else {
            Button("Cancel") { dismiss() }
                .disabled(isSaving)
        }
    }
    
    @ViewBuilder
    private var saveButton: some View {
        if #available(macOS 26, *) {
            Button(isSaving ? "Saving..." : "Save to Vault") {
                Task { await save() }
            }
            .buttonStyle(.glassProminent)
            .disabled(metadataJSON == nil || isSaving)
        } else {
            Button(isSaving ? "Saving..." : "Save to Vault") {
                Task { await save() }
            }
            .disabled(metadataJSON == nil || isSaving)
        }
    }
}

struct MetadataRow: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    HomeView(store: VaultStore())
}
