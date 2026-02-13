import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @State private var model: HomeViewModel

    init(store: VaultStore) {
        _model = State(initialValue: HomeViewModel(store: store))
    }

    var body: some View {
        @Bindable var model = model

        NavigationSplitView {
            List(selection: $model.selectedSidebarItem) {
                Section("Vault") {
                    NavigationLink(value: HomeViewModel.SidebarSelection.items) {
                        Label("All Items", systemImage: "doc.text.fill")
                    }
                    NavigationLink(value: HomeViewModel.SidebarSelection.bulkIngest) {
                        Label("Bulk Ingest", systemImage: "square.stack.3d.up.fill")
                    }
                    NavigationLink(value: HomeViewModel.SidebarSelection.tags) {
                        Label("All Tags", systemImage: "tag.fill")
                    }
                    NavigationLink(value: HomeViewModel.SidebarSelection.categoriesManage) {
                        Label("Manage Categories", systemImage: "folder.badge.gear")
                    }
                }

                Section("Categories") {
                    ForEach(model.store.categories, id: \.id) { category in
                        NavigationLink(value: HomeViewModel.SidebarSelection.category(category.id)) {
                            Label(category.title, systemImage: "folder")
                        }
                    }
                }

                Section {
                    NavigationLink(value: HomeViewModel.SidebarSelection.vaultSettings) {
                        Label("Vault Settings", systemImage: "gear")
                    }
                }
            }
            .navigationTitle("NaiVault")
            .navigationSubtitle("NAI")
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
            .disabled(!model.store.isVaultOpen)
        } detail: {
            detailContent(model: model)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .toolbar(id: "home-detail-toolbar") {
                    if model.shouldShowUploadAction {
                        ToolbarItem(id: "upload-image", placement: .primaryAction) {
                            Button {
                                model.openImageImporter()
                            } label: {
                                Label("Upload Image", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                }
        }
        .fileImporter(
            isPresented: $model.isShowingFileImporter,
            allowedContentTypes: [.png],
            allowsMultipleSelection: false,
            onCompletion: model.handleFileImport
        )
        .sheet(item: $model.imageImportPreviewData) { importData in
            ImagePreviewSheet(importData: importData, store: model.store) {
                model.imageSavedToVault()
            }
        }
        .onAppear {
            model.onAppear()
        }
        .onChange(of: model.store.isVaultOpen) { _, isOpen in
            model.onVaultOpenChanged(isOpen)
        }
    }

    @ViewBuilder
    private func detailContent(model: HomeViewModel) -> some View {
        if !model.store.isVaultOpen {
            statePanel(icon: "lock.fill", title: "Vault Locked", subtitle: "Please unlock your vault to access its contents")
        } else {
            switch model.selectedSidebarItem {
            case .items:
                ImageGalleryView(
                    store: model.store,
                    categoryID: nil,
                    refreshToken: model.galleryRefreshToken
                )
            case .bulkIngest:
                BulkIngestView(store: model.store)
            case .tags:
                TagsView(store: model.store)
            case .categoriesManage:
                CategoriesView(store: model.store)
            case .vaultSettings:
                VaultSettingsView(store: model.store)
            case .category(let id):
                if let category = model.store.categories.first(where: { $0.id == id }) {
                    CategoryGalleryView(category: category, store: model.store)
                } else {
                    statePanel(icon: "exclamationmark.triangle.fill", title: "Category Missing", subtitle: "The selected category no longer exists.")
                }
            case .none:
                statePanel(icon: "checkmark.shield.fill", title: "Vault Unlocked", subtitle: "Select an option from the sidebar to get started")
            }
        }
    }

    private func statePanel(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title.bold())
            Text(subtitle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

#Preview {
    HomeView(store: VaultStore.previewUnlockedSeeded())
}
