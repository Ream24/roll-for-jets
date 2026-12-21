# Modular aircraft

[![All 13 aircraft at one scale](previews/Fleet.png)](previews/Fleet.png)

## Common to Mythic

![Common to Mythic at one scale](previews/Lineup.png)

Use each `Plane_<Rarity>.fbx` with the matching editable `.blend`. All five parts share the [mounts and import settings](#swapping-parts) below. Each part fits within 1.5 times the corresponding reference jet part on each axis. The tint in each preview is illustrative.

| Preview | Design | Hull | Engine | Wings | FuelTank | Weapon | Total triangles |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Common](previews/Plane_Common.png) | Short trainer with a three-blade prop | 604 | 300 | 284 | 108 | 288 | 1584 |
| [Uncommon](previews/Plane_Uncommon.png) | Swept sport jet with twin fins | 716 | 340 | 340 | 100 | 400 | 1896 |
| [Rare](previews/Plane_Rare.png) | Delta interceptor with a needle nose | 812 | 164 | 276 | 84 | 360 | 1696 |
| [Epic](previews/Plane_Epic.png) | Forward sweep, canards and twin intakes | 844 | 592 | 500 | 196 | 384 | 2516 |
| [Legendary](previews/Plane_Legendary.png) | Armoured strike jet with four fans and rail pods | 1020 | 1164 | 732 | 236 | 336 | 3488 |
| [Mythic](previews/Plane_Mythic.png) | Split blades, forked inlet and a high racing spoiler | 964 | 276 | 688 | 96 | 384 | 2408 |

## Exotic to Infinite

Use `Plane_DarkMatter` for Dark Matter. The seven aircraft have a maximum of 72 meshes and 9,000 triangles each. Both the FBX and editable Blender scene contain the material pieces at rest. Click a name for a four-second playback from [animations.json](animations.json).

| Preview | Design | Hull | Engine | Wings | FuelTank | Weapon | Total triangles |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Exotic](previews/Exotic.gif) | Jade veins and a rippling spine fan | 1576 | 896 | 1544 | 416 | 624 | 5056 |
| [Chromatic](previews/Chromatic.gif) | Mirror vanes and seven spectral strips | 948 | 536 | 1516 | 416 | 608 | 4024 |
| [DarkMatter](previews/DarkMatter.gif) | Forward claws and a double-beat core | 1016 | 874 | 1784 | 356 | 660 | 4690 |
| [Godly](previews/Godly.gif) | Gold glints and nine feathers per wing | 984 | 1524 | 1292 | 480 | 624 | 4904 |
| [Astral](previews/Astral.gif) | Twinkling stars and a moon | 1216 | 1440 | 2236 | 484 | 824 | 6200 |
| [Ethereal](previews/Ethereal.gif) | Crystal spires and wingtip wisps | 1052 | 1188 | 1856 | 564 | 440 | 5100 |
| [Infinite](previews/Infinite.gif) | Crown lights and a 32-piece figure eight | 988 | 1688 | 2860 | 456 | 832 | 6824 |

### Animated details

Use the donor tier for each slot. A Common hull with Infinite wings keeps the figure eight. All pivot and offset vectors use hull-local Roblox studs (+Y up, nose −Z). The export keeps the common origin. Keep each transformed mesh independent of fixed welds. Use the original local transform every frame.

The JSON maps a tier to an ordered array. `mesh` names a single object. For `chain`, append 01, 02, … through the last consecutive piece in this slot. Strip the two digits from the material suffix for the [palette](materials.json) lookup. Matched left and right lights that always share timing use one mesh per step on the crown, rainbow strips and crystal beams. Use the numbered material in preference to a general rarity tint. The seven band colors are baked into the palette.

For time t in seconds set p = speed × t + phase (default 0). Rotation angles are radians. Read tracks in file order. RGB values are bytes. Use the following examples from the file.

