---
name: pr-screenshots
description: Make PasteTrove PR screenshots without touching the owner's screen - render the real SwiftUI views offscreen with demo data in a temporary Swift Testing test, compose one image in HTML, capture it with headless Chrome at 2x, attach it to the PR. Use when a PR changes something visible.
---

# PR screenshots (offscreen)

Never use the owner's live app, mouse, keyboard or clipboard. Never show personal data: demo text, demo apps, demo files only.

## Steps

1. **Render.** Copy `snapshot-template.swift` from this folder to `Tests/PasteTroveTests/SnapshotTemp.swift`. Fill in the demo clips and the states to render (model calls: `open()`, `layout`, `query`, `selected`, `edit()`...). Run:
   `PT_SNAPSHOT_DIR=<scratch dir> swift test --filter snapshotTemp`
   Then delete `SnapshotTemp.swift`. It is never committed (`git status` must be clean of it).
2. **Look** at each PNG once (layout, wrapping, cut-off text) and fix the view or the demo data, not the picture.
3. **Compose.** Copy `compose-template.html` next to the PNGs, set the eyebrow, title, subtitle, one caption per shot and a foot line. Two to four shots, in the order the user meets them.
4. **Capture.** `"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --disable-gpu --hide-scrollbars --user-data-dir=<scratch>/chrome-shot --force-device-scale-factor=2 --window-size=<width>,<height> --screenshot=<out>.png file://<dir>/compose.html`. Trim the height until no empty band is left at the bottom.
5. **Attach** under `## Screenshots` with the owner's `pr-image.sh <owner/repo> <pr> <png> "<alt>"` (kept outside this repo; it uploads with the owner's GitHub session and patches the live body).

## Gotchas

- Wait with `try await Task.sleep` in an `async` `@MainActor` test. A synchronous `RunLoop.main.run` blocks `.task`, and async views (Quick Look, thumbnails) render blank.
- Demo items get their age by rewriting `created` (`row[6]`) through `store.snapshot` → `delete` → `restore`.
- Demo files go in `/tmp/pastetrove-demo/`, never in `/var/folders` (another app's temp data is never opened, so the preview stays empty).
- `PanelView` needs every closure (`pick`, `copy`, `command`, `togglePreview`, `drag`); add new ones as `{ _ in }`.
- A window that is not key draws prominent buttons grey. That is expected offscreen.
- Native dialogs (`NSAlert`): run them in a helper on an opaque backdrop at `.screenSaver` level and capture that rectangle with `screencapture -R`; a plain capture leaks whatever is on screen.
