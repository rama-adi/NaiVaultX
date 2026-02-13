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
    private var selectedThumbnailID: String?
    private var keyEventMonitor: Any?
    var availableCategories: [NaiVaultCategory] = []
    
    var onThumbnailSelected: ((NaiVaultThumbnail) -> Void)?
    var onCopyRequested: ((String) -> Void)?
    var onDeleteRequested: ((String) -> Void)?
    var onAssignCategoryRequested: ((String, String) -> Void)?
    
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
        // Keep document width pinned to the visible clip width so rows left-align
        // consistently even when there are only a few items.
        collectionView.autoresizingMask = [.width]
        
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
        setupKeyboardHandling()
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
    
    private func setupKeyboardHandling() {
        keyEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            guard event.modifierFlags.contains(.command) else {
                return event
            }
            guard let responder = self.window?.firstResponder else {
                return event
            }
            
            let isResponderInGrid: Bool
            if let responderView = responder as? NSView {
                isResponderInGrid = responderView.isDescendant(of: self)
            } else {
                isResponderInGrid = responder === self
            }
            
            guard isResponderInGrid else { return event }
            switch event.keyCode {
            case 8: // Cmd+C
                self.copySelectedThumbnail()
                return nil
            case 51: // Cmd+Delete
                self.deleteSelectedThumbnail()
                return nil
            default:
                return event
            }
        }
    }
    
    // MARK: - Public Methods
    
    /// Updates the grid with new thumbnails sorted by creation date (newest first).
    func updateThumbnails(_ newThumbnails: [NaiVaultThumbnail]) {
        // Sort by created_at descending (newest first)
        let sorted = newThumbnails.sorted { $0.createdAt > $1.createdAt }
        let idsChanged = sorted.count != thumbnails.count || zip(sorted, thumbnails).contains { $0.id != $1.id }
        self.thumbnails = sorted

        guard idsChanged else {
            // IDs are stable but category assignments can change; refresh item menus/checkmarks.
            collectionView.reloadData()
            restoreSelectionIfPossible()
            return
        }

        // Ensure size is up to date before reload so item sizing uses current width.
        syncCollectionViewWidthToClipView()
        collectionView.reloadData()
        restoreSelectionIfPossible()
    }
    
    override func layout() {
        super.layout()
        syncCollectionViewWidthToClipView()
        updateItemSize()
    }

    private func syncCollectionViewWidthToClipView() {
        let clipBounds = scrollView.contentView.bounds
        let targetSize = NSSize(
            width: max(clipBounds.width, 0),
            height: max(collectionView.frame.height, clipBounds.height)
        )
        if collectionView.frame.size != targetSize {
            collectionView.setFrameSize(targetSize)
            collectionView.collectionViewLayout?.invalidateLayout()
        }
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

    private func restoreSelectionIfPossible() {
        guard let selectedThumbnailID,
              let index = thumbnails.firstIndex(where: { $0.id == selectedThumbnailID }) else {
            collectionView.deselectAll(nil)
            return
        }

        collectionView.selectItems(at: [IndexPath(item: index, section: 0)], scrollPosition: [])
    }
    
    private func selectThumbnail(at index: Int) {
        guard thumbnails.indices.contains(index) else { return }
        let thumbnail = thumbnails[index]
        selectedThumbnailID = thumbnail.id
        collectionView.selectItems(at: [IndexPath(item: index, section: 0)], scrollPosition: [])
        onThumbnailSelected?(thumbnail)
    }
    
    private func copySelectedThumbnail() {
        guard let selectedThumbnailID else { return }
        onCopyRequested?(selectedThumbnailID)
    }
    
    private func deleteSelectedThumbnail() {
        guard let selectedThumbnailID else { return }
        onDeleteRequested?(selectedThumbnailID)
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
        item.onRequestSelection = { [weak self] in
            self?.selectThumbnail(at: indexPath.item)
        }
        item.onCopyRequested = { [weak self] in
            self?.onCopyRequested?(thumbnail.id)
        }
        item.onDeleteRequested = { [weak self] in
            self?.onDeleteRequested?(thumbnail.id)
        }
        item.availableCategories = availableCategories
        item.onAssignCategoryRequested = { [weak self] categoryID in
            self?.onAssignCategoryRequested?(thumbnail.id, categoryID)
        }
        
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
        selectThumbnail(at: indexPath.item)
    }
}

