//
//  CategoryGalleryView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import SwiftUI

/// View for displaying images in a specific category
struct CategoryGalleryView: View {
    let category: NaiVaultCategory
    let store: VaultStore
    
    var body: some View {
        ImageGalleryView(store: store, categoryID: category.id, refreshToken: 0)
            .navigationTitle(category.title)
    }
}

#Preview {
    NavigationStack {
        CategoryGalleryView(
            category: NaiVaultCategory(id: "test", title: "Test Category"),
            store: VaultStore()
        )
    }
}
