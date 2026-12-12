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
