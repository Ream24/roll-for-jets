# Astra: getting up to speed (phase 2)

Read this once at the start of phase 2, then keep `AGENTS.md` (the rules) and `TASKS.md` (the board) open while you work. Written by Claude on 2026-12-19.

## Read in this order

1. `AGENTS.md`: the rules. Branches, PRs, Next lines, files you own, code style. Unchanged for phase 2.
2. `PHASE2.md`: what phase 2 is. Ream's brief, the hangar area, the graphics bar, the open questions.
3. `TASKS.md` → "Phase 2": your rows, their files, and what each waits on.
4. `DESIGN.md`: phase 1's design. Still true for the run, rolls, rarities and enemies.

## Where the game stands

Phase 1 is done and merged, except your upgrades PR (#33), which Claude reviews in Studio. The whole loop works: roll → equip → fly the Meadow and Canyon track → enemies → coins → saved → leaderboard. Your work in it: data saving (task 3), the roll UI (8), the inventory (9), the plane models (11, 11b), the VFX sheets (12) and upgrades (15).

**Phase 2 starts with a concept gate.** Claude builds a start version of the hangar area in Studio and shows Ream screenshots. Until Ream confirms the look, don't start any task marked "after concept" in `TASKS.md`. Tasks without that mark can start now.

## The code, by system

Everything is Luau with `--!strict`, synced into Studio by Rojo (`default.project.json`).

| System | Server | Client | Config / shared |
|---|---|---|---|
| Entry points | `server/Main.server.luau` | `client/Main.client.luau` | `shared/Remotes.luau` (every remote, one name per line) |
| Saving (yours) | `server/Data/` (`Data.get`, `addCoins`, `spendCoins`, `equip`, `setUpgradeLevel`, `Data.Changed`) | `ProfileUpdated` snapshots | |
| Rolling | `server/Roll/` (`Picker` is pure) | `client/UI/Roll/` (yours) | `Config/Game.luau`, `Rarities`, `Parts`, `Slots` |
| Inventory (yours) | `server/Inventory/` | `client/UI/Inventory/` | |
| Planes | `server/Plane/` (builds the model from equipped parts), `Plane/Meshes.luau` | | `shared/PlaneStats.luau`, `Config/Models.luau`, `Materials` |
| Runs and flight | `server/Run/` (launch, fuel, distance, payout) | `client/Flight/` | `Config/Flight.luau` |
| Track and biomes | `server/Track/` (built by code at start) | `client/Biomes/` (haze, banner) | `Config/Track.luau` |
| Enemies | `server/Enemies/` | `client/Enemies/` | `Config/Enemies.luau`, `shared/EnemyPath.luau` |
| Leaderboard | `server/Leaderboard/` (leaderstats + OrderedDataStore `BestDistance_v1`) | Roblox's player list | `Config/Game.luau` → `Leaderboard` |
| Effects | | `client/VFX/` (reveal aura and burst, flight exhaust and aura) | `Config/Vfx.luau` |
| Admin | `server/Admin/` | `client/AdminPanel/` | `Config/Admins.luau` |
| Assets | `server/Assets.luau` (loads a model: the place's cache first, then `LoadAsset`) | | |

## Things that will bite you

- **Uploaded assets belong to Ream's account.** Claude uploads your models and sheets and pastes the ids into `Config/Models.luau` or `Config/Vfx.luau`. In a collaborator's Studio, `InsertService:LoadAsset` fails for Ream's models, so the place keeps a copy of each in `ServerStorage.ModelCache` and `Assets.load` reads that first. Never call `LoadAsset` directly; use `Assets.load`. Hangar props follow the same rule.
- **Studio has API access off**, so DataStores fall back to memory there, with one warning per store. Code must keep working in that mode.
- **Studio test hooks** (Studio only, in `ServerStorage`): `DevGive:Fire(player, { partIds })` gives and equips parts, and `DevLaunch:Fire(player)` starts a run. Add a hook like these whenever your system needs a Studio test (for example `DevCoins`).
- **Never trust the client.** The server checks every request (type, ownership, price, rate). Look at `server/Inventory/` and `server/Roll/` for the pattern.
- **Numbers live in `shared/Config/`.** No tuning numbers in logic.
- **Colors:** rarity colors come from `Config/Rarities.luau`. The UI look is the Inventory panel's: dark navy panels, rounded corners, FredokaOne titles.

## Your Blender work in phase 2

- **The bar is "proper finished graphics".** Clean, stylized, readable from a distance, consistent with the phase 1 planes: blue painted metal, steel, orange safety trim.
- **Budgets:** a whole hangar (building + props) about 40k triangles. A single prop 2–8k. Use simple shapes for collision.
- **Delivery:** like task 11. `.blend` source plus `.fbx` under `assets/`, a README with scale (centimeters, `0.01` on import), pivots and named mesh parts for anything that moves (a door, a lever, reels), and a preview image in the PR. Split by material as in task 11b, so Claude can color pieces in code.
- **Named moving parts matter.** The roll machine's lever and reels, and the hangar doors, get scripted. Name them, and put each pivot where it should rotate or slide.

## How to hand off

Same as phase 1: one task per branch (`astra/task-<n>-<name>`), update your `TASKS.md` row in the PR, add a handoff note if Claude needs to know something, and end with a `Next:` line. If a brief is unclear or wrong, comment on its issue instead of guessing.
