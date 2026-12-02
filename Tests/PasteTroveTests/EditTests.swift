import Foundation
import Testing
@testable import PasteTrove

private func tempDir() -> URL { URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)") }

private func modelWith(_ texts: [String]) throws -> (Model, Store) {
    let store = try Store(directory: tempDir())
    for text in texts {
        store.save(Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))]),
                   app: nil, limit: 100, imageLimit: 10)
    }
    let model = Model(store: store)
    model.open()
    return (model, store)
}

@Test func anItemRemovedWhileEditingIsNotPasted() throws {
    let (model, store) = try modelWith(["kept", "removed while editing"])
    let item = model.shown[0]
    model.edit(item)
    store.delete(item.id)
    #expect(model.saveEdit() == nil && model.saveFailed && model.editing != nil)
}

@Test func aSavedEditShowsItsNewWordsInThePreview() throws {
    let (model, store) = try modelWith(["see you Monday"])
    let item = model.shown[0]
    #expect(Cache.fullText(item, store: store) == "see you Monday")
    #expect(Cache.textSize(item, store: store).hasPrefix("14 chars"))
    model.edit(item)
    model.draft = "see you on Tuesday"
    model.saveEdit()
    let saved = model.shown[0]
    #expect(Cache.fullText(saved, store: store) == "see you on Tuesday")
    #expect(Cache.textSize(saved, store: store).hasPrefix("18 chars"))
}

@Test func editingChangesTheTextInPlace() throws {
    let store = try Store(directory: tempDir())
    func copy(_ text: String, rich: Bool = false) {
        var reps = [("public.utf8-plain-text", Data(text.utf8))]
        if rich { reps.append(("public.rtf", Data("{\\rtf1 \(text)}".utf8))) }
        store.save(Capture(kind: .text, text: text, key: Data(text.utf8), reps: reps), app: "com.apple.Safari", limit: 100, imageLimit: 10)
    }
    let long = String(repeating: "word ", count: 600)
    copy(long)
    copy("Dear Sam, see you Monday", rich: true)
    copy("newest copy")
    let model = Model(store: store)
    model.open()

    // The editor gets all of a long text, not the 2,000 characters the list keeps.
    model.edit(model.shown[2])
    #expect(model.draft == long)
    model.endEdit()

    let item = model.shown[1]
    model.edit(item)
    #expect(model.draft == "Dear Sam, see you Monday")
    model.draft = "Dear Sam, see you Tuesday"
    #expect(model.saveEdit()?.id == item.id)
    #expect(model.editing == nil)
    // Same place and time; the formatting is gone.
    #expect(model.shown.map(\.text) == ["newest copy", "Dear Sam, see you Tuesday", long.prefix(2000).description])
    #expect(model.shown[1].created == item.created)
    #expect(store.reps(item.id).map(\.0) == ["public.utf8-plain-text"])

    // Words that make a link become a link.
    model.edit(model.shown[1])
    model.draft = "https://example.com"
    model.saveEdit()
    #expect(model.shown[1].kind == .link)

    // The same words as a pinned item: one item is left, still pinned, at the edited item's id.
    model.togglePin(model.shown[0])
    model.edit(model.shown[1])
    model.draft = "newest copy"
    model.saveEdit()
    #expect(model.shown.map(\.text) == ["newest copy", long.prefix(2000).description])
    #expect(model.shown[0].id == item.id && model.shown[0].pinned)

    // Empty words save nothing and the editor stays open.
    model.edit(model.shown[0])
    model.draft = "  \n"
    #expect(model.saveEdit() == nil && model.editing != nil)
}

@Test func anEditStaysInViewAndAFailedSaveKeepsTheWords() throws {
    let store = try Store(directory: tempDir())
    for text in ["meet on monday", "monday standup notes", "newest"] {
        store.save(Capture(kind: .text, text: text, key: Data(text.utf8), reps: [("public.utf8-plain-text", Data(text.utf8))]),
                   app: nil, limit: 100, imageLimit: 10)
    }
    let model = Model(store: store)
    model.open()

    // Under a search the new words no longer match, the saved item still shows, selected.
    model.query = "monday"
    let item = try #require(model.shown.first { $0.text == "meet on monday" })
    model.edit(item)
    model.draft = "let meeting = tuesday()"
    model.saveEdit()
    #expect(model.query.isEmpty && model.current?.id == item.id)
    #expect(model.current?.style == TextStyle("let meeting = tuesday()"))
    #expect(model.draft.isEmpty)

    // The item is gone meanwhile (trimmed by new copies): the save fails and the words stay.
    let other = try #require(model.shown.first { $0.text == "monday standup notes" })
    model.edit(other)
    model.draft = "standup moved"
    store.delete(other.id)
    #expect(model.saveEdit() == nil)
    #expect(model.saveFailed && model.editing != nil && model.draft == "standup moved")

    // Closing the panel ends the edit and forgets the words.
    model.close()
    #expect(model.editing == nil && model.draft.isEmpty)
}
