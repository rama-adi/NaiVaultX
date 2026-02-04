//
//  CreateVaultView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct CreateVaultView: View {
    @Bindable var store: VaultStore
    @Binding var isPresented: Bool
    @State private var showingExporter = false
    @State private var createDocument = EmptyVaultDocument()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "lock.rectangle.stack.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.blue)
                            .symbolEffect(.bounce, value: store.lockMode)
                        
                        Text("Create New Vault")
                            .font(.title.bold())
                        
                        Text("Configure your vault security settings")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // Security settings card
                    VStack(alignment: .leading, spacing: 20) {
                        // Lock mode section
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Security Mode", systemImage: "key.fill")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            
                            Picker("Lock Mode", selection: $store.lockMode) {
                                Label("Open", systemImage: "lock.open")
                                    .tag(NaiVaultLockMode.open)
                                Label("Password Protected", systemImage: "lock.fill")
                                    .tag(NaiVaultLockMode.masterPassword)
                            }
                            .pickerStyle(.segmented)
                            
                            if store.lockMode == .open {
                                Text("No password required. Suitable for local testing.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Requires a master password to unlock.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        // Password field (if master password mode)
                        if store.lockMode == .masterPassword {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Master Password", systemImage: "key.viewfinder")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                
                                SecureField("Enter master password", text: $store.masterPassword)
                                    .textFieldStyle(.roundedBorder)
                                    .textContentType(.newPassword)
                                
                                // Password strength indicator
                                if !store.masterPassword.isEmpty {
                                    HStack(spacing: 8) {
                                        ForEach(0..<3) { index in
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(passwordStrengthColor(for: index))
                                                .frame(height: 4)
                                        }
                                    }
                                    
                                    Text(passwordStrengthText)
                                        .font(.caption)
                                        .foregroundStyle(passwordStrengthColor(for: 0))
                                }
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(20)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    
                    // Create button
                    Button {
                        showingExporter = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Create Vault")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                    .buttonStyle(GlassProminentButtonStyle())
                    .disabled(store.lockMode == .masterPassword && store.masterPassword.isEmpty)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    
                    Spacer()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
            .fileExporter(
                isPresented: $showingExporter,
                document: createDocument,
                contentType: .naivl,
                defaultFilename: "naivault"
            ) { result in
                switch result {
                case .success(let url):
                    store.createVault(at: url)
                    isPresented = false
                case .failure(let error):
                    store.statusMessage = "Create export failed: \(error)"
                }
            }
        }
    }
    
    private var passwordStrengthText: String {
        let length = store.masterPassword.count
        if length < 8 {
            return "Weak - Use at least 8 characters"
        } else if length < 12 {
            return "Medium - Consider adding more characters"
        } else {
            return "Strong - Good password"
        }
    }
    
    private func passwordStrengthColor(for index: Int) -> Color {
        let length = store.masterPassword.count
        if length < 8 {
            return index == 0 ? .red : .gray.opacity(0.3)
        } else if length < 12 {
            return index < 2 ? .orange : .gray.opacity(0.3)
        } else {
            return .green
        }
    }
}

#Preview {
    CreateVaultView(store: VaultStore(), isPresented: .constant(true))
}
