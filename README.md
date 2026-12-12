# Sigilfall

**A 1v1 turn-based tactical duel.** Create your own duelist, then fight to the death on
Dofus-inspired maps, with 3D movement, spells and effects. Learn it in one minute,
**15–25 minute** matches, desktop-first and mobile-later.

> **Status:** Playable in 3D against the computer or a friend (one window each), with four heroes and three maps (placeholder shapes, unbalanced numbers).
> Next: playtest (see [`docs/16-m0-tasks.md`](docs/16-m0-tasks.md)).

## Play it

Install Godot 4.7 and set the `GODOT` variable to its executable, then run `play.cmd` (Windows) or
`"$GODOT" --path game`. Choose a hero, type your name, play. Texts are in English and French.

**With a friend:** each opens the game. One clicks "With a friend" then "Create a match"; the other types the address shown and joins.
On the same PC, open the game twice and keep the address `127.0.0.1`. Windows may ask to allow the game on your private network.

---

## The pitch (30 seconds)

Two heroes. One grid. Six abilities each, one of them an ultimate. Every turn: **move, and spend
6 action points on any combo of spells**. Fight over the **Sigil Shards**: walk over
one and your hits get stronger for the rest of the round. **First to 2 eliminations wins.**

## Core pillars

1. **Simple to learn, hard to master**: 6 abilities, deep positioning, terrain and reads.
2. **Every cast is a moment**: heavy juice on movement and spells.
3. **Yours**: full cosmetic avatar personalization.
4. **Healthy fun**: short matches, no grind, no FOMO, no pay-to-win.

## Documentation (read in order)

| # | Document | What you need it for |
|---|----------|----------------------|
| 01 | [Vision & design](docs/01-vision-and-design.md) | The game in one page |
| 02 | [Classes & combat](docs/02-classes-and-combat.md) | Exact rules and numbers |
| 03 | [Maps & Sigil Shards](docs/03-maps-and-shards.md) | Terrain, spawns, map file format |
| 04 | [Character creator](docs/04-character-creator.md) | Options, data model, save format |
| 05 | [Art style guide](docs/05-art-style-guide.md) | Palette, shading, budgets |
| 06 | [Blender → Godot pipeline](docs/06-asset-pipeline.md) | Export, naming, rig, animations |
| 07 | [Technical architecture](docs/07-technical-architecture.md) | **Start here to code** |
| 08 | [AI design](docs/08-ai-design.md) | Bot logic and difficulty |
| 09 | [Networking](docs/09-networking.md) | Async, then live online |
| 10 | [UI/UX](docs/10-ui-ux.md) | Screens, HUD, input, tutorial |
| 11 | [Audio](docs/11-audio.md) | Sound list and mixing |
| 12 | [Progression & healthy engagement](docs/12-progression-and-healthy-engagement.md) | Unlocks and anti-dark-pattern policy |
| 13 | [Roadmap](docs/13-roadmap.md) | Milestones, gates, first backlog |
| 14 | [Assessment](docs/14-assessment.md) | Risks, KPIs, honest outlook |
| 15 | [Rules reference](docs/15-rules-reference.md) | Exact rulings, edge cases and test values |
| 16 | [M0 tasks](docs/16-m0-tasks.md) | **What to build next**, task by task |
| 17 | [M2 tasks](docs/17-m2-tasks.md) | 3D vertical slice, task by task |

Decisions are recorded in [`docs/decisions/`](docs/decisions/). How the docs are versioned:
[`docs/README.md`](docs/README.md). History: [`CHANGELOG.md`](CHANGELOG.md).

## Tooling

| Tool | Version | Role |
|------|---------|------|
| [Godot](https://godotengine.org/download/windows/) | **4.7.x** (stable, standard build, GDScript) | Game engine |
| [Blender](https://www.blender.org/download/) | **5.3** or **5.2 LTS** | Modeling, rigging, animation |
| [Git](https://git-scm.com/) + [Git LFS](https://git-lfs.com/) | latest | Version control (LFS for binary assets) |
| [Node.js](https://nodejs.org/) LTS | optional | Runs the Godot MCP server used by the AI agent |
| [uv](https://docs.astral.sh/uv/) | optional, from M2 | Runs the Blender MCP server used by the AI agent |
| Java 17+ | optional | Balance simulator in `tools/balance/` |
| [Claude Code](https://claude.com/claude-code) | optional | Runs the `sigilfall-dev` agent in `.claude/` |

> Pin exact versions at the start of each milestone and upgrade only between milestones.

## Dev setup

1. Install Godot 4.7.x, Blender 5.3 / 5.2 LTS, Git and Git LFS (`git lfs install`).
2. Clone: `git clone https://github.com/sedoussiagh/Sigilfall.git`
3. Read docs 01 → 03, then 07.
4. Do the tasks of [`docs/16-m0-tasks.md`](docs/16-m0-tasks.md) in order. `M0-01` creates the Godot project in `game/`.

### With the AI developer agent
Open Claude Code in this folder and type `/next-task`: it builds the top card of the **Ready** column of the [project board](https://github.com/users/sedoussiagh/projects/5), tests it and commits it. The tasks are described in [docs/18](docs/18-backlog.md).
How it works and how to keep it cheap: [`.claude/README.md`](.claude/README.md).

## Repository layout

```
Sigilfall/
├── README.md
├── CHANGELOG.md             # project + docs history (SemVer)
├── .gitignore / .gitattributes / .editorconfig
├── CLAUDE.md                # short project context for AI agents
├── .claude/                 # developer agent + skills
├── docs/
│   ├── README.md            # docs index + versioning rules
│   ├── VERSION              # current docs version
│   ├── 01 … 16-*.md         # source of truth
│   ├── decisions/           # ADRs (architecture & design decisions)
│   ├── templates/           # ADR and doc templates
│   └── archive/             # frozen snapshots of older versions
├── tools/
│   └── test.sh              # headless tests, short output
│   └── balance/run.sh       # bot-vs-bot matches on the real engine
├── game/                    # Godot project (data/ is ready, the rest comes with M0)
└── art/                     # Blender sources (created in M2, Git LFS)
```

## License

To be decided (see [ADR-0007](docs/decisions/ADR-0007-business-model.md) for the business model).
