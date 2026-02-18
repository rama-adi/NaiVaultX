//
//  ImageGalleryView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import SwiftUI
import AppKit

/// Reusable component for displaying images in grid or gallery mode
struct ImageGalleryView: View {
    let store: VaultStore
    let categoryID: String?
    let refreshToken: Int
    @AppStorage("prefersFastMetadataPath") private var prefersFastMetadataPath = true
    
    @State private var thumbnails: [NaiVaultThumbnail] = []
    @State private var isLoadingThumbnails = false
    @State private var viewMode: ViewMode = .thumbnail
    @State private var selectedThumbnail: NaiVaultThumbnail?
    @State private var fullSizeImage: NSImage?
    @State private var fullSizeImageID: String?
    @State private var isLoadingFullImage = false
    @State private var isInspectorPresented = false
    @State private var selectedMetadata: NovelAICommentMetadata?
    @State private var assigningCategoryIDs: Set<String> = []
    @State private var fullImageLoadTask: Task<Void, Never>?
    @State private var debouncedLoadTask: Task<Void, Never>?
    @State private var pendingFullImageID: String?
    @State private var isFullImageLoadInFlight = false
    @State private var prefetchTask: Task<Void, Never>?
    @State private var visibleImageIDs: [String] = []
    @State private var isCopyOverlayVisible = false
    @State private var copyOverlayTask: Task<Void, Never>?
    @State private var filters = GalleryFilters()
    private let runtimeCache = FullImageRuntimeCache.shared
    
    enum ViewMode: String, CaseIterable {
        case thumbnail
        case gallery
    }

