//
//  UnlockVaultView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct UnlockVaultView: View {
    @Bindable var store: VaultStore
    let onCancel: () -> Void
    @State private var showingImporter = false
    
    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 48))
                            .foregroundStyle(.blue)
                            .symbolRenderingMode(.hierarchical)
                            .padding(.bottom, 4)

                        Text("Open Existing Vault")
                            .font(.title2.bold())

                        Text("Select a .naivl file and unlock it")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }

                Section {
                    LabeledContent {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(store.vaultURL?.lastPathComponent ?? "Default vault location")
                                .font(.body)
                            Text(store.vaultURL?.path ?? store.vaultPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    } label: {
                        Text("Vault File")
                    }

                    HStack {
                        Button(store.vaultURL == nil ? "Select File..." : "Change File...") {
                            showingImporter = true
                        }

                        if store.vaultURL != nil {
                            Button("Use Default") {
                                store.vaultURL = nil
                            }
                        }
                    }
                } header: {
                    Text("Location")
                }

                Section {
                    Picker("Security Mode", selection: $store.lockMode) {
                        Text("Open").tag(NaiVaultLockMode.open)
                        Text("Password").tag(NaiVaultLockMode.masterPassword)
                    }
                    .pickerStyle(.segmented)

                    if store.lockMode == .masterPassword {
                        SecureField("Master Password", text: $store.masterPassword)
                            .textContentType(.password)
                            .onSubmit {
                                unlockVault()
                            }
                    } else {
                        Text("No password required for this vault")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Security")
                }

                if shouldShowStatus {
                    Section {
                        Label(store.statusMessage, systemImage: statusIcon)
                            .foregroundStyle(statusColor)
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

                Button {
                    unlockVault()
                } label: {
                    if store.isBusy {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text("Open Vault")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.isBusy || (store.lockMode == .masterPassword && store.masterPassword.isEmpty))
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .navigationTitle("Open Vault")
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.naivl],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    store.selectVaultURL(url)
                }
            case .failure(let error):
                store.statusMessage = "File selection failed: \(error)"
            }
        }
        .onChange(of: store.isVaultOpen) { oldValue, newValue in
            if newValue {
                onCancel()
            }
        }
        .onAppear {
            store.lockMode = .open
            store.masterPassword = ""
        }
    }







    private var shouldShowStatus: Bool {
        !store.statusMessage.isEmpty && store.statusMessage != "Vault closed."
    }

    private var statusColor: Color {
        if store.statusMessage.hasPrefix("Unlock failed")
            || store.statusMessage.hasPrefix("Provide a master password")
            || store.statusMessage.hasPrefix("File selection failed")
        {
            return .red
        }
        return .orange
    }

    private var statusIcon: String {
        if store.statusMessage.hasPrefix("Unlock failed")
            || store.statusMessage.hasPrefix("Provide a master password")
            || store.statusMessage.hasPrefix("File selection failed")
        {
            return "xmark.circle.fill"
        }
        return "exclamationmark.triangle.fill"
    }

    private func unlockVault() {
        if store.lockMode == .open {
            store.masterPassword = ""
        }
        store.unlockVault()
    }
}

#Preview("Select File") {
    UnlockVaultView(store: VaultStore()) {}
}
#Preview("Password Required") {
    @Previewable @State var store = VaultStore()
    
    UnlockVaultView(store: store) {}
        .onAppear {
            store.vaultURL = URL(fileURLWithPath: "/Users/test/Documents/my-vault.naivl")
        }
}
