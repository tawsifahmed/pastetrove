import Foundation
import Testing
@testable import PasteTrove

private func modelWith(_ texts: [String]) throws -> (Model, Store) {
    let store = try Store(directory: URL(fileURLWithPath: NSTemporaryDirectory() + "pastetrove-test-\(UUID().uuidString)"))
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
