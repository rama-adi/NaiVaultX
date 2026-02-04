//
//  ThumbnailGridView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import AppKit
import Foundation

/// AppKit-based grid view for displaying image thumbnails with high performance.
/// Uses NSCollectionView with a flow layout similar to Photos app.
class ThumbnailGridView: NSView {
    // MARK: - Properties
    
    private let scrollView: NSScrollView
    private let collectionView: NSCollectionView
    private var thumbnails: [NaiVaultThumbnail] = []
    
    var onThumbnailSelected: ((NaiVaultThumbnail) -> Void)?
    
    // MARK: - Initialization
    
    override init(frame frameRect: NSRect) {
        // Create scroll view
        scrollView = NSScrollView(frame: frameRect)
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        
        // Create collection view
        collectionView = NSCollectionView(frame: .zero)
        collectionView.isSelectable = true
        collectionView.allowsMultipleSelection = false
        collectionView.backgroundColors = [.clear]
        
        // Configure flow layout
        let flowLayout = NSCollectionViewFlowLayout()
        flowLayout.minimumInteritemSpacing = 8
        flowLayout.minimumLineSpacing = 8
        flowLayout.sectionInset = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        collectionView.collectionViewLayout = flowLayout
        
        // Set up scroll view
        scrollView.documentView = collectionView
        
        super.init(frame: frameRect)
        
        addSubview(scrollView)
        
        // Register collection view item
        collectionView.register(
            ThumbnailGridItem.self,
            forItemWithIdentifier: ThumbnailGridItem.identifier
        )
        
        collectionView.dataSource = self
        collectionView.delegate = self
        
        setupConstraints()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupConstraints() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
    
    // MARK: - Public Methods
    
    /// Updates the grid with new thumbnails sorted by creation date (newest first).
    func updateThumbnails(_ newThumbnails: [NaiVaultThumbnail]) {
        // Sort by created_at descending (newest first)
        self.thumbnails = newThumbnails.sorted { $0.createdAt > $1.createdAt }
        collectionView.reloadData()
    }
    
    override func layout() {
        super.layout()
        updateItemSize()
    }
    
    private func updateItemSize() {
        guard let flowLayout = collectionView.collectionViewLayout as? NSCollectionViewFlowLayout else {
            return
        }
        
        let availableWidth = scrollView.contentView.bounds.width
        let insets = flowLayout.sectionInset
        let spacing = flowLayout.minimumInteritemSpacing
        
        // Calculate optimal item size for grid (similar to Photos app)
        // Aim for 3-5 columns depending on width
        let totalInsets = insets.left + insets.right
        let columns: CGFloat
        
        if availableWidth > 1200 {
            columns = 5
        } else if availableWidth > 900 {
            columns = 4
        } else {
            columns = 3
        }
        
        let totalSpacing = spacing * (columns - 1)
        let itemWidth = floor((availableWidth - totalInsets - totalSpacing) / columns)
        
        // Square items
        flowLayout.itemSize = NSSize(width: itemWidth, height: itemWidth)
    }
}

// MARK: - NSCollectionViewDataSource

extension ThumbnailGridView: NSCollectionViewDataSource {
    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        return thumbnails.count
    }
    
    func collectionView(
        _ collectionView: NSCollectionView,
        itemForRepresentedObjectAt indexPath: IndexPath
    ) -> NSCollectionViewItem {
        let item = collectionView.makeItem(
            withIdentifier: ThumbnailGridItem.identifier,
            for: indexPath
        ) as! ThumbnailGridItem
        
        let thumbnail = thumbnails[indexPath.item]
        item.configure(with: thumbnail)
        
        return item
    }
}

// MARK: - NSCollectionViewDelegate

extension ThumbnailGridView: NSCollectionViewDelegate {
    func collectionView(
        _ collectionView: NSCollectionView,
        didSelectItemsAt indexPaths: Set<IndexPath>
    ) {
        guard let indexPath = indexPaths.first else { return }
        let thumbnail = thumbnails[indexPath.item]
        onThumbnailSelected?(thumbnail)
    }
}

// MARK: - Collection View Item

class ThumbnailGridItem: NSCollectionViewItem {
    static let identifier = NSUserInterfaceItemIdentifier("ThumbnailGridItem")
    
    private let thumbnailImageView = NSImageView()
    private let overlayView = NSView()
    private let captionLabel = NSTextField()
    
    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.layer?.cornerRadius = 8
        view.layer?.masksToBounds = true
        
        // Configure image view
        thumbnailImageView.imageScaling = .scaleProportionallyUpOrDown
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(thumbnailImageView)
        
        // Configure overlay
        overlayView.wantsLayer = true
        overlayView.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.5).cgColor
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlayView)
        
        // Configure caption label
        captionLabel.isEditable = false
        captionLabel.isBordered = false
        captionLabel.drawsBackground = false
        captionLabel.textColor = .white
        captionLabel.font = .systemFont(ofSize: 11)
        captionLabel.lineBreakMode = .byTruncatingTail
        captionLabel.translatesAutoresizingMaskIntoConstraints = false
        overlayView.addSubview(captionLabel)
        
        NSLayoutConstraint.activate([
            thumbnailImageView.topAnchor.constraint(equalTo: view.topAnchor),
            thumbnailImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            thumbnailImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            thumbnailImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            overlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlayView.heightAnchor.constraint(equalToConstant: 32),
            
            captionLabel.leadingAnchor.constraint(equalTo: overlayView.leadingAnchor, constant: 8),
            captionLabel.trailingAnchor.constraint(equalTo: overlayView.trailingAnchor, constant: -8),
            captionLabel.centerYAnchor.constraint(equalTo: overlayView.centerYAnchor)
        ])
    }
    
    func configure(with thumbnail: NaiVaultThumbnail) {
        // Set thumbnail image
        if let nsImage = NSImage(data: thumbnail.thumbnailData) {
            thumbnailImageView.image = nsImage
        } else {
            thumbnailImageView.image = nil
        }
        
        // Set caption text (use base_caption or a truncated version)
        let caption = thumbnail.baseCaption.isEmpty ? "No caption" : thumbnail.baseCaption
        captionLabel.stringValue = caption
    }
    
    override var isSelected: Bool {
        didSet {
            view.layer?.borderWidth = isSelected ? 3 : 0
            view.layer?.borderColor = isSelected ? NSColor.controlAccentColor.cgColor : nil
        }
    }
}
