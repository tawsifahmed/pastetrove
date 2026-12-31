import AppKit
import QuickLookThumbnailing
import UniformTypeIdentifiers

/// Small caches so scrolling never hits the disk twice for the same icon, thumbnail or text.
enum Cache {
    private static var icons: [String: NSImage] = [:]
    private static var names: [String: String] = [:]
    /// Files with no thumbnail (not an image, too large, unreadable), so redraws never ask the disk again.
    private static var noThumbnail: Set<String> = []
    /// Decoded thumbnails, bounded by memory; the cost of each is its pixel size.
    private static let images: NSCache<NSString, NSImage> = make(cost: 150 * 1024 * 1024)
    private static let texts: NSCache<NSNumber, NSString> = make(count: 30)
    private static let sizes: NSCache<NSNumber, NSString> = make(count: 30)
    private static let fileIcons: NSCache<NSString, NSImage> = make(count: 300)

    private static func make<Key, Value>(count: Int = 0, cost: Int = 0) -> NSCache<Key, Value> {
        let cache = NSCache<Key, Value>()
        cache.countLimit = count
        cache.totalCostLimit = cost
        return cache
    }

    /// Another app's private or temporary folder. macOS blocks reading the first ("Data Access Blocked"),
    /// and files in either are often deleted soon after.
    static func isOtherAppData(_ path: String) -> Bool {
        let library = NSHomeDirectory() + "/Library/"
        return path.hasPrefix(library + "Containers/") || path.hasPrefix(library + "Group Containers/")
            || path.hasPrefix("/private/var/folders/") || path.hasPrefix("/var/folders/")
    }

    /// Places where even reading a file's details can ask for folder access (Desktop, Documents, Downloads,
    /// iCloud Drive), be blocked, or stall on a slow or missing disk. Lists only use the file type there.
    static func isProtected(_ path: String) -> Bool {
        let home = NSHomeDirectory()
        return isOtherAppData(path) || path.hasPrefix("/Volumes/")
            || ["/Desktop/", "/Documents/", "/Downloads/", "/Library/Mobile Documents/"].contains { path.hasPrefix(home + $0) }
    }

    static func fileIcon(_ path: String) -> NSImage {
        if let hit = fileIcons.object(forKey: path as NSString) { return hit }
        // The icon by type needs no disk access; a name without an extension is most likely a folder.
        let ext = (path as NSString).pathExtension
        let icon = isProtected(path)
            ? NSWorkspace.shared.icon(for: ext.isEmpty ? .folder : UTType(filenameExtension: ext) ?? .data)
            : NSWorkspace.shared.icon(forFile: path)
        fileIcons.setObject(icon, forKey: path as NSString)
        return icon
    }

    private static func cost(_ image: NSImage) -> Int {
        image.representations.first.map { $0.pixelsWide * $0.pixelsHigh * 4 } ?? 0
    }

    static func appIcon(_ bundleID: String?) -> NSImage {
        let key = bundleID ?? ""
        if let hit = icons[key] { return hit }
        let icon = appURL(bundleID).map { NSWorkspace.shared.icon(forFile: $0.path) }
            ?? square(bundleID == Monitor.remote ? "laptopcomputer.and.iphone" : "doc.on.clipboard")
        icons[key] = icon
        return icon
    }

