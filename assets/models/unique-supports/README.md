# Unique supports

Every support is its own idea: no shared body, no recolours. Made in Blender by `src/designs.py`
(one function per weapon, solids from `src/kitlib.py`). IDs, stats and names stay as in `Config/Supports`.
Nose -Y, mount plate top at the origin, studs.

    bl run src/build.py [IDS]                     # .blend + .fbx per weapon
    bl run src/pack.py OUT_DIR                    # one upload file per kind (Config/Models SupportPacks)
    bl run src/preview.py OUT.png 5 all
    bl run src/mounted.py OUT.png TIER LEFT RIGHT BELLY

![Autocannon](previews/Autocannon.png)
![Missiles](previews/Missiles.png)
![Laser](previews/Laser.png)
![Flak](previews/Flak.png)
![Drone](previews/Drone.png)
![PointDefense](previews/PointDefense.png)

## Lineup

| | Autocannon | Missiles | Laser | Flak | Drone | Point Defense |
|---|---|---|---|---|---|---|
| Common | Pea Shooter: split pea pod | Bottle Rockets: milk crate of fireworks | Spot Lamp: desk lamp on a spring arm | Popgun Flak: cork gun with a string | Toy Drone: wind-up tin plane with a key | Tin Shield: dustbin lid and saucepans |
| Uncommon | Machine Gun: typewriter with a belt | Rocket Pod: revolver cylinder | Pulse Laser: heart with pumping valves | Flak Gun: blunderbuss with a powder keg | Scout Drone: flying eyeball | Flare Dispenser: cuckoo clock |
| Rare | Twin Cannons: two sharks back to back | Seeker Pod: owl with rockets for wings | Beam Lance: jousting lance and shield | Burst Cannon: pufferfish | Gun Drone: hermit crab | CIWS Turret: robot head and six barrels |
| Epic | Rotary Cannon: drill inside gears | Hornet Rack: wasp with a honeycomb | Ion Lance: tuning fork of ice | Shrapnel Battery: porcupine of nails | Hunter Drone: scorpion | Aegis Turret: Spartan helmet |
| Legendary | Rail Gun: open rails and coils | Viper Swarm: basket of cobras | Solar Lance: sunflower dish | Thunder Flak: war drum | Falcon Drone: mechanical falcon | Interceptor Grid: tennis-racket web of light |
| Mythic | Ion Repeater: spinning atom | Plasma Seekers: jellyfish | Plasma Ray: caged plasma globe | Nova Flak: bursting star | Plasma Drone: manta ray | Plasma Screen: folding fan |
| Exotic | Thorn Spitter: flytrap | Jade Wasps: bamboo rack | Jade Ray: dragon head | Jade Burst: lotus bud | Jade Sprite: beetle | Jade Ward: turtle shell |
| Chromatic | Spectrum Gatling: crayon barrels | Prism Seekers: paper cranes | Spectrum Ray: prism and rainbow | Prism Burst: disco ball | Prism Wisp: butterfly | Prism Ward: stained-glass window |
| Dark Matter | Graviton Gun: gyroscope | Void Hunters: anglerfish | Graviton Beam: black hole in claws | Dark Flak: spiked morning star | Void Familiar: one-eyed bat | Event Shield: shattered mirror ring |
| Godly | Judgement Gun: scales and gavel | Seraph Javelins: harp strung with spears | Halo Beam: halo over folded wings | Divine Thunder: temple column | Seraph Guardian: six-winged mask | Divine Ward: winged round shield |
| Astral | Starfall Array: telescope | Comet Swarm: solar system model | Starlight Lance: crescent moon bow | Meteor Flak: cracked meteor | Star Sentinel: space whale | Celestial Screen: astrolabe |
| Ethereal | Phantom Repeater: haunted pipe organ | Wraith Seekers: coffin of spirits | Phantom Beam: ghost with a lantern | Spirit Burst: cauldron | Wraith Drone: floating cloak | Phantom Ward: cracked mask |
| Infinite | Omega Cannon: guns through an infinity loop | Infinity Barrage: hourglass | Omega Lance: endless staircase spiral | Infinity Storm: storm in a cube | Infinity Warden: ouroboros dragon | Infinity Bulwark: nested turning cubes |

Plus the Slingshot starter, and a flying copy of each of the 13 drones.

Everything but the mount plate is squeezed into 1.8 x 1.45 studs under the wing (drones 2.4 wide) by `Kit.fit`.
Seats for every plane: `tools/supports/solve_seats.py --part I/6` six times, then `--merge`. Colours: `assets/models/uniqueSupports.json`.

## What they fire (task 75)

![Shots](previews/Shots1.png)
![Shots](previews/Shots2.png)

    bl run src/build_shots.py OUT_DIR       # Shots/Shots.blend and .fbx, colours, and the upload pack
    bl run src/sheet_shots.py OUT.png 5 Laser

`src/shots.py` holds one shot per weapon plus the effect shapes. How each one flies, blasts and burns: `src/shared/Config/SupportFx.luau`.
Sounds: `src/shared/Config/SupportSounds.luau` (real recordings from Pro Sound Effects on the Creator Store).
