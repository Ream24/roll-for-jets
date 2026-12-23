# Roll for Jets: design, phase 1

Phase 1 is the first playable slice. It is small on purpose: `INTRO.md` is the starting point, and phase 2 gets planned after Ream and friend playtest this. Items marked **(Q)** are open questions at the bottom; the text uses Claude's recommended answer until they're decided.

## Core loop

1. **Roll** for a random jet part. Rolls are free, with a short cooldown (1.5 s).
2. **Equip** parts on your plane. You start with the wooden plane: one wooden part in every slot.
3. **Launch** and fly the track until your fuel runs out or your hull breaks.
4. Your **distance** is the furthest point you reached. It earns coins and sets your leaderboard rank.
5. Better parts → longer flights → more coins and a higher rank → roll again.

## Plane: slots and stats

Every part fits one slot and raises that slot's stat. The plane's stats are the sum of its equipped parts. **(Q1)**

| Slot | Stat | What it does in a run |
|---|---|---|
| Engine | Thrust | Top speed and acceleration |
| Wings | Handling | How fast you can turn to dodge |
| Fuel Tank | Fuel | How long you can fly: the main distance stat |
| Hull | Health | How much damage you can take |
| Boost | Boost | Extra speed when you fire the booster |

The wooden starter parts can't be rolled or lost.


## Supports (task 69)

Weapons became **supports**: guns and gadgets hung on mount points under the wings, rolled on their own lever. The plane has five part slots (Engine, Wings, Fuel Tank, Hull, Boost); supports don't add to its stats, they fight. Numbers: `src/shared/Config/Supports.luau`.

- **Two levers in the hangar.** The parts lever rolls parts only, from every slot or from one slot you pick on the category bar next to it. The supports lever rolls supports only. Both get the same upgrades: luck, Gold/Rainbow/Ultra special rolls (counted per lever), auto roll (it keeps pulling the lever you pulled last) and fast spin. Each lever has its own special-rolls panel beside it.
- **Six kinds**, every kind in every rarity (13 tiers, rarer = stronger):

| Kind | Fires | Good at |
|---|---|---|
| Autocannon | fast shots at the nearest enemy ahead | steady damage; the Slingshot starter is one |
| Missiles | homing missiles with splash | big hits, groups |
| Laser | a steady beam that pierces 3 enemies | lines of enemies |
| Flak | shells that burst at the target | groups, wide cone |
| Drone | a drone that orbits the plane and shoots any direction | enemies beside and behind you |
| Point Defense | shoots down enemy bullets and bombs | survival |

- **Mounts:** Left and Right wing from the start, Belly from the sapphire skill node *Belly Mount*. You fit supports in the build bay's Supports tab; a new roll fills an empty mount or replaces a weaker one of the same kind.
- **Firepower** (skill tree) now raises every support's damage.
- The server decides every hit (`src/server/Supports/Combat`); clients only draw it. Every support has its own model, by full support id (`Config/Models` Supports); shapes built by code (`src/shared/SupportModels`) stand in if one fails to load.
- **Drones** leave their rack once the plane is in the air and circle it, in their rarity's shape; everyone sees everyone's. The rack stays empty until the drone is back.
## Rarities

Odds are shown as "1 in N". The roll checks the rarest tier first, and luck multiplies every chance except Common. Each tier multiplies a part's base stat. **(Q2)**

| Tier | Chance | Stat × |
|---|---|---|
| Common | the rest (about 2 in 3) | 1.0 |
| Uncommon | 1 in 4 | 1.3 |
| Rare | 1 in 12 | 1.7 |
| Epic | 1 in 60 | 2.3 |
| Legendary | 1 in 400 | 3.2 |
| Mythic | 1 in 3,000 | 4.5 |

The tier list is built so new, rarer tiers can be added later without changing the code.

**Content for phase 1:** one part per slot per tier, so 30 parts. Each slot shares one model, and the tiers differ by material, color and VFX aura. Unique models per part come later.

## A run

