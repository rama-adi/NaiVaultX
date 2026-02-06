//
//  SplashView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct SplashView: View {
    @Bindable var store: VaultStore
    @AppStorage("hasSeenWelcomeToNaiVault") private var hasSeenWelcomeToNaiVault = false
    @State private var presentedSheet: PresentedSheet?

    private enum PresentedSheet: String, Identifiable {
        case welcome
        case create
        case unlock

        var id: String { rawValue }
    }
    
    @Environment(\.openWindow) private var openWindow
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            
            VStack(spacing: 24) {
                // App icon and title
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                VStack(spacing: 8) {
                    Text("NaiVault")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                    
                    Text("Secure image vault for NovelAI workflows")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                
                // Action buttons
                VStack(spacing: 12) {
                    actionRow(
                        icon: "folder.badge.gearshape",
                        title: "Open Existing Vault",
                        detail: "Open and manage your existing .naivl vault file"
                    ) {
                        openWindow(id: "unlockVault")
                    }
                    
                    actionRow(
                        icon: "plus.square.on.square",
                        title: "Create New Vault",
                        detail: "Create a new encrypted vault file and start importing images"
                    ) {
                        openWindow(id: "createVault")
                    }
                }
                .padding(.top, 16)
                .frame(width: 460)
            }
            
            Spacer()
            Spacer()
            
            // Status message if needed
            if store.isBusy || !store.statusMessage.isEmpty {
                statusText
                    .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if !hasSeenWelcomeToNaiVault {
                openWindow(id: "welcome")
                hasSeenWelcomeToNaiVault = true
            }
        }
    }

    @ViewBuilder
    private var statusText: some View {
        if store.isBusy {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Working...")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        } else if !store.statusMessage.isEmpty {
            Text(store.statusMessage)
                .font(.footnote)
                .foregroundStyle(store.statusMessage.contains("failed") ? .red : .secondary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    private func actionRow(icon: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.blue)
                    .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
            .padding(14)
        }
        .buttonStyle(.plain)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

#Preview {
    SplashView(store: VaultStore())
}
