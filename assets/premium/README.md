# Premium aircraft and crystal formations

This pack stages the approved Rare through Infinite redesign for Claude. It keeps Common, Uncommon, the wooden starter and the current Studio IDs intact. The FBXs are the import files. Each matching Blender source is editable. Playback uses the JSON tracks.

## Flight review

Each six-second clip reads both sets of FBXs and plays the tracks. The views show chase, orbit, side, underside, Glacier, Canyon, the baseline on main and the new design. The chase camera sits 35 studs behind the hull at 30° down. Lighting and terrain are review approximations. The comparison uses the same underwing Boost placement on both sides to isolate the aircraft and aura changes.

| Flight clip | Crystal placement | Contact sheet |
| --- | --- | --- |
| [Rare](previews/Rare.mp4) | Alongside the cockpit | [Still](previews/Rare.jpg) |
| [Epic](previews/Epic.mp4) | Beyond the tailplanes | [Still](previews/Epic.jpg) |
| [Legendary](previews/Legendary.mp4) | Forward of the leading edges | [Still](previews/Legendary.jpg) |
| [Mythic](previews/Mythic.mp4) | Behind the central fin | [Still](previews/Mythic.jpg) |
| [Exotic](previews/Exotic.mp4) | Outside the trailing corners | [Still](previews/Exotic.jpg) |
| [Chromatic](previews/Chromatic.mp4) | Three colors stepping out from the intakes | [Still](previews/Chromatic.jpg) |
| [Dark Matter](previews/DarkMatter.mp4) | Aft of the engines | [Still](previews/DarkMatter.jpg) |
| [Godly](previews/Godly.mp4) | A gold crown over the wing roots | [Still](previews/Godly.jpg) |
| [Astral](previews/Astral.mp4) | Wide blue and amber points | [Still](previews/Astral.jpg) |
| [Ethereal](previews/Ethereal.mp4) | Above the wing panels | [Still](previews/Ethereal.jpg) |
| [Infinite](previews/Infinite.mp4) | A forward cyan and violet spearhead | [Still](previews/Infinite.jpg) |

## Import for Claude

1. Upload [the planes](models/) and [the auras](auras/) to the group using the existing pipeline. For Open Cloud, use [rescale_fbx.py](../../tools/upload/rescale_fbx.py) on the FBXs and apply the 0.01 conversion once. Keep the shared hull origin, material splits, mesh names and numbered suffixes. The Blender conversion is (−x, z, y) for hull coordinates (x, y, z) with the nose along −Z in Roblox. A left piece lands at negative Roblox X.
2. Update the eleven player and aura IDs together in [Models](../../src/shared/Config/Models.luau). Each plane contains Hull, Wings, Engine, FuelTank and Weapon. Keep the separate Boost donor. Ignore reference empties at runtime. The unselectable airframe inside each aura source is a modeling guide and is excluded from that FBX.
3. At the same cutover, replace the **entire row per supplied tier** in the existing manifests below. Keep all other tiers. Old wing and engine tracks target retired meshes. Retain the current [material registry](../models/materials.json) with the added Jet keys. The existing resolver strips the last two digits for numbered pieces. Keep Paint and Glow tinted by their donor.
4. Use [PlaneMotion](../../src/shared/PlaneMotion.luau) with the ordered plane tracks and the Aura set. Keep both layers of each crystal under the same hull transform. Dynamic tracks use bob and rock with matched pivots, and pulse and fade for the moving highlights. The closed wing volumes rock in sequence to approximate the concept's continuous flex. The solid airframe is rigid. The player supplies the bank. Choose the aura by the game's usual equipped-tier rule.
5. The approved rig has **one pylon under each wing** at (±4.6, −0.12, 0.54). [BoostMount](../../src/shared/BoostMount.luau) currently transforms them to the tail. For the new Wings donors, preserve the original hull-space pod transforms, motion and flame sockets together on both client and server. Keep the same nozzles in [boosts.json](../models/boosts.json). Avoid applying the existing tail rotation or scaling to these parts. Other Wings donors keep their current behavior.
6. In Studio, test the matching sets and mixed donors at rest, in turns and at full boost. Check player and remote views, the hangar, both terrain backgrounds and the nose corridor. Confirm the seated pylons, muzzle directions, central engine flame and glow on the two auxiliary outlets. The auxiliary glow belongs to the aura. The existing main flame and trail use the original nozzle.

| Staged data | Destination when switching IDs |
| --- | --- |
| [animations.json](animations.json) | Merge rows into [plane tracks](../models/animations.json) |
| [auras.json](auras.json) | Merge rows into [aura tracks](../vfx/auras.json) |
| [muzzles.json](muzzles.json) | Merge rows into [socket data](../vfx/muzzles.json) including the new nose and wingtips |
| [flightBudget.json](flightBudget.json) | Replace [flight costs](../vfx/flightBudget.json) with the full table after cutover |
| [refs.json](refs.json) | Blender placement references and QA only |

## Anchors and validation

Every premium tier uses the same named anchor families. The coordinates come from its individual airframe. The glass wrap enters the hull behind the canopy. Each moving crystal group has a fixed socket and smaller traveling shards. The two innermost Godly crystals and Infinite's forward formation were moved outward for clearance.

| Ref_ pair | Purpose |
| --- | --- |
| RootLeft / RootRight | Rock the wing wrap from the root |
| EmitterLeft / EmitterRight | Start the light sweep at each recessed wing jewel |
| CrestLeft / CrestRight | Route it through the wing insignia |
| WingtipLeft / WingtipRight | Shape the tapered end of the field |
| CrystalLeft / CrystalRight | Seat the socket and start the outward splinters |
| AuxNozzleLeft / AuxNozzleRight | Anchor the auxiliary exhaust glows |

[Validation output](checks.txt) covers the master gate and this pack. The aircraft verifier compares the closed Blender slots with the union of their per-material FBX triangles, preserving triangle winding. Individual aircraft material splits share seams. Every standalone effect mesh is tested separately for closed geometry and volume in both files. Mixed checks cover surface contact and cost bounds. Crystal motion clearance is sampled on the matching tier.

## Rebuild

Run from the repository root in Blender 5.3. The first two commands use the bundled Python. The review renderer also uses Pillow, ModernGL, imageio-ffmpeg, desktop OpenGL and Segoe UI Bold on Windows. Set PYTHONPATH to those packages as needed.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/premium/src/field.py
blender -b --factory-startup --python-exit-code 1 -P assets/premium/src/verify_fleet.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/premium/src/review_fleet.py
```

Append `-- --write-costs` to the verifier only when recalculating the staged cost table after geometry or motion changes. The default verifies the checked-in table. A quick local pass with `-- --quick` skips the existing fleet and cost accounting.

Next: Claude imports the pack, wires the underwing mounts and tests Studio playback before release.
