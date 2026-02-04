//
//  HomeView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct HomeView: View {
    @Bindable var store: VaultStore
    @State private var selectedCategory: String?

    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(selection: $selectedCategory) {
                Section("Vault") {
                    NavigationLink(value: "categories") {
                        Label("Categories", systemImage: "folder.fill")
                    }
                    
                    NavigationLink(value: "items") {
                        Label("All Items", systemImage: "doc.text.fill")
                    }
                    
                    NavigationLink(value: "favorites") {
                        Label("Favorites", systemImage: "star.fill")
                    }
                }
                
                Section("Settings") {
                    NavigationLink(value: "vault-settings") {
                        Label("Vault Settings", systemImage: "gear")
                    }
                }
            }
            .navigationTitle("NaiVault")
            .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
            .disabled(!store.isVaultOpen)
            .toolbar {
                ToolbarItemGroup {
                    statusIndicator
                }
            }
        } detail: {
            // Detail view
            if !store.isVaultOpen {
                emptyStateView
            } else {
                switch selectedCategory {
                case "categories":
                    CategoriesView(store: store)
                case "items":
                    placeholderView(title: "All Items", icon: "doc.text.fill")
                case "favorites":
                    placeholderView(title: "Favorites", icon: "star.fill")
                case "vault-settings":
                    VaultSettingsView(store: store)
                default:
                    welcomeView
                }
            }
        }
    }
    
    private var statusIndicator: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(store.isVaultOpen ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            
            Text(store.isVaultOpen ? "Unlocked" : "Locked")
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: Capsule())
    }
    
    private var emptyStateView: some View {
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
    
    private var welcomeView: some View {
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
    
    private func placeholderView(title: String, icon: String) -> some View {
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

#Preview {
    HomeView(store: VaultStore())
}
