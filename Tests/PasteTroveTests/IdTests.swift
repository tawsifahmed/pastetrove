import Foundation
import Testing
@testable import PasteTrove

private func tempDir() -> URL { URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)") }

private func note(_ text: String) -> Capture {
    Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))])
}

private extension Store {
    func add(_ text: String) { save(note(text), app: nil, limit: 100, imageLimit: 100) }
    func id(_ text: String) throws -> Int64 { try #require(items().first { $0.text == text }).id }
}

@Test func aDeletedItemsIdIsNeverGivenToANewCopy() throws {
    let store = try Store(directory: tempDir())
    store.add("a")
    store.add("b")
    let deleted = try store.id("b")
    store.delete(deleted)
    store.add("c")
    #expect(try store.id("c") > deleted)

    // Clear History, and an edit that merges into another item, free the newest ids too.
    let cleared = try store.id("c")
    store.clear()
    store.add("d")
    #expect(try store.id("d") > cleared)
    store.add("e")
    let merged = try store.id("e")
    #expect(store.replace(try store.id("d"), with: note("e")))
    store.add("f")
    #expect(try store.id("f") > merged)
}

@Test func undoAfterANewCopyBringsBothBack() throws {
    let store = try Store(directory: tempDir())
    store.add("kept")
    store.add("deleted")
    let deleted = try #require(store.snapshot(try store.id("deleted")))
    store.delete(try store.id("deleted"))
    store.add("new copy")
    #expect(store.restore(deleted))
    #expect(Set(store.items().map(\.text)) == ["kept", "deleted", "new copy"])
}

@Test func aLateImageTextReadNeverLandsOnANewCopy() throws {
    let store = try Store(directory: tempDir())
    store.add("photo")
    let gone = try store.id("photo")
    store.delete(gone)
    store.add("new copy")
    store.setWords(gone, "words of the deleted photo")
    #expect(store.items().first?.words == "")
}

@Test func anEditSavedAfterClearHistoryNeverOverwritesANewCopy() throws {
    let store = try Store(directory: tempDir())
    store.add("being edited")
    let model = Model(store: store)
    model.open()
    model.edit(model.shown[0])
    store.clear()
    store.add("new copy")
    model.draft = "edited words"
    #expect(model.saveEdit() == nil && model.saveFailed)
    #expect(store.items().map(\.text) == ["new copy"])
}

@Test func aReopenedHistoryKeepsCountingUp() throws {
    let dir = tempDir()
    let first = try Store(directory: dir)
    first.add("a")
    first.add("b")
    // After a relaunch, the newest item is deleted before anything new is copied.
    let deleted = try first.id("b")
    let reopened = try Store(directory: dir)
    reopened.delete(deleted)
    reopened.add("c")
    #expect(try reopened.id("c") > deleted)
}
