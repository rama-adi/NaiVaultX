//
//  NaiVaultApp.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

@main
struct NaiVaultApp: App {
    @State private var store = VaultStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
