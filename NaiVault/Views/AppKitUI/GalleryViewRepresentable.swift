//
//  GalleryViewRepresentable.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import SwiftUI

/// SwiftUI wrapper for the AppKit GalleryView.
struct GalleryViewRepresentable: NSViewRepresentable {
    let thumbnails: [NaiVaultThumbnail]
    let categories: [NaiVaultCategory]
    let onThumbnailSelected: (String) -> Void
    let onLoadFullImage: (String) -> Void
    let onCopyRequested: (String) -> Void
    let onDeleteRequested: (String) -> Void
    let onAssignCategoryRequested: (String, String) -> Void
    let fullSizeImage: NSImage?
    let fullSizeImageID: String?
    let isLoadingFullImage: Bool
    
    func makeNSView(context: Context) -> GalleryView {
        let galleryView = GalleryView(frame: .zero)
        galleryView.onThumbnailSelected = onThumbnailSelected
        galleryView.onLoadFullImage = onLoadFullImage
        galleryView.onCopyRequested = onCopyRequested
        galleryView.onDeleteRequested = onDeleteRequested
        galleryView.onAssignCategoryRequested = onAssignCategoryRequested
        galleryView.availableCategories = categories
        return galleryView
    }
    
    func updateNSView(_ nsView: GalleryView, context: Context) {
        nsView.updateThumbnails(thumbnails)
        nsView.onThumbnailSelected = onThumbnailSelected
        nsView.onLoadFullImage = onLoadFullImage
        nsView.onCopyRequested = onCopyRequested
        nsView.onDeleteRequested = onDeleteRequested
        nsView.onAssignCategoryRequested = onAssignCategoryRequested
        nsView.availableCategories = categories
        
        if isLoadingFullImage {
            nsView.showLoading()
        } else if let image = fullSizeImage, let imageID = fullSizeImageID {
            nsView.setFullSizeImage(image, imageID: imageID)
        }
    }
}
