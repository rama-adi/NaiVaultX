//
//  GalleryView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 05/02/26.
//

import AppKit
import Foundation

/// AppKit-based gallery view with large image display and horizontal thumbnail strip at bottom.
/// Supports keyboard navigation with arrow keys.
class GalleryView: NSView {
    // MARK: - Properties
    
    private let mainImageView: NSImageView
    private let mainScrollView: NSScrollView
    private let thumbnailScrollView: NSScrollView
    private let thumbnailStackView: NSStackView
    private let loadingIndicator: NSProgressIndicator
    
    private var thumbnails: [NaiVaultThumbnail] = []
    private var thumbnailButtons: [ThumbnailButton] = []
    private var currentIndex: Int = 0
    private var loadedImageID: String?
    private var keyEventMonitor: Any?
    var availableCategories: [NaiVaultCategory] = [] {
        didSet {
            rebuildContextMenus()
            for button in thumbnailButtons {
                button.availableCategories = availableCategories
            }
        }
    }
    
    var onThumbnailIndexChanged: ((Int) -> Void)?
    var onThumbnailSelected: ((String) -> Void)?
    var onLoadFullImage: ((String) -> Void)?
    var onCopyRequested: ((String) -> Void)?
    var onDeleteRequested: ((String) -> Void)?
    var onAssignCategoryRequested: ((String, String) -> Void)?
    
    // MARK: - Initialization
    
