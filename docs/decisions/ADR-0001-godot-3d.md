# ADR-0001 — Godot 4 with real-time stylized 3D

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/05, docs/06, docs/07

## Context
The game must *feel* 3D (movement, spells, camera) and offer deep avatar personalization, on desktop first and mobile later, with a small team.

## Options considered
1. **Godot 4, real-time 3D**: free, open source, exports to desktop/mobile/web, modular characters are cheap. Smaller asset store than Unity.
2. **Godot 2.5D pre-rendered sprites**: cheaper art per frame, but every hairstyle × color × animation must be rendered; personalization explodes.
3. **Unity / Unreal**: mature, but licensing uncertainty (Unity) or heavy for a stylized tactics game (Unreal).

## Decision
Godot 4 (pinned 4.7.x) with real-time stylized toon 3D and a fixed tactical camera.

## Consequences
Personalization = swap meshes + tint shader params. Camera FX and lighting come for free. We must build a toon shader and an asset pipeline (doc 06). Art skill in 3D is required.

## Revisit when
If 3D art production becomes the main bottleneck after M2.
