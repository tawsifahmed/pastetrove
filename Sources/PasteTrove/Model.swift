import SwiftUI

enum PickMode {
    case paste, plain, copy
}

/// Actions from the panel's gear menu (and ⌘,), carried out by the app.
enum PanelCommand {
    case about, settings, togglePause, feedback, updates, clearHistory, quit
}

enum Layout: String, CaseIterable {
    case plain, rich, grid

    var title: String {
        switch self {
        case .plain: "Plain List"
        case .rich: "Rich List"
        case .grid: "Grid View"
        }
    }

    var symbol: String {
        switch self {
        case .plain: "list.bullet"
        case .rich: "list.bullet.rectangle"
        case .grid: "square.grid.2x2"
        }
    }

    var cornerRadius: CGFloat {
        switch self {
        case .plain: 7
        case .rich: 9
        case .grid: 10
        }
    }
}

enum Filter: CaseIterable {
    case all, text, code, links, images, files, pinned

    var title: String {
        switch self {
        case .all: "All"
        case .text: "Text"
        case .code: "Code"
        case .links: "Links"
        case .images: "Images"
        case .files: "Files"
        case .pinned: "Pinned"
        }
    }

    func matches(_ item: Item) -> Bool {
        switch self {
        case .all: true
        case .text: item.kind == .text && item.style != .code
        case .code: item.kind == .text && item.style == .code
        case .links: item.kind == .link
        case .images: item.kind == .image
        case .files: item.kind == .file
        case .pinned: item.pinned
        }
    }
}

final class Model: ObservableObject {
    let store: Store
    @Published private(set) var shown: [Item] = []
    @Published var selected = 0
    @Published var query = "" {
        didSet { if query != oldValue { selected = 0; undoArmed = false; browsing = false; apply() } }
    }
    /// A result was chosen with the arrows or a click since the search last changed.
    private var browsing = false
    /// Space opens the preview instead of typing: the search is empty, or a result was picked.
    var spaceOpensPreview: Bool { query.isEmpty || browsing }
    @Published var filter = Filter.all {
        didSet { if filter != oldValue { selected = 0; apply() } }
    }
    @Published var layout = Settings.layout {
        didSet { Settings.layout = layout }
    }
    /// Counts opens, to focus the search field.
    @Published private(set) var opened = 0
    /// Counts jumps back to the top of the list.
    @Published private(set) var toTop = 0
    /// ⌘1–9 badges show only while ⌘ is held, numbered from the first visible item.
    @Published var paused = false
    /// A newer version waiting to be installed, shown in the gear menu.
    @Published var updateVersion: String?
    /// Grid View columns; more fit as the panel gets wider.
    @Published var gridColumns = 2
    @Published var commandHeld = false
    @Published var firstVisible = 0
    /// Items tapped with ⌘ + number while "Paste several at once" is on, in tap order.
    @Published var queue: [Item] = []
    /// Deleted items, newest last, for ⌘Z. In memory only, so they are gone when PasteTrove quits.
    private var trash: [Store.Deleted] = []
    /// A delete just happened: the footer offers ⌘Z. Typing in the search field or closing the panel ends it.
    @Published private(set) var undoArmed = false
    /// The item just copied with ⌘C, highlighted for a moment.
    @Published private(set) var flashID: Int64?
    private var all: [Item] = []
    /// While the panel is closed, new copies only mark the list stale; it is read again when the panel opens.
    private var isOpen = false
    private var stale = true
    /// Folded item text for search, made on the first search and kept per item.
    private var searchText: [Int64: String] = [:]
    /// Folded app names for `app:`, per bundle ID.
    private var appText: [String: String] = [:]
    /// The search has a `date:` that names no day, so it matches nothing.
    @Published private(set) var unknownDate = false
    /// The text open in the editor. Nil while the list shows.
    @Published private(set) var editing: Item?
    /// The words being edited. Not published, so typing redraws nothing; only a change of `canSaveEdit` does.
    var draft = "" {
        didSet {
            // Stops at the first letter, so a long text costs nothing per key press.
            let can = draft.contains { !$0.isWhitespace }
            if can != canSaveEdit { canSaveEdit = can }
        }
    }
    @Published private(set) var canSaveEdit = false
    /// The last save failed; the words stay in the editor.
    @Published private(set) var saveFailed = false
    private var original = ""

    init(store: Store) {
        self.store = store
    }

    var current: Item? {
        shown.indices.contains(selected) ? shown[selected] : nil
    }

    /// Items per row, for ↑ ↓ to move one row.
    var columns: Int { layout == .grid ? gridColumns : 1 }

    /// Keeps the same item selected when a new copy arrives while the panel is open.
    /// Images still waiting for their words; while searching, results can still grow.
    @Published var reading = 0

