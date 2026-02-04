//
//  CategoriesView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct CategoriesView: View {
    @Bindable var store: VaultStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                GroupBox("Add Category") {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Category title", text: $store.categoryTitle)
                        Button("Add Category", action: store.addCategory)
                            .buttonStyle(.borderedProminent)
                            .disabled(store.isBusy || !store.isVaultOpen || store.categoryTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        if !store.lastCategoryID.isEmpty {
                            Text("Last Category ID: \(store.lastCategoryID)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                GroupBox("Status") {
                    Text(store.statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
        .navigationTitle("Categories")
    }
}
