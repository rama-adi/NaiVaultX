//
//  TagsView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI
import AppKit

struct TagsView: View {
    enum ViewMode: String, CaseIterable {
        case thumbnail
        case gallery
    }

    @Bindable var store: VaultStore
    @State private var searchText = ""
    @State private var selectedCaptionID: String?
    @State private var allThumbnails: [NaiVaultThumbnail] = []
    @State private var thumbnailsByCaptionID: [String: [NaiVaultThumbnail]] = [:]
    @State private var tagImageCounts: [String: Int] = [:]
    @State private var isLoadingThumbnails = false
    @State private var isResyncing = false
    @State private var viewMode: ViewMode = .thumbnail
    @State private var isTagListPresented = true
    @State private var isInspectorPresented = false
    @AppStorage("prefersFastMetadataPath") private var prefersFastMetadataPath = true
    @State private var galleryFilters = GalleryFilters()
    
    var filteredCaptions: [NaiVaultCaption] {
        let captions: [NaiVaultCaption]
        if searchText.isEmpty {
            captions = store.captions
        } else {
            captions = store.captions.filter { caption in
                caption.text.localizedCaseInsensitiveContains(searchText)
            }
        }

        return captions.sorted {
            if $0.captionType == $1.captionType {
                return $0.text.localizedCaseInsensitiveCompare($1.text) == .orderedAscending
            }
            return $0.captionType.localizedCaseInsensitiveCompare($1.captionType) == .orderedAscending
        }
    }
    
    private var groupedCaptions: [(key: String, value: [NaiVaultCaption])] {
        Dictionary(grouping: filteredCaptions, by: { $0.captionType })
            .sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
    }
    
    private var selectedCaption: NaiVaultCaption? {
        guard let selectedCaptionID else { return nil }
        return store.captions.first(where: { $0.id == selectedCaptionID })
    }
    
    private var selectedTagThumbnails: [NaiVaultThumbnail] {
        guard let selectedCaption else { return [] }
        return thumbnailsByCaptionID[selectedCaption.id] ?? []
    }

    private var filteredSelectedTagThumbnails: [NaiVaultThumbnail] {
        galleryFilters.apply(to: selectedTagThumbnails)
    }
    