    override init(frame frameRect: NSRect) {
        // Create main image view
        mainImageView = NSImageView(frame: .zero)
        mainImageView.imageScaling = .scaleProportionallyUpOrDown
        mainImageView.imageAlignment = .alignCenter
        
        // Create main scroll view
        mainScrollView = NSScrollView(frame: .zero)
        mainScrollView.documentView = mainImageView
        mainScrollView.hasVerticalScroller = false
        mainScrollView.hasHorizontalScroller = false
        mainScrollView.autohidesScrollers = true
        mainScrollView.translatesAutoresizingMaskIntoConstraints = false
        mainScrollView.drawsBackground = true
        mainScrollView.backgroundColor = .black
        
        // Create loading indicator
        loadingIndicator = NSProgressIndicator(frame: .zero)
        loadingIndicator.style = .spinning
        loadingIndicator.controlSize = .large
        loadingIndicator.isHidden = true
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        
        // Create thumbnail stack view
        thumbnailStackView = NSStackView(frame: .zero)
        thumbnailStackView.orientation = .horizontal
        thumbnailStackView.spacing = 8
        thumbnailStackView.alignment = .centerY
        thumbnailStackView.distribution = .fillEqually
        thumbnailStackView.translatesAutoresizingMaskIntoConstraints = false
        
        // Create thumbnail scroll view
        thumbnailScrollView = NSScrollView(frame: .zero)
        thumbnailScrollView.documentView = thumbnailStackView
        thumbnailScrollView.hasVerticalScroller = false
        thumbnailScrollView.hasHorizontalScroller = true
        thumbnailScrollView.autohidesScrollers = true
        thumbnailScrollView.borderType = .lineBorder
        thumbnailScrollView.translatesAutoresizingMaskIntoConstraints = false
        
        super.init(frame: frameRect)
        
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        
        addSubview(mainScrollView)
        addSubview(loadingIndicator)
        addSubview(thumbnailScrollView)
        
        setupConstraints()
        setupContextMenus()
        setupKeyboardHandling()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupConstraints() {
        NSLayoutConstraint.activate([
            // Main scroll view
            mainScrollView.topAnchor.constraint(equalTo: topAnchor),
            mainScrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            mainScrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            mainScrollView.bottomAnchor.constraint(equalTo: thumbnailScrollView.topAnchor),
            
            // Loading indicator (centered)
            loadingIndicator.centerXAnchor.constraint(equalTo: centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: mainScrollView.centerYAnchor),
            
            // Thumbnail scroll view
            thumbnailScrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            thumbnailScrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            thumbnailScrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            thumbnailScrollView.heightAnchor.constraint(equalToConstant: 120)
        ])
    }
    
    private func setupContextMenus() {
        rebuildContextMenus()
    }
    
    private func rebuildContextMenus() {
        let menu = buildMainImageContextMenu()
        mainImageView.menu = menu
        mainScrollView.contentView.menu = menu
    }
    
    private func buildMainImageContextMenu() -> NSMenu {
        let assignedCategoryIDs = currentAssignedCategoryIDs()
        let menu = NSMenu(title: "Image Menu")
        let copyItem = NSMenuItem(title: "Copy", action: #selector(copyFromMainImageContextMenu), keyEquivalent: "c")
        copyItem.target = self
        copyItem.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: "Copy")
        menu.addItem(copyItem)
        
        menu.addItem(
            makeAddToCategoryItem(
                action: #selector(assignCategoryFromMainImageMenu(_:)),
                assignedCategoryIDs: assignedCategoryIDs
            )
        )
        menu.addItem(.separator())
        
        let deleteItem = NSMenuItem(title: "Delete", action: #selector(deleteFromMainImageContextMenu), keyEquivalent: "\u{8}")
        deleteItem.keyEquivalentModifierMask = [.command]
        deleteItem.target = self
        deleteItem.image = NSImage(systemSymbolName: "trash", accessibilityDescription: "Delete")
        menu.addItem(deleteItem)
        return menu
    }
    
    private func currentAssignedCategoryIDs() -> Set<String> {
        guard thumbnails.indices.contains(currentIndex) else { return [] }
        return Set(thumbnails[currentIndex].categories.map(\.id))
    }
    
    private func makeAddToCategoryItem(action: Selector, assignedCategoryIDs: Set<String>) -> NSMenuItem {
        let addItem = NSMenuItem(title: "Add to Category", action: nil, keyEquivalent: "")
        addItem.image = NSImage(systemSymbolName: "folder.badge.plus", accessibilityDescription: "Add to Category")
        
        let submenu = NSMenu(title: "Add to Category")
        if availableCategories.isEmpty {
            let noneItem = NSMenuItem(title: "No Categories", action: nil, keyEquivalent: "")
            noneItem.isEnabled = false
            submenu.addItem(noneItem)
        } else {
            for category in availableCategories.sorted(by: { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }) {
                let item = NSMenuItem(title: category.title, action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = category.id
                item.state = assignedCategoryIDs.contains(category.id) ? .on : .off
                submenu.addItem(item)
            }
        }
        addItem.submenu = submenu
        return addItem
    }
    
    private func setupKeyboardHandling() {
        // Add local monitor for key events
        keyEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isKeyboardFocusInGallery else {
                return event
            }
            
            switch event.keyCode {
            case 123: // Left arrow
                self.navigateToPrevious()
                return nil
            case 124: // Right arrow
                self.navigateToNext()
                return nil
            case 8 where event.modifierFlags.contains(.command): // Cmd+C
                self.copyCurrentSelection()
                return nil
            case 51 where event.modifierFlags.contains(.command): // Cmd+Delete
                self.deleteCurrentSelection()
                return nil
            default:
                return event
            }
        }
    }
    
    private var isKeyboardFocusInGallery: Bool {
        guard let responder = window?.firstResponder else { return false }
        if responder === self { return true }
        guard let responderView = responder as? NSView else { return false }
        return responderView.isDescendant(of: self)
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func becomeFirstResponder() -> Bool {
        return true
    }
    
    override func layout() {
        super.layout()
        // Update image view frame on layout changes
        if mainImageView.image != nil {
            mainImageView.frame = mainScrollView.contentView.bounds
        }
    }
    
    // MARK: - Public Methods
    
    func updateThumbnails(_ newThumbnails: [NaiVaultThumbnail]) {
        // The caller controls ordering (filters/sort). Do not re-sort here, or UI sort won't apply.
        let newOrdered = newThumbnails
        let previouslySelectedID: String? = {
            guard thumbnails.indices.contains(currentIndex) else { return nil }
            return thumbnails[currentIndex].id
        }()
        
        // Only rebuild if thumbnails actually changed
        let thumbnailsChanged = newOrdered.count != thumbnails.count ||
            zip(newOrdered, thumbnails).contains { $0.id != $1.id }

        self.thumbnails = newOrdered

        guard thumbnailsChanged else {
            // IDs are stable but metadata (like assigned categories) may have changed.
            for (index, button) in thumbnailButtons.enumerated() where newOrdered.indices.contains(index) {
                button.assignedCategoryIDs = Set(newOrdered[index].categories.map(\.id))
            }
            rebuildContextMenus()
            return
        }
        
        rebuildThumbnailStrip()

        // Preserve selection across resort/filter changes when possible.
        if let previouslySelectedID,
           let newIndex = thumbnails.firstIndex(where: { $0.id == previouslySelectedID }) {
            selectThumbnail(at: newIndex)
        } else if !thumbnails.isEmpty && loadedImageID == nil {
            // Only auto-select first thumbnail on initial load
            selectThumbnail(at: 0)
        } else if thumbnails.isEmpty {
            currentIndex = 0
        } else {
            currentIndex = min(currentIndex, thumbnails.count - 1)
        }
    }
    
    func setFullSizeImage(_ image: NSImage?, imageID: String) {
        // Only update if this is a new image
        guard loadedImageID != imageID else { return }
        loadedImageID = imageID
        
        loadingIndicator.stopAnimation(nil)
        loadingIndicator.isHidden = true
        mainImageView.image = image
        
        // Make image view fill the scroll view so scaling works properly
        if image != nil {
            mainImageView.frame = mainScrollView.contentView.bounds
        }
    }
    
    func showLoading() {
        loadingIndicator.isHidden = false
        loadingIndicator.startAnimation(nil)
    }
    
    private func rebuildThumbnailStrip() {
        // Remove old buttons
        thumbnailStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        thumbnailButtons.removeAll()
        
        // Create new buttons
        for (index, thumbnail) in thumbnails.enumerated() {
            let button = ThumbnailButton(thumbnail: thumbnail, index: index)
            button.target = self
            button.action = #selector(thumbnailClicked(_:))
            button.onCopyRequested = { [weak self] in
                guard let self else { return }
                self.selectThumbnail(at: index)
                self.copyCurrentSelection()
            }
            button.onDeleteRequested = { [weak self] in
                guard let self else { return }
                self.selectThumbnail(at: index)
                self.deleteCurrentSelection()
            }
            button.onAssignCategoryRequested = { [weak self] categoryID in
                guard let self else { return }
                self.selectThumbnail(at: index)
                self.assignCurrentSelectionToCategory(categoryID)
            }
            button.availableCategories = availableCategories
            button.assignedCategoryIDs = Set(thumbnail.categories.map(\.id))
            button.translatesAutoresizingMaskIntoConstraints = false
            
            NSLayoutConstraint.activate([
                button.widthAnchor.constraint(equalToConstant: 100),
                button.heightAnchor.constraint(equalToConstant: 100)
            ])
            
            thumbnailStackView.addArrangedSubview(button)
            thumbnailButtons.append(button)
        }
    }
    
    @objc private func thumbnailClicked(_ sender: ThumbnailButton) {
        selectThumbnail(at: sender.index)
    }
    
    private func selectThumbnail(at index: Int) {
        guard index >= 0 && index < thumbnails.count else { return }
        
        currentIndex = index
        
        // Update button selection states
        for (i, button) in thumbnailButtons.enumerated() {
            button.isSelected = (i == index)
        }
        
        // Scroll to selected thumbnail
        if let selectedButton = thumbnailButtons[safe: index] {
            thumbnailScrollView.contentView.scrollToVisible(selectedButton.frame)
        }
        
        // Notify delegate
        onThumbnailIndexChanged?(index)
        rebuildContextMenus()
        
        let thumbnail = thumbnails[index]
        onThumbnailSelected?(thumbnail.id)

        // Request full-size image only if it's different from the currently loaded one
        if loadedImageID != thumbnail.id {
            showLoading()
            onLoadFullImage?(thumbnail.id)
        }
    }
    
    private func navigateToNext() {
        let nextIndex = min(currentIndex + 1, thumbnails.count - 1)
        if nextIndex != currentIndex {
            selectThumbnail(at: nextIndex)
        }
    }
    
    private func navigateToPrevious() {
        let prevIndex = max(currentIndex - 1, 0)
        if prevIndex != currentIndex {
            selectThumbnail(at: prevIndex)
        }
    }
    
    private func copyCurrentSelection() {
        guard thumbnails.indices.contains(currentIndex) else { return }
        onCopyRequested?(thumbnails[currentIndex].id)
    }
    
    private func deleteCurrentSelection() {
        guard thumbnails.indices.contains(currentIndex) else { return }
        onDeleteRequested?(thumbnails[currentIndex].id)
    }
    
    private func assignCurrentSelectionToCategory(_ categoryID: String) {
        guard thumbnails.indices.contains(currentIndex) else { return }
        onAssignCategoryRequested?(thumbnails[currentIndex].id, categoryID)
    }
    
    @objc private func copyFromMainImageContextMenu() {
        copyCurrentSelection()
    }
    
    @objc private func deleteFromMainImageContextMenu() {
        deleteCurrentSelection()
    }
    
    @objc private func assignCategoryFromMainImageMenu(_ sender: NSMenuItem) {
        guard let categoryID = sender.representedObject as? String else { return }
        assignCurrentSelectionToCategory(categoryID)
    }
}

// MARK: - Thumbnail Button

private class ThumbnailButton: NSButton {
    let index: Int
    private let thumbnailImageView: NSImageView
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
    
    var isSelected: Bool = false {
        didSet {
            layer?.borderWidth = isSelected ? 3 : 1
            layer?.borderColor = isSelected ? NSColor.controlAccentColor.cgColor : NSColor.separatorColor.cgColor
        }
    }
    
    init(thumbnail: NaiVaultThumbnail, index: Int) {
        self.index = index
        self.thumbnailImageView = NSImageView()
        
        super.init(frame: .zero)
        
        wantsLayer = true
        layer?.cornerRadius = 4
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.masksToBounds = true
        
        title = ""
        imagePosition = .imageOnly
        setButtonType(.momentaryChange)
        isBordered = false
        
        thumbnailImageView.imageScaling = .scaleProportionallyUpOrDown
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        
        if let nsImage = NSImage(data: thumbnail.thumbnailData) {
            thumbnailImageView.image = nsImage
        }
        
        addSubview(thumbnailImageView)
        menu = buildContextMenu()
        
        NSLayoutConstraint.activate([
            thumbnailImageView.topAnchor.constraint(equalTo: topAnchor),
            thumbnailImageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            thumbnailImageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            thumbnailImageView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func menu(for event: NSEvent) -> NSMenu? {
        if let action, let target {
            NSApp.sendAction(action, to: target, from: self)
        }
        let contextMenu = buildContextMenu()
        menu = contextMenu
        return contextMenu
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

// MARK: - Array Extension

private extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
