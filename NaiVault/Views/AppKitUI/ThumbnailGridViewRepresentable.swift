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
    let onThumbnailSelected: (NaiVaultThumbnail) -> Void
    let onCopyRequested: (String) -> Void
    let onDeleteRequested: (String) -> Void
    
    func makeNSView(context: Context) -> ThumbnailGridView {
        let gridView = ThumbnailGridView(frame: .zero)
        gridView.onThumbnailSelected = onThumbnailSelected
        gridView.onCopyRequested = onCopyRequested
        gridView.onDeleteRequested = onDeleteRequested
        return gridView
    }
    
    func updateNSView(_ nsView: ThumbnailGridView, context: Context) {
        nsView.updateThumbnails(thumbnails)
        nsView.onThumbnailSelected = onThumbnailSelected
        nsView.onCopyRequested = onCopyRequested
        nsView.onDeleteRequested = onDeleteRequested
    }
}