    @ToolbarContentBuilder
    private func toolbarContent() -> some ToolbarContent {
        if store.isVaultOpen {
            ToolbarItem(placement: .secondaryAction) {
                Picker("View Mode", selection: $viewMode) {
                    Image(systemName: "square.grid.3x3")
                        .tag(ViewMode.thumbnail)

                    Image(systemName: "photo.on.rectangle")
                        .tag(ViewMode.gallery)
                }
                .pickerStyle(.segmented)
            }

            ToolbarItem(placement: .secondaryAction) {
                Button {
                    isInspectorPresented.toggle()
                } label: {
                    Label("Inspector", systemImage: "sidebar.trailing")
                }
                .disabled(selectedThumbnail == nil)
            }

            ToolbarItem(placement: .secondaryAction) {
                GalleryFilterMenu(filters: $filters, categories: store.categories)
                    .disabled(thumbnails.isEmpty)
            }

            ToolbarItem(placement: .secondaryAction) {
                Menu("Performance") {
                    Toggle("Fast Metadata Path", isOn: $prefersFastMetadataPath)
                }
            }

            if #available(macOS 26, *) {
                ToolbarSpacer(.flexible)
            }
        }
    }

    @ViewBuilder
    var body: some View {
        let filteredThumbnails = filters.apply(to: thumbnails)

        let content = VStack(spacing: 0) {
            if isLoadingThumbnails {
                loadingStateView
            } else if thumbnails.isEmpty {
                noImagesStateView
            } else if filteredThumbnails.isEmpty {
                noMatchesStateView
            } else {
                if viewMode == .thumbnail {
                    ThumbnailGridViewRepresentable(
                        thumbnails: filteredThumbnails,
                        categories: store.categories,
                        onThumbnailSelected: { thumbnail in
                            DispatchQueue.main.async {
                                selectedThumbnail = thumbnail
                            }
                        },
                        onCopyRequested: { imageID in
                            copySelectedFullSizeImage(imageID: imageID)
                        },
                        onDeleteRequested: { imageID in
                            deleteSelectedImage(imageID: imageID)
                        },
                        onAssignCategoryRequested: { imageID, categoryID in
                            assignImageToCategory(imageID: imageID, categoryID: categoryID)
                        }
                    )
                } else {
                    GalleryViewRepresentable(
                        thumbnails: filteredThumbnails,
                        categories: store.categories,
                        onThumbnailSelected: { imageID in
                            if let matched = filteredThumbnails.first(where: { $0.id == imageID }) {
                                DispatchQueue.main.async {
                                    selectedThumbnail = matched
                                    scheduleFullImagePrefetch(around: imageID)
                                }
                            }
                        },
                        onLoadFullImage: { imageID in
                            enqueueFullSizeImageLoad(imageID: imageID)
                        },
                        onCopyRequested: { imageID in
                            copySelectedFullSizeImage(imageID: imageID)
                        },
                        onDeleteRequested: { imageID in
                            deleteSelectedImage(imageID: imageID)
                        },
                        onAssignCategoryRequested: { imageID, categoryID in
                            assignImageToCategory(imageID: imageID, categoryID: categoryID)
                        },
                        fullSizeImage: fullSizeImage,
                        fullSizeImageID: fullSizeImageID,
                        isLoadingFullImage: isLoadingFullImage
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .inspector(isPresented: $isInspectorPresented) {
            ImageInspectorView(
                thumbnail: selectedThumbnail,
                allCategories: store.categories,
                metadata: selectedMetadata,
                assigningCategoryIDs: assigningCategoryIDs,
                onAssignCategory: { categoryID in
                    assignSelectedImageToCategory(categoryID: categoryID)
                }
            )
        }
        .onAppear {
            visibleImageIDs = filteredThumbnails.map(\.id)
            if store.isVaultOpen {
                if store.categories.isEmpty {
                    store.loadCategories()
                }
                loadThumbnails()
            }
        }
        .onChange(of: store.isVaultOpen) { _, isOpen in
            if isOpen {
                store.loadCategories()
                loadThumbnails()
            }
        }
        .onChange(of: categoryID) { _, _ in
            if store.isVaultOpen {
                loadThumbnails()
            }
        }
        .onChange(of: refreshToken) { _, _ in
            guard store.isVaultOpen else { return }
            loadThumbnails(forceRefresh: true)
        }
        .onChange(of: filteredThumbnails.map(\.id)) { _, newIDs in
            visibleImageIDs = newIDs
        }
        .onChange(of: isInspectorPresented) { _, isPresented in
            guard isPresented, selectedMetadata == nil, let imageID = selectedThumbnail?.id else { return }
            enqueueFullSizeImageLoad(imageID: imageID, force: true, immediate: true)
        }
        .overlay(alignment: .center) {
            if isCopyOverlayVisible {
                Text("Copied full-size image")
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
            }
        }
        .onDisappear {
            fullImageLoadTask?.cancel()
            debouncedLoadTask?.cancel()
            prefetchTask?.cancel()
            copyOverlayTask?.cancel()
            pendingFullImageID = nil
            isFullImageLoadInFlight = false
        }

        if #available(macOS 26, *) {
            content
                .toolbar { toolbarContent() }
                .ignoresSafeArea(edges: .top)
        } else {
            content
                .toolbar { toolbarContent() }
        }
    }
    
    // MARK: - Loading States
    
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
                
                Text(categoryID == nil ? "Upload your first image to get started" : "No images in this category yet")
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
                
                Text(categoryID == nil ? "Upload your first image to get started" : "No images in this category yet")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var noMatchesStateView: some View {
        if #available(macOS 26, *) {
            VStack(spacing: 18) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 56))
                    .foregroundStyle(.secondary)

                Text("No Matches")
                    .font(.title2.bold())

                Text("Your current filters hide all images.")
                    .foregroundStyle(.secondary)

                Button("Reset Filters") {
                    filters.reset()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(40)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 18) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 56))
                    .foregroundStyle(.secondary)

                Text("No Matches")
                    .font(.title2.bold())

                Text("Your current filters hide all images.")
                    .foregroundStyle(.secondary)

                Button("Reset Filters") {
                    filters.reset()
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    // MARK: - Data Loading
    
    /// Loads thumbnails from the vault, optionally filtered by category
    private func loadThumbnails(forceRefresh: Bool = false) {
        if let cached = store.cachedThumbnails(categoryID: categoryID) {
            thumbnails = cached
            if let currentSelectionID = selectedThumbnail?.id {
                selectedThumbnail = cached.first(where: { $0.id == currentSelectionID })
            }
            isLoadingThumbnails = false
            if !forceRefresh {
                return
            }
        }

        let targetCategoryID = categoryID
        Task {
            await MainActor.run {
                isLoadingThumbnails = thumbnails.isEmpty
            }
            
            do {
                if !forceRefresh, let cached = await MainActor.run(body: { store.cachedThumbnails(categoryID: targetCategoryID) }) {
                    await MainActor.run {
                        thumbnails = cached
                        if let currentSelectionID = selectedThumbnail?.id {
                            selectedThumbnail = cached.first(where: { $0.id == currentSelectionID })
                        }
                        isLoadingThumbnails = false
                    }
                    return
                }

                let pageSize = 300
                var allItems: [NaiVaultThumbnail] = []
                var visibleItems: [NaiVaultThumbnail] = []
                var offset = 0
                var total = Int.max
                var hasRenderedInitialPage = false

                while offset < total {
                    let page = try await store.loadThumbnails(limit: pageSize, offset: offset)
                    total = page.total
                    if page.items.isEmpty { break }

                    allItems.append(contentsOf: page.items)
                    if let targetCategoryID {
                        let matched = page.items.filter { thumbnail in
                            thumbnail.categories.contains(where: { $0.id == targetCategoryID })
                        }
                        visibleItems.append(contentsOf: matched)
                    } else {
                        visibleItems = allItems
                    }

                    offset += page.items.count

                    if !hasRenderedInitialPage || offset >= total {
                        let snapshot = visibleItems
                        await MainActor.run {
                            self.thumbnails = snapshot
                            if let currentSelectionID = selectedThumbnail?.id {
                                selectedThumbnail = snapshot.first(where: { $0.id == currentSelectionID })
                            }
                            isLoadingThumbnails = false
                        }
                        hasRenderedInitialPage = true
                    }
                }

                await MainActor.run {
                    store.setAllThumbnailsCache(allItems)
                    if !hasRenderedInitialPage {
                        self.thumbnails = visibleItems
                        if let currentSelectionID = selectedThumbnail?.id {
                            selectedThumbnail = visibleItems.first(where: { $0.id == currentSelectionID })
                        }
                        isLoadingThumbnails = false
                    }
                }
                if let targetCategoryID {
                    print("✓ Loaded \(visibleItems.count) thumbnails for category \(targetCategoryID)")
                } else {
                    print("✓ Loaded \(visibleItems.count) thumbnails")
                }
            } catch {
                await MainActor.run {
                    isLoadingThumbnails = false
                }
                print("ERROR: Failed to load thumbnails: \(error.localizedDescription)")
            }
        }
    }
    
    private func enqueueFullSizeImageLoad(imageID: String, force: Bool = false, immediate: Bool = false) {
        let isSameImage = fullSizeImageID == imageID
        if isSameImage && (!force || selectedMetadata != nil || !isInspectorPresented) {
            return
        }

        pendingFullImageID = imageID
        if immediate {
            processPendingFullImageLoad()
            return
        }

        debouncedLoadTask?.cancel()
        debouncedLoadTask = Task {
            try? await Task.sleep(nanoseconds: 20_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                processPendingFullImageLoad()
            }
        }
    }

    private func processPendingFullImageLoad() {
        guard !isFullImageLoadInFlight, let imageID = pendingFullImageID else { return }
        pendingFullImageID = nil
        isFullImageLoadInFlight = true

        let shouldParseMetadata = !prefersFastMetadataPath || isInspectorPresented
        let metadataLookup = runtimeCache.metadata(for: imageID)
        if let cachedImage = runtimeCache.image(for: imageID),
           !(shouldParseMetadata && {
               if case .missing = metadataLookup { return true }
               return false
           }()) {
            fullSizeImage = cachedImage
            fullSizeImageID = imageID
            if case .parsed(let metadata) = metadataLookup {
                selectedMetadata = metadata
            }
            isLoadingFullImage = false
            isFullImageLoadInFlight = false
            scheduleFullImagePrefetch(around: imageID)
            processPendingFullImageLoad()
            return
        }

        prefetchTask?.cancel()
        fullImageLoadTask?.cancel()
        fullImageLoadTask = Task {
            await MainActor.run {
                isLoadingFullImage = true
                selectedMetadata = nil
            }

            do {
                let fullImage = try await store.loadFullImage(id: imageID)
                guard !Task.isCancelled else { return }
                let shouldParseMetadata = await MainActor.run { !prefersFastMetadataPath || isInspectorPresented }
                let metadata: NovelAICommentMetadata?
                if shouldParseMetadata {
                    switch runtimeCache.metadata(for: imageID) {
                    case .parsed(let cachedMetadata):
                        metadata = cachedMetadata
                    case .missing:
                        let parsed = ImageImportSupport.extractNovelAIMetadata(from: fullImage.imageData)
                        metadata = parsed.0
                        runtimeCache.setMetadata(metadata, for: imageID)
                    }
                } else {
                    metadata = nil
                }
                let decodedImage = await Task.detached(priority: .userInitiated) {
                    NSImage(data: fullImage.imageData)
                }.value

                await MainActor.run {
                    guard !Task.isCancelled else { return }
                    if let nsImage = decodedImage {
                        runtimeCache.setImage(nsImage, for: imageID, byteCount: fullImage.imageData.count)
                        fullSizeImage = nsImage
                        fullSizeImageID = imageID
                        if shouldParseMetadata {
                            selectedMetadata = metadata
                        }
                    }
                    isLoadingFullImage = false
                    isFullImageLoadInFlight = false
                    scheduleFullImagePrefetch(around: imageID)
                    processPendingFullImageLoad()
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    isLoadingFullImage = false
                    isFullImageLoadInFlight = false
                    processPendingFullImageLoad()
                }
                print("ERROR: Failed to load full-size image: \(error.localizedDescription)")
            }
        }
    }

    private func scheduleFullImagePrefetch(around imageID: String) {
        let candidateIDs = adjacentImageIDs(around: imageID, radius: 2)
        guard !candidateIDs.isEmpty else { return }

        prefetchTask?.cancel()
        prefetchTask = Task(priority: .background) {
            for candidateID in candidateIDs {
                guard !Task.isCancelled else { return }
                if runtimeCache.image(for: candidateID) != nil {
                    continue
                }

                do {
                    let fullImage = try await store.loadFullImage(id: candidateID)
                    guard !Task.isCancelled else { return }
                    let nsImage = await Task.detached(priority: .background) {
                        NSImage(data: fullImage.imageData)
                    }.value
                    guard let nsImage else { continue }
                    runtimeCache.setImage(nsImage, for: candidateID, byteCount: fullImage.imageData.count)
                } catch {
                    continue
                }
            }
        }
    }

    private func adjacentImageIDs(around imageID: String, radius: Int) -> [String] {
        let orderedIDs = visibleImageIDs.isEmpty ? thumbnails.map(\.id) : visibleImageIDs
        guard let index = orderedIDs.firstIndex(of: imageID) else { return [] }

        var ids: [String] = []
        for distance in 1...max(1, radius) {
            let nextIndex = index + distance
            if orderedIDs.indices.contains(nextIndex) {
                ids.append(orderedIDs[nextIndex])
            }

            let previousIndex = index - distance
            if orderedIDs.indices.contains(previousIndex) {
                ids.append(orderedIDs[previousIndex])
            }
        }
        return ids
    }
    
    /// Reloads thumbnails (can be called from parent views after upload/deletion)
    func reload() {
        loadThumbnails()
    }

    private func assignSelectedImageToCategory(categoryID: String) {
        guard let imageID = selectedThumbnail?.id else { return }
        assignImageToCategory(imageID: imageID, categoryID: categoryID)
    }

    private func assignImageToCategory(imageID: String, categoryID: String) {
        guard !assigningCategoryIDs.contains(categoryID) else { return }

        assigningCategoryIDs.insert(categoryID)

        Task {
            do {
                try await store.assignImageToCategory(imageID: imageID, categoryID: categoryID)
                await MainActor.run {
                    assigningCategoryIDs.remove(categoryID)
                    store.loadCategories()
                    loadThumbnails()
                }
            } catch {
                await MainActor.run {
                    _ = assigningCategoryIDs.remove(categoryID)
                }
                print("ERROR: Failed to assign category: \(error.localizedDescription)")
            }
        }
    }
    
    private func copySelectedFullSizeImage(imageID: String? = nil) {
        guard let targetImageID = imageID ?? selectedThumbnail?.id else { return }
        
        Task {
            do {
                let imageToCopy: NSImage
                if let cachedImage = runtimeCache.image(for: targetImageID) {
                    imageToCopy = cachedImage
                } else if fullSizeImageID == targetImageID, let fullSizeImage {
                    imageToCopy = fullSizeImage
                } else {
                    let fullImage = try await store.loadFullImage(id: targetImageID)
                    guard let nsImage = NSImage(data: fullImage.imageData) else { return }
                    runtimeCache.setImage(nsImage, for: targetImageID, byteCount: fullImage.imageData.count)
                    imageToCopy = nsImage
                }
                
                await MainActor.run {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.writeObjects([imageToCopy])
                    showCopyOverlay()
                }
            } catch {
                print("ERROR: Failed to copy full-size image: \(error.localizedDescription)")
            }
        }
    }
    
    private func deleteSelectedImage(imageID: String? = nil) {
        guard let targetImageID = imageID ?? selectedThumbnail?.id else { return }
        
        Task {
            do {
                let deleted = try await store.deleteImage(id: targetImageID)
                guard deleted else { return }
                
                await MainActor.run {
                    runtimeCache.removeAll(for: targetImageID)
                    if selectedThumbnail?.id == targetImageID {
                        selectedThumbnail = nil
                        selectedMetadata = nil
                    }
                    if fullSizeImageID == targetImageID {
                        fullSizeImage = nil
                        fullSizeImageID = nil
                        isLoadingFullImage = false
                    }
                    pendingFullImageID = nil
                    loadThumbnails()
                }
            } catch {
                print("ERROR: Failed to delete image: \(error.localizedDescription)")
            }
        }
    }
    
    @MainActor
    private func showCopyOverlay() {
        copyOverlayTask?.cancel()
        isCopyOverlayVisible = true
        copyOverlayTask = Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard !Task.isCancelled else { return }
            isCopyOverlayVisible = false
        }
    }
}

#Preview {
    ImageGalleryView(store: VaultStore.previewUnlockedSeeded(), categoryID: nil, refreshToken: 0)
}