// MARK: - Collection View Item

class ThumbnailGridItem: NSCollectionViewItem {
    static let identifier = NSUserInterfaceItemIdentifier("ThumbnailGridItem")
    
    private let thumbnailImageView = NSImageView()
    private let overlayView = NSView()
    private let captionLabel = NSTextField()
    var onRequestSelection: (() -> Void)?
    var onCopyRequested: (() -> Void)?
    var onDeleteRequested: (() -> Void)?
    var onAssignCategoryRequested: ((String) -> Void)?
    var availableCategories: [NaiVaultCategory] = []
    var assignedCategoryIDs: Set<String> = []
    
    private func buildContextMenu() -> NSMenu {
        let menu = NSMenu(title: "Thumbnail Menu")
        let copyItem = NSMenuItem(title: "Copy", action: #selector(copyFromContextMenu), keyEquivalent: "c")
        copyItem.target = self
        copyItem.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: "Copy")
        menu.addItem(copyItem)
        
        let addItem = NSMenuItem(title: "Add to Category", action: nil, keyEquivalent: "")
        addItem.image = NSImage(systemSymbolName: "folder.badge.plus", accessibilityDescription: "Add to Category")
        let submenu = NSMenu(title: "Add to Category")
        if availableCategories.isEmpty {
            let noneItem = NSMenuItem(title: "No Categories", action: nil, keyEquivalent: "")
            noneItem.isEnabled = false
            submenu.addItem(noneItem)
        } else {
            for category in availableCategories.sorted(by: { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }) {
                let item = NSMenuItem(title: category.title, action: #selector(assignCategoryFromContextMenu(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = category.id
                item.state = assignedCategoryIDs.contains(category.id) ? .on : .off
                submenu.addItem(item)
            }
        }
        addItem.submenu = submenu
        menu.addItem(addItem)
        
        menu.addItem(.separator())
        let deleteItem = NSMenuItem(title: "Delete", action: #selector(deleteFromContextMenu), keyEquivalent: "\u{8}")
        deleteItem.keyEquivalentModifierMask = [.command]
        deleteItem.target = self
        deleteItem.image = NSImage(systemSymbolName: "trash", accessibilityDescription: "Delete")
        menu.addItem(deleteItem)
        return menu
    }
    
    override func loadView() {
        let itemView = ThumbnailGridItemView()
        itemView.onRequestSelection = { [weak self] in
            self?.onRequestSelection?()
        }
        itemView.contextMenuProvider = { [weak self] in
            self?.buildContextMenu()
        }
        view = itemView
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
        
        view.menu = buildContextMenu()
    }
    
    func configure(with thumbnail: NaiVaultThumbnail) {
        assignedCategoryIDs = Set(thumbnail.categories.map(\.id))
        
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
    
    @objc private func copyFromContextMenu() {
        onCopyRequested?()
    }
    
    @objc private func deleteFromContextMenu() {
        onDeleteRequested?()
    }
    
    @objc private func assignCategoryFromContextMenu(_ sender: NSMenuItem) {
        guard let categoryID = sender.representedObject as? String else { return }
        onAssignCategoryRequested?(categoryID)
    }
}

private final class ThumbnailGridItemView: NSView {
    var onRequestSelection: (() -> Void)?
    var contextMenuProvider: (() -> NSMenu?)?
    
    override func menu(for event: NSEvent) -> NSMenu? {
        onRequestSelection?()
        return contextMenuProvider?()
    }
}
