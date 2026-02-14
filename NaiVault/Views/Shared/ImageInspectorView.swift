import SwiftUI

struct ImageInspectorView: View {
    let thumbnail: NaiVaultThumbnail?
    let allCategories: [NaiVaultCategory]
    let metadata: NovelAICommentMetadata?
    let assigningCategoryIDs: Set<String>
    let onAssignCategory: (String) -> Void

    private var assignedCategoryIDs: Set<String> {
        Set(thumbnail?.categories.map(\.id) ?? [])
    }

    private var unassignedCategories: [NaiVaultCategory] {
        allCategories.filter { !assignedCategoryIDs.contains($0.id) }
    }

    private var genericCaptionTags: [String] {
        let tags = thumbnail?.captions
            .filter { $0.captionType == "generic" }
            .map(\.text) ?? []
        return tags.isEmpty ? splitCaptionTokens(thumbnail?.baseCaption ?? "") : tags
    }

    private var charaCaptionTags: [String] {
        thumbnail?.captions
            .filter { $0.captionType == "chara" }
            .map(\.text) ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let thumbnail {
                    infoSection(thumbnail)
                    captionSection(thumbnail)
                    categorySection(thumbnail)
                    metadataSection
                } else {
                    ContentUnavailableView(
                        "No image selected",
                        systemImage: "sidebar.trailing",
                        description: Text("Select an image to inspect tags, categories, and metadata.")
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .frame(minWidth: 300)
    }

    @ViewBuilder
    private func infoSection(_ thumbnail: NaiVaultThumbnail) -> some View {
        GroupBox("Info") {
            VStack(alignment: .leading, spacing: 6) {
                if thumbnail.createdAt > 0 {
                    let createdDate = Date(timeIntervalSince1970: TimeInterval(thumbnail.createdAt))
                    metadataRow(
                        label: "Created",
                        value: createdDate.formatted(date: .abbreviated, time: .shortened)
                    )
                    Text(createdDate, style: .relative)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Created")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("Unknown")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func captionSection(_ thumbnail: NaiVaultThumbnail) -> some View {
        GroupBox("Captions (Tags)") {
            VStack(alignment: .leading, spacing: 8) {
                if genericCaptionTags.isEmpty && charaCaptionTags.isEmpty {
                    Text("No caption")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if !genericCaptionTags.isEmpty {
                    Text("Generic")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    FlowLayout(spacing: 6) {
                        ForEach(genericCaptionTags, id: \.self) { tag in
                            TagChip(text: tag)
                        }
                    }
                }

                if !charaCaptionTags.isEmpty {
                    Text("Character")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    FlowLayout(spacing: 6) {
                        ForEach(charaCaptionTags, id: \.self) { tag in
                            TagChip(text: tag)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func categorySection(_ thumbnail: NaiVaultThumbnail) -> some View {
        GroupBox("Categories") {
            VStack(alignment: .leading, spacing: 10) {
                if thumbnail.categories.isEmpty {
                    Text("No assigned categories")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(thumbnail.categories, id: \.id) { category in
                        Text(category.title)
                            .font(.subheadline)
                    }
                }

                Divider()

                if unassignedCategories.isEmpty {
                    Text("All categories are assigned")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Assign category")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)

                    ForEach(unassignedCategories, id: \.id) { category in
                        Button {
                            onAssignCategory(category.id)
                        } label: {
                            HStack {
                                Text(category.title)
                                Spacer()
                                if assigningCategoryIDs.contains(category.id) {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "plus.circle")
                                }
                            }
                        }
                        .buttonStyle(.borderless)
                        .disabled(assigningCategoryIDs.contains(category.id))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var metadataSection: some View {
        GroupBox("NovelAI Comment") {
            VStack(alignment: .leading, spacing: 8) {
                if let metadata {
                    if let prompt = metadata.prompt, !prompt.isEmpty {
                        metadataRow(label: "Prompt", value: prompt)
                    }
                    if let uc = metadata.uc, !uc.isEmpty {
                        metadataRow(label: "Negative", value: uc)
                    }
                } else if metadata == nil {
                    Text("No NovelAI comment metadata found")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func metadataRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline)
                .textSelection(.enabled)
        }
    }

    private func splitCaptionTokens(_ text: String) -> [String] {
        text
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

private struct TagChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.quaternary, in: Capsule())
    }
}
