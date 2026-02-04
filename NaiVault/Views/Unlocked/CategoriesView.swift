//
//  CategoriesView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct CategoriesView: View {
    @Bindable var store: VaultStore
    @State private var isAddingCategory = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header section
                VStack(spacing: 8) {
                    Image(systemName: "folder.fill.badge.plus")
                        .font(.system(size: 48))
                        .foregroundStyle(.blue)
                    
                    Text("Manage Categories")
                        .font(.title.bold())
                    
                    Text("Organize your vault with categories")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 20)
                
                // Add category card
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Label("Add Category", systemImage: "plus.circle.fill")
                            .font(.headline)
                        Spacer()
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Category title", text: $store.categoryTitle)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.done)
                            .onSubmit {
                                if canAddCategory {
                                    store.addCategory()
                                }
                            }
                        
                        Button {
                            store.addCategory()
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Add Category")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!canAddCategory)
                        
                        if store.isBusy {
                            HStack {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Processing...")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(20)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Categories list
                if !store.categories.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Label("All Categories", systemImage: "folder.fill")
                                .font(.headline)
                            Spacer()
                            Text("\(store.categories.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Divider()
                        
                        VStack(spacing: 8) {
                            ForEach(store.categories, id: \.id) { category in
                                CategoryRow(
                                    category: category,
                                    onDelete: {
                                        store.deleteCategory(id: category.id)
                                    }
                                )
                            }
                        }
                    }
                    .padding(20)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if store.isVaultOpen && !store.isBusy {
                    VStack(spacing: 16) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        
                        Text("No categories yet")
                            .font(.headline)
                        
                        Text("Add your first category using the form above")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(40)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
                
                // Status card
                if !store.statusMessage.isEmpty {
                    HStack(spacing: 12) {
                        Image(systemName: store.isVaultOpen ? "info.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(store.isVaultOpen ? .blue : .orange)
                        
                        Text(store.statusMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                    }
                    .padding(16)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                Spacer()
            }
            .padding(24)
        }
        .navigationTitle("Categories")
    }
    
    private var canAddCategory: Bool {
        !store.isBusy && store.isVaultOpen && !store.categoryTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct CategoryRow: View {
    let category: NaiVaultCategory
    let onDelete: () -> Void
    @State private var showingDeleteConfirmation = false
    
    var body: some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.title)
                        .font(.headline)
                    
                    Text("ID: \(category.id)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "folder")
                    .foregroundStyle(.blue)
            }
            
            Spacer()
            
            Button(role: .destructive) {
                showingDeleteConfirmation = true
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.borderless)
            .confirmationDialog(
                "Delete Category",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    onDelete()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete \"\(category.title)\"? This action cannot be undone.")
            }
        }
        .padding(12)
        .background(.background.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    NavigationStack {
        CategoriesView(store: VaultStore())
    }
}
