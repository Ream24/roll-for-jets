# Roll for Jets: design (DRAFT, needs Ream and friend to confirm)

Everything below is a starting guess from the name. Change it freely.

> **Outdated in places:** `INTRO.md` now holds Ream's introduction to the game (roll jet *parts*, start with a wooden plane, fly a long biome track past obstacles for distance and leaderboard rank). Where this draft disagrees, `INTRO.md` wins until the draft is rewritten.

## Core loop

1. Player presses **Roll**.
2. The server picks a jet by rarity odds.
3. The player gets the jet in their inventory and can fly it.
4. Better jets earn more coins or unlock new areas, so players keep rolling.

## Systems

- **Rolling:** weighted random pick, done on the server. Luck boosts later.
- **Jets:** a config list with name, rarity, model name, speed.
- **Inventory + saving:** DataStore, saves rolled jets and coins.
- **Flying:** spawn the chosen jet and let the player fly it.
- **UI:** Roll button, roll animation, inventory screen.

## Rarities (placeholder odds)

| Rarity | Chance |
|---|---|
| Common | 1 in 2 |
| Uncommon | 1 in 5 |
| Rare | 1 in 20 |
| Epic | 1 in 100 |
| Legendary | 1 in 1,000 |

## Open questions

- Single-player rolling only, or trading and dogfights too?
- What do coins buy?
