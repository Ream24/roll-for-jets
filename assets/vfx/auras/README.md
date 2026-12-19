# 3D flight auras

[Infinite over Glacier](previews/InfiniteGlacier.gif) · [Motion and emitter data](../auras.json) · [Roblox palette](../../models/materials.json)

Chase views look down 30° from 35 studs behind the hull. The side views show depth and orbit tilt. Each clip covers one four-second cycle. The lens fits the full motion envelope for that tier. Width below is the maximum sampled hull-local X span of the mesh set. Counts include every rendered mesh, including light-only parts.

| Tier | Chase | Side | Meshes | Triangles | Emitters | Width (studs) |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Common | [Chase](previews/CommonChase.gif) | [Side](previews/CommonSide.gif) | 0 | 0 | 1 | — |
| Uncommon | [Chase](previews/UncommonChase.gif) | [Side](previews/UncommonSide.gif) | 4 | 464 | 0 | 21.29 |
| Rare | [Chase](previews/RareChase.gif) | [Side](previews/RareSide.gif) | 6 | 600 | 2 | 24.19 |
| Epic | [Chase](previews/EpicChase.gif) | [Side](previews/EpicSide.gif) | 6 | 936 | 2 | 23.97 |
| Legendary | [Chase](previews/LegendaryChase.gif) | [Side](previews/LegendarySide.gif) | 4 | 1364 | 2 | 25.23 |
| Mythic | [Chase](previews/MythicChase.gif) | [Side](previews/MythicSide.gif) | 9 | 3180 | 2 | 27.64 |
| Exotic | [Chase](previews/ExoticChase.gif) | [Side](previews/ExoticSide.gif) | 9 | 2100 | 2 | 33.69 |
| Chromatic | [Chase](previews/ChromaticChase.gif) | [Side](previews/ChromaticSide.gif) | 11 | 1976 | 2 | 33.55 |
| Dark Matter | [Chase](previews/DarkMatterChase.gif) | [Side](previews/DarkMatterSide.gif) | 11 | 3248 | 1 | 36.62 |
| Godly | [Chase](previews/GodlyChase.gif) | [Side](previews/GodlySide.gif) | 11 | 3988 | 2 | 37.82 |
| Astral | [Chase](previews/AstralChase.gif) | [Side](previews/AstralSide.gif) | 20 | 4328 | 2 | 35.50 |
| Ethereal | [Chase](previews/EtherealChase.gif) | [Side](previews/EtherealSide.gif) | 20 | 4520 | 2 | 42.55 |
| Infinite | [Chase](previews/InfiniteChase.gif) | [Side](previews/InfiniteSide.gif) | 20 | 7192 | 3 | 41.57 |

## Import for task 41

1. Match `Aura_<Tier>.fbx` to the tier ID, including `DarkMatter`. The same-named Blender scene is its editable rest pose. Import separate meshes at the shared hull origin with the same centimeter conversion as the aircraft. Preserve every rest offset. Common has one locator and zero meshes. If the importer skips empty-only files, use Common's JSON mount directly.
2. Keep the two-digit suffix for binding. For the material lookup only, remove `Aura_` and the trailing two digits. For example, `Aura_Wraith04` uses `Wraith`. The cold cores use Glass, and Neon edges carry the light. The dark surfaces of `NightEdge` and `Singularity` provide contrast over snow.
3. Use `auras[tier].tracks` as the ordered list for the [PlaneMotion](../../../src/shared/PlaneMotion.luau) binder. Bind the aura separately from the plane slots. Apply transforms in hull space to the original offsets each frame. See the [track rules](../../models/README.md#animated-details). Chromatic spins each crystal about its own center before orbiting. Ethereal applies each wave before the group orbit. Infinite's chase uses 16 sections, a five-piece tail and 12 steps per second. Its continuous dark edge makes the half twist visible.
4. Spawn the entries in `auras[tier].emitters` at fixed hull-local `at` positions. `texture` resolves to [vfx.json](../vfx.json). Rate is particles per second, size is in studs and lifetime is in seconds. Use the existing tiny sprite accents. The `Emitter01` to `Emitter03` empties mark the same points for inspection. Spawn each emitter once. Keep the old full-size sprite as the fallback.

### X mirror

All JSON vectors are in Roblox hull-local studs, +Y up, nose −Z. The existing Studio import was observed to map Blender coordinates to `(-Bx, Bz, By)`. The new generator writes `(-x, z, y)` so the observed X reflection cancels. Avoid another sign change in the player. This correction applies only to the 3D aura kits. The shared aircraft assets and their tracks are unchanged.

Check `Aura_LeafEdge01` on the negative X side in Studio. `Aura_Facet01` should tumble locally while it circles the aircraft. If a crystal swings around an invisible point, inspect the imported resting center against the spin pivot before adjusting any axis. The preview adapter applies the same basis to both sides of each transform.

## Rebuild and verify

Run from the repo root with Blender 5.3.1. Install Pillow 13 on Blender's Python path for GIF encoding and checking. Generation replaces the aura kits, motion file and shared palette. To regenerate a subset of previews append tier IDs after `--` on the camera command.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/auras/src/sculpt.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/auras/src/camera.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/auras/src/check.py -- --gifs
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/verify.py
```

The check compares generated geometry to each saved scene and reimports all FBXs. It checks winding, axes, units, material keys, pivots, emitter locations, texture references and budgets. It samples 97 poses at 24 Hz, measures triangle distance to the matching canopy samples, and checks for vertices inside the four-stud flight-axis cylinder forward of Z = −8. This sampling does not guarantee clearance at every instant. The Blender previews use a simplified valley, local sprite playback and bloom. Review the real Studio camera, snow brightness, motion under banking and six-plane phone performance before release.
