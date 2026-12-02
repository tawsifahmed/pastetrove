---
name: search-first
description: Before writing a new helper, type, view or file in PasteTrove, find what already exists - in the repo, then in Apple frameworks - and reuse it. PasteTrove has no third-party packages and adds none. Use when starting a feature or about to write a utility.
---

# Search first (PasteTrove)

Order of preference, and stop at the first that works:

1. **The repo.** `grep -rn` for the concept and its synonyms in `Sources/PasteTrove/`. Common reusable pieces: `Store.snapshot/restore/replace`, `Store.data/reps`, `Model.reload/select/flash`, `Monitor.write`, `Monitor.isLink`, `Cache.appName/thumbnail/quickLook/isOtherAppData`, `ZoomImage`, `panelChrome`, `selectionGlow`, `counted`, `Item.age`, `TextStyle`, Settings toggles.
2. **Apple frameworks.** AppKit/SwiftUI controls, Quick Look (`QLThumbnailGenerator`), Vision, UserNotifications, `NSPasteboard` types, `UTType`, CryptoKit, SQLite3, `NSCache`, `FileManager`. Prefer the system behaviour users already know.
3. **About 20 lines of our own,** placed in the file of the domain it belongs to (no `Utils.swift`, `Helpers.swift`).
4. **Never a package.** If 1–3 truly cannot do it, stop and bring the owner the case: why not, size, licence, maintenance.

## Report

Before writing code, state in one or two lines what was searched and what is reused, e.g. "Reuse `Store.snapshot/restore` for undo; no new type."
