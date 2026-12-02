import Foundation
import Testing
@testable import PasteTrove

private func newStore() throws -> Store {
    try Store(directory: URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)"))
}

private func save(_ text: String, to store: Store) {
    store.save(Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))]),
               app: nil, limit: 100, imageLimit: 100)
}

/// Saves an item copied two hours ago.
private func saveOld(_ text: String, pinned: Bool = false, to store: Store) throws {
    save(text, to: store)
    let id = try #require(store.items().first { $0.text == text }).id
    let saved = try #require(store.snapshot(id))
    var row = saved.row
    row[6] = Date().timeIntervalSince1970 - 7200
    row[7] = pinned ? 1 : 0
    store.delete(id)
    #expect(store.restore(Store.Deleted(row: row, reps: saved.reps)))
}

@Test func clearingARangeKeepsOlderAndPinnedItems() throws {
    let store = try newStore()
    try saveOld("older", to: store)
    try saveOld("older pinned", pinned: true, to: store)
    try saveOld("copied again", to: store)
    save("recent", to: store)
    save("copied again", to: store)

    store.clear(since: Date().timeIntervalSince1970 - 3600)
    #expect(store.items().map(\.text) == ["older pinned", "older"])

    store.clear()
    #expect(store.items().map(\.text) == ["older pinned"])
}

@Test @MainActor func clearingForgetsUndoAndPicks() throws {
    let store = try newStore()
    save("deleted before", to: store)
    save("picked", to: store)
    let model = Model(store: store)
    model.delete(try #require(store.items().first { $0.text == "deleted before" }))
    model.queue = store.items()
    #expect(model.canUndoDelete)

    store.clear()
    model.cleared()
    #expect(!model.canUndoDelete && model.queue.isEmpty)
}