    var body: some View {
        HStack(spacing: 0) {
            List(selection: $selectedCaptionID) {
                if filteredCaptions.isEmpty {
                    ContentUnavailableView(
                        searchText.isEmpty ? "No tags yet" : "No tags found",
                        systemImage: searchText.isEmpty ? "tag.slash" : "magnifyingglass",
                        description: Text(
                            searchText.isEmpty
                            ? "Tags will appear here as you add images to your vault."
                            : "Try a different search term."
                        )
                    )
                } else {
                    ForEach(groupedCaptions, id: \.key) { group in
                        Section(captionTypeName(group.key)) {
                            ForEach(group.value, id: \.id) { caption in
                                TagSidebarRow(
                                    caption: caption,
                                    icon: captionTypeIcon(caption.captionType),
                                    isSelected: selectedCaptionID == caption.id,
                                    imageCount: tagImageCounts[caption.id] ?? 0
                                ) {
                                    selectedCaptionID = caption.id
                                }
                                .tag(caption.id)
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search tags")
            .frame(width: isTagListPresented ? 320 : 0)
            .opacity(isTagListPresented ? 1 : 0)
            .allowsHitTesting(isTagListPresented)
            .clipped()
            .accessibilityHidden(!isTagListPresented)

            Divider()
                .opacity(isTagListPresented ? 1 : 0)

            TagDetailView(
                store: store,
                caption: selectedCaption,
                thumbnails: filteredSelectedTagThumbnails,
                unfilteredCount: selectedTagThumbnails.count,
                filtersAreActive: galleryFilters.isActive,
                onResetFilters: { galleryFilters.reset() },
                isLoadingThumbnails: isLoadingThumbnails,
                viewMode: viewMode,
                onImageDeleted: {
                    store.loadCaptions()
                    loadAllThumbnails()
                },
                isInspectorPresented: $isInspectorPresented,
                prefersFastMetadataPath: $prefersFastMetadataPath
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle("Tags")
        .onAppear {
            if store.captions.isEmpty {
                store.loadCaptions()
            }
            if store.categories.isEmpty {
                store.loadCategories()
            }
            ensureValidSelection()
            loadAllThumbnails()
        }
        .onChange(of: store.isVaultOpen) { _, isOpen in
            guard isOpen else {
                allThumbnails = []
                thumbnailsByCaptionID = [:]
                tagImageCounts = [:]
                selectedCaptionID = nil
                return
            }
            store.loadCaptions()
            store.loadCategories()
            ensureValidSelection()
            loadAllThumbnails()
        }
        .onChange(of: store.captions.map(\.id)) { _, _ in
            ensureValidSelection()
        }
        .onChange(of: filteredCaptions.map(\.id)) { _, _ in
            ensureValidSelection()
        }
        .toolbar(id: "tags-toolbar") {
            ToolbarItem(id: "toggle-tag-list", placement: .navigation) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isTagListPresented.toggle()
                    }
                } label: {
                    Label(isTagListPresented ? "Hide Tags" : "Show Tags", systemImage: "sidebar.leading")
                }
                .help(isTagListPresented ? "Hide tag list" : "Show tag list")
            }

            if #available(macOS 26, *) {
                ToolbarSpacer(.fixed)
            }

            ToolbarItem(id: "view-mode", placement: .secondaryAction) {
                Picker("View Mode", selection: $viewMode) {
                    Image(systemName: "square.grid.3x3")
                        .tag(ViewMode.thumbnail)
                    Image(systemName: "photo.on.rectangle")
                        .tag(ViewMode.gallery)
                }
                .pickerStyle(.segmented)
                .disabled(selectedCaption == nil || isLoadingThumbnails)
            }

            ToolbarItem(id: "toggle-inspector", placement: .secondaryAction) {
                Button {
                    isInspectorPresented.toggle()
                } label: {
                    Label(
                        isInspectorPresented ? "Hide Inspector" : "Show Inspector",
                        systemImage: "sidebar.trailing"
                    )
                }
                .help(isInspectorPresented ? "Hide inspector" : "Show inspector")
            }

            ToolbarItem(id: "performance-menu", placement: .secondaryAction) {
                Menu("Performance") {
                    Toggle("Fast Metadata Path", isOn: $prefersFastMetadataPath)
                }
            }

            ToolbarItem(id: "filters-menu", placement: .secondaryAction) {
                GalleryFilterMenu(filters: $galleryFilters, categories: store.categories)
                    .disabled(selectedCaption == nil || selectedTagThumbnails.isEmpty)
            }

            if #available(macOS 26, *) {
                ToolbarSpacer(.flexible)
            }

            ToolbarItem(id: "resync-tags", placement: .primaryAction) {
                Button {
                    resyncTags()
                } label: {
                    if isResyncing {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Resync Tags", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .help("Reload tags and tagged images from the vault")
                .disabled(!store.isVaultOpen || isResyncing)
            }
        }
    }
    
    private func ensureValidSelection() {
        if let selectedCaptionID,
           filteredCaptions.contains(where: { $0.id == selectedCaptionID }) {
            return
        }
        selectedCaptionID = filteredCaptions.first?.id
    }
    
    private func loadAllThumbnails() {
        guard store.isVaultOpen else { return }
        
        Task {
            await MainActor.run {
                isLoadingThumbnails = true
            }
            
            do {
                let page = try await store.loadThumbnails(limit: 1000, offset: 0)
                await MainActor.run {
                    allThumbnails = page.items
                    rebuildTagIndex(from: page.items)
                    isLoadingThumbnails = false
                }
            } catch {
                await MainActor.run {
                    isLoadingThumbnails = false
                }
                print("ERROR: Failed to load thumbnails for tag browser: \(error.localizedDescription)")
            }
        }
    }
    
    private func resyncTags() {
        guard store.isVaultOpen else { return }
        
        Task {
            await MainActor.run {
                isResyncing = true
            }
            
            do {
                _ = try await store.loadCaptionsNow()
                let page = try await store.loadThumbnails(limit: 1000, offset: 0)
                await MainActor.run {
                    allThumbnails = page.items
                    rebuildTagIndex(from: page.items)
                    ensureValidSelection()
                    isResyncing = false
                }
            } catch {
                await MainActor.run {
                    isResyncing = false
                }
                print("ERROR: Failed to resync tags: \(error.localizedDescription)")
            }
        }
    }
    
    private func rebuildTagIndex(from thumbnails: [NaiVaultThumbnail]) {
        var grouped: [String: [NaiVaultThumbnail]] = [:]
        var counts: [String: Int] = [:]
        
        for thumbnail in thumbnails {
            for caption in thumbnail.captions {
                grouped[caption.id, default: []].append(thumbnail)
                counts[caption.id, default: 0] += 1
            }
        }
        
        for key in grouped.keys {
            grouped[key]?.sort(by: { $0.createdAt > $1.createdAt })
        }
        
        thumbnailsByCaptionID = grouped
        tagImageCounts = counts
    }
    
    private func captionTypeName(_ type: String) -> String {
        switch type {
        case "generic":
            return "Generic Tags"
        case "chara":
            return "Character Tags"
        default:
            return type.capitalized + " Tags"
        }
    }
    
    private func captionTypeIcon(_ type: String) -> String {
        switch type {
        case "generic":
            return "tag"
        case "chara":
            return "person.text.rectangle"
        default:
            return "tag.fill"
        }
    }
}

private struct TagSidebarRow: View {
    let caption: NaiVaultCaption
    let icon: String
    let isSelected: Bool
    let imageCount: Int
    let action: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isSelected ? .primary : .secondary)
                .frame(width: 18)
            
            Text(caption.text)
                .font(.headline.weight(.medium))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("\(imageCount)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.20) : Color.clear)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor.opacity(0.5) : Color.primary.opacity(0.08))
        }
    }
}

private struct TagDetailView: View {
    let store: VaultStore
    let caption: NaiVaultCaption?
    let thumbnails: [NaiVaultThumbnail]
    let unfilteredCount: Int
    let filtersAreActive: Bool
    let onResetFilters: () -> Void
    let isLoadingThumbnails: Bool
    let viewMode: TagsView.ViewMode
    let onImageDeleted: () -> Void
    @Binding var isInspectorPresented: Bool
    @Binding var prefersFastMetadataPath: Bool
    
    @State private var fullSizeImage: NSImage?
    @State private var fullSizeImageID: String?
    @State private var isLoadingFullImage = false
    @State private var selectedThumbnail: NaiVaultThumbnail?
    @State private var selectedMetadata: NovelAICommentMetadata?
    @State private var assigningCategoryIDs: Set<String> = []
    @State private var fullImageLoadTask: Task<Void, Never>?
    @State private var debouncedLoadTask: Task<Void, Never>?
    @State private var pendingFullImageID: String?
    @State private var isFullImageLoadInFlight = false
    @State private var isCopyOverlayVisible = false
    @State private var copyOverlayTask: Task<Void, Never>?
    private let runtimeCache = FullImageRuntimeCache.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let caption {
                header(caption)
                
                detailContent(caption)
            } else {
                ContentUnavailableView(
                    "Select a tag",
                    systemImage: "tag",
                    description: Text("Choose a tag from the sidebar to view linked images.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
        .inspectorColumnWidth(min: 260, ideal: 320, max: 420)
        .onChange(of: caption?.id) { _, _ in
            fullSizeImage = nil
            fullSizeImageID = nil
            isLoadingFullImage = false
            selectedThumbnail = nil
            selectedMetadata = nil
        }
        .onChange(of: thumbnails.map(\.id)) { _, _ in
            if let selectedID = selectedThumbnail?.id {
                selectedThumbnail = thumbnails.first(where: { $0.id == selectedID })
            }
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
            copyOverlayTask?.cancel()
            pendingFullImageID = nil
            isFullImageLoadInFlight = false
        }
    }
    
    @ViewBuilder
    private func header(_ caption: NaiVaultCaption) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption.text)
                .font(.title2.weight(.semibold))
                .lineLimit(2)
            if filtersAreActive {
                Text("\(thumbnails.count) of \(unfilteredCount) image\(unfilteredCount == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(thumbnails.count) image\(thumbnails.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    @ViewBuilder
    private func detailContent(_ caption: NaiVaultCaption) -> some View {
        if isLoadingThumbnails {
            ProgressView("Loading images...")
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if thumbnails.isEmpty {
            if filtersAreActive && unfilteredCount > 0 {
                ContentUnavailableView(
                    "No matches",
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text("Your current filters hide all images for this tag.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(alignment: .topLeading) {
                    Button("Reset Filters") { onResetFilters() }
                        .buttonStyle(.borderedProminent)
                        .padding(16)
                }
            } else {
                ContentUnavailableView(
                    "No images for this tag",
                    systemImage: "photo.on.rectangle.angled",
                    description: Text("Images linked to \"\(caption.text)\" will appear here.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else if viewMode == .thumbnail {
            ThumbnailGridViewRepresentable(
                thumbnails: thumbnails,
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
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            GalleryViewRepresentable(
                thumbnails: thumbnails,
                categories: store.categories,
                onThumbnailSelected: { imageID in
                    if let matched = thumbnails.first(where: { $0.id == imageID }) {
                        DispatchQueue.main.async {
                            selectedThumbnail = matched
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
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
            try? await Task.sleep(nanoseconds: 45_000_000)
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
            processPendingFullImageLoad()
            return
        }

        fullImageLoadTask?.cancel()
        fullImageLoadTask = Task {
            await MainActor.run {
                isLoadingFullImage = true
                fullSizeImage = nil
                fullSizeImageID = nil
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

                await MainActor.run {
                    guard !Task.isCancelled else { return }
                    if let nsImage = NSImage(data: fullImage.imageData) {
                        runtimeCache.setImage(nsImage, for: imageID, byteCount: fullImage.imageData.count)
                        fullSizeImage = nsImage
                        fullSizeImageID = imageID
                        if shouldParseMetadata {
                            selectedMetadata = metadata
                        }
                    }
                    isLoadingFullImage = false
                    isFullImageLoadInFlight = false
                    processPendingFullImageLoad()
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    isLoadingFullImage = false
                    isFullImageLoadInFlight = false
                    processPendingFullImageLoad()
                }
                print("ERROR: Failed to load full-size image for tag detail: \(error.localizedDescription)")
            }
        }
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
                }
            } catch {
                await MainActor.run {
                    _ = assigningCategoryIDs.remove(categoryID)
                }
                print("ERROR: Failed to assign category from tag detail: \(error.localizedDescription)")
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
                print("ERROR: Failed to copy full-size image for tag detail: \(error.localizedDescription)")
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
                    onImageDeleted()
                }
            } catch {
                print("ERROR: Failed to delete image for tag detail: \(error.localizedDescription)")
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
    NavigationStack {
        TagsView(store: VaultStore())
    }
}
