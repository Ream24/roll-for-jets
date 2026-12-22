# Support models by rarity

[Progression](previews/Progression.png) · [Grayscale comparison](previews/Silhouettes.png) · [Every named design](previews/Finishes.png) · [Front details](previews/Catalog.png) · [Chase view](previews/Chase.png)

![Four levels of the support progression](previews/Progression.png)

## Claude handoff

Ream revised [#104](https://github.com/Ream24/roll-for-jets/issues/104) after the first six models. **Select by full support ID.** Each of the 78 named supports and the wooden Slingshot has a unique mesh. The 13 flying drones match their docked variants. The upper mount and muzzle references still follow [#103](https://github.com/Ream24/roll-for-jets/pull/103) at f52e880.

1. Import [variants](variants/) using [finishes.json](finishes.json). Its keys are the existing support IDs. Each file field gives the FBX path, with an editable .blend beside it. Each Drone entry also has an airborne path. The original seven kits in the top-level directory are fallback assets only. Importing only those would give every tier the same shape.
2. Keep the existing kind keys for fallback. In the mesh lookup, resolve the full ID before falling back to the kind. For example, Laser_Rare selects [Beam Lance](variants/Laser/Laser_Rare.fbx), and Laser_Infinite selects [Omega Lance](variants/Laser/Laser_Infinite.fbx). Use Autocannon_Wooden for Slingshot when the tier is nil. Use the same selection in the aircraft, preview and index views. Load only required variants on demand where practical.
3. Preserve the shared model origin and piece offsets. Follow the [0.01 pipeline conversion](../../../tools/upload/rescale_fbx.py) once. All mesh origins coincide. The mount sits at the center of the upper plate. Blender (x, y, z) maps to game (−x, z, y). The nose points toward game −Z. The shared code provides Root and Muzzle. Ignore the reference empties at runtime.
4. [variants.json](variants.json) gives the per-mesh RGB, material and triangle counts. Keep the final _Paint and _Glow suffixes for the existing tint logic. Preserve fixed trim, core and hardware colors. Use the supplied brown colors for the wooden starter. Its _Glow piece is dark wood. Keep support gameplay and stats unchanged.
5. For Drone_Rare, load FreeDrone_Rare during orbit, and likewise on the other tiers. Hide the mounted pieces whose names contain _Flyer_ and keep _Rack_ visible. Restore the flyer when docked. Both meshes match at Ref_Dock. [Infinity Warden](previews/FreeDrone.png) shows the flying version.

## Positioning

Use [variant-seats.json](variant-seats.json) for the new models. The values are absolute XYZ offsets from the hull root. The upper plate sits against the actual plane geometry. Keep the existing orientation. Use the same resolved mount for the model and any code that derives its visual origin.

- Choose Left and Right by wing donor for a plane without underwing boosters. When flush boosters are fitted, choose BoostLeft and BoostRight instead. Those two fields locate the **support** next to its booster. Common uses an inboard seat. The other tiers use an outboard seat.
- Choose Belly for the matching hull and tank. Check mixed donors, wooden airframes, moving wings, ground clearance and older boost fallbacks in Studio. The [Blender checks](variant-checks.txt) cover the 13 matching airframes and 13 booster kits at rest. The retired Weapon meshes are excluded.
- See [Rare without boosts](previews/Mounted.png) and [Legendary with paired boosts](previews/Boosted.png) for the three playable mount points. The [six on Ethereal](previews/Showcase.png) image is a display arrangement requested in the art brief.

![Three supports and the two boost housings](previews/Boosted.png)

## Shared reference points

| Kit | Original fallback | Mount-local muzzle XYZ in studs |
| --- | --- | --- |
| Autocannon | [Blender](Autocannon.blend) · [FBX](Autocannon.fbx) | (0, −0.55, −2.3) |
| Missiles | [Blender](Missiles.blend) · [FBX](Missiles.fbx) | (0, −0.6, −1.9) |
| Laser | [Blender](Laser.blend) · [FBX](Laser.fbx) | (0, −0.5, −2.6) |
| Flak | [Blender](Flak.blend) · [FBX](Flak.fbx) | (0, −0.7, −2.1) |
| Drone | [Blender](Drone.blend) · [FBX](Drone.fbx) | (0, −0.9, 0) |
| PointDefense | [Blender](PointDefense.blend) · [FBX](PointDefense.fbx) | (0, −0.9, −0.4) |
| FreeDrone | [Blender](FreeDrone.blend) · [FBX](FreeDrone.fbx) | Orbit center (0, 0, 0) |


## Rebuild

Run from this directory using Blender 5.3 with the repository's existing aircraft and boost FBXs available.

```sh
blender -b --factory-startup --python-exit-code 1 -P src/build.py -- --variants
blender -b --factory-startup --python-exit-code 1 -P src/verify.py -- --variants
blender -b --factory-startup --python-exit-code 1 -P src/preview.py -- Progression 100 8
```

Other preview arguments are Silhouettes, Finishes, Catalog, Chase, FreeDrone, Mounted, Boosted and Showcase. The variant verifier compares source triangles against reimported FBXs, checks closed solids, contacts, mount transforms, unique geometry and drone alignment, and derives the variant placement table. The upper 0.16 stud band allows the mounting shoe to meet the aircraft.

To regenerate the earlier fallback files run build.py, airframes.py, boosts.py and verify.py in order without the variants flag. This produces the base [kit manifest](kits.json), [seats](seats.json), [boost-compatible offsets](outboard.json) and [checks](checks.txt).

Next: Claude imports the tier variants, connects the full-ID lookup and checks the fit in Studio.
