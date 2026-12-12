# ADR-0013 — AI developer agent with small, scoped tasks

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.4.0
- **Affects:** .claude/, CLAUDE.md, docs/16

## Context
Development is done largely with an AI agent. Cost comes mainly from context: re-reading all docs, long sessions
and long test output.

## Options considered
1. **One large prompt with all the docs**: simple, expensive on every turn.
2. **Several specialist agents**: each one starts cold and reads the context again.
3. **One agent, a short CLAUDE.md, skills loaded on demand, tasks that list what to read**.

## Decision
Option 3, on a mid-size model by default. A larger model only for a blocked task or a design decision.

## Consequences
Docs must keep stable section numbers, because tasks point to them. One task per session.

## Revisit when
Tasks regularly need more than two attempts with the default model.
