import AppKit

final class FullImageRuntimeCache {
    static let shared = FullImageRuntimeCache()

    enum MetadataLookup {
        case missing
        case parsed(NovelAICommentMetadata?)
    }

    private let imageCache = NSCache<NSString, NSImage>()
    private let metadataCache = NSCache<NSString, MetadataBox>()

    private init() {
        // Keep memory bounded for smooth navigation on long sessions.
        imageCache.countLimit = 24
        imageCache.totalCostLimit = 256 * 1024 * 1024
        metadataCache.countLimit = 256
    }

    func image(for imageID: String) -> NSImage? {
        imageCache.object(forKey: imageID as NSString)
    }

    func setImage(_ image: NSImage, for imageID: String, byteCount: Int) {
        imageCache.setObject(image, forKey: imageID as NSString, cost: max(1, byteCount))
    }
    
    func removeImage(for imageID: String) {
        imageCache.removeObject(forKey: imageID as NSString)
    }

    func metadata(for imageID: String) -> MetadataLookup {
        guard let box = metadataCache.object(forKey: imageID as NSString) else {
            return .missing
        }
        return .parsed(box.metadata)
    }

    func setMetadata(_ metadata: NovelAICommentMetadata?, for imageID: String) {
        metadataCache.setObject(MetadataBox(metadata: metadata), forKey: imageID as NSString)
    }
    
    func removeMetadata(for imageID: String) {
        metadataCache.removeObject(forKey: imageID as NSString)
    }
    
    func removeAll(for imageID: String) {
        removeImage(for: imageID)
        removeMetadata(for: imageID)
    }
}

private final class MetadataBox: NSObject {
    let metadata: NovelAICommentMetadata?

    init(metadata: NovelAICommentMetadata?) {
        self.metadata = metadata
    }
}
