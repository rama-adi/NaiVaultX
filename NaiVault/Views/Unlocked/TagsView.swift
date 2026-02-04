//
//  TagsView.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//

import SwiftUI

struct TagsView: View {
    @Bindable var store: VaultStore
    @State private var searchText = ""
    
    var filteredCaptions: [NaiVaultCaption] {
        if searchText.isEmpty {
            return store.captions
        }
        return store.captions.filter { caption in
            caption.text.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header section
                VStack(spacing: 8) {
                    Image(systemName: "tag.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.blue)
                    
                    Text("Tags")
                        .font(.title.bold())
                    
                    Text("Browse all tags (captions) in your vault")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 20)
                
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search tags...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                
                // Tags count
                if !filteredCaptions.isEmpty {
                    HStack {
                        Text("\(filteredCaptions.count) tag\(filteredCaptions.count == 1 ? "" : "s")")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                }
                
                // Tags grouped by type
                if filteredCaptions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: searchText.isEmpty ? "tag.slash" : "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        
                        Text(searchText.isEmpty ? "No tags yet" : "No tags found")
                            .font(.headline)
                        
                        Text(searchText.isEmpty ? "Tags will appear here as you add images to your vault" : "Try a different search term")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(40)
                } else {
                    let groupedByType = Dictionary(grouping: filteredCaptions) { $0.captionType }
                    
                    ForEach(groupedByType.keys.sorted(), id: \.self) { captionType in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label(captionTypeName(captionType), systemImage: captionTypeIcon(captionType))
                                    .font(.headline)
                                Spacer()
                                Text("\(groupedByType[captionType]?.count ?? 0)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Divider()
                            
                            FlowLayout(spacing: 8) {
                                ForEach(groupedByType[captionType] ?? [], id: \.id) { caption in
                                    TagChip(text: caption.text, type: captionType)
                                }
                            }
                        }
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                
                Spacer()
            }
            .padding(24)
        }
        .navigationTitle("Tags")
    }
    
    private func captionTypeName(_ type: String) -> String {
        switch type {
        case "generic":
            return "Generic Tags"
        case "chara":
            return "Character Tags"
        default:
            return type.capitalized + " Tags"
        }
    }
    
    private func captionTypeIcon(_ type: String) -> String {
        switch type {
        case "generic":
            return "tag"
        case "chara":
            return "person.text.rectangle"
        default:
            return "tag.fill"
        }
    }
}

struct TagChip: View {
    let text: String
    let type: String
    
    var body: some View {
        Text(text)
            .font(.callout)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(backgroundColor, in: Capsule())
            .foregroundStyle(foregroundColor)
    }
    
    private var backgroundColor: Color {
        switch type {
        case "generic":
            return .blue.opacity(0.2)
        case "chara":
            return .purple.opacity(0.2)
        default:
            return .gray.opacity(0.2)
        }
    }
    
    private var foregroundColor: Color {
        switch type {
        case "generic":
            return .blue
        case "chara":
            return .purple
        default:
            return .primary
        }
    }
}

// FlowLayout for wrapping tags
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x, y: bounds.minY + result.positions[index].y), proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var lineHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += lineHeight + spacing
                    lineHeight = 0
                }
                
                positions.append(CGPoint(x: x, y: y))
                lineHeight = max(lineHeight, size.height)
                x += size.width + spacing
            }
            
            self.size = CGSize(width: maxWidth, height: y + lineHeight)
        }
    }
}

#Preview {
    NavigationStack {
        TagsView(store: VaultStore())
    }
}
