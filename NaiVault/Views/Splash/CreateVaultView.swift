//
//  CreateVaultView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct CreateVaultView: View {
    @Bindable var store: VaultStore
    let onCancel: () -> Void
    @State private var showingExporter = false
    @State private var createDocument = EmptyVaultDocument()
    
    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "lock.rectangle.stack.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.blue)
                            .symbolRenderingMode(.hierarchical)
                            .padding(.bottom, 4)

                        Text("Create New Vault")
                            .font(.title2.bold())

                        Text("Choose the security mode and save a new .naivl file")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }

                Section {
                    Picker("Security Mode", selection: $store.lockMode) {
                        Text("Open").tag(NaiVaultLockMode.open)
                        Text("Password Protected").tag(NaiVaultLockMode.masterPassword)
                    }
                    .pickerStyle(.segmented)

                    if store.lockMode == .open {
                        Text("No password is required to open this vault.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("A master password will be required each time you unlock it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if store.lockMode == .masterPassword {
                        SecureField("Master Password", text: $store.masterPassword)
                            .textContentType(.newPassword)

                        if !store.masterPassword.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(0..<3) { index in
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(passwordStrengthColor(for: index))
                                        .frame(height: 4)
                                }
                            }

                            Label(passwordStrengthText, systemImage: "checkmark.shield.fill")
                                .font(.caption)
                                .foregroundStyle(passwordStrengthColor(for: 0))
                        }
                    }
                } header: {
                    Text("Security")
                }

                if !store.statusMessage.isEmpty {
                    Section {
                        Label(store.statusMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Create Vault") {
                    showingExporter = true
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.lockMode == .masterPassword && store.masterPassword.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .navigationTitle("Create Vault")
        .fileExporter(
            isPresented: $showingExporter,
            document: createDocument,
            contentType: .naivl,
            defaultFilename: "naivault"
        ) { result in
            switch result {
            case .success(let url):
                store.createVault(at: url)
                onCancel()
            case .failure(let error):
                store.statusMessage = "Create export failed: \(error)"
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
    CreateVaultView(store: VaultStore()) {}
}
