//
//  ContentView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import Observation
import SwiftUI

struct ContentView: View {
    @Environment(VaultStore.self) private var store

    var body: some View {
        Group {
            if store.isVaultOpen {
                // Show main home view with sidebar when vault is open
                HomeView(store: store)
            } else {
                // Show splash screen when vault is not open
                NavigationStack {
                    SplashView(store: store)
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(VaultStore.previewLocked())
}

#Preview("Unlocked Empty") {
    ContentView()
        .environment(VaultStore.previewUnlockedEmpty())
}
