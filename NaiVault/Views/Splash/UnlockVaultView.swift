//
//  UnlockVaultView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct UnlockVaultView: View {
    @Bindable var store: VaultStore
    @Binding var isPresented: Bool
    @State private var showingImporter = false
    @State private var needsPassword = false
    @State private var attemptedNoPassword = false
    
    var body: some View {
        VStack(spacing: 0) {
                Spacer()
                
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        Spacer()
                        
                        Button {
                            isPresented = false
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    VStack(spacing: 16) {
                        Image(systemName: needsPassword ? "lock.fill" : "folder.fill.badge.gearshape")
                            .font(.system(size: 56))
                            .foregroundStyle(.blue)
                            .symbolEffect(.bounce, value: needsPassword)
                        
                        Text(needsPassword ? "Password Required" : "Open Vault")
                            .font(.title2.bold())
                    }
                    
                    // Vault file info
                    if let vaultURL = store.vaultURL {
                        VStack(spacing: 8) {
                            Text(vaultURL.lastPathComponent)
                                .font(.headline)
                            Text(vaultURL.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .frame(maxWidth: 300)
                        }
                        .padding(.horizontal)
                    }
                    
                    // Password field (if needed)
                    if needsPassword {
                        VStack(spacing: 12) {
                            SecureField("Enter master password", text: $store.masterPassword)
                                .textFieldStyle(.plain)
                                .font(.body)
                                .padding()
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                                .textContentType(.password)
                                .submitLabel(.go)
                                .onSubmit {
                                    unlockWithPassword()
                                }
                            
                            Button {
                                unlockWithPassword()
                            } label: {
                                HStack {
                                    if store.isBusy {
                                        ProgressView()
                                            .controlSize(.small)
                                    }
                                    Text(store.isBusy ? "Unlocking..." : "Unlock")
                                        .font(.headline)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(store.isBusy || store.masterPassword.isEmpty)
                        }
                        .transition(.opacity.combined(with: .scale))
                    } else {
                        Button {
                            showingImporter = true
                        } label: {
                            HStack {
                                Image(systemName: "folder")
                                Text(store.vaultURL == nil ? "Select Vault File" : "Change Vault File")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    
                    // Error message
                    if !store.statusMessage.isEmpty && !store.isVaultOpen && attemptedNoPassword {
                        Text(store.statusMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .transition(.opacity)
                    }
                }
                .padding(32)
                .frame(maxWidth: 400)
                
                Spacer()
            }
            .padding()
            .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.naivl],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    store.selectVaultURL(url)
                    tryUnlock()
                }
            case .failure(let error):
                store.statusMessage = "File selection failed: \(error)"
            }
        }
        .onChange(of: store.isVaultOpen) { oldValue, newValue in
            if newValue {
                isPresented = false
            }
        }
        .onAppear {
            if store.vaultURL == nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingImporter = true
                }
            } else {
                tryUnlock()
            }
        }
    }
    
    private func tryUnlock() {
        guard store.vaultURL != nil else { return }
        
        // Try without password first
        store.lockMode = .open
        store.masterPassword = ""
        attemptedNoPassword = true
        
        Task {
            store.unlockVault()
            
            // Wait a bit for the unlock attempt
            try? await Task.sleep(for: .seconds(0.5))
            
            await MainActor.run {
                if !store.isVaultOpen && !store.isBusy {
                    // Failed without password, show password field
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        needsPassword = true
                        store.lockMode = .masterPassword
                    }
                }
            }
        }
    }
    
    private func unlockWithPassword() {
        store.unlockVault()
    }
}

#Preview("Select File") {
    UnlockVaultView(store: VaultStore(), isPresented: .constant(true))
}
#Preview("Password Required") {
    @Previewable @State var store = VaultStore()
    @Previewable @State var needsPassword = true
    
    UnlockVaultView(store: store, isPresented: .constant(true))
        .onAppear {
            store.vaultURL = URL(fileURLWithPath: "/Users/test/Documents/my-vault.naivl")
        }
}

