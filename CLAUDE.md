# PasteTrove

> **Separate project.** This repo is NOT part of the FluentCommunity plugins in the parent `plugins/` folder. This file and `.claude/` override any parent CLAUDE.md: no plugin-scope question, no `riyad-…` branch names, no `my-prs.md`, no WordPress rules.

A native macOS clipboard manager (GitHub `tawsifahmed/pastetrove`, public, MIT). Swift, SwiftPM, AppKit + SwiftUI, SQLite, no third-party packages. Ships as a signed zip and dmg on GitHub Releases and a Homebrew cask.

- **Motto:** lean, native, fast. A solid foundation under a nice UI: engineered, never vibe-coded.
- After any mistake or review finding, append one entry (mistake → rule) to `.claude/tasks/lessons.md`.

## Core principles

1. **Lean first.** Code already in the repo, then an Apple framework, then about 20 lines of our own. Never a package. No abstraction before its second caller; the second copy is extracted.
2. **Private by default.** Local only, no network except the updater. History is encrypted (AES-GCM, key file 0600). Concealed and transient clipboard types are never saved. Other apps' private or temporary files and `/Volumes` are never opened. Clip text is never logged.
3. **The main thread never blocks.** Disk, image decoding, Vision and remote copies run off it or on demand. No polling where an event exists.
4. **Quiet on the Mac.** Small memory, no fan: the panel and preview do work only while open, caches are bounded.
5. **Native feel.** Follow macOS conventions (keys, menus, Quick Look, Dark/Light). New behaviour that changes a habit ships behind a Settings toggle, off by default.
6. **Proof, not claims.** A failing test first for logic; every PR shows how it was tested, screenshots rendered offscreen, and its impact (memory, queries, work per key press).

## Stack and commands

- `swift build` · `swift test` (Swift Testing, CI job `test` on macos-15 is a required check, strict) · `swift build -c release`
- `scripts/build.sh` (build to `build.noindex/`) · `scripts/build.sh install` (to /Applications, relaunch) · `scripts/release.sh` (release files + cask sha; needs the local signing certificate)
- Demo data: `PASTETROVE_DATA_DIR=<dir>`; updater test: `PASTETROVE_UPDATE_URL`. Both carry over a relaunch.

## Folder map

`Sources/PasteTrove/`: `main.swift` app delegate, paste path, menus · `Monitor` clipboard capture and pasteboard writes · `Store` SQLite, encryption, trim · `Model` list state, search, edit · `Panel` panel controller, keys, `PanelView` · `Rows` list and grid cells · `Preview` preview panel, zoom · `Cache` thumbnails, app names, Quick Look · `ImageText` Vision OCR helper process · `Settings`, `Updater`, `About`, `CopyPill`, `TextStyle`, `BrandMark`. `Tests/PasteTroveTests/`. `Casks/`, `scripts/`, `docs/images/`.

Rules: `.claude/rules/build-gate.md` (read before code). Reviewers: `.claude/agents/`. Skills: `.claude/skills/`.

## Engineering standards (short)

- Match the surrounding code: naming, comment density (one short line, or none), plain-English doc comments.
- File ≤ 700 lines, function ≤ 60. Split, never raise the limit.
- SQLite writes that belong together run in one transaction (all or nothing). Never edit a shipped migration; migrations go one way, and the release notes say so.
- SwiftUI: avoid `@Published` churn that redraws the list per key press; the list is not drawn while it is hidden.
- Every user-facing string is plain, short, and says what happens.

## Workflow

- One change = one branch = one PR, from `main` into `main`. Branches: `feat/<slug>`, `fix/<slug>`, `improve/<slug>`, `chore/<slug>`, `release/x.y.z`.
- Plan first: a short design for the owner's OK before any feature code. Bug fixes and clear lean or efficiency improvements need no decision. Each feature plan gets a challenge pass by `.claude/agents/pastetrove-architect.md`.
- Order: failing test → code → `swift build -c release && swift test` → `pr-pre-review` → show the diff → push only on the owner's "push".
- Commit and PR titles: `Added|Improved|Fixed|Removed|Security: Title Case Subject`, user-friendly (they feed release notes). No `Co-Authored-By` trailer, no "Generated with" footer. Never amend or force-push; a fix is a new commit. The owner merges (merge commits), unless they say "you merge".
- PR body: `.github/pull_request_template.md`. Screenshots via the `pr-screenshots` skill, demo data only, no personal files.
- Every feature or user-facing fix PR goes on the "PasteTrove Roadmap" board: In Progress while open or merged, Shipped once released.
- Versions: features bump the minor (1.1.0), fix releases end in .5 (1.1.5), patch stays below 10. Release steps: `release` skill.

## Testing on the real Mac

Never touch the owner's mouse, keyboard, clipboard or screen. Prefer offscreen renders and unit tests. A live test uses a demo data dir, sends keys only to the demo process (`CGEvent.postToPid`), and reads real data read-only.
