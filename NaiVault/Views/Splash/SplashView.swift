//
//  SplashView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct SplashView: View {
    @Bindable var store: VaultStore
    @State private var showingCreateView = false
    @State private var showingUnlockView = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [.blue.opacity(0.3), .purple.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // App icon and title
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)
                        .symbolEffect(.pulse, options: .repeating)
                    
                    Text("NaiVault")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                    
                    Text("Secure Your Data")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 40)
                
                // Action buttons
                VStack(spacing: 16) {
                    Button {
                        showingUnlockView = true
                    } label: {
                        HStack {
                            Image(systemName: "folder.badge.gearshape")
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Open Vault")
                                    .font(.headline)
                                Text("Select and unlock a vault file")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Button {
                        showingCreateView = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Create New Vault")
                                    .font(.headline)
                                Text("Set up a new secure vault")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .padding(.horizontal, 32)
                
                Spacer()
                
                // Footer
                Text("Your data, encrypted and protected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 20)
            }
        }
        .sheet(isPresented: $showingCreateView) {
            CreateVaultView(store: store, isPresented: $showingCreateView)
        }
        .sheet(isPresented: $showingUnlockView) {
            UnlockVaultView(store: store, isPresented: $showingUnlockView)
        }
    }
}

#Preview {
    SplashView(store: VaultStore())
}
