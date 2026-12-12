# ADR-0015 — Godot's Mobile renderer

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** docs/05, docs/07

## Context
The first 3D view ran at 26 fps at 1080p on integrated graphics (Intel UHD 620). Target: 60 fps on an Iris Xe or GTX 1060.

## Options considered
Same scene, 1920×1080, Intel UHD 620, MSAA 2×:
1. **Forward+**: 27 fps. Offers effects the toon style doesn't use.
2. **Mobile**: 49 fps, 67 with a 2048 shadow map. Same picture.
3. **Compatibility (OpenGL)**: 60 fps, 75 with a 2048 shadow map, but light and colors differ, and reduced 3D resolution is slower.

## Decision
Mobile renderer on every platform, with three quality levels (`ViewSettings`).

## Consequences
Runs on weak PCs, and phones later use the same renderer. No SSAO, SSR or volumetric fog; at most 8 lights per mesh.

## Revisit when
The art direction needs one of the missing effects.
