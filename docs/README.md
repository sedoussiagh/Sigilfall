# Sigilfall documentation

> **Docs version:** see [`VERSION`](VERSION) (currently **0.9.0**). History: [`../CHANGELOG.md`](../CHANGELOG.md).

## Source of truth

The numbered docs `01` → `16` are the **only** source of truth. If two docs disagree, the more
specific one wins (e.g. `02` beats `01` on numbers) and the conflict is a bug: fix it in the same commit.
Doc `15` wins on rulings. Numbers exist twice (docs `02`/`03` and `game/data/`): always change both together.

Older full design docs are frozen in [`archive/`](archive/) and are **never edited**.

## How the docs are versioned

### 1. Docs version (SemVer)
The whole doc set has one version in [`VERSION`](VERSION): `MAJOR.MINOR.PATCH`.

| Change | Bump | Example |
|--------|------|---------|
| Typo, wording, clarification, no rule change | PATCH | 0.3.0 → 0.3.1 |
| Number tuning, new section, new feature spec | MINOR | 0.3.0 → 0.4.0 |
| Core rule or pillar change (turn structure, win condition) | MAJOR (after 1.0) | 1.2.0 → 2.0.0 |

Before 1.0 (pre-release), core changes also bump MINOR.

### 2. Per-document header
Each doc starts with:
```
> **Doc version:** 0.9.0 · **Status:** <Draft | Review | Approved for prototype | Final> · **Last updated:** YYYY-MM-DD
```
Update the header of every doc you touch, using the new set version.

### 3. Every change goes through Git
1. Branch: `docs/<short-topic>` (e.g. `docs/shade-rebalance`).
2. Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/):
   `docs(02): lower Fireball to 4 dmg`, `docs(adr): add ADR-0009 elevation`.
3. Add an entry under `[Unreleased]` in `CHANGELOG.md`.
4. Merge to `main`, then on release: bump `VERSION`, move `[Unreleased]` to a new version, tag:
   `git tag -a docs-v0.5.0 -m "Docs 0.5.0"`.

### 4. Decisions = ADRs
Any important or debated decision gets an **ADR** (Architecture/Design Decision Record) in
[`decisions/`](decisions/) using [`templates/adr-template.md`](templates/adr-template.md).
ADRs are append-only: to change a decision, write a new ADR that **supersedes** the old one.

### 5. Snapshots
At each MINOR docs release that changes many rules, copy the full set to `archive/vX.Y/`.
Git tags already keep history; snapshots are for quick reading by non-developers.

### 6. Game versions (from M0)
The game uses its own tags `vX.Y.Z` (`v0.1.0` = first graybox build). Each game release notes
which docs version it implements in `CHANGELOG.md`.

## Index

| # | Doc | Status |
|---|-----|--------|
| 01 | [Vision & design](01-vision-and-design.md) | Approved for prototype |
| 02 | [Classes & combat](02-classes-and-combat.md) | Approved for prototype |
| 03 | [Maps & Sigil Shards](03-maps-and-shards.md) | Approved for prototype |
| 04 | [Character creator](04-character-creator.md) | Draft |
| 05 | [Art style guide](05-art-style-guide.md) | Draft |
| 06 | [Blender → Godot pipeline](06-asset-pipeline.md) | Draft |
| 07 | [Technical architecture](07-technical-architecture.md) | Approved for prototype |
| 08 | [AI design](08-ai-design.md) | Approved for prototype |
| 09 | [Networking](09-networking.md) | Draft |
| 10 | [UI/UX](10-ui-ux.md) | Draft |
| 11 | [Audio](11-audio.md) | Draft |
| 12 | [Progression & healthy engagement](12-progression-and-healthy-engagement.md) | Draft |
| 13 | [Roadmap](13-roadmap.md) | Approved for prototype |
| 14 | [Assessment](14-assessment.md) | Review |
| 15 | [Rules reference](15-rules-reference.md) | Approved for prototype |
| 16 | [M0 tasks](16-m0-tasks.md) | Approved for prototype |
| 17 | [M2 tasks](17-m2-tasks.md) | Draft |
| 18 | [Backlog](18-backlog.md): open tasks | Draft |
| 19 | [Plaza](19-plaza.md): analysis and plan for the HD hub | Draft |

## Decisions (ADRs)

| ADR | Title | Status |
|-----|-------|--------|
| [0001](decisions/ADR-0001-godot-3d.md) | Godot 4 with real-time stylized 3D | Accepted |
| [0002](decisions/ADR-0002-swift-abilities.md) | Swift abilities (one free ability per turn) | Superseded by 0016 |
| [0003](decisions/ADR-0003-sigil-stacks.md) | Sigil stacks as the anti-stalemate engine | Accepted |
| [0004](decisions/ADR-0004-pure-rules-engine.md) | Rules engine independent from presentation | Accepted |
| [0005](decisions/ADR-0005-graybox-first.md) | 2D graybox before any 3D | Accepted |
| [0006](decisions/ADR-0006-async-before-live.md) | Async online before live online | Accepted |
| [0007](decisions/ADR-0007-business-model.md) | Premium early access, cosmetics only | Proposed |
| [0008](decisions/ADR-0008-four-directional-grid.md) | 4-directional movement, Manhattan ranges | Accepted |
| [0009](decisions/ADR-0009-shard-pickup-and-timing.md) | Shards are collected at end of turn, first one on round-turn 2 | Superseded by 0017 |
| [0010](decisions/ADR-0010-sigil-burn.md) | Sigil Burn guarantees the end of a round | Accepted |
| [0011](decisions/ADR-0011-odd-grids.md) | Odd map dimensions, 17×13 standard | Accepted |
| [0012](decisions/ADR-0012-launch-scope.md) | Smaller launch scope | Accepted |
| [0013](decisions/ADR-0013-ai-dev-agent.md) | AI developer agent with small, scoped tasks | Accepted |
| [0014](decisions/ADR-0014-start-m2-early.md) | Start M2 before the M0 playtest | Accepted |
| [0015](decisions/ADR-0015-mobile-renderer.md) | Godot's Mobile renderer | Accepted |
| [0016](decisions/ADR-0016-action-points.md) | Action points instead of one action and one Swift | Accepted |
| [0017](decisions/ADR-0017-shards-anywhere.md) | Shards land anywhere and are taken on the way | Accepted |
| [0018](decisions/ADR-0018-damage-ranges-and-critical-hits.md) | Damage ranges and critical hits | Accepted |
| [0019](decisions/ADR-0019-relay-for-friends.md) | A relay with codes to play with a friend anywhere | Accepted |
| [0020](decisions/ADR-0020-final-heroes-early.md) | Final hero models before the playtest | Accepted |
