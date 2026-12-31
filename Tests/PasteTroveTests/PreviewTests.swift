import AppKit
import Foundation
import Testing
@testable import PasteTrove

private func tempDir() -> URL { URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)") }

@Test func spacePreviewsASearchResultOnceOneIsChosen() throws {
    let store = try Store(directory: tempDir())
    for text in ["apple pie", "apple tart"] {
        store.save(Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))]),
                   app: nil, limit: 100, imageLimit: 10)
    }
    let model = Model(store: store)
    model.open()
    #expect(model.spaceOpensPreview)
    model.query = "apple"
    // Still typing: Space adds a space to the search.
    #expect(!model.spaceOpensPreview)
    model.move(1)
    #expect(model.spaceOpensPreview)
    model.query = "apple t"
    #expect(!model.spaceOpensPreview)
    model.select(model.shown[0])
    #expect(model.spaceOpensPreview && model.current?.text == "apple tart")
}

@MainActor @Test func thePreviewDecodesItsPictureOffTheMainThreadAndKeepsIt() async throws {
    let store = try Store(directory: tempDir())
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1600, pixelsHigh: 900, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let png = try #require(rep.representation(using: .png, properties: [:]))
    store.save(Capture(kind: .image, text: "Image 1600×900", key: png, reps: [("public.png", png)]), app: nil, limit: 100, imageLimit: 100)
    let item = try #require(store.items().first)
    #expect(Cache.cached(item, 1400) == nil)
    let image = try #require(await Cache.largeThumbnail(item, store: store, size: 1400))
    // Scaled to 1400 px on the long side (700 points), and the next look is a cache hit.
    #expect(image.size.width == 700 && Cache.cached(item, 1400) === image)
}
