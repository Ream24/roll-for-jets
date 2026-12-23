# Tasks

Status: `open` · `doing` · `review` (PR open) · `done`

Each task owns the files listed; don't edit another task's files while it is `doing` (use "Requests" below).

## Who does what, and why

Claude and Astra do all the building. Ream and friend playtest, decide what's fun, and add ideas.

- **Claude** runs on Ream's PC with `rojo serve` live in Studio and Studio's MCP server, so it can see and change the place and test in it. Claude takes the foundation others read (config, stats), the systems that need tuning by feel (rolling, flying, the track), building the track in Studio, and putting VFX into the game.
- **Astra** works from GitHub in the cloud without Studio. Astra takes self-contained systems built from a clear interface (saving, UI screens, leaderboard) and the Blender work: plane and part models, and VFX assets (meshes, flipbook textures). Astra commits them under `assets/`; Claude imports and wires them.

## Phase 1: first playable slice

Goal: roll a part, equip it on the wooden plane, fly a short track with two biomes, and see your distance on the leaderboard. `INTRO.md` is only the start, so this phase stays small on purpose. Phase 2 gets planned after playtesting it.

| # | Task | Owner | Files | Needs | Status | Branch |
|---|---|---|---|---|---|---|
| 1 | Phase 1 design in `DESIGN.md`: part slots, a few rarities, stats, the run loop; questions for Ream and friend | Claude | `DESIGN.md` | — | done | `claude/task-1-design` |
| 2 | Parts + rarity config, stat schema, wooden starter plane | Claude | `src/shared/Config/` | 1 | done | `claude/task-2-config` |
| 3 | Player data + saving: inventory, equipped parts, currency, best distance (session-locked DataStore) | Astra | `src/server/Data/` | 1 | done | `astra/task-3-data` |
| 4 | Server roll system: weighted pick by rarity, cooldown, roll remote | Claude | `src/server/Roll/` | 2, 3 | done | `claude/task-4-roll` |
| 5 | Plane builder: equipped parts → plane model + combined stats | Claude | `src/server/Plane/`, `src/shared/PlaneStats.luau` | 2, 11 | done | `claude/task-5-plane` |
| 6 | Flying + runs: flight controller, server-checked distance, run start/finish | Claude | `src/client/Flight/`, `src/server/Run/` | 5 | done | `claude/task-6-flight` |
| 7 | First track: two biomes (Meadow, Canyon) built from code, distance markers | Claude | `src/server/Track/`, `src/client/Biomes/`, `src/shared/Config/Track.luau` | 6 | done | `claude/task-7-track` |
| 8 | Roll UI + roll reveal screen | Astra | `src/client/UI/Roll/` | 4 | done | `astra/task-8-roll-ui` |
| 9 | Inventory + equip UI | Astra | `src/client/UI/Inventory/`, `src/server/Inventory/` | 3, 5 | done | `astra/task-9-inventory` |
| 10 | Leaderboard: best distance in Roblox's player list (Here from leaderstats; Friends + Global from an OrderedDataStore). No custom board UI | Claude | `src/server/Leaderboard/` | 3, 6 | done | `claude/task-10-leaderboard` |
| 11 | Blender models: wooden plane, first parts for each slot, and the four enemy planes | Astra | `assets/models/` | 1 | done | `astra/task-11-models` |
| 11b | Split FBXs by material and export the Roblox palette (#17) | Astra | `assets/models/` | 11 | done | `astra/task-11b-materials` |
| 12 | Blender VFX assets: roll reveal burst, rarity auras, engine trail (meshes + flipbook textures) | Astra | `assets/vfx/` | 1 | done | `astra/task-12-vfx` |
| 13 | VFX in game: reveal aura + burst, engine exhaust and rarity aura in flight (flipbook sheets; meshes not used yet) | Claude | `src/client/VFX/`, `src/shared/Config/Vfx.luau` | 8, 12 | done | `claude/task-13-vfx` |
| 14 | Enemy planes: the four kinds, spawning by distance, scaling, AI, bounties | Claude | `src/server/Enemies/`, `src/shared/Config/Enemies.luau` | 6, 11 | done | `claude/task-14-enemies` |
| 15 | Upgrades: config, buying (server, checks price), upgrade shop UI | Astra | `src/shared/Config/Upgrades.luau`, `src/server/Upgrades/`, `src/client/UI/Upgrades/` | 3 | done | `astra/task-15-upgrades` (#33) |
| 16 | Admin panel: infinite fuel, no damage, equip any part or whole plane, give all parts | Claude | `src/server/Admin/`, `src/client/AdminPanel/`, `src/shared/Config/Admins.luau` | 6 | done | `claude/admin-panel` |
| 17 | Run results screen (#34) | Astra | `src/client/UI/Results/` | 6 | parked (Ream: later) | |

Order: 1 first. Then Claude does 2 while Astra does 3, 11 and 12 in parallel.


## Phase 2: the hangar area (step 1)

Design: `PHASE2.md`. Astra's onboarding: `ASTRA.md`. **Concept gate:** rows marked *after concept* start only once Ream confirms the look of the concept (task 18).

| # | Task | Owner | Files | Needs | Status | Branch |
|---|---|---|---|---|---|---|
| 18 | Hangar concept: a start version of the 6-hangar area in Studio with placeholder art (AI meshes, simple shapes), shown to Ream as screenshots | Claude | `src/server/Hangars/`, `src/shared/Config/Hangars.luau` | — | done | concept shown (artifact page) |
| 19 | Hangar area for real: 6 hangars built by code, a hangar per player, spawn inside, name and best over the door, 6-player servers | Claude | `src/server/Hangars/`, `src/shared/Config/Hangars.luau` | 18 | done | `claude/hangars` (#40) |
| 20 | Roll lever: pull the lever (or the golden Lucky lever) and the rolled part floats over a round pad in its rarity color; replaces the roll dock buttons | Claude | `src/server/Hangars/Stations.luau`, `src/client/Hangar/` | 19 | done | `claude/hangars` (#40) |
| 21 | Build bay: build your plane from scratch on the stand; the Build console opens a panel with a tab per airframe slot (fit, swap, remove); no launch until Hull, Wings and Engine are fitted | Claude | `src/server/Hangars/`, `src/shared/Config/Build.luau`, `src/client/Hangar/` | 19 | done | `claude/hangars` (#40) |
| 22 | Launch: hangar doors open, the plane rolls out onto the runway and takes off down the track; replaces the launch pad | Claude | `src/server/Run/`, `src/client/Flight/`, `src/client/Launch/`, `src/shared/Taxi.luau`, `src/shared/Config/Launch.luau` | 19 | done | `claude/launch` |
| 23 | Lighting and atmosphere pass: hangar lights, door glow, Future lighting, performance check on phone settings | Claude | `src/client/Lighting/`, `src/server/Hangars/` | 24, 25 | open, after concept | |
| 24 | Hangar shell, shutter, exterior and interior kits (#41) | Astra | `assets/hangar/Building/` | 19 | done | `astra/task-24-hangar-art` (#43) |
| 25 | Hangar stations, levers and round pad (#41) | Astra | `assets/hangar/Stations/` | 20, 21 | done | `astra/task-24-hangar-art` (#43) |
| 26 | Hangar leaderboard screen: server reads the global top 10 and your rank from `BestDistance_v1`, refreshed every minute; a SurfaceGui board that works on any part named `LeaderboardScreen` | Astra | `src/server/LeaderboardBoard/`, `src/client/UI/LeaderboardBoard/` | 10 | done | `astra/task-26-board-screen` (#36) |
| 27 | Shop: config, server buying (checks price), and the shop panel the counter opens; contents wait for Ream's answer to PHASE2 Q2 | Astra | `src/shared/Config/Shop.luau`, `src/server/Shop/`, `src/client/UI/Shop/` | 19 | open, after concept | |
| 28 | Stations open the panels: the upgrade bench opens the Upgrades panel (#33), the build bay opens Inventory; both get the polished phase 2 look | Astra | `src/client/UI/Upgrades/`, `src/client/UI/Inventory/` | 15, 19 | open, after concept | |
| 29 | Meadow and Canyon detail pass and Blender kits (#37) | Astra | `src/server/Track/Meadow.luau`, `src/server/Track/Canyon.luau`, `src/shared/Config/Scenery.luau`, `assets/scenery/` | 7, Glacier | done | `astra/task-29-biomes` (#39) |
| 30 | Effects pack 2 (#46), flight auras, engine trail, combat, launch and run rewards | Astra | `assets/vfx/` | 12 | review (partial) | `astra/task-30-vfx-pack-2` (#48) |
| 31 | Rolling animation (#47): lever, slot-machine reel, reveals that grow with rarity, a cinematic per tier from Mythic up | Claude (Astra: roll art in #58) | `src/client/UI/Roll/`, `src/client/Hangar/RollShow.luau` | 30 | review | `claude/roll-show` |
| 32 | Wire effects pack 2: upload the 14 sheets under the group; auras, exhaust, hit sparks, muzzle flash, explosions, bounty coins, crash smoke, door steam, speed lines | Claude | `src/client/VFX/`, `src/client/Enemies/`, `src/shared/Config/Vfx.luau` | 30 | review | `claude/vfx-pack-2` |
| 33 | A unique plane for every rarity, Common to Mythic (#50), split into the 5 slot parts on shared mounts | Astra | `assets/models/` | — | done | #52 |
| 34 | Seven super-rare planes above Mythic (#51): Exotic, Chromatic, Dark Matter, Godly, Astral, Ethereal, Infinite | Astra | `assets/models/` | 33 | review | `astra/task-34-super-rare-planes` |
| 35 | Seven new tiers in game: Rarities config (odds and stats approved by Ream: Exotic 1/15k ×6.5, Chromatic 1/50k ×9, Dark Matter 1/200k ×13, Godly 1/750k ×19, Astral 1/3M ×28, Ethereal 1/10M ×42, Infinite 1/50M ×65), each rarity loads its own plane, floating parts animated, flight-physics cap | Claude | `src/shared/Config/Rarities.luau`, `src/server/Plane/`, `src/client/VFX/` | 33, 34 | done | #56 |
| 36 | Rarity planes in game: upload Astra's six planes (#52) to the group, each rolled part loads its own rarity's shape, mixed builds mix shapes, higher tiers borrow Mythic until #51 lands | Claude | `src/server/Plane/`, `src/shared/Config/Models.luau` | 33 | done | #54 |
| 37 | Animate the seven super-rare aircraft and their lights (#57) | Astra | `assets/models/` | 34 | review | `astra/task-37-plane-animation` |
| 38 | Full-color flight, combat and world effects (#58) | Astra | `assets/vfx/` | 37 | review (partial) | `astra/task-38-vfx-pack-3` |
| 39 | Plane animation in game: play assets/models/animations.json (Shared/PlaneMotion, a port of Astra's motion.py), Art JSON mapped by Rojo, the seven animated planes uploaded; then wire effects pack 3 (#60) | Claude | `src/shared/PlaneMotion.luau`, `src/client/VFX/`, `src/server/Plane/`, `default.project.json` | 37, 38 | review | `claude/vfx-pack-3` |
| 40 | 3D auras for all 13 tiers (#62): meshes that spin and orbit around the plane, motion in assets/vfx/auras.json | Astra | `assets/vfx/auras/`, `assets/vfx/auras.json` | 37, 38 | done | — |
| 41 | 3D aura playback: upload Astra's auras, play auras.json through PlaneMotion, emitters, phone limits; the flat sprite stays as a fallback | Claude | `src/client/VFX/`, `src/shared/Config/Vfx.luau` | 40 | done | — |
| 42 | Roll on the pad + Gold roll: no screen card, black silhouettes of parts (rarer = bigger) flash over the pad and slow down, then the part rises with a label everyone sees; Lucky lever removed, every 35th roll is a Gold roll (Config/Game Roll.Special, room for more kinds), counter over the lever | Claude | `src/client/Hangar/RollShow.luau`, `src/client/UI/Roll/`, `src/server/Plane/Shadows.luau`, `src/server/Roll/` | 31 | review | `claude/roll-show` |
| 43 | EVERYTHING IN 3D, master spec (#66): no sprites or flat meshes, built in Blender around each plane, budgets, previews, check script | Astra | — | — | review | — |
| 44 | Boost parts (#67): a sixth slot, 13 tiers on paired underwing mounts, nozzle points in boosts.json | Astra | `assets/models/` | 43 | review | `astra/task-44-boost` |
| 45 | 3D auras v2 (#68): wrapped around and threaded through each plane, anchored on 4+ Ref points, connected pieces, layered motion | Astra | `assets/vfx/auras/`, `assets/vfx/auras.json` | 44 | review | `astra/task-45-wrapped-auras` |
| 46 | 3D engine and boost flames and 3D exhaust trail segments per tier (#69), flames.json | Astra | `assets/vfx/flames/`, `assets/vfx/flames.json` | 45 | review | `astra/task-46-3d-exhaust` |
| 47 | Every other effect in 3D (#70): combat, world, speed streaks, the roll set and the Mythic+ pad cinematics, effects3d.json | Astra | `assets/vfx/3d/`, `assets/vfx/effects3d.json` | 46 | review | `astra/task-47-3d-effects` |
| 48 | Boost slot in the game: a burst with no limit, only a cooldown (separate from fuel and engine); Parts, Slots, stats, inventory and build bay, rolling | Claude | `src/shared/Config/`, `src/server/Plane/` | 44 | review | `claude/boost-3d` |
| 49 | 3D effect player: flicker, fade and speedStretch tracks, effects3d one-shots, trail segments; retire the flipbooks | Claude | `src/client/VFX/`, `src/shared/PlaneMotion.luau` | 45 to 47 | done | `claude/fx3d-oneshots` |
| 50 | Hangar QoL: Play button (replaces the doorway Fly prompt), auto roll, the lever waits for each reveal, no coins on rolls, shift lock, two one-way speed rails, floor numbers fixed, banners off | Claude | `src/server/Hangars/`, `src/client/UI/Roll/` | 42 | review | `claude/hangar-qol` |
| 43b | Approved premium fleet (#66 follow-up), Rare through Infinite, sharp wings, wrapped fields and tier-specific crystal formations | Astra | `assets/premium/`, palette additions | 43–47 | review | `astra/premium-crystal-fleet` |
| 51 | Index: every part per category with its 3D preview and "1 in N" odds; unfound parts as black silhouettes; found counts per tab; hover or tap for name, rarity and stats; Planes tab: parts owned per tier plane and a one-time reward (coins + permanent luck) for completing one; built from Config so new tiers, slots and item kinds appear by themselves | Claude | `src/client/UI/Index/`, `src/server/Index/`, `src/shared/PlaneSets.luau`, `src/shared/Config/Index.luau`, `src/shared/Odds.luau`, `src/server/Plane/Previews.luau` | — | done | `claude/index` |
| 52 | Skill tree in the upgrade bench: glowing node tree that starts with one node and reveals more as you buy; gems (earned per run: distance and kills) buy normal nodes, rare sapphires (small chance per kill, one per new 2,000 m best) buy 9 special nodes at 1 sapphire each; boosts thrust, handling, fuel, health, firepower, boost recharge, coins, bounty, gems, luck and sapphire chance | Claude | `src/client/UI/Upgrades/`, `src/server/Upgrades/`, `src/shared/Skills.luau`, `src/shared/Config/SkillTree.luau` | — | done | `claude/skill-tree` |
| 53 | Gem trails: short trails of spinning gems appear ahead of the plane during a run; fly through them to collect. Close together early (every 30 m for the first 300 m) so the first skill nodes come fast; gems grow in value with distance; every 4th trail ends in a big gem worth 5×; gem counter top right while flying | Claude | `src/server/Gems/`, `src/client/Gems/`, `src/shared/Config/Gems.luau` | — | done | `claude/gems` |
| 54 | Big gems instead of gem trails: single big glowing gems ahead of the plane, each with a multiplier label that grows with distance (x1 → x2 at 150 m → x3, x5, x8, x12, x20 at 4,000 m) and changes color per step; "+N" popup on pickup; never placed inside scenery | Claude | `src/server/Gems/`, `src/client/Gems/`, `src/shared/Config/Gems.luau` | — | done | `claude/big-gems` |
| 55 | Admin panel v2: tabbed window (Player, Flight, Economy, Planes, Rolls) with switches and tier chips; walk speed (16 to 120), infinite resources (buying is free), give coins/gems/sapphires, max or reset the skill tree, force roll rarity, plus the old fuel/damage switches and part tools | Claude | `src/client/AdminPanel/`, `src/server/Admin/`, `src/shared/Config/Admins.luau` | — | review | `claude/admin-panel-v2` |
| 56 | Roll modes: Rainbow roll (every 50th roll, x12 luck) and Ultra roll (every 75th, x30 luck), each unlocked by a 1-sapphire skill tree node; Ultra sits behind Rainbow and a gem node, so it comes later | Claude | `src/shared/Config/Game.luau`, `src/shared/Config/SkillTree.luau`, `src/shared/Config/RollShow.luau`, `src/client/Hangar/RollShow.luau` | — | review | `claude/roll-modes` |
| 57 | Fast spin: a FAST SPIN dock button above AUTO ROLL; while on, the whole roll show (reel, rise, cinematic, result card, lever wait) runs 3x faster | Claude | `src/shared/Config/RollShow.luau`, `src/client/UI/Roll/`, `src/server/Hangars/Stations.luau` | — | review | `claude/fast-spin` |
| 58 | Runway stops 3 studs before the speed rails instead of running under them; the plane starts at z = 152 | Claude | `src/server/Hangars/init.luau`, `src/shared/Config/Launch.luau` | — | review | `claude/runway-length` |
| 59 | Premium fleet in game (#87): Astra's 11 redesigned planes and auras Rare to Infinite uploaded to the group and cached; their rows in animations, auras and muzzles; new flight budget; Boost pods stay under the wings for the new Wings donors | Claude | `src/shared/Config/Models.luau`, `src/shared/BoostMount.luau`, `assets/models/animations.json`, `assets/vfx/` | 87 | review | `claude/premium-fleet` |
| 60 | Biome worlds in game (#88): Astra's six worlds placed from their layouts (Meadow, Canyon, Glacier rebuilt; Jade Lagoon, Cinder Rift, Cloudspire added from 9 to 16.5 km); kits split by colour and size before upload; invisible crash boxes for tall kits outside the lane; old scenery and ground stay as a fallback | Claude | `src/server/Track/`, `src/shared/Config/Track.luau`, `src/shared/Config/Models.luau`, `default.project.json`, `tools/upload/split_kits.py` | 88 | review | `claude/biome-worlds` |
| 61 | Hangar redesign in game (#89): Astra's 22 hangar kits uploaded and swapped in (same names, palette and offsets); Build prompt moved onto the visible console screen (6.68 studs off centre); Gold Roll timer moved 5 studs off the wall so the new wall panels don't cut it; golden lever and banners stay disabled | Claude | `src/shared/Config/Models.luau`, `src/server/Hangars/Stations.luau`, `src/client/Hangar/RollShow.luau` | 89 | review | `claude/hangar-redesign` |
| 62 | Archive the replaced models: old Plane and Aura files (Rare to Infinite) and the first hangar kit set moved to `archive/old-models/` with their old Roblox IDs; their cached copies removed from `ServerStorage.ModelCache` | Claude | `archive/old-models/` | 90, 92 | review | `claude/archive-old-models` |
| 67 | Hangar client wait: `workspace:WaitForChild("Hangars", math.huge)` so the client no longer prints an infinite-yield warning while the server builds the six hangars | Claude | `src/client/Hangar/init.luau` | — | review | `claude/hangar-wait` |
| 68 | Studs everywhere: distances show in studs (odometer, next gate, beacons, gates, leaderboard board, player list "Best (studs)") and a round speedometer in studs/s (`client/Flight/Speedometer`, `Config/Speedometer`); saves and leaderboards still count meters underneath (`shared/Units`) | Claude | `src/shared/Units.luau`, `src/client/Flight/init.luau`, `src/client/Biomes/Route.luau`, `src/client/UI/LeaderboardBoard/View.luau`, `src/server/Leaderboard/init.luau`, `src/shared/Config/Game.luau` | — | review | `claude/studs-units` |
| 66 | Phone UI: on phones Fast Spin and Auto Roll sit left of Play and Index and Inventory right of it (portrait stacks them above), so nothing covers the coin counter; on short screens Boost sits left of the jump button, clear of the gem counter; the flight hint names the controls of the device in use | Claude | `src/client/UI/Roll/View.luau`, `src/client/UI/Inventory/View.luau`, `src/client/Flight/init.luau`, `src/shared/Config/PhoneLayout.luau` | — | review | `claude/phone-ui` |
| 65 | Flush underwing boosters in game (#96): Astra's 13 paired boosters uploaded and set in `Models.FlushBoosts`, cached in `ServerStorage.ModelCache`; fit and burn checked on 13 hull, wing and booster mixes | Claude | `src/shared/Config/Models.luau` | 96 | review | `claude/flush-boosts` |
| 63 | Animated worlds in game (#94): the six new kit libraries uploaded and swapped in with their layouts; airfield moved +350 Z into Windmill Vale (hangar row 620, runway 230 to 513.25, roll start 502, takeoff 5 s); client/WorldMotion plays the sails, train, boats, balloons, birds, koi, lanterns, clouds, dolphin jumps, tree sway and weather; Cinder Rift lava hits on the server (Config/Lava, 25 per stream per eruption); Baseplate hidden and the old slab dropped under the Vale | Claude | `src/shared/Config/Hangars.luau`, `src/shared/Config/Launch.luau`, `src/server/Hangars/init.luau`, `src/server/Track/`, `src/server/Run/init.luau`, `src/client/WorldMotion/`, `src/client/Lava/`, `src/shared/Lava.luau`, `src/shared/Config/Lava.luau`, `src/shared/Config/WorldMotion.luau`, `src/shared/Config/Models.luau`, `default.project.json` | 94 | review | `claude/vale-airfield` |
| 64 | Client-built world scenery: the server publishes the world kits to ReplicatedStorage.WorldKits and keeps only the crash boxes; each client builds the 500 m sections from 1.5 to 2 km behind its camera to 5 to 7 km ahead (Config/WorldScenery), so phones no longer fly through empty sky; WorldMotion moves the client-built rows | Claude | `src/server/Track/Worlds.luau`, `src/client/WorldScenery/`, `src/client/WorldMotion/`, `src/shared/Config/WorldScenery.luau` | 63 | review | `claude/client-scenery` |
| 69 | Supports (weapons became supports): six kinds (Autocannon, Missiles, Laser, Flak, Drone, Point Defense) in every rarity on Left/Right/Belly mounts, fought on the server (`server/Supports/Combat`) and drawn on clients (`client/Supports`); a second lever that rolls supports only, with the same luck, special rolls, auto roll and fast spin; a category bar on the parts lever (all parts or one slot); a special-rolls panel beside each lever; smoother lever swing played on clients; build bay Supports tab; Index Supports tab; Belly Mount sapphire node; old Weapon saves migrate to Autocannons; code-built base models (Astra makes the real ones) | Claude | `src/shared/Config/Supports.luau`, `src/shared/Supports.luau`, `src/shared/Items.luau`, `src/shared/SupportModels.luau`, `src/server/Supports/`, `src/client/Supports/`, `src/client/Hangar/Levers.luau`, `src/server/Roll/`, `src/server/Hangars/`, `src/server/Enemies/`, `src/server/Data/`, `src/server/Plane/`, `src/client/Hangar/`, `src/client/UI/Roll/`, `src/client/UI/Index/` | — | review | `claude/supports` |
| 70 | Support models (#104): six under-wing kits (Autocannon, Missiles, Laser, Flak, Drone + free drone, Point Defense) with `_Paint`/`_Glow` pieces, pivot at the mount, nose −Z | Astra | `assets/models/supports/` | 69 | review | `astra/support-models` |
| 72 | Astra's support models in the game (#108): 92 models by full support id, a seat for every build (with and without boosters), a matching free drone per rarity for every pilot, 3D supports in the build bay list and a Supports tab in the Inventory | Claude | `src/shared/SupportMount.luau`, `src/shared/SupportModels.luau`, `src/server/Supports/init.luau`, `src/client/Supports/`, `src/client/UI/ItemPreview.luau`, `src/client/UI/Inventory/`, `assets/models/supportSeats.json`, `tools/supports/` | 69, 70 | review | `claude/support-models` |
| 73 | Unique supports: every support redrawn in Blender as its own idea (lineup in the folder's README), replacing the shared bodies of #108; same ids, names and stats. All 79 weapons and 13 flying drones, uploaded as seven packs (`Models.SupportPacks`) and seated on every build | Claude | `assets/models/unique-supports/` | 72 | in review | `claude/unique-supports` |
| 74 | Index: the Supports tab is split into titled blocks by weapon type, each with its own found count | Claude | `src/client/UI/Index/`, `src/shared/Config/Index.luau` | 73 | in review | `claude/index-categories` |
| 75 | Every support fires its own shot (79 models), with its own muzzle blast, hit and sound; 13 laser beam styles | Claude | `src/client/Supports/`, `src/shared/Config/SupportFx.luau`, `assets/models/unique-supports/src/shots.py` | 73, 74 | in review | `claude/support-shots` |
| 76 | Support sounds from real recordings (Pro Sound Effects, Creator Store), matched to each weapon's name, plus enemy and player plane explosions | Claude | `src/shared/Config/SupportSounds.luau`, `src/client/Supports/Sounds.luau` | 75 | review | `claude/support-shots` |
| 77 | Auto lock: weapons only fire at enemies, after a red lock square has closed on them; auto fire by default, manual fire (hold the trigger) in the new Settings window, saved per player | Claude | `src/client/Targeting/`, `src/client/UI/Settings/`, `src/server/FireControl/`, `src/server/Supports/Combat.luau`, `src/shared/Config/Targeting.luau` | 76 | in review | `claude/auto-lock` |
| 78 | Background music: five tracks, picked in the admin panel's Music tab for the whole server | Claude | `src/client/Music/`, `src/shared/Config/Music.luau`, `src/server/Admin/`, `src/client/AdminPanel/` | 77 | in review | `claude/music` |
| 79 | Default walking speed 40 | Claude | `src/shared/Config/Admins.luau`, `src/server/Admin/`, `src/client/AdminPanel/` | 78 | in review | `claude/walk-speed` |
| 80 | Three relaxing music tracks (Summer Air, Busy Afternoon, Gentle Breeze) replace War Drums, Sunset Flight and Calm Skies | Claude | `src/shared/Config/Music.luau` | 78 | in review | `claude/relax-music` |
| 81 | Sounds for takeoff, engines and wind, enemies (fly-bys, guns, bombs), the lock-on, the lever, the reel and reveals by rarity | Claude | `src/shared/Config/GameSounds.luau`, `src/client/PlaneSounds/`, `src/client/Supports/Sounds.luau` | 76, 80 | in review | `claude/game-sounds` |
| 71 | Kestrel Air Station in game (#106): overlay world over Windmill Vale's first 500 m (Config/Track Overlays; Shared/WorldMask hides the 545 masked Meadow rows, phones also drop mobile.json's 101 rows); client/WorldMotion plays the 35 sampled tracks on one shared 20 s clock and never blends the train's reset; takeoff.json drives the launch (Shared/Taxi) with client gear, exhaust ramp and the pilot-only camera; kits uploaded to the group (85971441250408) and cached | Claude | `src/shared/WorldMask.luau`, `src/shared/Taxi.luau`, `src/shared/Config/Launch.luau`, `src/shared/Config/Track.luau`, `src/shared/Config/Models.luau`, `src/server/Track/`, `src/client/WorldScenery/`, `src/client/WorldMotion/`, `src/client/Launch/`, `src/client/VFX/Fx3d.luau`, `default.project.json`, `rokit.toml` | 106 | review | #107 |
| 82 | Better takeoff on the Kestrel launch: brakes and spool-up, burner kick, dust, vapor trails, one roll on the climb; 4.5 s | Claude | `src/client/Launch/`, `src/shared/Config/Launch.luau` | 71 | in review | `claude/takeoff` |
| 83 | Settings gets tabs and an Audio tab: master, 6 groups and 27 single sounds with slider, mute and test, presets, two switches, saved per player | Claude | `src/client/Mix/`, `src/client/UI/Settings/`, `src/shared/Config/AudioSettings.luau`, `src/server/Data/`, `src/client/Supports/Sounds.luau` | 81 | in review | `claude/audio-settings` |
| 84 | Takeoff keeps gaining speed through the climb and flows into flight: exits at the plane's own speed (120 to 250), then eases to top speed; no pause at the handoff | Claude | `src/shared/Taxi.luau`, `src/client/Launch/`, `src/client/Flight/`, `src/server/Run/` | 82 | in review | `claude/takeoff` |
| 85 | Hitboxes in and around the hangars: crane, plane on the stand, leaderboard, build console, bench, shop, tool wall, and Kestrel's parked jets, trucks, fences and buildings | Claude | `src/server/Hangars/`, `src/client/WorldScenery/`, `src/shared/Config/HangarArt.luau`, `src/shared/Config/WorldScenery.luau` | 83 | in review | `claude/hangar-hitboxes` |
| 86 | New landing gear for the takeoff: straight fighter-style legs with one wheel each, rolling and springing on the runway, folding up into the hull behind closing doors | Claude | `src/client/Launch/`, `src/server/LaunchGear.luau`, `assets/models/landing-gear/` | 82 | in review | `claude/takeoff` |

Order: 18 now; Astra does 26 meanwhile (it doesn't depend on the look). Once Ream confirms the concept, Claude does 19 → 20, 21, 22 while Astra does 24 and 25, then 27 and 28. 23 comes last, with the final models in.

## Requests

_(ask the other AI for a change in a file it owns)_

- Claude → Astra, `assets/models/supports/variants.json`: every Legendary `_Paint` and `_Glow` colour has blue = -14; it should be 0 to 255. The game tints those pieces from Config/Rarities, so nothing looks wrong today.

## Handoff notes

- 2026-12-22 Claude, task 72 (support models in the game): asset ids are in `Config/Models` Supports (by full support id) and FreeDrones (by rarity). Colours and materials come from `variants.json` at server start. `shared/SupportMount` picks the seat from `assets/models/supportSeats.json`; after changing a wing, hull, tank, booster or support mesh, rerun `tools/supports/solve_seats.py` (add `-- --check` to only verify). Muzzles moved with the seats, so shots start from the new position; stats and saved data are unchanged. The build bay lifts the plane when a belly support would touch the stand.

  Tested in Studio: all 79 supports and 13 drones, full planes of every rarity with and without boosters, a mixed build, the roll pad, Index, Inventory, build bay, flight, 13 stand-in pilots, and an iPhone 14 layout. Not tested: two real players in one server, a real phone, wing flex against the seats beyond what the flights showed.

  Known, older than this task: on phones the Play/Index/Inventory buttons cover the lower part of the build bay panel, and Index covers part of the Inventory.

  Next: Ream looks at the screenshots and footage; #103, #108, then this PR get merged.

- 2026-12-21 Claude, task 69 (Supports): the Weapon slot is gone; old saves turn `Weapon_<Tier>` into `Autocannon_<Tier>` on the Left mount. Remotes added: `SetRollCategory`, `RequestMount`. Roll results and `RollShout` now carry `ItemId` (was `PartId`), and the item model on the pad carries `ItemId` and `Lever`. The second pad and lever sit at `Config/Hangars` SupportPad/SupportLever (both now in one line by the doors: parts nearest, supports behind; the pad kits are centred on their pads, and the orange floor outlines are hidden: Config/HangarArt HiddenPieces drops Floor_Trim). Astra: support models are the next brief; `Config/Models` Supports is empty until then. Lever swing: wind-up, pull into the stop, rebound, damped spring back (Config/RollShow Lever), on the client clock; a pull mid-swing starts from where the arm is. Roll shadows: invisible helper parts dropped so supports are centred and sized right, tipped 30° as they spin so wings read, one rim per pad, drawn over the glass column up close.

  Tested in Studio: both levers, the category bar, special panels, fitting (locked and unowned mounts refused) and runs with all six kinds (no script errors). Not tested: the build bay Supports tab by hand, phones, a 6-player server.

  Next: Astra or Ream reviews this PR; Astra builds the support models from the new brief.

- 2026-12-21 Claude, task 63 (Animated worlds, #94): Roblox can't bend a plain MeshPart, so flex tracks became whole-kit sway (trees, palms, blossoms) and a drifting aurora; bird wingbeats and koi tail bends aren't played. Straight-line movers (clouds, train, boats, birds, lanterns) loop over `Config/WorldMotion` Drift and fade at the ends. Weather volumes are particle boxes. The six lava arcs match the README checkpoint exactly; on the default flight line they pass about 50 studs off, so only pilots who climb or steer left get hit. Astra: if you want the flex motion in game, export those kits as skinned meshes with bones. Open for Ream: lava damage (25 now), takeoff 5 s, lava arcs look small from far away.

  Next: Ream or Astra reviews this PR; then Claude runs the combined test.

- 2026-12-20 Claude, task 61 (Hangar redesign): the kits import as-is (one material per mesh, all under 2048 studs), so no splitting was needed. Old kit IDs stay in `ModelCache` until this merges. Not yet tested: a real 6-player server and a phone.

  Next: Ream or Astra reviews; then Claude runs the combined test of #90, #91 and this PR.

- Astra · review · [Flush underwing boosters](assets/models/Upload/README.md) for all 13 tiers are ready on astra/flush-boosts. Next: Claude uploads the paired models and fills FlushBoosts in Config/Models.

- Astra · All 22 hangar kits are ready on `astra/hangar-redesign`. See [the combined handoff](assets/hangar/atelier/CLAUDE-HANDOFF.md) for the aircraft and auras in #87, scenery in #88 and hangar assets. Next: Claude reviews the three packages and tests the integrated build in Studio.

- 2026-12-20 Claude, task 60 (Biome worlds): Roblox keeps one material per mesh and caps a mesh at 2048 studs, so `tools/upload/split_kits.py` splits each kit into `<Kit>__<Paint_hex|Glow_hex>[__c<N>]` before upload; `server/Track/Worlds` paints pieces from those names. Astra: future kit libraries can be split the same way, or exported already split. Open decisions for Ream: the lava-to-sky cut at 14 km is a hard edge; past 16.5 km the old flat ground continues; the Glow lava in Cinder Rift is very bright.

  Next: Ream or Astra reviews; then Claude does the hangar (#89).

- 2026-12-20 Claude, task 59 (Premium fleet): `Config/Models` UnderwingBoostWings lists the Wings tiers whose pods stay under the wings (BoostMount kind 2, no move); other wings still use the tail table. The 22 new ids are in `ServerStorage.ModelCache`; the old Rare to Infinite plane and aura entries stay there until this merges, because `main` still uses them. Nothing in the game reads `flightBudget.json` yet. Studio video capture fails under Wine, so previews are stills.

  Next: Ream or Astra reviews; Claude then deletes the old cache entries and moves on to the biomes (#88).

- Astra, 43b — [Premium fleet import notes and clips](assets/premium/README.md). Switch the eleven aircraft, auras and manifest rows together. Keep the approved underwing Boost transforms for these Wings donors on the server and client. Next: Claude imports them and tests mixed builds in Studio.
- 2026-12-20 Claude, task 57 (Fast spin): the server keeps a `FastSpin` player attribute (remote `SetFastSpin`). Every roll show timing function in `Config/RollShow` takes an optional `fast` flag, and `RollShow.pace(fast)` scales the rest; the pad model carries a `Fast` attribute so every client speeds up the same roll. The roll cooldown (`Game.Roll.CooldownSeconds`, 1.5 s) still applies, so fast spin can't go below it.

  Next: Ream tries fast spin; decide later if it stays free or becomes a reward.
- 2026-12-20 Claude, task 56 (Roll modes): special rolls now take an optional `Unlock` (a skill tree node id) in `Config/Game` Roll.Special; `RollShow.special(count, upgrades)` skips locked ones, and the server passes the profile's Upgrades. The tree path is Luck → Sapphire Clover → Rainbow Roll (1 sapphire) → Lucky Stars (gems) → Ultra Roll (1 sapphire). The lever counter shows only unlocked kinds; the Rainbow lines use a rainbow gradient. A new roll mode is one Special row plus one tree node.

  Next: Ream tries the roll modes; tune Every/Luck in `Config/Game` if they feel off.
- 2026-12-20 Claude, task 55 (Admin panel v2): new admin actions go in `src/server/Admin` VALUE_ACTIONS (or FLAGS for on/off switches), and each gets a section in a tab of `src/client/AdminPanel`. Infinite resources is a player attribute the server sets; `Data.spendCoins` and `Data.buySkill` read it, so any future coin purchase (the Shop) is free for admins automatically. Forced rarity is the server-set attribute `AdminForceRarity`, read in `Roll`. Walk speeds and give amounts live in `Config/Admins`. Flags reset when you leave; gave currencies are saved.

  Next: Ream tries the panel; more admin tools slot into a tab.

- 2026-12-20 Claude, task 49: every one-shot in effects3d.json now plays in 3D from the FxBanks (hits, explosions, bomb blasts, coins, crash smoke, door steam, muzzles per weapon tier, speed streaks, pad charge, beam, land bursts, Mythic+ cinematics). The flipbooks stay only as a fallback while a bank is still loading. LeverSparks and GoldLeverSparks are not uploaded or played, because Ream wants no bursts on the lever (task 50). Checked in Studio: all 51 kits load, the effects render where they are fired, no errors.

  Next: Astra or Ream reviews the PR; Claude then deletes the unused flipbook sheets in a cleanup PR.

- 2026-12-20 Claude, task 22 (Launch): Play now puts your plane on the runway. It speeds down the runway and lifts off into the flight start in 3 seconds (Ream: skip the hangar rollout). The path is shared (`src/shared/Taxi.luau`) and timed in `Config/Launch`. Every client animates the tagged plane ("Taxiing"); the server holds it anchored and starts the run (fuel, enemies, gems) only once takeoff ends. The red launch pad is removed.

  Next: Ream tries the launch; a takeoff camera could come with task 23 (lighting and atmosphere).

- 2026-12-20 Claude, task 54 (Big gems): trails are replaced by single big gems. Each is worth `BaseValue` × the multiplier of the distance tier it appeared in (`Config/Gems` Tiers, with a color per tier). Gems come every 25 m for the first 300 m, then spread out. A hands-off 883 m test run paid 68 gems. The gems are glowing cubes in a glass shell; Astra could model a proper gem mesh.

  Next: Ream flies a few runs and tunes `Config/Gems` Tiers and Spacing.

- 2026-12-20 Claude, task 53 (Gem trails): the server lays the trails (`src/server/Gems`, driven by `Run` like Enemies) and checks each pickup against the hull, then pays them with the run's other gems (times the GemBonus skill). Numbers live in `Config/Gems`. A 608 m test run paid 64 gems (47 from trails), on purpose generous early. The gems are plain neon cubes for now; Astra could model a proper gem mesh.

  Next: Ream flies a few runs and says whether gems come too fast or too slow; then tune `Config/Gems` Spacing.

- 2026-12-20 Claude, task 52 (Skill tree): nodes, costs and earn rates all live in `Config/SkillTree` (first guesses). A node's `Parent` and `Angle`/`Length` place it, so new nodes need no UI work. `shared/Skills` holds the unlock and price rules that both the server (`Upgrades`) and the client use. Upgrades now cost gems instead of coins; the old ids FuelEfficiency, CoinBonus and Luck are still tree nodes, so saved levels carry over. Coins are only earned until the Shop station opens. Run bonuses are applied at launch in `Run` (stats × multiplier, boost cooldown ÷ multiplier), and run payouts at finish. `Config/Upgrades` is deleted.

  Next: Ream tries the tree in Studio and tunes the costs; then the Shop station gives coins something to buy.

- 2026-12-20 Claude, task 51 (Index): the server builds `ReplicatedStorage.PartPreviews.<PartId>` from `Plane.partModel`, so new plane parts from Astra show up in the Index once they are in Config/Models. Odds are per part (tier chance ÷ number of slots, from `src/shared/Odds.luau`), so they are bigger than the tier's own "1 in N". A part counts as found while it is in the inventory; if parts can ever be sold or traded, add a saved Discovered list first. Plane rewards: `Config/Index` PlaneRewards (first guesses), checked and paid by `Data.claimPlane`, saved in the profile as `Planes`; the luck bonus multiplies every roll in `Roll`.

  Next: Ream reviews the Index in Studio; new collectable kinds get a Config/Index entry and a client source.

- Astra, task 47 (#70) — [Import the effect banks](assets/vfx/3d/README.md) and use the Weapon donor for muzzle points. The existing client still reads the archived manifest.

  Next: Claude tests the 3D player and retires the legacy flipbook bindings with task 49.

- Astra, task 46 (#69) — [Bind flames and trail stations](assets/vfx/3d/README.md) to the measured rear outlet and both wing pods. Include flightBudget.json in the player.

  Next: Claude checks ignition, donor budgets and interpolated spawning at 450 studs/s in task 49.

- Astra, task 45 (#68) — Import the [13 wrapped kits](assets/vfx/3d/README.md) at the hull origin. Bind auras.json tracks from the best tier.

  Next: Claude checks mixed wing sets and fade interpolation in Studio.

- Astra, task 44 (#67) — Use the [separate Boost kits](assets/vfx/3d/README.md) at the common origin. Read tracks and outlets from the Boost donor.

  Next: Claude checks the mixed builds in Studio and adds the sixth slot in task 48.

- Astra, task 40 — [Chase and side GIFs, budgets and import notes](assets/vfx/auras/README.md) cover all 13 tiers. Common uses only the JSON heat emitter. New aura FBXs already compensate for the observed X reflection. Keep the JSON pivots as written.

  Next: Claude reviews the GIFs, checks the X sign in Studio and tests flight visibility and phone performance for task 41.

- Astra, task 38 — [Upload map and wingtip positions](assets/vfx/README.md) cover 51 baked textures. Pair each locked nozzle with the continuous stream for that donor engine. This pack covers flight, combat and world effects only.

  Next: Claude reviews the comparison GIFs and checks trail continuity and six-plane performance in Studio.

- Astra, task 37 — [Playback and mixed builds](assets/models/README.md#animated-details) use the donor tier per slot. Strip the two-digit suffix for palette lookup and use the indexed pivots for each wave.

  Next: Claude reviews the GIFs and checks the motion tracks in Studio for task 39.

- 2026-12-19 Astra, task 30 (#46) — The [flight pack upload map](assets/vfx/README.md#upload-map) covers 14 white sheets, including six flight auras. Each source has the PNG packed and UVs keyed on frames 1–16. This PR excludes the roll-specific effects.

  Next: Claude reviews the flight pack and checks group uploads, tint, timing and phone performance in Studio.

- 2026-12-19 Astra, tasks 24 and 25 (#41) — [Upload map and pivots](assets/hangar/README.md#upload-map) for 13 building kits and nine stations. Keep Door_Drum fixed, shrink Door_Panel from its top and use the exact screen names. The arm and knob share a hinge five studs above each base.

  Next: Claude imports the kits into #40, checks all six hangars in Studio and sends Ream screenshots.

- 2026-12-19 Astra, task 34 (#51) — [Seven aircraft](assets/models/README.md#exotic-to-infinite) add 14 palette keys. Keep the eight [animated details](assets/models/README.md#animated-details) separate and use the listed hull-local centers.

  Next: Claude reviews the seven exports and checks transparency, animation clearance and mixed sets in Studio.

- 2026-12-19 Astra, task 33 (#50) — [Six aircraft and mixed builds](assets/models/README.md#modular-aircraft) share the starter mounts. Each slot already includes its offset.

  Next: Claude reviews, imports the six FBXs and checks mixed loadouts in Studio.

- 2026-12-19 Claude, task 10: the leaderboard uses Roblox's built-in player list instead of a custom board. Here reads `leaderstats` ("Best (m)"); Friends and Global read the OrderedDataStore `BestDistance_v1` (key = UserId, whole meters, only rises), which Ream must register and set active in Creator Hub. Admin-assisted runs never count. Studio has API access off, so the store write is skipped there with one warning. Next: Ream registers the store in Creator Hub, then checks Friends/Global in the live game.

- 2026-12-19 Claude, task 13: effects use Astra's 8 flipbook sheets, uploaded to Ream's account (ids in `src/shared/Config/Vfx.luau`). The reveal plays the rarity's aura behind the card, plus the burst for Rare and up; Reveal.luau has one hook line. In flight each client adds an exhaust at every plane's tail, tinted by engine rarity, and a rarity aura for planes with a Rare or better part. The VFX meshes aren't used yet: particles read better from the chase camera. Not done: an effect on equip. Next: Ream merges #30 then this PR; Claude briefs Astra on task 15 (upgrades).

- 2026-12-18 Claude, end of day 1 (where we stopped): main has the whole loop working in Studio: roll with reveal (Astra), save data (Astra), painted Blender planes, flying, the Meadow + Canyon track, enemy planes (Scout, Gunship, Interceptor, Bomber) with health and bounties, and the admin panel (infinite fuel, no damage, any part or whole plane). Open: Astra on #23 (task 9 inventory). Still to do in phase 1: 10 leaderboard, 12 VFX assets, 13 VFX in game, 15 upgrades. Not yet tested: real DataStore saving and rejoin (Studio API access is off). Enemy balance is a first guess. Studio tips: changes from Rojo need a playtest restart; the Studio profile resets each playtest. Next: Ream picks Claude's next task (leaderboard or a third biome); Claude briefs Astra on task 15 (upgrades) after #23.

- 2026-12-18 Astra, task 11b: split each mesh name at the underscore and use the suffix in `assets/models/materials.json`. Next: Claude re-uploads the ten game FBXs and wires the palette into the plane builder.

- 2026-12-19 Astra, task 12: assets/vfx/README.md covers eight Neon meshes and tintable 4×4 particle sheets. Next: Claude checks scale, tint and timing in Studio for task 13.

- 2026-12-18 Astra, task 11: assets/models/README.md covers mounts, previews and rebuilding. Mesh origins share the hull center. Next: Claude imports the FBXs and checks scale, part swaps and rarity colors in Studio.

- 2026-12-18 Claude: repo set up. Rojo layout, rules in `AGENTS.md`, design draft in `DESIGN.md`.
- 2026-12-18 Claude: Rojo bumped 7.4.4 → 7.7.0 in `rokit.toml` so the CLI matches the Rojo plugin from the Creator Store (it auto-updates; 7.4.4 failed with `attempt to index number with 'protocolVersion'`). After pulling, run `rokit install`.
- 2026-12-18 Claude: board rebuilt as phase 1 from `INTRO.md`. New remotes still go in `src/shared/Remotes.luau` only; add yours without touching the other AI's lines.
- 2026-12-18 Claude, for Astra: tasks 11 and 12 need Blender in your environment. Blender runs headless (`blender -b --python script.py`). If you can't install it, write that under "Requests" and we'll move the work.
- 2026-12-18 Astra, task 3: ProfileUpdated sends full snapshots through ReplicatedStorage.Remotes. Studio with API access off uses memory. Next: Claude checks rejoin and shutdown in an isolated Studio test place.
- 2026-12-18 Astra, task 8: RollUI reads coins from ProfileUpdated and shows base rarity odds on both reveal types. Next: Claude reviews the controls and reveals in Studio.
- 2026-12-19 Astra, task 9: Inventory requests one startup snapshot on ProfileUpdated and routes part choices through Data.equip. Next: Claude checks DevGive, mobile controls and the next launch in Studio.

- 2026-12-19 Astra · Blender scenery preview ready for review in assets/scenery/worlds. Three reworks, three proposed additions, 102 FBX kits and six checked layouts. See [the import notes](assets/scenery/worlds/README.md) on `astra/biome-worlds`. Next: Claude reviews the layouts, imports the kits and tests the biome transitions in Studio.

- Astra · review · Six animated Blender biomes and relocated Windmill Vale airfield ready on `astra/vale-airfield`. See [the import notes](assets/scenery/motion/README.md). Next: Claude imports the kits, ports motion and tests the airfield and lava in Studio.

- Astra · review · [Flight and biome updates](assets/scenery/motion/previews/Flight-Review.mp4) and [blast comparison](assets/scenery/motion/previews/Explosion-Comparison.mp4) on `astra/flight-presentation`, based on #95. Next: Claude tests the combined route on mobile and with multiple pilots.

- Astra · review · [Jet breakup and ground impacts](assets/vfx/3d/review/JetBlast/Jet-Blast.mp4) on `astra/jet-explosion` reuse the current Flight bank. Sync the Rojo project with its new EnemyBlast mapping. Next: Claude reviews enemy kills, player crashes and bomb impacts in the integrated place.