    /// A symbol in the middle of a square, so it keeps its shape where app icons are drawn.
    private static func square(_ symbol: String) -> NSImage {
        guard let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) else { return NSImage() }
        let side = max(image.size.width, image.size.height)
        let squared = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            image.draw(in: NSRect(x: (side - image.size.width) / 2, y: (side - image.size.height) / 2, width: image.size.width, height: image.size.height))
            return true
        }
        squared.isTemplate = true
        return squared
    }

    static func appName(_ bundleID: String?) -> String {
        let key = bundleID ?? ""
        if let hit = names[key] { return hit }
        let name = appURL(bundleID).map { FileManager.default.displayName(atPath: $0.path) }?
            .replacingOccurrences(of: ".app", with: "") ?? (bundleID == Monitor.remote ? "Other Device" : "Unknown app")
        names[key] = name
        return name
    }

    static func thumbnail(_ item: Item, store: Store, size: Int) -> NSImage? {
        if let hit = cached(item, size) { return hit }
        // Lists read the small thumbnail saved at capture; only the large preview decodes the full image.
        let small = size <= Store.thumbnailSize ? store.data(item.id, type: Store.thumbnailType) : nil
        guard let data = small ?? store.picture(item.id) else { return nil }
        return remember(scaled(CGImageSourceCreateWithData(data as CFData, nil), size), item, size)
    }

    /// The large preview's picture. The database is read here; the slow decode (100 ms for 5K) runs off the main thread.
    @MainActor static func largeThumbnail(_ item: Item, store: Store, size: Int) async -> NSImage? {
        if let hit = cached(item, size) { return hit }
        guard let data = store.picture(item.id) else { return nil }
        return remember(await decode(data, size), item, size)
    }

    /// Not tied to the main actor, so it runs in the background; a preview closed meanwhile skips the work.
    private static func decode(_ data: Data, _ size: Int) async -> NSImage? {
        guard !Task.isCancelled else { return nil }
        return scaled(CGImageSourceCreateWithData(data as CFData, nil), size)
    }

    static func cached(_ item: Item, _ size: Int) -> NSImage? {
        images.object(forKey: "item-\(item.id)-\(size)" as NSString)
    }

    private static func remember(_ image: NSImage?, _ item: Item, _ size: Int) -> NSImage? {
        if let image { images.setObject(image, forKey: "item-\(item.id)-\(size)" as NSString, cost: cost(image)) }
        return image
    }

    /// A file the preview may open: not in another app's folders, and not on another disk that could stall.
    private static func mayOpen(_ url: URL) -> Bool {
        !isOtherAppData(url.path) && !url.path.hasPrefix("/Volumes/")
    }

    static func fileThumbnail(_ url: URL, size: Int) -> NSImage? {
        let key = "file-\(url.path)-\(size)"
        if let hit = images.object(forKey: key as NSString) { return hit }
        guard !noThumbnail.contains(key) else { return nil }
        // Only the preview reads the file, when you ask for it. Skip huge files.
        guard mayOpen(url),
              UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true,
              let bytes = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, bytes < 25_000_000,
              let image = scaled(CGImageSourceCreateWithURL(url as CFURL, nil), size)
        else {
            noThumbnail.insert(key)
            return nil
        }
        images.setObject(image, forKey: key as NSString, cost: cost(image))
        return image
    }

    /// Any other file as Finder draws it (a PDF's first page, a video frame), made by Quick Look when the preview asks.
    @MainActor static func quickLook(_ url: URL) async -> NSImage? {
        let key = "quicklook-\(url.path)"
        if let hit = images.object(forKey: key as NSString) { return hit }
        guard !noThumbnail.contains(key), mayOpen(url) else { return nil }
        let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 1000, height: 1000), scale: 2, representationTypes: .thumbnail)
        guard let image = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage else {
            noThumbnail.insert(key)
            return nil
        }
        images.setObject(image, forKey: key as NSString, cost: cost(image))
        return image
    }

    /// An edited text keeps its id, so its cached words and counts are dropped.
    static func forgetText(_ id: Int64) {
        texts.removeObject(forKey: NSNumber(value: id))
        sizes.removeObject(forKey: NSNumber(value: id))
    }

    static func fullText(_ item: Item, store: Store) -> String {
        let key = NSNumber(value: item.id)
        if let hit = texts.object(forKey: key) { return hit as String }
        let text = store.data(item.id, type: NSPasteboard.PasteboardType.string.rawValue)
            .flatMap { String(data: $0, encoding: .utf8) }
            .map { String($0.prefix(200_000)) } ?? item.text
        texts.setObject(text as NSString, forKey: key)
        return text
    }

    /// "N chars · N lines", counted once per item instead of on every redraw of the preview.
    static func textSize(_ item: Item, store: Store) -> String {
        let key = NSNumber(value: item.id)
        if let hit = sizes.object(forKey: key) { return hit as String }
        let text = fullText(item, store: store)
        let size = "\(counted(text.count, "char")) · \(counted(text.split(whereSeparator: \.isNewline).count, "line"))"
        sizes.setObject(size as NSString, forKey: key)
        return size
    }

    private static func appURL(_ bundleID: String?) -> URL? {
        bundleID.flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
    }

    static func scaled(_ source: CGImageSource?, _ size: Int) -> NSImage? {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: size,
        ] as CFDictionary
        guard let source, let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: CGFloat(image.width) / 2, height: CGFloat(image.height) / 2))
    }
}
