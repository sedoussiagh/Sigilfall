# ADR-0004 — Rules engine independent from presentation

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.3.0
- **Affects:** docs/07, docs/08, docs/09

## Context
The same rules must run in the graybox, the 3D game, the AI, headless balance sims and the online server.

## Options considered
1. **Rules inside nodes/scenes** (typical Godot style): fast to start, impossible to reuse headless and hard to test.
2. **Pure GDScript RefCounted engine**, commands in, events out, deterministic.

## Decision
Pure, deterministic GDScript engine in game/core/ with no dependency on nodes, scenes, time or global RNG.

## Consequences
Testable with GUT, replays and online validation come almost for free, graybox → 3D swap is safe. Requires discipline (dependency rule) and an EventPlayer in the presentation.

## Revisit when
If GDScript performance blocks the AI (then move hot paths to C# or GDExtension, keeping the API).
