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
    @State private var showPasswordField = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer()
                    
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.blue)
                            .symbolEffect(.pulse, options: .repeating)
                        
                        Text("Unlock Vault")
                            .font(.title.bold())
                        
                        if let vaultURL = store.vaultURL {
                            Text(vaultURL.lastPathComponent)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 20)
                    
                    // Security mode selection
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Security Mode", systemImage: "key.fill")
                            .font(.headline)
                        
                        Picker("Lock Mode", selection: $store.lockMode) {
                            Label("Open", systemImage: "lock.open")
                                .tag(NaiVaultLockMode.open)
                            Label("Password", systemImage: "lock.fill")
                                .tag(NaiVaultLockMode.masterPassword)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: store.lockMode) { oldValue, newValue in
                            withAnimation {
                                showPasswordField = newValue == .masterPassword
                            }
                        }
                        
                        // Password field
                        if store.lockMode == .masterPassword {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Master Password", systemImage: "key.viewfinder")
                                    .font(.headline)
                                
                                SecureField("Enter master password", text: $store.masterPassword)
                                    .textFieldStyle(.roundedBorder)
                                    .textContentType(.password)
                                    .submitLabel(.go)
                                    .onSubmit {
                                        unlockVault()
                                    }
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(20)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    
                    // Unlock button
                    Button {
                        unlockVault()
                    } label: {
                        HStack {
                            if store.isBusy {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                            }
                            Image(systemName: "lock.open.fill")
                            Text(store.isBusy ? "Unlocking..." : "Unlock Vault")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(store.isBusy || !canUnlock)
                    .padding(.top, 8)
                    
                    // Error message
                    if !store.statusMessage.isEmpty && !store.isVaultOpen {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            
                            Text(store.statusMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            
                            Spacer()
                        }
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    }
                    
                    Spacer()
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
            .onChange(of: store.isVaultOpen) { oldValue, newValue in
                if newValue {
                    isPresented = false
                }
            }
        }
    }
    
    private var canUnlock: Bool {
        if store.lockMode == .masterPassword {
            return !store.masterPassword.isEmpty
        }
        return true
    }
    
    private func unlockVault() {
        store.unlockVault()
    }
}

#Preview {
    UnlockVaultView(store: VaultStore(), isPresented: .constant(true))
}
