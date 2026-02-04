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
    
    var onThumbnailIndexChanged: ((Int) -> Void)?
    var onLoadFullImage: ((String) -> Void)?
    
    // MARK: - Initialization
    
    override init(frame frameRect: NSRect) {
        // Create main image view
        mainImageView = NSImageView(frame: .zero)
        mainImageView.imageScaling = .scaleProportionallyDown
        mainImageView.translatesAutoresizingMaskIntoConstraints = false
        
        // Create main scroll view
        mainScrollView = NSScrollView(frame: .zero)
        mainScrollView.documentView = mainImageView
        mainScrollView.hasVerticalScroller = true
        mainScrollView.hasHorizontalScroller = true
        mainScrollView.autohidesScrollers = true
        mainScrollView.translatesAutoresizingMaskIntoConstraints = false
        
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
    
    private func setupKeyboardHandling() {
        // Add local monitor for key events
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.window?.firstResponder == self else {
                return event
            }
            
            switch event.keyCode {
            case 123: // Left arrow
                self.navigateToPrevious()
                return nil
            case 124: // Right arrow
                self.navigateToNext()
                return nil
            default:
                return event
            }
        }
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func becomeFirstResponder() -> Bool {
        return true
    }
    
    // MARK: - Public Methods
    
    func updateThumbnails(_ newThumbnails: [NaiVaultThumbnail]) {
        self.thumbnails = newThumbnails.sorted { $0.createdAt > $1.createdAt }
        rebuildThumbnailStrip()
        
        if !thumbnails.isEmpty && currentIndex < thumbnails.count {
            selectThumbnail(at: currentIndex)
        }
    }
    
    func setFullSizeImage(_ image: NSImage?) {
        loadingIndicator.stopAnimation(nil)
        loadingIndicator.isHidden = true
        mainImageView.image = image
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
        
        // Request full-size image
        let thumbnail = thumbnails[index]
        showLoading()
        onLoadFullImage?(thumbnail.id)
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
}

// MARK: - Thumbnail Button

private class ThumbnailButton: NSButton {
    let index: Int
    private let thumbnailImageView: NSImageView
    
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
        
        isBordered = false
        
        thumbnailImageView.imageScaling = .scaleProportionallyUpOrDown
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        
        if let nsImage = NSImage(data: thumbnail.thumbnailData) {
            thumbnailImageView.image = nsImage
        }
        
        addSubview(thumbnailImageView)
        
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
}

// MARK: - Array Extension

private extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
