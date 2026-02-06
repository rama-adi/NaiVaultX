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
    
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    Image(systemName: "lock.rectangle.stack.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.blue)

                    VStack(spacing: 8) {
                        Text("Create Vault")
                            .font(.system(size: 28, weight: .bold, design: .rounded))

                        Text("Configure security mode before saving your new .naivl file")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }

            Section {
                Picker("Security Mode", selection: $store.lockMode) {
                    Label("Open", systemImage: "lock.open")
                        .tag(NaiVaultLockMode.open)
                    Label("Password Protected", systemImage: "lock.fill")
                        .tag(NaiVaultLockMode.masterPassword)
                }
                .pickerStyle(.segmented)

                Text(
                    store.lockMode == .open
                    ? "No password required. Good for local-only usage."
                    : "Requires a master password whenever you open the vault."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            } header: {
                Text("Security Mode")
            }

            if store.lockMode == .masterPassword {
                Section {
                    SecureField("Enter master password", text: $store.masterPassword)
                        .textContentType(.newPassword)

                    if !store.masterPassword.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(0..<3) { index in
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(passwordStrengthColor(for: index))
                                    .frame(height: 6)
                            }
                        }

                        Text(passwordStrengthText)
                            .font(.caption)
                            .foregroundStyle(passwordStrengthColor(for: 0))
                    }
                } header: {
                    Text("Master Password")
                }
            }
            
            Section {
                HStack {
                    Spacer()
                    Button("Cancel") {
                        dismissWindow(id: "createVault")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        showingExporter = true
                    } label: {
                        Label("Create Vault", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(store.lockMode == .masterPassword && store.masterPassword.isEmpty)
                    .keyboardShortcut(.defaultAction)
                    Spacer()
                }
                .padding(.vertical, 10)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 540)
        .fileExporter(
            isPresented: $showingExporter,
            document: createDocument,
            contentType: .naivl,
            defaultFilename: "naivault"
        ) { result in
            switch result {
            case .success(let url):
                store.createVault(at: url)
                dismissWindow(id: "createVault")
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
    CreateVaultView(store: VaultStore(), isPresented: .constant(true))
}
