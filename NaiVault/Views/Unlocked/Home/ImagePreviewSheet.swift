import AppKit
import SwiftUI

struct ImagePreviewSheet: View {
    let importData: HomeViewModel.ImageImportData
    let store: VaultStore
    var onImageSaved: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false

    private var imageData: Data { importData.imageData }
    private var metadata: NovelAICommentMetadata? { importData.metadata }
    private var metadataJSON: String? { importData.metadataJSON }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    imagePreview
                    metadataSection
                }
                .padding()
            }
            .navigationTitle("Import Image")
            .toolbar(id: "image-preview-toolbar") {
                ToolbarItem(id: "cancel", placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }

                if #available(macOS 26, *) {
                    ToolbarSpacer(.flexible)
                }

                ToolbarItem(id: "save-to-vault", placement: .confirmationAction) {
                    Button(isSaving ? "Saving..." : "Save to Vault") {
                        Task { await save() }
                    }
                    .disabled(metadataJSON == nil || isSaving)
                }
            }
        }
    }

    private func save() async {
        guard let metadataJSON = metadataJSON else { return }

        isSaving = true

        do {
            guard let thumbnailData = ImageImportSupport.generatePNGThumbnail(from: imageData) else {
                print("ERROR: Failed to generate thumbnail")
                isSaving = false
                return
            }

            let input = NaiVaultImageInput(
                createdAt: importData.createdAt,
                metadataJSON: metadataJSON,
                imageType: "png",
                imageData: imageData,
                thumbnailData: thumbnailData
            )

            _ = try await store.insertImage(input)

            await MainActor.run {
                onImageSaved?()
                dismiss()
            }
        } catch {
            print("ERROR: Failed to save image: \(error.localizedDescription)")
            isSaving = false
        }
    }

    @ViewBuilder
    private var imagePreview: some View {
        if let nsImage = NSImage(data: imageData) {
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxHeight: 400)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var metadataSection: some View {
        if let metadata {
            MetadataContent(metadata: metadata)
        } else if metadataJSON != nil {
            MetadataNotice(title: "Raw Metadata", message: "Metadata found but could not be parsed as NovelAI format")
        } else {
            MetadataNotice(title: "No Metadata", message: "This image does not contain NovelAI metadata")
        }
    }
}

private struct MetadataContent: View {
    let metadata: NovelAICommentMetadata

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NovelAI Metadata")
                .font(.headline)

            if let prompt = metadata.prompt {
                MetadataRow(label: "Prompt", value: prompt)
            }
            if let uc = metadata.uc {
                MetadataRow(label: "Negative Prompt", value: uc)
            }

            HStack {
                if let seed = metadata.seed {
                    MetadataRow(label: "Seed", value: "\(seed)")
                }
                if let steps = metadata.steps {
                    MetadataRow(label: "Steps", value: "\(steps)")
                }
            }

            HStack {
                if let width = metadata.width {
                    MetadataRow(label: "Width", value: "\(width)")
                }
                if let height = metadata.height {
                    MetadataRow(label: "Height", value: "\(height)")
                }
            }

            if let sampler = metadata.sampler {
                MetadataRow(label: "Sampler", value: sampler)
            }

            if let scale = metadata.scale {
                MetadataRow(label: "CFG Scale", value: String(format: "%.1f", scale))
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct MetadataNotice: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct MetadataRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