    /// An image's words were just read: search it again, now with them.
    func wordsRead(_ id: Int64) {
        searchText[id] = nil
        if query.isEmpty { stale = true } else { reload() }
    }

    func reload() {
        guard isOpen else {
            stale = true
            return
        }
        let keep = current?.id
        load()
        apply()
        if let keep, let index = shown.firstIndex(where: { $0.id == keep }) { selected = index }
    }

    /// The panel opens where you left off. After a new copy, or if a search or filter was on,
    /// it opens on the full list at the top with the newest item selected.
    func open() {
        expireOld()
        isOpen = true
        opened += 1
        guard stale || !query.isEmpty || filter != .all else { return }
        if stale { load() }
        filter = .all
        query = ""
        apply()
        selected = 0
        toTop += 1
    }

    /// Removes items older than Settings → History → Keep for. Not while editing: a copy made in the editor
    /// must not remove the item being edited. True when it removed something and reloaded.
    @discardableResult
    func expireOld() -> Bool {
        guard editing == nil, store.expire(days: Settings.keepDays) else { return false }
        reload()
        return true
    }

    func close() {
        isOpen = false
        endEdit()
        undoArmed = false
        queue = []
    }

    /// Adds the item, or takes it out if it is already queued.
    func toggleQueued(_ item: Item) {
        if let index = queue.firstIndex(where: { $0.id == item.id }) { queue.remove(at: index) } else { queue.append(item) }
    }

    /// One paste per group: text next to text joins into one, so a chat box never gets a ⏎ between them.
    static func pasteGroups(_ items: [Item]) -> [[Item]] {
        var groups: [[Item]] = []
        for item in items {
            if item.isText, groups.last?.last?.isText == true { groups[groups.count - 1].append(item) } else { groups.append([item]) }
        }
        return groups
    }

    private func load() {
        all = store.items()
        stale = false
        let ids = Set(all.map(\.id))
        searchText = searchText.filter { ids.contains($0.key) }
    }

    func move(_ step: Int) {
        guard !shown.isEmpty else { return }
        selected = max(0, min(shown.count - 1, selected + step))
        browsing = true
    }

    func cycleFilter(_ step: Int) {
        let cases = Filter.allCases
        let index = cases.firstIndex(of: filter) ?? 0
        filter = cases[(index + step + cases.count) % cases.count]
    }

    func cycleLayout() {
        let cases = Layout.allCases
        layout = cases[((cases.firstIndex(of: layout) ?? 0) + 1) % cases.count]
    }