| Type | Example | Playback |
| --- | --- | --- |
| spin | Infinite / Engine_FloatDawn | Rotate by p around axis through pivot. Negative speed reverses the turn. |
| rock | Chromatic / Engine_FloatChrome | Rotate by amplitude × sin(p) around the hinge. |
| bob | Infinite / Wings_LoopInfinite | Translate the entire chain by offset × sin(p). |
| breathe | Exotic / Engine_FloatJade | Scale by 1 + scale × sin(p) around the original bounding-box center. |
| pulse | Godly / Hull_Sun | Lerp colors with (1 + sin(p))/2. |
| chase | Infinite / Wings_LoopInfinite | For zero-based i, d = (p − i) modulo count. Lerp with max(0, 1 − d/tail, 1 + d − count). Speed and phase use pieces. If the mesh also pulses, use the pulsed color as the low endpoint. |
| wave | Godly / Wings_FeatherLeft | Use the matching pivot in the array. Rock by amplitude × sin(p − i × phaseStep). |
| twinkle | Astral / Wings_StarLeft | Lerp with max(0, cos(2π × (rate × t + seed)))⁶. For repeatable offsets use the fractional part of sin((sum of chain ASCII bytes + i × 127) × 78.23) × 43758.54 as seed. |
| orbit | Chromatic / Hull_PrismA | Spin around the given remote pivot, carrying both position and orientation. |

Dark Matter uses `beats` for the core. Replace sin(p) by 2 × max(((1 + cos(p − 2π × beat))/2)¹⁴) − 1 across those offsets on both tracks. This produces two sharp peaks per second.

Run `blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/models/src/showcase.py` with Pillow available to Blender's Python. This renders 50 frames at 80 ms each with a faceted preview shader. The script and clearance checks share the evaluator in `src/motion.py`. Check [Infinite wings on an Ethereal hull](previews/MixFlight.gif) and [Ethereal wings on a Chromatic hull](previews/MixFrost.gif) through a complete cycle. The verifier samples moving surfaces against fixed geometry at 24 Hz and at oscillation extrema. This does not certify continuous clearance between samples or Studio playback.

## Mixed builds

Each preview combines five different aircraft. B and C use a fixed sample seed. B shows the underside.

| Preview | Hull | Engine | Wings | FuelTank | Weapon |
| --- | --- | --- | --- | --- | --- |
| [A](previews/MixedA.png) | Common | Rare | Mythic | Epic | Legendary |
| [B](previews/MixedB.png) | Epic | Rare | Legendary | Mythic | Common |
| [C](previews/MixedC.png) | Mythic | Epic | Rare | Common | Uncommon |
| [D](previews/CrossA.png) | Common | Dark Matter | Infinite | Ethereal | Godly |
| [E, underside](previews/CrossB.png) | Infinite | Common | Exotic | Astral | Chromatic |

## Phase 1 aircraft

| Wooden starter · 4,494 triangles | Assembled jet · 2,836 triangles |
| --- | --- |
| ![WoodenPlane](previews/WoodenPlane.png) | ![JetPlane](previews/JetPlane.png) |
| **Scout · 1,632** | **Gunship · 2,520** |
| ![Scout](previews/Scout.png) | ![Gunship](previews/Gunship.png) |
| **Interceptor · 1,580** | **Bomber · 2,712** |
| ![Interceptor](previews/Interceptor.png) | ![Bomber](previews/Bomber.png) |

[View the open bomber bay from below](previews/BomberBay.png)

## Swapping parts

Up to Mythic the Blender sources keep five slot meshes. Each FBX splits by material. Weld the fixed meshes with the same slot prefix as one unit. The non-rendering `Hull` empty owns the five `Attach_<Slot>` mounts. The assembled jet is a fit reference. The heaviest starter/jet build uses 4,670 triangles.

