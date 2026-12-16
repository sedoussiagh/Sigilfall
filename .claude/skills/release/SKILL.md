---
name: release
description: Version, tag and publish Sigilfall docs or game builds. Use when asked to release, tag or bump a version.
---

# Release

Docs use `docs-vX.Y.Z` (`docs/VERSION`), game builds use `vX.Y.Z`. Version rules: `docs/README.md`.

1. Clean tree, tests green.
2. In `CHANGELOG.md`, move `[Unreleased]` under the new version and date; keep an empty `[Unreleased]`.
3. Docs release: update `docs/VERSION`, the version in `docs/README.md`, and the header of each changed doc.
4. If rules or data changed: update `rules_version` in `game/data/rules.json`.
5. Commit `chore(release): docs X.Y.Z` (or `vX.Y.Z`), then an annotated tag.
6. Show the user what will be pushed. Push the branch and tag only with their agreement.

## Game build for testers
1. New version in `game/project.godot` (`config/version`) and `game/export_presets.cfg` (four lines: two Windows, two macOS), `docs/playtests/M2.md` and card M2-08.
2. `tools/export.sh` makes `game/build/Sigilfall-<version>-windows.zip` and `-macos.zip` (universal app, ad-hoc signed, not notarized; needs the `macos.zip` export template). The Mac build cannot be run here: a tester on a Mac checks it. Test the Windows one: `tools/online.sh shade:illusionist pyra "<exe>"`.
3. Full tests, commit, annotated tag. With the user's agreement: push `main` and the tag, then
   `gh release create vX.Y.Z <both zips> --prerelease --title … --notes-file …`: notes in French, two lines in English at the end, saying that both players need the same version.
4. Compare the size and sha256 of the files online with the local ones.
