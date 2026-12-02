# Lessons

One entry per mistake or review finding: mistake → rule. Newest last.

- **2026-11-24 · Live test hit the owner's browser.** System Events `keystroke` went to the front app (Facebook) and Esc closed a post. **Rule:** a live test sends keys only to the demo process with `CGEvent.postToPid`, after confirming the panel is on screen. Prefer offscreen renders.
- **2026-11-24 · Blind clipboard restore.** Restoring a clipboard snapshot after a test wiped a URL the owner had copied meanwhile. **Rule:** restore only if `changeCount` still equals our own last write.
- **2026-11-26 · Owner typing during a live test.** A multi-paste test failed because the owner kept typing. **Rule:** ask for hands-off (or check HID idle time) before a live test that takes the keyboard; check the front app before every paste.
- **2026-11-26 · Plain screen capture of a dialog leaked the owner's panel.** **Rule:** native dialogs are captured on an opaque backdrop at `.screenSaver` level with `screencapture -R`.
- **2026-11-26 · Stacked PR closed.** A PR stacked on a branch merged with `--delete-branch` was closed with it. **Rule:** never stack on a branch that will be deleted; merge the base without deleting it, or rebase the stack onto `main` first.
- **2026-11-27 · Keychain key prompted after every update.** A self-signed app's Keychain access is tied to its cdhash, so each new build asked for the password. **Rule:** the history key is a 0600 file excluded from backup, not a Keychain item.
- **2026-11-30 · 1.0.0 shipped with a failing test and no CI.** **Rule:** the `test` job is a required, strict check on `main`; a release waits for green.
- **2026-11-30 · Offscreen renders came out blank.** A synchronous `RunLoop.main.run` in a `@MainActor` test blocked `.task`. **Rule:** offscreen render tests are `async` and wait with `try await Task.sleep`.
- **2026-11-30 · Empty search prefix emptied the list.** `"".range(of:)` returns nil, so `app:` with nothing after it matched nothing. **Rule:** a prefix with no value yet filters nothing; test the "still typing" state.
- **2026-11-30 · Date test expected the wrong weekday.** **Rule:** date tests use a fixed date and the expected days are counted from a calendar, not from memory.
- **2026-11-30 · `gh run watch` watched a stale run.** The newest run for a fresh push was not registered yet. **Rule:** find the run id with `gh run list --branch <b> --json databaseId,headSha,status` and match the head sha.
- **2026-12-01 · Synthetic trackpad scroll events crashed the test runner.** **Rule:** do not fake trackpad gestures in tests; a one-line AppKit setting is verified on a real trackpad and the PR says so.
- **2026-12-01 · Editor text redrew every view per key.** `@Published var draft` on `Model` redrew `PanelView`, `PreviewWindow` and Settings on each key press, and the words stayed in memory after the panel closed (macos-native and store reviewers, edit-before-paste). **Rule:** per-key text is not published; publish only the derived state the UI needs (empty or not), and clear user text when the panel closes.
- **2026-12-01 · Edited item vanished under a search, failed save was silent.** **Rule:** after a write, the item the user acted on stays in view (clear a search or filter it no longer matches); an `UPDATE … WHERE id` checks `sqlite3_changes == 1`, and a failed save says so where the user is looking.
