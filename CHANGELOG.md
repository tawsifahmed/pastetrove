# Changelog

## 1.1.5 - 2026-12-31

PasteTrove stays smooth while you copy large images, preview them, and search.

### Fixes
- **copy:** Copying a large screenshot no longer makes PasteTrove stutter: the picture is read and shrunk in the background.
- **preview:** An image preview opens at once and turns sharp a moment later. Arrowing quickly through images no longer lags.
- **search:** The first search after launch is about seven times faster.

## 1.1.0 - 2026-12-31

Edit before you paste, search by app and date, and more control over what stays in your history.

### Features
- **edit:** Press ⌘E to fix a text or link before you paste it. The edit changes the item in place, as plain text, and it keeps its place in the list. ⌘⏎ saves and pastes.
- **search:** Narrow a search by where and when you copied: `app:chrome`, `date:yesterday`, `date:monday`. Mix them with words: `app:terminal date:today git`.
- **privacy:** A copy that is only an API key, access token or private key is not saved. Paste still works. Turn it off in Settings → Privacy → Skip keys and tokens.
- **history:** Clear History asks for a time range: the last hour, 24 hours, 7 days, 30 days, or everything. Pinned items stay.
- **history:** Settings → Keep for removes unpinned items older than 1 day, 7 days, 30 days or 1 year. Forever is the default.
- **settings:** Settings → Privacy has a Full Disk Access row, to keep photos copied on your iPhone.

### Fixes
- **preview:** After a search, pick a result with the arrow keys or a click, then press Space to preview it.
- **preview:** PDFs and other files show their content, not just their icon.
- **preview:** A zoomed image moves in any direction with two fingers, also diagonally.
- **history:** A deleted item never shows up again on a new copy.
- **updates:** The update notification opens the news of every version you skipped.

## 1.0.5 - 2026-11-30

Fixes for the preview, the default shortcut, and copies from your iPhone or iPad.

### Fixes
- **preview:** Pinch with two fingers to zoom an image in the preview, at the point under your fingers. Pinching and ⌘+ also load the sharp full-size picture.
- **shortcut:** New installs open PasteTrove with ⌃⌘/, because ⇧⌘V is "Paste and Match Style" in many apps. If you already use PasteTrove, your shortcut stays as it is.
- **settings:** The Settings window opens with no button selected, so Space can't reset the shortcut by accident.
- **other devices:** A copy from your iPhone or iPad no longer freezes PasteTrove while it arrives.
- **other devices:** Copies from another device show as "Other Device", not as the app you had open.
- **other devices:** A photo copied in the iPhone Photos app no longer leaves a broken item. PasteTrove saves it when it has Full Disk Access, and skips it otherwise.

## 1.0.0 - 2026-11-27

PasteTrove 1.0: everything from 0.1.6 (image search, drag and drop, encrypted history and more), now with calmer updates.

### Features
- **updates:** After an update, a notification with the PasteTrove icon says what's new. Click it to read the full notes. macOS asks once to allow notifications.
- **updates:** "Later" keeps the quiet "Update to…" button in the footer; the dialog opens again only for a newer version, not every day.
- **updates:** A waiting update stays in the footer after a restart.
- **updates:** Skipped a few versions? The update dialog shows the news of every version since yours, newest first.

## 0.1.6 - 2026-11-27

### Features
- **search:** Screenshots and other images are found by the text in them. The text is read on your Mac with Apple's text recognition, once per image, by a helper that quits when done, so PasteTrove stays at about 25 MB. Right-click an image → Copy Text.
- **paste:** Paste several at once (turn it on in Settings): hold ⌘, tap item numbers or ⌘-click items, let go of ⌘, and they paste in the order picked.
- **drag:** Drag any item into another app, a document or a Finder folder. Picked items drag together, in order.
- **preview:** Zoom into images: pinch, double-click, or ⌘+ and ⌘−; swipe with two fingers to move around.
- **undo:** ⌘Z brings back the last deleted item (the last 20, while PasteTrove runs).
- **copy note:** After each copy the menu bar icon turns blue and a small "Copied" note shows an icon for what was saved. Settings → General → Show a note when copying.
- **settings:** A new Settings window with General, History and Privacy tabs. The shortcut is shown as keys.
- **ignored apps:** Settings → Privacy → Ignored Apps: copies made in these apps are never saved.

### Privacy and security
- **history:** The history is encrypted on disk (AES-GCM). Its key, `history.key`, is readable only by you and left out of Time Machine, so backups and copies of the history can't be read. Deleted and cleared items are wiped from the file. The first launch encrypts an existing history once, in a few seconds. **After that, PasteTrove 0.1.5 and older can't read the history.**
- **files:** Copying files no longer leads to "would like to access" prompts or the "Data Access Blocked" notice, and a disconnected disk can no longer stall the panel. Lists show copied files by type and a thumbnail made at copy time.
- **runtime:** The app is signed with the hardened runtime, so other programs can't load code into it to borrow its permissions.
- **links:** For half a second after a `pastetrove://` link opens the panel, ⏎ and ⌘ + number are ignored. The `preview=1` option is removed.
- **images:** Images over 100 megapixels are skipped without being decoded.
- **clipboard:** A copy is dropped if the clipboard changed while it was being read; the newer copy is checked on its own.

