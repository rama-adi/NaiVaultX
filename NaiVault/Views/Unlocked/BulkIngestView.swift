import SwiftUI

struct BulkIngestView: View {
    @State private var model: BulkIngestViewModel

    init(store: VaultStore, onImagesIngested: (() -> Void)? = nil) {
        _model = State(initialValue: BulkIngestViewModel(store: store, onImagesIngested: onImagesIngested))
    }

    var body: some View {
        @Bindable var model = model

        VStack(spacing: 0) {
            if !model.hasStarted {
                startView(model: model)
            } else {
                ingestView(model: model)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDisappear {
            model.cleanupUploadFolder()
        }
    }

    @ViewBuilder
    private func startView(model: BulkIngestViewModel) -> some View {
        VStack(spacing: 24) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 64))
                .foregroundStyle(.blue)

            Text("Bulk Ingest")
                .font(.title.bold())

            Text("Load many PNG images at once into your vault.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            VStack(alignment: .leading, spacing: 12) {
                Label("A temporary folder will be created", systemImage: "folder.badge.plus")
                Label("Add images or folders to the upload folder", systemImage: "photo.badge.plus")
                Label("Subfolders are scanned recursively", systemImage: "folder.badge.gearshape")
                Label("Refresh to load images", systemImage: "arrow.clockwise")
                Label("Select categories and ingest", systemImage: "square.and.arrow.down")
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 40)

            Button(action: model.startBulkIngest) {
                Label("Start", systemImage: "play.fill")
                    .frame(minWidth: 120)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func ingestView(model: BulkIngestViewModel) -> some View {
        VStack(spacing: 0) {
            if let url = model.uploadFolderURL {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Upload Folder")
                        .font(.headline)
                    Text(url.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()

                Divider()
            }

            if !model.store.categories.isEmpty {
                categorySelectionBar(model: model)
                    .padding()
                Divider()
            }

            if model.isLoading {
                ProgressView("Loading images...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.imageFiles.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 56))
                        .foregroundStyle(.secondary)
                    Text("No Images Found")
                        .font(.title3.bold())
                    Text("Add images (including subfolders) to the upload folder and refresh.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                imageTable(model: model)
            }
        }
        .toolbar {
            ToolbarItem(placement: .secondaryAction) {
                Button(action: model.openUploadFolder) {
                    Label("Open Folder", systemImage: "folder")
                }
                .disabled(model.uploadFolderURL == nil)
            }

            ToolbarItem(placement: .secondaryAction) {
                Button(action: model.refreshImages) {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(model.isLoading)
            }

            if #available(macOS 26, *) {
                ToolbarSpacer(.flexible)
            }

            ToolbarItem(placement: .primaryAction) {
                Button(action: model.ingestImages) {
                    if model.isIngesting {
                        Label("Ingesting \(model.ingestProgress)/\(model.imageFiles.count)...", systemImage: "arrow.down.circle.fill")
                    } else {
                        Label("Ingest \(model.validImageCount) Image\(model.validImageCount == 1 ? "" : "s")", systemImage: "arrow.down.circle.fill")
                    }
                }
                .disabled(model.isIngesting || model.validImageCount == 0)
            }
        }
    }

    private func categorySelectionBar(model: BulkIngestViewModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Categories")
                    .font(.headline)
                Text("\(model.selectedCategories.count)/\(model.store.categories.count) selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Select All", action: model.selectAllCategories)
                    .buttonStyle(.link)
                Button("Clear", action: model.clearSelectedCategories)
                    .buttonStyle(.link)
                    .disabled(model.selectedCategories.isEmpty)
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(model.store.categories.sorted(by: { $0.title.localizedStandardCompare($1.title) == .orderedAscending }), id: \.id) { category in
                        CategoryChip(
                            title: category.title,
                            isSelected: model.selectedCategories.contains(category.id)
                        ) {
                            model.toggleCategory(category.id)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 150)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func imageTable(model: BulkIngestViewModel) -> some View {
        Table(model.imageFiles) {
            TableColumn("Preview") { imageFile in
                if let thumbnail = imageFile.thumbnail {
                    Image(nsImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 60, height: 60)
                } else {
                    Image(systemName: "photo")
                        .frame(width: 60, height: 60)
                }
            }
            .width(80)

            TableColumn("Name") { imageFile in
                Text(imageFile.name)
            }

            TableColumn("Metadata") { imageFile in
                Label(imageFile.hasMetadata ? "Valid" : "Missing", systemImage: imageFile.hasMetadata ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(imageFile.hasMetadata ? .green : .red)
            }
            .width(120)

            TableColumn("Prompt") { imageFile in
                if let prompt = imageFile.metadata?.prompt {
                    Text(prompt)
                        .lineLimit(2)
                        .help(prompt)
                } else {
                    Text("—")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption)
                }
                Text(title)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(isSelected ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    BulkIngestView(store: VaultStore.previewUnlockedEmpty())
}
