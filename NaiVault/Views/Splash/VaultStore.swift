//
//  VaultStore.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import Foundation
import Observation

@Observable
@MainActor
final class VaultStore {
    var actor: NaiVaultActor?
    var lockMode: NaiVaultLockMode = .open
    var masterPassword = ""
    var categoryTitle = ""
    var lastCategoryID = ""
    var statusMessage = "Vault closed."
    var isBusy = false
    var vaultURL: URL?
    var categories: [NaiVaultCategory] = []
    var captions: [NaiVaultCaption] = []

    var isVaultOpen: Bool {
        actor != nil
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
        Task.detached(priority: .userInitiated) { [password] in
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
                let newActor = try NaiVaultActor(createAt: path, lockMode: mode, masterPassword: password)
                await MainActor.run {
                    self.actor = newActor
                    self.statusMessage = "Vault created at \(path)."
                    self.isBusy = false
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Create failed: \(error)"
                    self.isBusy = false
                }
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
        Task.detached(priority: .userInitiated) { [password] in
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
                let newActor = try NaiVaultActor(unlockAt: path, masterPassword: password)
                await MainActor.run {
                    self.actor = newActor
                    self.statusMessage = "Vault unlocked from \(path)."
                    self.isBusy = false
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Unlock failed: \(error)"
                    self.isBusy = false
                }
            }
        }
    }

    func closeVault() {
        let currentActor = actor
        actor = nil
        vaultURL = nil
        masterPassword = ""
        categoryTitle = ""
        lastCategoryID = ""
        statusMessage = "Vault closed."

        if let currentActor {
            Task { await currentActor.close() }
        }
    }

    private var defaultVaultPath: String {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsURL.appendingPathComponent("naivault.naivl").path
    }

    func addCategory() {
        guard let actor else {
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

        Task.detached(priority: .userInitiated) { [actor, title] in
            do {
                let categoryID = try await actor.addCategory(title: title)
                let loadedCategories = try await actor.loadCategories()
                await MainActor.run {
                    self.lastCategoryID = categoryID
                    self.categoryTitle = ""
                    self.categories = loadedCategories
                    self.statusMessage = "Category added with ID \(categoryID)."
                    self.isBusy = false
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Add category failed: \(error)"
                    self.isBusy = false
                }
            }
        }
    }

    func loadCategories() {
        guard let actor else {
            statusMessage = "Open the vault before loading categories."
            return
        }

        Task.detached(priority: .userInitiated) { [actor] in
            do {
                let loadedCategories = try await actor.loadCategories()
                await MainActor.run {
                    self.categories = loadedCategories
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Load categories failed: \(error)"
                }
            }
        }
    }

    func loadCaptions() {
        guard let actor else {
            statusMessage = "Open the vault before loading captions."
            return
        }

        Task.detached(priority: .userInitiated) { [actor] in
            do {
                let loadedCaptions = try await actor.loadCaptions()
                await MainActor.run {
                    self.captions = loadedCaptions
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Load captions failed: \(error)"
                }
            }
        }
    }

    func deleteCategory(id: String) {
        guard let actor else {
            statusMessage = "Open the vault before deleting a category."
            return
        }

        isBusy = true
        statusMessage = "Deleting category..."

        Task.detached(priority: .userInitiated) { [actor] in
            do {
                let wasDeleted = try await actor.deleteCategory(id: id)
                let loadedCategories = try await actor.loadCategories()
                await MainActor.run {
                    self.categories = loadedCategories
                    if wasDeleted {
                        self.statusMessage = "Category deleted successfully."
                    } else {
                        self.statusMessage = "Category not found."
                    }
                    self.isBusy = false
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "Delete category failed: \(error)"
                    self.isBusy = false
                }
            }
        }
    }
}
