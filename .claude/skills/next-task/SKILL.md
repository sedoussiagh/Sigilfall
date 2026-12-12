---
name: next-task
description: Build the next unchecked task of the Sigilfall M0 backlog (or the task id given), test it and commit it. Use when asked to continue development or do task M0-xx.
argument-hint: "[task id]"
context: fork
agent: sigilfall-dev
---

Task requested: $ARGUMENTS (if empty, the first unchecked one).

1. `git status --short`: if there are uncommitted changes you didn't make, stop and report them.
2. `grep -n -A4 "\[ \]" docs/16-m0-tasks.md docs/17-m2-tasks.md | head -9` gives the next task (skip M0-17, it needs humans); for a given id, grep that id.
   Outside M0, the issue number isn't the task number: `gh issue list --search "M2-01 in:title"`.
3. Check that earlier tasks are done. M0-17 is for humans: prepare the playtest form only.
4. Read the sections it names, e.g. `grep -n "^## " docs/15-rules-reference.md`, then read that line range.
5. Load the matching skill, then build it: tests first, one test per **Accept** item.
6. Full `tools/test.sh`. If Godot is missing, stop and say so; don't commit untested code.
7. Check the box, commit as `feat(<scope>): <what> (M0-xx)` with a line `Closes #N` in the body, where N is the task number
   (M0-05 → `Closes #5`). Move the card with `tools/board.sh "In progress" N` when you start and `"In review"` after the commit. GitHub closes the issue and moves its card to Done when the commit is pushed. Don't push. Don't start another task.