- It's real 3D flight in the open sky, not a side-scroller or a flappy-style tap game. The plane flies forward on its own and the player steers up, down, left and right, which works on mobile too. **(Q4)**
- Fuel drains every second. At zero fuel the plane glides down and the run ends where it lands.
- Taking damage lowers your health. At zero health you're shot down and the run ends.
- **Track (phase 1):** one long route through two biomes, Meadow then Canyon, with distance markers. All players in a server fly it at the same time and pass through each other. **(Q5)**
- **Coins:** distance ÷ 10, plus a bounty for every enemy you shoot down. **(Q3)**

## Enemy planes

The main challenge is enemy planes, not static obstacles. You can fly past them or shoot them down. Ream and friend are still deciding the details, so this part is a first draft. **(Q6)**

- **They get stronger the farther you fly:** enemy health, damage and numbers scale with distance. A better plane gets you deeper, where the harder enemies wait.
- **Each player's enemies are their own.** They spawn for your run and only fight you, so players don't steal each other's kills.
- **Your supports fire on their own** (see Supports). Guns aim forward, so you aim by steering; drones and point defense cover every side.
- **Kinds for phase 1** (more come later):

| Kind | How it fights | Where |
|---|---|---|
| Scout | Light and quick, flies straight at you; dies in a few hits | Meadow onward |
| Gunship | Slower, fires bursts at you; tougher | Meadow onward |
| Interceptor | Fast, weaves side to side, hard to hit | Canyon onward |
| Bomber | Big and slow, drops bombs in your path; big bounty | Canyon onward |

## Upgrades

Coins buy permanent upgrades that stay forever, so every run moves you forward even when your rolls are bad. Each has levels with rising prices. Phase 1 starts with three:

| Upgrade | Per level |
|---|---|
| Fuel efficiency | Fuel lasts 5% longer |
| Coin bonus | 10% more coins per run |
| Luck | 5% more luck on every roll |

Coins also buy Lucky Rolls (one roll at 2× luck).

## Rules that keep it fair

- The server makes every roll and owns all stats and coins. The client only asks and shows.
- The server tracks each plane's position. Distance can't grow faster than the plane's top speed allows.
- All numbers above (odds, multipliers, cooldown, fuel drain, coin rate) live in `src/shared/Config/`, so they can be tuned without touching logic.

## Inspiration: Build and Kill Zombies (Roblox)

Ream named this game as inspiration. Its loop matches ours: roll for parts at a home base, bolt them onto a vehicle, then drive until the fuel runs out, paid by distance and kills. We take ideas from how it plays, never its name, art, UI or exact numbers.

What we take:

- **A home base with a build mode.** Our hangar is where you roll and fit parts, separate from the flight.
- **Permanent upgrades bought with coins.** Upgrades stay forever (for example more fuel efficiency, more coins per run, more luck), so every run moves you forward even when the rolls are bad. See Q3.
- **Fuel-limited runs paid by distance and kills.** We already have this, and seeing a working game built on it is a good sign.
- **Where a weapon sits matters.** Theirs hit harder when mounted at the front. Ours could get mount points with different firing arcs later (parked).

What stays ours: planes and the sky, enemy planes that fight back, biomes, and the rarity collection.

## Parked for later phases

Ultra-rare luxury jets, more biomes, auto-roll, luck boosts, rebirths, trading, weapon mount points, reward codes.

## Open questions for Ream and friend

Each one has Claude's pick. Reply on the PR with your choice, or "ok" to accept all.

- **Q1 Slots:** are these five right (Engine, Wings, Fuel Tank, Hull, Weapon)? *Pick: yes.*
- **Q2 Tiers:** six tiers with the names and odds above? *Pick: yes; add rarer tiers in phase 2.*
- **Q3 Coins:** decided: coins buy permanent upgrades and Lucky Rolls (see Upgrades).
- **Q4 Controls:** auto-forward with steering, or full free flight? *Pick: auto-forward.*
- **Q5 Track:** everyone on one shared track at once, or a private track each? *Pick: shared.*
- **Q6 Enemies:** are these four kinds a good start, and should anything besides enemies block the way (terrain, weather)? *Pick: these four, plus the biome terrain itself; no floating obstacles.*

Next: Ream and friend answer Q1–Q6. Claude has started task 2 (config) and briefs Astra on tasks 3 and 11.
