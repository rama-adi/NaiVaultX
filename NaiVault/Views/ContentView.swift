//
//  ContentView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(VaultStore.self) private var store

    var body: some View {
        NavigationStack {
            HomeView(store: store)
        }
    }
}

#Preview {
    ContentView()
        .environment(VaultStore())
}