| Slot and preview | Blender mount (X, Y, Z) | Roblox mount (X, Y, Z) | Wooden meshes / triangles | Jet meshes / triangles |
| --- | --- | --- | ---: | ---: |
| [Hull](previews/JetHull.png) | 0, 0, 0 | 0, 0, 0 | 13 / 1,024 | 10 / 800 |
| [Engine](previews/JetEngine.png) | 0, −5.6, 0 | 0, 0, −5.6 | 7 / 794 | 7 / 552 |
| [Wings](previews/JetWings.png) | 0, −0.5, −0.3 | 0, −0.3, −0.5 | 7 / 1,824 | 5 / 588 |
| [FuelTank](previews/JetFuelTank.png) | 0, 0.5, −1.4 | 0, −1.4, 0.5 | 6 / 324 | 5 / 192 |
| [Weapon](previews/JetWeapon.png) | 0, −3.5, −0.6 | 0, −0.6, −3.5 | 5 / 528 | 5 / 704 |
| [Boost Left](../vfx/3d/README.md) | 4.6, 0.54, −0.12 | −4.6, −0.12, 0.54 | optional | paired FBX |
| [Boost Right](../vfx/3d/README.md) | −4.6, 0.54, −0.12 | 4.6, −0.12, 0.54 | optional | paired FBX |
| **Total** | | | **38 / 4,494** | **32 / 2,836** |

- Import one separate `Boost_<Tier>.fbx` at the hull origin. Its `Attach_BoostLeft` and `Attach_BoostRight` mark the two broad housing contacts on the underside of the wings. Equip both together. The two totals above cover the original five slots. See [boosts.json](boosts.json) for the exit centers and +Z directions. Bind just the donor's `Boost_` tracks from animations.json.
- All mesh origins coincide at the hull center. The slot offset is already in the vertices. Align these origins once. If using attachment-relative coordinates, subtract the mount from the mesh position before attaching it.
- Match the nose to Roblox −Z and the top to +Y. Blender uses −Y for the nose and +Z for the top. Check the conversion against the table and the [plane builder](../../src/server/Plane/init.luau).
- Keep the centimeter export and apply the existing `0.01` scale once. Import separate meshes. Each `<Slot>_<Material>` or `<Enemy>_<Material>` suffix is a key in [materials.json](materials.json). Use RGB bytes, the Roblox material name and optional transparency (default 0).
- Apply the rarity color to `Paint` and `Glow` only. Keep `Glow` Neon. The starter and enemies use fixed colors throughout, including canopy facets, trim and roundels.
- Group enemy meshes by prefix. Scout has 10 meshes, Gunship 11, Interceptor 12 and Bomber 11. The render lights, camera and floor exist only during preview generation.

## Rebuild and verify

Run these commands from the repo root with Blender 5.3.1. Generation replaces the named files. Omit the model list to rebuild the whole set.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py -- JetEngine JetPlane
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py -- --fbx-only
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/gallery.py
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/verify.py
```

Edit `src/rarity.py` for Common to Mythic and `src/celestial.py` for Exotic to Infinite. Run `gallery.py` for the lineups and mixed previews. Append `-- --fleet-only` for just the full lineup and mixes D and E. Each floating detail must be a single connected shell and clear fixed surfaces at rest across mixed sets. The verifier checks size against the corresponding jet slot and tests mesh intersections between each new part and every hull. Check visible clearance separately in Studio.

Edit `src/players.py` for the starter and jet parts, `src/enemies.py` for enemies and `src/shapes.py` for shared geometry and colors. Rebuild both the standalone part and the assembled plane after changing a jet part.

Use `--fbx-only` to regenerate the FBXs and palette while preserving the source files and previews. The verifier rebuilds the meshes in memory, compares them with the saved Blender files and reimports each FBX. It checks every triangle and its material, winding, origins, mounts, units, axes, palette, preview headers and triangle budgets. The final placement and appearance still need review in Studio.

## In the game: model ids and the place's model cache

The uploaded ids live in `src/shared/Config/Models.luau`. `InsertService:LoadAsset` only works for the account that owns the models (Ream), so the place keeps a copy of each one in `ServerStorage.ModelCache`, named by asset id. That copy is what every collaborator's playtest uses (`src/server/Assets.luau`). After uploading new versions, paste the new ids into `Models.luau`. Then, in Ream's Studio, load each new id into `ModelCache` (`InsertService:LoadAsset(id)`, rename the result to the id) and delete the old entries. Until that's done, the new ids still load for Ream, and collaborators see blocks.
