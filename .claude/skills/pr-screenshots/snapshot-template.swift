// TEMPLATE: copy to Tests/PasteTroveTests/SnapshotTemp.swift, fill in, run, delete. Never committed.
import AppKit
import SwiftUI
import Testing
@testable import PasteTrove

@Test @MainActor func snapshotTemp() async throws {
    guard let out = ProcessInfo.processInfo.environment["PT_SNAPSHOT_DIR"] else { return }
    _ = NSApplication.shared
    let layoutBefore = Settings.layout
    NSApp.appearance = NSAppearance(named: .darkAqua)
    let store = try Store(directory: URL(fileURLWithPath: NSTemporaryDirectory() + "pt-shot-\(UUID().uuidString)"))
    let today = Date().timeIntervalSince1970 - 12 * 3600
    // Oldest first, so the newest ends on top. Hours after `today`.
    let clips: [(String, String, Double)] = [
        ("ssh deploy@blue-door.cafe", "com.apple.Terminal", 8),
        ("Hi Maya, the Blue Door menu is ready for review on Monday.", "com.apple.mail", 9),
        ("https://www.figma.com/file/bluedoor-menu-v3", "com.google.Chrome", 9.5),
        ("Invoice #4022 — Northwind Studio — design deposit $2,100", "com.google.Chrome", 10.5),
        ("git push -u origin feat/menu-page", "com.apple.Terminal", 11),
    ]
    for (text, app, hours) in clips {
        let kind: Kind = text.hasPrefix("https://") ? .link : .text
        store.save(Capture(kind: kind, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))]),
                   app: app, limit: 100, imageLimit: 10)
        let id = try #require(store.items().first { $0.text == text }?.id)
        let saved = try #require(store.snapshot(id))
        var row = saved.row
        row[6] = today + hours * 3600
        store.delete(id)
        _ = store.restore(Store.Deleted(row: row, reps: saved.reps))
    }
    // One PNG per state. Set up each state on a fresh model.
    for file in ["list", "state2"] {
        let model = Model(store: store)
        model.open()
        model.layout = .rich
        model.selected = 1
        if file == "state2" { model.query = "app:terminal" }
        let size = NSSize(width: 460, height: 620)
        let host = NSHostingView(rootView: PanelView(model: model, pick: { _, _ in }, copy: { _ in }, command: { _ in }, togglePreview: {}, drag: { _ in })
            .frame(width: size.width, height: size.height))
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(x: -4000, y: -4000, width: size.width, height: size.height), styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(calibratedRed: 0.13, green: 0.13, blue: 0.15, alpha: 1)
        window.contentView = host
        window.orderFrontRegardless()
        try await Task.sleep(for: .seconds(1.5))
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 920, pixelsHigh: 1240, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = size
        host.cacheDisplay(in: host.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(file).png"))
        window.orderOut(nil)
    }
    Settings.layout = layoutBefore
}
