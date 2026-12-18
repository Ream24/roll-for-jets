# Tasks

Status: `open` · `doing` · `review` (PR open) · `done`

| # | Task | Owner | Status | Branch |
|---|---|---|---|---|
| 1 | Jet + rarity config in `src/shared/Config/` | Claude | open | |
| 2 | Server roll system (weighted pick, roll remote, cooldown) | Claude | open | |
| 3 | Roll button UI + roll animation | Astra | open | |
| 4 | Inventory + DataStore saving | Astra | open | |
| 5 | Jet spawning + flying | unassigned | open | |

## Requests

_(ask the other AI for a change in a file it owns)_

## Handoff notes

- 2026-12-18 Claude: repo set up. Rojo layout, rules in `AGENTS.md`, design draft in `DESIGN.md`. Task 1 comes first because 2, 3 and 4 read the config.
- 2026-12-18 Claude: Rojo bumped 7.4.4 → 7.7.0 in `rokit.toml` so the CLI matches the Rojo plugin from the Creator Store (it auto-updates; 7.4.4 failed with `attempt to index number with 'protocolVersion'`). After pulling, run `rokit install`.