    func flash(_ item: Item) {
        flashID = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            if self?.flashID == item.id { self?.flashID = nil }
        }
    }

    func select(_ item: Item) {
        selected = shown.firstIndex { $0.id == item.id } ?? selected
        browsing = true
    }

    func delete(_ item: Item? = nil) {
        guard let item = item ?? current else { return }
        if let deleted = store.snapshot(item.id) {
            trash.append(deleted)
            // The last 20 deletes, at most 100 MB.
            while trash.count > 20 || trash.reduce(0, { $0 + $1.bytes }) > 100_000_000 { trash.removeFirst() }
        }
        store.delete(item.id)
        queue.removeAll { $0.id == item.id }
        undoArmed = true
        reload()
    }

    /// After Clear History: nothing cleared or deleted before comes back with ⌘Z.
    func cleared() {
        trash = []
        queue = []
        reload()
    }

    /// ⌘Z right after a delete, or with an empty search field; otherwise ⌘Z undoes typing in the search field.
    var canUndoDelete: Bool { !trash.isEmpty && (undoArmed || query.isEmpty) }

    func undoDelete() {
        guard let deleted = trash.popLast() else { return }
        if store.restore(deleted) {
            reload()
            if let id = deleted.row.first as? Int64 { selected = shown.firstIndex { $0.id == id } ?? selected }
        }
        undoArmed = !trash.isEmpty
    }

    /// Opens the selected text or link in the editor, with all of its words, not only the 2,000 the list keeps.
    func edit(_ item: Item? = nil) {
        guard let item = item ?? current, item.isText else { return }
        original = store.data(item.id, type: NSPasteboard.PasteboardType.string.rawValue)
            .map { String(decoding: $0, as: UTF8.self) } ?? item.text
        draft = original
        saveFailed = false
        queue = []
        editing = item
    }

    /// Closes the editor and forgets the words, so no copy of them stays in memory.
    func endEdit() {
        editing = nil
        draft = ""
        original = ""
    }

    /// Saves the edit as plain text in place and returns the item, ready to paste. Unchanged words write nothing.
    @discardableResult
    func saveEdit() -> Item? {
        guard let item = editing, canSaveEdit else { return nil }
        // Unchanged words still need the item, which limits or Clear History may have removed meanwhile.
        let saved = draft == original ? store.data(item.id, type: NSPasteboard.PasteboardType.string.rawValue) != nil
                                      : replaceText(of: item)
        // A failed save keeps the editor open, so the words typed are not lost.
        guard saved else {
            saveFailed = true
            return nil
        }
        endEdit()
        return item
    }

    /// Writes the draft in place and keeps the item in view.
    private func replaceText(of item: Item) -> Bool {
        let reps = [(NSPasteboard.PasteboardType.string.rawValue, Data(draft.utf8))]
        let clip = Capture(kind: Monitor.isLink(draft) ? .link : .text, text: draft, key: Data(draft.utf8), reps: reps)
        guard store.replace(item.id, with: clip) else { return false }
        searchText[item.id] = nil
        Cache.forgetText(item.id)
        reload()
        // A search or filter the new words no longer match would hide the item just saved.
        if !shown.contains(where: { $0.id == item.id }) {
            query = ""
            filter = .all
        }
        select(item)
        return true
    }

    func togglePin(_ item: Item? = nil) {
        guard let item = item ?? current else { return }
        store.setPinned(item.id, !item.pinned)
        reload()
        select(item)
    }

    /// In-memory search: every word must appear, case and accents ignored.
    /// Text is folded once per item, so each key press is a plain literal search.
    /// `app:` and `date:` narrow by where and when an item was copied, so "chrome" in a text never counts as the app.
    private func apply() {
        var words: [String] = [], apps: [String] = [], days: [Range<Double>] = []
        unknownDate = false
        for term in query.split(separator: " ").map({ Self.fold(String($0)) }) {
            if term.hasPrefix("app:") {
                // Nothing after it yet: still typing, so no filter.
                if term.count > 4 { apps.append(String(term.dropFirst(4))) }
            } else if term.hasPrefix("date:") {
                guard term.count > 5 else { continue }
                guard let day = Self.day(String(term.dropFirst(5))) else {
                    unknownDate = true
                    continue
                }
                days.append(day)
            } else {
                words.append(term)
            }
        }
        shown = unknownDate ? [] : all.filter { item in
            filter.matches(item)
                && days.allSatisfy { $0.contains(item.created) }
                && apps.allSatisfy { appKey(item.app).range(of: $0, options: .literal) != nil }
                && words.allSatisfy { searchKey(item).range(of: $0, options: .literal) != nil }
        }
        selected = min(selected, max(shown.count - 1, 0))
    }

    private func appKey(_ app: String?) -> String {
        if let hit = appText[app ?? ""] { return hit }
        let key = Self.fold(Cache.appName(app))
        appText[app ?? ""] = key
        return key
    }

    /// The day `date:` names, start included and end not: today, yesterday, or a weekday in the last week (today if it is that day).
    /// The start of a name is enough: "yest", "mon".
    static func day(_ name: String, now: Date = Date()) -> Range<Double>? {
        let names = ["today", "yesterday", "sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
        guard let index = names.firstIndex(where: { $0.hasPrefix(name) }) else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        // Weekdays count from Sunday = 1, as Calendar does.
        let back = index < 2 ? index : (calendar.component(.weekday, from: today) - (index - 1) + 7) % 7
        guard let start = calendar.date(byAdding: .day, value: -back, to: today),
              let end = calendar.date(byAdding: .day, value: 1, to: start)
        else { return nil }
        return start.timeIntervalSince1970..<end.timeIntervalSince1970
    }

    private func searchKey(_ item: Item) -> String {
        if let hit = searchText[item.id] { return hit }
        let key = Self.fold(item.words.isEmpty ? item.text : item.text + "\n" + item.words)
        searchText[item.id] = key
        return key
    }

    static func fold(_ text: String) -> String {
        // Hyphens are dropped, so "wifi" finds "Wi-Fi" and "email" finds "e-mail".
        // Plain ASCII, most copies, has no accents or lookalikes, so it skips the pass over every letter.
        if text.utf8.allSatisfy({ $0 < 128 }) { return text.lowercased().replacingOccurrences(of: "-", with: "") }
        return String(text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).compactMap { $0 == "-" ? nil : lookalikes[$0] ?? $0 })
    }

    /// Text read from images sometimes comes back with Cyrillic or Greek letters that look Latin ("НТТР"),
    /// so both sides of a search treat them as their Latin twins.
    private static let lookalikes: [Character: Character] = [
        "а": "a", "в": "b", "е": "e", "к": "k", "м": "m", "н": "h", "о": "o", "р": "p", "с": "c", "т": "t", "у": "y", "х": "x",
        "α": "a", "ε": "e", "ι": "i", "κ": "k", "ν": "v", "ο": "o", "ρ": "p", "τ": "t", "υ": "u", "χ": "x",
    ]
}
