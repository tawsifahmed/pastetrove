# Build gate (before code)

Pointers only. The judgement checks live in the reviewers; CI holds build and tests.

1. **Search first.** New helper, file or framework: `.claude/skills/search-first/SKILL.md`. Reuse what the repo has.
2. **Open the lens for the file you touch:**
   - `Store.swift`, any SQL or migration: `.claude/agents/store-reviewer.md`
   - any `try?`, `guard … else { return }`, `??` fallback, SQLite return value: `.claude/agents/silent-failure-hunter.md`
   - SwiftUI views, `Panel`, `Preview`, `Rows`, timers, threads, caches: `.claude/agents/macos-native-reviewer.md`
   - `Monitor`, `Store` encryption, file URLs, `pastetrove://`, `Updater`, `scripts/`, `.github/workflows`, `Casks/`: `.claude/agents/privacy-reviewer.md`
3. **Test first** for logic in `Store`, `Model`, `Monitor`, `Updater`: a Swift Testing test that fails before the change.
4. **Before commit:** `swift build -c release && swift test`, then `.claude/tasks/lessons.md` for a repeat of a past mistake.
