# Tasks

Status: `open` · `doing` · `review` (PR open) · `done`

Based on `INTRO.md`. Each task owns the files listed; don't edit another task's files while it is `doing` (use "Requests" below).

## Who does what, and why

- **Claude** runs on Ream's PC with `rojo serve` live in Studio, so Ream can playtest each change right away. Claude takes the foundation everything else reads (config, stats), and the systems that depend on feel: flying, the track, rolling, VFX.
- **Astra** works from GitHub in the cloud without Studio. Astra takes self-contained systems that can be built from a clear interface: saving, UI screens, leaderboard, obstacle types.
- **Humans** (Ream and friend) build what code can't: the 3D models, the biome maps (Team Create), VFX art, and the final call on odds and balance.

## Board

| # | Task | Owner | Files | Needs | Status | Branch |
|---|---|---|---|---|---|---|
| 1 | Rewrite `DESIGN.md` from `INTRO.md`: part slots, stats, rarity tiers, currency, the run loop (Ream and friend confirm) | Claude | `DESIGN.md` | — | open | |
| 2 | Parts + rarity config, stat schema, the starter wooden plane | Claude | `src/shared/Config/` | 1 | open | |
| 3 | Player data + saving: inventory, equipped parts, currency, best distance (session-locked DataStore) | Astra | `src/server/Data/` | 1 | open | |
| 4 | Server roll system: weighted pick by rarity, cooldown, luck/pity, roll remote | Claude | `src/server/Roll/` | 2, 3 | open | |
| 5 | Plane builder: equipped parts → plane model + combined stats | Claude | `src/server/Plane/`, `src/shared/PlaneStats.luau` | 2 | open | |
| 6 | Flying + runs: flight controller, server-checked distance, run start/finish | Claude | `src/client/Flight/`, `src/server/Run/` | 5 | open | |
| 7 | Roll UI + roll reveal animation (bigger effects for rarer rolls) | Astra | `src/client/UI/Roll/` | 4 | open | |
| 8 | Inventory + equip UI | Astra | `src/client/UI/Inventory/` | 3, 5 | open | |
| 9 | Leaderboard: global best distance (OrderedDataStore) + board UI | Astra | `src/server/Leaderboard/`, `src/client/UI/Leaderboard/` | 3, 6 | open | |
| 10 | Track system: long track in biome segments, obstacle interface, segment loading | Claude | `src/server/Track/`, `src/shared/Config/Biomes.luau` | 6 | open | |
| 11 | Obstacle types (rings, walls, moving hazards…) built on task 10's interface | Astra | `src/shared/Obstacles/` | 10 | open | |
| 12 | VFX library: rarity auras on parts, engine trails, biome effects | Claude | `src/client/VFX/` | 5 | open | |
| 13 | Models + maps: wooden plane, part models, biome builds, VFX art | Humans | Studio (Team Create) | 1 | open | |

Order: 1 → 2 and 3 → the rest. Astra can start task 3 as soon as task 1 is merged.

## Requests

_(ask the other AI for a change in a file it owns)_

## Handoff notes

- 2026-12-18 Claude: repo set up. Rojo layout, rules in `AGENTS.md`, design draft in `DESIGN.md`. Task 1 comes first because 2, 3 and 4 read the config.
- 2026-12-18 Claude: board rebuilt from `INTRO.md` (rolling jet parts, wooden starter plane, long biome track, leaderboard). The old tasks 1–5 are folded into the new ones. New remotes still go in `src/shared/Remotes.luau` only; add yours without touching the other AI's lines.
