//
//  VaultSettingsView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct VaultSettingsView: View {
    @Bindable var store: VaultStore
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.blue)
                    
                    Text("Vault Settings")
                        .font(.title.bold())
                }
                .padding(.top, 20)
                
                // Vault info card
                GlassEffectContainer(spacing: 16) {
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Vault Information", systemImage: "info.circle.fill")
                            .font(.headline)
                        
                        Divider()
                        
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("File Location")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(store.vaultURL?.lastPathComponent ?? "Default")
                                    .font(.footnote)
                            }
                            
                            HStack {
                                Text("Status")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(store.isVaultOpen ? Color.green : Color.gray)
                                        .frame(width: 8, height: 8)
                                    Text(store.isVaultOpen ? "Unlocked" : "Locked")
                                        .font(.footnote)
                                }
                            }
                            
                            HStack {
                                Text("Lock Mode")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(store.lockMode == .open ? "Open" : "Password Protected")
                                    .font(.footnote)
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassEffect()
                }
                
                // Actions card
                GlassEffectContainer(spacing: 16) {
                    VStack(spacing: 12) {
                        Button(action: store.closeVault) {
                            HStack {
                                Image(systemName: "lock.fill")
                                Text("Lock Vault")
                                    .font(.headline)
                                Spacer()
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlassButtonStyle())
                        .disabled(!store.isVaultOpen)
                        .glassEffect()
                    }
                }
                
                Spacer()
            }
            .padding(24)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        VaultSettingsView(store: VaultStore())
    }
}
