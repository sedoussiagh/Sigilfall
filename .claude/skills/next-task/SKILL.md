---
name: next-task
description: Build the next Sigilfall card of the "Ready" column of the project board (or the task id given), test it and commit it. Use when asked to continue development or do task M1-xx.
argument-hint: "[task id]"
context: fork
agent: sigilfall-dev
---

Task requested: $ARGUMENTS (if empty, the top card of the Ready column).

1. `git status --short`: if there are uncommitted changes you didn't make, stop and report them.
2. `node tools/backlog.mjs --next $ARGUMENTS` prints the card to build: number N, steps, rulings, what to read, acceptance.
   If it prints `NOTHING TO BUILD`, stop and report its reasons. Never pick a card that isn't in Ready, unless its id was given.
   The text printed is the spec. If it differs from `docs/18-backlog.md`, the owner edited the card: copy the change into the doc.
3. `tools/board.sh "In progress" N`.
4. Read only the sections it names, e.g. `grep -n "^## " docs/15-rules-reference.md`, then read that line range.
5. Load the matching skill, then build it: tests first, one test per **Accept** item. The card's **Proposed rulings** are accepted:
   write them in doc 15 in the same commit. If another rule question comes up, stop and ask.
6. Full `tools/test.sh`. If Godot is missing, stop and say so; don't commit untested code.
7. Tick the steps really done in `docs/18-backlog.md`. Commit as `feat(<scope>): <what> (M1-xx)`, with `Closes #N` in the body if every
   step is done, else `Refs #N`.
8. `node tools/backlog.mjs --update M1-xx` (shows the ticked steps on the card). If every step is done, `tools/board.sh "In review" N`;
   else leave it in progress and say what is left. Don't push: on push, GitHub closes the issue and moves the card to Done.
   Don't start another card.
