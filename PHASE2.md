# Roll for Jets: phase 2

Phase 1 built the base: roll, equip, fly, enemies, saving, leaderboard, effects. Phase 2 is about **polish and new features**, one step at a time. Ream's brief (2026-12-19):

> A start point for 6 players with 6 big plane hangars. Inside the hangar you do all the work as a player: building planes from scratch, the rolling system (a gambling-style lever, like a slot machine), shop, upgrades, leaderboard. Everything happens in each player's hangar. Proper finished graphics this time. Later in phase 2: more biomes, new planes, new parts, new rarer rarities, and more.

Items marked **(Q)** are open questions at the bottom. The text uses Claude's recommended answer until Ream decides.

## How we work in phase 2

1. **Concept first.** Claude builds a start version of the hangar area in Studio as an idea and shows Ream screenshots. Nothing gets polished until Ream confirms the direction.
2. **Then polish, split like phase 1.** Claude takes what needs Studio: placing, scripting the stations, lighting, launching, testing. Astra takes the Blender models that replace the concept's placeholder art, plus self-contained systems and UI.
3. **One step at a time.** The hangar comes first. New biomes, planes, parts and rarities follow as their own steps, each with its own task rows.

## Step 1: the hangar area

### The start point

- **6 players per server**, so each one gets a hangar of their own. The server's max players is set to 6 (Creator Hub → Places → Server Fill).
- **Six big hangars in a row** facing a shared apron and one runway that leads onto the track. On joining, you're given a free hangar and spawn inside it. Your name and best distance are lit up over its door.
- Hangars are **built by code at server start** (like the track), so every server and both Studio copies match. The 3D art comes from models stored in the place (`ServerStorage`, as with `ModelCache`), so every collaborator sees it.

### Inside your hangar

Everything you do between flights happens here. The stations sit around the build bay in the middle:

| Station | What it does | Replaces |
|---|---|---|
| **Build bay** | Your plane stands on an assembly stand under a gantry crane. Equipped parts are visibly mounted on it. Walk up to a slot to swap the part. **(Q1)** | Inventory panel (#28) |
| **Roll machine** | A slot-machine cabinet with a big pull lever. Pull the lever: the reels spin, then land on the part's rarity, with the reveal and its aura. A second, golden lever does the Lucky Roll. | Roll dock buttons (#21) |
| **Shop** | A parts counter. **(Q2)** | new |
| **Upgrade bench** | A mechanic's workbench where you buy the permanent upgrades. | Upgrades panel (#33) |
| **Leaderboard** | A big screen on the wall: the global top 10 by best distance, plus your own rank. | (the player list stays too) |
| **Hangar door** | Big sliding doors. When you launch, they open and your plane rolls out onto the runway, then takes off down the track. **(Q3)** | Launch pad |

The 2D panels from phase 1 don't disappear: stations open them (polished) when a 3D interaction alone isn't enough, for example the shop list. The 3D station is the way in.

### Graphics: "proper finished" this time

- **Models:** every building and prop is a real model from Blender (Astra), not blocks. The concept uses AI-generated meshes and simple shapes as placeholders, and those get replaced.
- **Materials and color:** one look across the hangars. Steel and concrete, blue painted metal with orange safety trim, rarity colors for anything rarity-related.
- **Lighting:** hangar ceiling lights, light spilling out of open doors, the neon over the door. Studio lighting with Future, shadows on.
- **UI:** one style for every panel (the Inventory panel is the reference), consistent across PC and phone.
- **Performance:** six hangars plus the track have to run well on phones. Every model gets a triangle budget, and stations use simple collision.

## Later steps in phase 2 (not planned in detail yet)

- **More biomes.** Glacier (4000–9000 m) is written on `claude/biome-glacier`, waiting for its PR. More come after it.
- **New planes.** Different plane bodies, not only parts.
- **New parts.** More than one part per slot per tier.
- **New rarer rarities.** Above Mythic. The rarity table is already built for this.
- **More** as Ream and friend decide.

## Carried over from phase 1

- **Balance:** measured 2026-12-19 with no steering. Wooden plane 365 m and about 60 coins; Mythic about 3,740 m and 580–690 coins. Almost every run ends on fuel, so enemies are a light threat. Tuning happens once the upgrades are merged, since they change the same numbers.
- **Open PR #33 (upgrades):** Claude reviews it in Studio. Phase 2 moves its UI onto the upgrade bench.
- **Issue #34 (results screen):** parked on Ream's request; it comes back later.
- **Live test still owed:** real saving, rejoin, and the Friends/Global leaderboard need the published game.

## Open questions for Ream

- **Q1 Building from scratch:** does "building planes from scratch" mean the build bay shows your plane assembled from your equipped parts (Claude's default), or that you start each plane as an empty frame and mount each part by hand, like a crafting step?
- **Q2 Shop:** what does the shop sell? Claude's default: Lucky Rolls, roll packs (several rolls at once), and later cosmetics such as paint and trails. No Robux items until Ream decides.
- **Q3 Launch:** taxi out of the hangar and take off from the runway (Claude's default, a short cinematic), or launch straight from the hangar door?
- **Q4 Hangar size:** one hangar per player, everyone's hangar visible from the apron, and you can walk into another player's hangar to look but not use it? (Claude's default: yes.)