### Fixes
- **multi-paste:** Stops if another app comes to the front, and pastes the full text, not the list's 2,000-character preview.
- **release:** A release must be signed with the PasteTrove certificate, so every release can update itself.

## 0.1.5 - 2026-11-25

### Features
- **feedback:** Send Feedback… in the gear menu and the menu bar menu. Report a problem or suggest an idea on GitHub, or see the public roadmap. Issue forms ask for the details needed, and security problems go to a private report.
- **updates:** When a new version is ready, the panel's footer shows an Update button in place of the item count. Skip This Version hides every update sign until the next version.
- **layout:** New installs open in Grid View.

## 0.1.4 - 2026-11-25

### Features
- **paste:** ⏎, ⇧⏎, ⌘⏎, double-click and right-click Paste flash "Copied" on the item before the panel closes, like ⌘1–⌘0, so you see which item was used.
- **lists:** A thin outline fades in under the pointer in all three layouts.

## 0.1.3 - 2026-11-25

### Features
- **updates:** PasteTrove updates itself. Once a day it checks GitHub for a new version and asks before installing. Install & Relaunch downloads it, checks the checksum and that it is signed by the PasteTrove developer, then swaps it in and relaunches. Turn the daily check off in Settings, or use Check Now there.
- **size:** The app is about half as big on disk (3.3 MB to 1.7 MB) and smaller to download (under 1 MB). Search speed is unchanged.

### Fixes
- **open:** Opening PasteTrove while it runs (from Spotlight, Finder or Launchpad) shows the panel. Before, nothing happened.
- **links:** A `pastetrove://` link that starts PasteTrove no longer crashes it. The link opens the panel or Settings once the app is ready.
- **build:** Spotlight shows one PasteTrove on a Mac that builds the app from source. Local builds go to `build.noindex/`.

## 0.1.2 - 2026-11-24

### Features
- **panel:** Opens where you left off, with the same scroll position and selection. After a new copy, it opens at the top with the new item selected.
- **paste:** Pasting an item keeps its place in the history.
- **lists:** Older items show short ages: 1w, 1mo and 1y.

### Fixes
- **panel:** Readable in Light mode, and the first row no longer touches the top edge when the panel opens.
- **search:** Much faster with a large history: about 23 ms per key at 10,000 items (was 287 ms).
- **speed:** Copies made while the panel is closed cost almost nothing. Pasting a large image no longer builds a large TIFF copy each time. ⌘1–⌘0 writes the clipboard once.
- **keys:** Pressing the shortcut twice quickly opens the panel again.
- **lists:** The "Copied" outline matches the row corners in Plain List. File rows no longer read the disk on every redraw. Counts say "1 item" and "1 line".

## 0.1.1 - 2026-11-24

### Features
- **panel:** Near-black glass background, so colorful windows behind no longer tint the panel.
- **panel:** Resizable: drag any edge, and the size is remembered. Grid View adds columns as the panel gets wider.
- **lists:** Bigger rows, icons and text. Images fill a fixed rounded box (cropped to fit), so tall and wide screenshots line up.
- **keys:** ⌘0 pastes the tenth visible item. While ⌘ is held, the numbers glow and other items fade back. ⌘1–9 and ⌘0 show the "Copied" flash before pasting.
- **links:** `pastetrove://settings` and `pastetrove://about` open those windows.

### Fixes
- **paste:** A damaged item never empties your clipboard, and a failed save is undone completely.
- **panel:** The selection stays on the same item when a copy arrives while the panel is open.
- **search:** Return commits Japanese, Chinese and other input-method text instead of pasting.
- **keys:** ⌘+number no longer pastes into another app if you switch apps during the flash.
- **speed:** Lighter history loading, a memory-bounded image cache, cached file icons, no thumbnails for very large files, lighter database writes.
- **startup:** If the history file can't be opened, PasteTrove explains it instead of quitting silently.

## 0.1.0 - 2026-11-24

First release.

### Features
- **history:** Saves text, rich text, code, Markdown, colors, links, images and files, with the app each item came from. History stays after a restart.
- **panel:** Opens under the menu bar icon or with ⇧⌘V. Type to search, ⏎ to paste into the app you were using, ⇧⏎ to paste as plain text.
- **layouts:** Plain List, Rich List and Grid View, plus a large preview window (Space or ⌘Y).
- **filters:** All, Text, Code, Links, Images, Files and Pinned. Code, Markdown and color values are recognized when they are saved.
- **keys:** Hold ⌘ to show 1–9 on the visible items and paste one. ⌘C copies with a "Copied" flash. ⌘P pins, ⌘⌫ deletes.
- **menus:** Right-click an item for Paste, Copy, Preview, Pin, Open Link, Show in Finder and Delete. The gear menu has About, Settings, Pause Recording, Check for Updates, Clear History and Quit.
- **settings:** Changeable shortcut, where the panel appears, layout, launch at login, copy sound, history limits (with a confirmation before a lower limit deletes items).
- **privacy:** Skips items that password managers mark as secret. Everything stays on this Mac.
- **install:** Universal build (Apple silicon and Intel), disk image, and a Homebrew cask in this repository.
