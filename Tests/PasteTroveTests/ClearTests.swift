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

/// Saves an item copied `age` seconds ago (two hours by default).
private func saveOld(_ text: String, pinned: Bool = false, age: Double = 7200, to store: Store) throws {
    save(text, to: store)
    let id = try #require(store.items().first { $0.text == text }).id
    let saved = try #require(store.snapshot(id))
    var row = saved.row
    row[6] = Date().timeIntervalSince1970 - age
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

@Test func itemsOlderThanTheSetTimeAreRemoved() throws {
    let store = try newStore()
    let day = 86_400.0
    try saveOld("8 days old", age: 8 * day, to: store)
    try saveOld("8 days old, pinned", pinned: true, age: 8 * day, to: store)
    try saveOld("2 days old", age: 2 * day, to: store)
    save("today", to: store)
    #expect(store.unpinnedCount(before: Date().timeIntervalSince1970 - 7 * day) == 1)

    #expect(!store.expire(days: 0))
    #expect(store.items().count == 4)

    #expect(store.expire(days: 7))
    #expect(!store.expire(days: 7))
    #expect(store.items().map(\.text) == ["8 days old, pinned", "today", "2 days old"])
    #expect(store.unpinnedCount(before: Date().timeIntervalSince1970 - 7 * day) == 0)
}

/// These change the shared Keep for setting, so they run one at a time.
@Suite(.serialized) struct KeepForTests {
    @Test func anExpiredItemLeavesTheOpenList() throws {
        let kept = Settings.keepDays
        defer { Settings.keepDays = kept }
        Settings.keepDays = 0
        let store = try newStore()
        try saveOld("8 days old", age: 8 * 86_400, to: store)
        save("today", to: store)
        let model = Model(store: store)
        model.open()
        #expect(model.shown.count == 2)
        model.close()

        Settings.keepDays = 7
        model.open()
        #expect(model.shown.map(\.text) == ["today"])
    }

    @Test func nothingExpiresWhileEditing() throws {
        let kept = Settings.keepDays
        defer { Settings.keepDays = kept }
        Settings.keepDays = 0
        let store = try newStore()
        try saveOld("8 days old", age: 8 * 86_400, to: store)
        let model = Model(store: store)
        model.open()
        model.edit(model.shown[0])

        Settings.keepDays = 7
        model.expireOld()
        #expect(store.items().count == 1)
        model.endEdit()
        model.expireOld()
        #expect(store.items().isEmpty)
    }
}
