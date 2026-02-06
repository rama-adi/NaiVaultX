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
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 56))
                        .foregroundStyle(.blue)
                    
                    VStack(spacing: 8) {
                        Text("Open Vault")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                        
                        Text("Choose a vault and unlock with the matching security mode")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.vaultURL?.lastPathComponent ?? "Default vault location")
                        .font(.callout.weight(.semibold))
                    Text(store.vaultURL?.path ?? store.vaultPath)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 10) {
                    Button(store.vaultURL == nil ? "Select Vault File" : "Change Vault File") {
                        showingImporter = true
                    }
                    .buttonStyle(.bordered)

                    if store.vaultURL != nil {
                        Button("Use Default") {
                            store.vaultURL = nil
                        }
                        .buttonStyle(.bordered)
                    }
                }
            } header: {
                Text("Vault File")
            }

            Section {
                Picker("Security Mode", selection: $store.lockMode) {
                    Label("Open", systemImage: "lock.open")
                        .tag(NaiVaultLockMode.open)
                    Label("Password", systemImage: "lock.fill")
                        .tag(NaiVaultLockMode.masterPassword)
                }
                .pickerStyle(.segmented)

                if store.lockMode == .masterPassword {
                    SecureField("Enter master password", text: $store.masterPassword)
                        .textContentType(.password)
                        .submitLabel(.go)
                        .onSubmit {
                            unlockVault()
                        }
                }
            } header: {
                Text("Security Mode")
            }

            if shouldShowStatus {
                Section {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(statusColor)
                        Text(store.statusMessage)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                    }
                }
            }
            
            Section {
                HStack {
                    Spacer()
                    Button("Cancel") {
                        dismissWindow(id: "unlockVault")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        unlockVault()
                    } label: {
                        HStack(spacing: 8) {
                            if store.isBusy {
                                ProgressView()
                                    .controlSize(.small)
                            }
                            Text(store.isBusy ? "Opening..." : "Open Vault")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(store.isBusy || (store.lockMode == .masterPassword && store.masterPassword.isEmpty))
                    .keyboardShortcut(.defaultAction)
                    Spacer()
                }
                .padding(.vertical, 10)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 580)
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
                dismissWindow(id: "unlockVault")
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
        return .secondary
    }

    private func unlockVault() {
        if store.lockMode == .open {
            store.masterPassword = ""
        }
        store.unlockVault()
    }
}

#Preview("Select File") {
    UnlockVaultView(store: VaultStore(), isPresented: .constant(true))
}
#Preview("Password Required") {
    @Previewable @State var store = VaultStore()
    
    UnlockVaultView(store: store, isPresented: .constant(true))
        .onAppear {
            store.vaultURL = URL(fileURLWithPath: "/Users/test/Documents/my-vault.naivl")
        }
}
