import AppKit
import Foundation
import Testing
@testable import PasteTrove

/// Timings of the hot paths, on demo data. Run with `PASTETROVE_PERF=1 swift test -c release -Xswiftc -enable-testing --filter PerfTests`.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["PASTETROVE_PERF"] == "1"))
struct PerfTests {
    private func ms(_ label: String, runs: Int = 5, _ work: () -> Void) {
        var times: [Double] = []
        for _ in 0..<runs {
            let start = DispatchTime.now().uptimeNanoseconds
            work()
            times.append(Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
        }
        print(String(format: "PERF %@: median %.2f ms", label, times.sorted()[runs / 2]))
    }

    private func store() throws -> Store {
        try Store(directory: URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-perf-\(UUID().uuidString)"))
    }

    /// A 5K screenshot-like picture: a pattern that compresses like a real screen, not a flat colour.
    private func screenshot() -> NSBitmapImageRep {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 5120, pixelsHigh: 2880, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let bytes = rep.bitmapData!
        for i in 0..<(rep.bytesPerRow * rep.pixelsHigh) { bytes[i] = UInt8(truncatingIfNeeded: (i / 4) % 5120 ^ (i / 20480) &* 7 ^ i % 4 &* 60) }
        return rep
    }

    private func textCapture(_ text: String) -> Capture {
        Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))])
    }

    @Test func imageCopy() throws {
        let rep = screenshot()
        let pasteboard = NSPasteboard(name: .init("pastetrove-perf-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        let store = try store()
        let monitor = Monitor(store: store, pasteboard: pasteboard)
        for (label, type, data) in [("PNG", NSPasteboard.PasteboardType.png, rep.representation(using: .png, properties: [:])!),
                                    ("TIFF", .tiff, rep.tiffRepresentation!)] {
            pasteboard.clearContents()
            pasteboard.setData(data, forType: type)
            let types = pasteboard.types?.map(\.rawValue) ?? []
            var clip: Capture?
            ms("read 5K \(label) copy (\(data.count / 1_000_000) MB)", runs: 3) { clip = monitor.read(types) }
            ms("save 5K \(label) copy (hash, seal, insert)", runs: 3) { store.save(clip!, app: nil, limit: 2000, imageLimit: 200) }
        }
        // What a copy costs the main thread: the poll that notices it. Reading happens elsewhere.
        ms("main thread part of noticing a 5K TIFF copy", runs: 3) {
            pasteboard.clearContents()
            pasteboard.setData(rep.tiffRepresentation!, forType: .tiff)
            let start = DispatchTime.now().uptimeNanoseconds
            monitor.check()
            print(String(format: "PERF   check() alone: %.2f ms", Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000))
        }
    }

    @Test func previewDecode() throws {
        let store = try store()
        let png = screenshot().representation(using: .png, properties: [:])!
        store.save(Capture(kind: .image, text: "Image", key: png, reps: [("public.png", png)]), app: nil, limit: 2000, imageLimit: 200)
        let item = store.items()[0]
        ms("read the full picture (SQL, decrypt)") { _ = store.picture(item.id) }
        ms("decode the 1400 px preview", runs: 3) { _ = Cache.scaled(CGImageSourceCreateWithData(store.picture(item.id)! as CFData, nil), 1400) }
    }

    @Test func copyAtTheLimit() throws {
        let store = try store()
        for i in 0..<2000 { store.save(textCapture("filler \(i) " + String(repeating: "x", count: 200)), app: nil, limit: 2000, imageLimit: 200) }
        var i = 0
        ms("text copy with history full (save, trim)", runs: 21) {
            i += 1
            store.save(textCapture("new \(i)"), app: nil, limit: 2000, imageLimit: 200)
        }
        ms("load 2000 items for the list") { _ = store.items() }
        ms("unread images query") { _ = store.unreadImages() }
    }

    @MainActor @Test func firstSearch() throws {
        let store = try store()
        let words = "the quick brown fox jumps over the lazy dog while git status shows main is clean "
        for i in 0..<2000 { store.save(textCapture("\(i) " + String(repeating: words, count: 20)), app: nil, limit: 2000, imageLimit: 200) }
        ms("first search over 2000 items (fold every item)", runs: 1) {
            let model = Model(store: store)
            model.open()
            model.query = "lazy"
        }
        let model = Model(store: store)
        model.open()
        model.query = "warm"
        ms("next key press (cached)") { model.query = model.query == "lazy" ? "lazy d" : "lazy" }
    }
}
