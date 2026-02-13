//
//  ThumbnailGridViewRepresentable.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import SwiftUI

/// SwiftUI wrapper for the AppKit ThumbnailGridView.
struct ThumbnailGridViewRepresentable: NSViewRepresentable {
    let thumbnails: [NaiVaultThumbnail]
    let categories: [NaiVaultCategory]
    let onThumbnailSelected: (NaiVaultThumbnail) -> Void
    let onCopyRequested: (String) -> Void
    let onDeleteRequested: (String) -> Void
    let onAssignCategoryRequested: (String, String) -> Void
    
    func makeNSView(context: Context) -> ThumbnailGridView {
        let gridView = ThumbnailGridView(frame: .zero)
        gridView.onThumbnailSelected = onThumbnailSelected
        gridView.onCopyRequested = onCopyRequested
        gridView.onDeleteRequested = onDeleteRequested
        gridView.onAssignCategoryRequested = onAssignCategoryRequested
        gridView.availableCategories = categories
        return gridView
    }
    
    func updateNSView(_ nsView: ThumbnailGridView, context: Context) {
        nsView.updateThumbnails(thumbnails)
        nsView.onThumbnailSelected = onThumbnailSelected
        nsView.onCopyRequested = onCopyRequested
        nsView.onDeleteRequested = onDeleteRequested
        nsView.onAssignCategoryRequested = onAssignCategoryRequested
        nsView.availableCategories = categories
    }
}
