import AppKit
import CoreImage
import ImageIO
import Foundation

enum ImageImportSupport {
    private static let exifDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return f
    }()

    static func extractCreationTimestamp(from url: URL) -> Int64? {
        // Prefer EXIF/TIFF timestamp if present, otherwise fall back to file system dates.
        if let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
           let ts = extractCreationTimestamp(from: imageSource) {
            return ts
        }

        // File creation date can be when the file was copied; modification date is a decent fallback.
        do {
            let values = try url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
            let date = values.creationDate ?? values.contentModificationDate
            return date.map { Int64($0.timeIntervalSince1970) }
        } catch {
            return nil
        }
    }

    static func extractCreationTimestamp(from imageData: Data) -> Int64? {
        guard let imageSource = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            return nil
        }
        return extractCreationTimestamp(from: imageSource)
    }

    private static func extractCreationTimestamp(from imageSource: CGImageSource) -> Int64? {
        guard let props = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] else {
            return nil
        }

        // EXIF DateTimeOriginal
        if let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any],
           let s = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String,
           let d = exifDateFormatter.date(from: s) {
            return Int64(d.timeIntervalSince1970)
        }

        // TIFF DateTime
        if let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any],
           let s = tiff[kCGImagePropertyTIFFDateTime as String] as? String,
           let d = exifDateFormatter.date(from: s) {
            return Int64(d.timeIntervalSince1970)
        }

        return nil
    }

    static func extractNovelAIMetadata(from url: URL) -> (NovelAICommentMetadata?, String?) {
        guard let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return (nil, nil)
        }

        return extractNovelAIMetadata(from: imageSource)
    }

    static func extractNovelAIMetadata(from imageData: Data) -> (NovelAICommentMetadata?, String?) {
        guard let imageSource = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            return (nil, nil)
        }

        return extractNovelAIMetadata(from: imageSource)
    }

    private static func extractNovelAIMetadata(from imageSource: CGImageSource) -> (NovelAICommentMetadata?, String?) {
        guard let imageProperties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] else {
            return (nil, nil)
        }

        var metadataJSON: String?
        var metadata: NovelAICommentMetadata?

        if let pngDict = imageProperties[kCGImagePropertyPNGDictionary as String] as? [String: Any] {
            if let comment = pngDict["Comment"] as? String {
                metadataJSON = comment
                metadata = try? NovelAICommentMetadata.parse(from: comment)
            } else if let description = pngDict[kCGImagePropertyPNGDescription as String] as? String {
                metadataJSON = description
                metadata = try? NovelAICommentMetadata.parse(from: description)
            }
        }

        return (metadata, metadataJSON)
    }

    static func generatePNGThumbnail(from imageData: Data, maxDimension: CGFloat = 300) -> Data? {
        guard let ciImage = CIImage(data: imageData) else { return nil }

        let imageSize = ciImage.extent.size
        let scale = min(maxDimension / max(imageSize.width, imageSize.height), 1.0)

        guard let filter = CIFilter(name: "CILanczosScaleTransform") else { return nil }
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(scale, forKey: kCIInputScaleKey)
        filter.setValue(1.0, forKey: kCIInputAspectRatioKey)

        guard let outputImage = filter.outputImage else { return nil }

        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else { return nil }

        let nsImage = NSImage(cgImage: cgImage, size: outputImage.extent.size)
        guard
            let tiffData = nsImage.tiffRepresentation,
            let bitmapImage = NSBitmapImageRep(data: tiffData)
        else {
            return nil
        }

        return bitmapImage.representation(using: .png, properties: [.compressionFactor: 0.7])
    }

    static func generateNSImageThumbnail(from imageData: Data, size: NSSize = NSSize(width: 60, height: 60)) -> NSImage? {
        guard let image = NSImage(data: imageData) else { return nil }

        let thumbnail = NSImage(size: size)
        thumbnail.lockFocus()
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: NSRect(origin: .zero, size: image.size),
            operation: .copy,
            fraction: 1.0
        )
        thumbnail.unlockFocus()
        return thumbnail
    }
}
