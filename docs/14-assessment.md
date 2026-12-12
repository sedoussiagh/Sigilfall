# 14 — Assessment & Success Outlook

> **Doc version:** 0.3.0 · **Status:** Review · **Last updated:** 2026-12-12

An honest look at the project as designed in v0.3.

## 1. Ratings

| Area | v0.3 | v0.4 | Comment |
|------|------|------|---------|
| Concept & originality | 8 | 8 | Dofus-like duel with an avatar is a clear, appealing niche |
| Rules clarity | 7.5 | 8.5 | One pickup rule, no endless rounds, every edge case has a ruling in doc 15 |
| Balance (on paper) | 5.5 | 5 | Placeholder numbers; bot simulations show Shade is far too weak (see below) |
| Documentation | 8.5 | 9 | Rules reference, real data files, M0 tasks with acceptance tests |
| Feasibility (small team) | 5 | 6.5 | 14 creator meshes instead of ~27, live and mobile after launch, AI dev agent |
| Market potential | 6.5 | 6.5 | Niche but real; depends on looks and community |

These are self-assessments of a paper design. Only the M0 playtest can raise or lower them for real.

**Known balance problem:** with the current placeholder numbers, bot-vs-bot simulations (`tools/balance/`) give
these average win-rates: Kael 83%, Warden 65%, Pyra 38%, Shade 14%. Kael beats Pyra in 87% of matches, and those are
the two M0 classes. Bots are crude, but gaps this large are not noise. Expect to tune Kael vs Pyra before the M0
playtest (task M0-17) and Shade in M1.

## 2. Strengths

- Turn-based 1v1 = small, deterministic, cheap to network, easy to test with bots.
- Strong anti-stalemate design without timers.
- Personal avatar = identity, streamer/screenshot appeal, cosmetic revenue potential.
- Healthy-engagement stance is a marketing differentiator.

## 3. Top risks & mitigations

| # | Risk | Prob. | Impact | Mitigation |
|---|------|-------|--------|------------|
| 1 | Scope: 3D + creator + VFX + online is too much | High | High | Graybox first, milestone gates, primitives as placeholders, cut creator options before cutting quality |
| 2 | The duel isn't fun enough | Med | High | M0 answers it for cheap; iterate numbers before any art |
| 3 | Low online population (1v1 needs players) | High | High | Strong vs AI + local, async first, premium model, Discord community early |
| 4 | Art quality below expectations | Med | High | Style guide, small asset count, consider outsourcing characters/VFX in M2–M3 |
| 5 | Balance of 4 asymmetric classes (Shade already too weak) | High | Med | Headless sims every build, data-driven tuning |
| 6 | Solo-dev burnout | Med | High | Part-time estimates, playable at every milestone, public devlog for motivation |
| 7 | Godot/Blender upgrades break pipeline | Low | Med | Pin versions per milestone (README) |

## 4. KPIs for go/no-go

| Milestone | Metric | Target |
|-----------|--------|--------|
| M0 | Playtest fun score | ≥ 4/5 in 7 of 10 matches |
| M1 | Sim win-rates | all matchups 40–60% |
| M2 | External testers who'd replay | ≥ 4 of 5 |
| M6 | Steam wishlists before EA | 5,000+ (good), 15,000+ (great) |
| M6 | Demo median playtime | ≥ 30 min |
| EA | Positive reviews | ≥ 80% |

## 5. Budget notes (indicative)

- Engine and tools: free (Godot, Blender, Nakama self-hosted).
- Server: small VPS for async (~€10–20/month at start).
- Biggest optional costs: character art/rigging, VFX help, music, store capsule art.
- Steam Direct fee per game.

## 6. Outlook

With v0.4, Sigilfall is a **coherent, buildable** design. Its success depends less on the rules
(now precise on paper) than on two things: **the M0 playtest confirming the fun**, and **M2
delivering the "every cast is a moment" feel**. If both gates pass, a premium early access with
async online is a realistic, low-risk launch path for a small team.
