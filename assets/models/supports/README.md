# Support models for Claude

[Task #104](https://github.com/Ream24/roll-for-jets/issues/104) · [Reference implementation #103](https://github.com/Ream24/roll-for-jets/pull/103) · [Checks](checks.txt)

![Six kinds on the Ethereal display airframe](previews/Showcase.png)

The six-position image is a display arrangement. The game has two wing positions and one belly position. [Rare without boosts](previews/Mounted.png) and [Legendary with both boost housings](previews/Boosted.png) show the three-position layout. The swept side panels, white leading edges and light strips share the aircraft's visual design.

[Front details](previews/Catalog.png) · [Chase view](previews/Chase.png) · [Free drone](previews/FreeDrone.png) · [Every named finish](previews/Finishes.png)

| Kit | Model | Mount-local muzzle XYZ in studs |
| --- | --- | --- |
| Autocannon | [Blender](Autocannon.blend) · [FBX](Autocannon.fbx) | (0, −0.55, −2.3) |
| Missiles | [Blender](Missiles.blend) · [FBX](Missiles.fbx) | (0, −0.6, −1.9) |
| Laser | [Blender](Laser.blend) · [FBX](Laser.fbx) | (0, −0.5, −2.6) |
| Flak | [Blender](Flak.blend) · [FBX](Flak.fbx) | (0, −0.7, −2.1) |
| Drone | [Blender](Drone.blend) · [FBX](Drone.fbx) | (0, −0.9, 0) |
| PointDefense | [Blender](PointDefense.blend) · [FBX](PointDefense.fbx) | (0, −0.9, −0.4) |
| FreeDrone | [Blender](FreeDrone.blend) · [FBX](FreeDrone.fbx) | Orbit center (0, 0, 0) |

## Import

- Upload each kit once, keeping the separate meshes, exact names and original offsets. Apply the repository's [0.01 conversion](../../../tools/upload/rescale_fbx.py) once for Open Cloud. All source mesh origins coincide. The mount sits at the center of the upper contact plate. Blender (x, y, z) maps to game (−x, z, y). The nose points toward game −Z.
- Register the first six asset IDs by the exact kind keys in Config/Models.Supports. Preserve model-local transforms when constructing SupportMeshes. Ignore reference empties at runtime. The shared code already creates Root and Muzzle. The positions above match Config/Supports from claude/supports at f52e880.
- [kits.json](kits.json) supplies piece RGB, material and triangle counts. Keep fixed colors on Carbon, Graphite, Ivory, Titanium and Light. Use the existing rarity tint on the final _Paint and _Glow suffixes, with Neon on _Glow. The catalog uses the six kind colors for identification. [finishes.json](finishes.json) maps all 78 named finishes and the wooden Slingshot to their kits. The names and colors are a snapshot for review. Keep Config as the authority.
- For Autocannon_Wooden, apply the existing wood and dark wood look to Paint and Glow with no Neon, or keep the current starter fallback. The branch's nil-tier mesh path otherwise leaves the yellow demonstration paint unchanged.
- FreeDrone is a separate visual asset. Update SupportModels.drone to use it for the orbiting copy, retaining the existing fallback. The docked model contains Drone_Rack_ and Drone_Flyer_ parts. Hide only the latter while deployed. The two drone meshes match at the Ref_Dock translation. Show the flyer again after docking and clean up the orbit copy.

## Seating

The original constant offsets can leave gaps on thin wings and share space with a booster. All offsets below are absolute positions relative to the hull root. Keep the existing support orientation. Use the same resolved mount for the model and any code that derives its visual origin.

1. With no underwing boosters, use the Left and Right offsets from [seats.json](seats.json) for the wing donor. Use Belly for the matching hull and tank.
2. With flush boosters, take the left position from [outboard.json](outboard.json) for the wing donor and mirror only X for the right. The narrow Common wing uses a forward inboard fit. Other tiers use outer positions. Keep the same belly offset.
3. The samples value counts nearby contact points on a 7 × 9 grid and is diagnostic only. Check mixed donors, wooden airframes, moving wings, ground clearance, streaming and the old boost fallback in Studio. The tables cover the 13 matching airframes at rest. They exclude the retired Weapon geometry.
4. Verify the three mounts, free drone handoff, starter tint and other players' views in Studio. The source branch supplies assets only. No IDs are assigned here.

![Legendary with the three supports and two boosters](previews/Boosted.png)

## Rebuild and verify

Run with Blender 5.3 from this folder. The scripts use the existing plane and boost FBXs in this repository. Preview text uses Arial when installed and Blender's built-in font otherwise.

```sh
blender -b --factory-startup --python-exit-code 1 -P src/build.py
blender -b --factory-startup --python-exit-code 1 -P src/airframes.py
blender -b --factory-startup --python-exit-code 1 -P src/boosts.py
blender -b --factory-startup --python-exit-code 1 -P src/verify.py
blender -b --factory-startup --python-exit-code 1 -P src/preview.py -- Catalog 100 9
```

Other preview arguments are Chase, FreeDrone, Finishes, Mounted, Boosted and Showcase. The checks compare every exported triangle to the Blender sources, require closed solids and attached details, check reference transforms, and intersect the models with the plane and booster surfaces at rest. The upper 0.16 stud band allows the shoe to meet the aircraft.

Next: Claude uploads the seven models, connects the visuals and checks gameplay fit in Studio.
