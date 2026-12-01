---
name: release
description: Release a new PasteTrove version - release branch, Info.plist and CHANGELOG, signed build with scripts/release.sh, verification, release PR, GitHub release with zip, dmg and dSYM, Homebrew cask, roadmap board to Shipped. Use when the owner says "release", "ship x.y.z" or "cut a release".
---

# Release (PasteTrove)

Each push, merge and `gh release create` waits for the owner's word ("push", "merge" or "auto merge", "release").

## Version

Features bump the minor (1.1.0). A fix-only release ends in .5 (1.1.5). The patch stays below 10. Read the current version from `Info.plist` (`CFBundleShortVersionString`, `CFBundleVersion`).

## Steps

1. `git checkout main && git pull`, then `git checkout -b release/x.y.z`.
2. `Info.plist`: new version and build number.
3. `CHANGELOG.md`: a new `## x.y.z - YYYY-MM-DD` section on top: one summary sentence, then `### Features` and/or `### Fixes` with one `- **topic:** …` line per user-facing change, plain words (the update dialog and the "updated" notification read these lines; `Updater.topics` takes the bold word). Say if the release is one-way (data a previous version cannot read).
4. `scripts/release.sh`: needs the local signing certificate (`scripts/create-signing-cert.sh` once per Mac). It builds universal, writes `dist/PasteTrove-x.y.z.zip`, `dist/PasteTrove.dmg`, the dSYM, and the zip's sha256 into `Casks/pastetrove.rb`.
5. Verify:
   - `lipo -archs` on the binary shows `x86_64 arm64`.
   - `codesign --verify --deep --strict` passes, and `codesign --verify -R '=<designated requirement of the installed app>' <new app>` passes, so the in-app updater accepts it (leading `=` inside the quotes).
   - `shasum -a 256` of the zip equals the cask's `sha256`.
   - `swift test` passes.
6. Commit `Improved: PasteTrove x.y.z`, push, open the PR (template, Impact = what ships), wait for the `test` check.
7. After the owner's merge: `gh release create vx.y.z --target <merge sha> --title "PasteTrove x.y.z" --notes-file <changelog section> dist/PasteTrove-x.y.z.zip dist/PasteTrove.dmg dist/PasteTrove-x.y.z-dSYM.zip`.
8. Check the Homebrew cask installs the new zip (`brew upgrade --cask` on a tap checkout or `brew fetch` with the sha).
9. Board: every PR in this release → **Shipped**. Memory or notes: record the tag and merge sha.

## Gotchas

- An ad-hoc build can never update itself (the updater checks the certificate), so never release one.
- A test run of the app binary shares the owner's real defaults (`lastRunVersion`, panel size): restore what a test changed.
- Never stack a PR on a branch merged with `--delete-branch`: deleting the base closes the stacked PR.
