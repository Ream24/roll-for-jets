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

Use `Plane_DarkMatter` for Dark Matter. The seven aircraft use the same mounts with a 2× limit per reference slot axis, 2,500 triangles per part and 7,000 per complete matching set.

| Preview | Design | Hull | Engine | Wings | FuelTank | Weapon | Total triangles |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Exotic](previews/Plane_Exotic.png) | Curved fins with a fan of spines | 1352 | 896 | 2264 | 416 | 624 | 5552 |
| [Chromatic](previews/Plane_Chromatic.png) | Mirror vanes and seven spectral strips | 864 | 536 | 1516 | 416 | 608 | 3940 |
| [DarkMatter](previews/Plane_DarkMatter.png) | Forward claws and a suspended violet core | 856 | 490 | 1504 | 356 | 660 | 3866 |
| [Godly](previews/Plane_Godly.png) | Gold leading edges and nine feathers per wing | 924 | 1356 | 2196 | 480 | 624 | 5580 |
| [Astral](previews/Plane_Astral.png) | Constellation panels and a tilted orbital ring | 1216 | 1364 | 2316 | 484 | 824 | 6204 |
| [Ethereal](previews/Plane_Ethereal.png) | Translucent crystal spires and wingtip wisps | 1052 | 756 | 1792 | 564 | 440 | 4604 |
| [Infinite](previews/Plane_Infinite.png) | Black and white crown with a raised figure eight | 988 | 1208 | 2364 | 456 | 832 | 5848 |

New keys in [materials.json](materials.json) use these Roblox materials.

- Metal — `Chrome`, `FloatChrome`, `Gold`
- SmoothPlastic — `Void`, `StarPanel`
- Glass — `Crystal` with 0.52 transparency
- Neon — `Fuchsia`, `FloatJade`, `FloatCore`, `FloatGold`, `FloatOrbit`, `FloatPrism`, `FloatEclipse`, `FloatLight`

On Chromatic, cycle the existing `Scarlet`, `Signal`, `Lemon`, `Mint`, `Sky`, `Violet` and new `Fuchsia` bands in order. Keep the mirror facets metallic. Apply this only to Chromatic parts.

### Animated details

Keep each `_Float` mesh independent of the fixed slot weld. The exported origins remain at the hull. Transform around these hull-local centers after import. Start with small motions and check clearance at the extremes in Studio.

| Tier | FBX mesh | Roblox pivot (X, Y, Z) | Suggested motion |
| --- | --- | --- | --- |
| Exotic | `Engine_FloatJade` | 0, 0, −7.98 | Slowly roll the three lobes around local Z |
| Chromatic | `Engine_FloatChrome` | 0, 0, −8.36 | Rock the tilted octagon about Z to catch highlights |
| Dark Matter | `Engine_FloatCore` | 0, 0, −7.21 | Spin the faceted core about Y and bob it gently |
| Godly | `Engine_FloatGold` | 0, 0, −8.27 | Let the halo breathe slightly along Z |
| Astral | `Engine_FloatOrbit` | 0, 0, −8.52 | Precess the tilted ring slowly around Z |
| Ethereal | `Engine_FloatPrism` | 0, 0, −9.17 | Turn the scalloped crystal ring around Z |
| Infinite | `Engine_FloatEclipse` | 0, 0, −9.16 | Spin the four waves around Z |
| Infinite | `Wings_FloatLight` | 0, 3.12, 1.84 | Lift and settle the entire infinity loop along Y |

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

The editable Blender sources keep five slot meshes. Each FBX splits the faces of a slot by material. Weld all meshes with the same slot prefix as one unit. The non-rendering `Hull` empty owns the five `Attach_<Slot>` mounts. The assembled jet is a fit reference. The heaviest starter/jet build uses 4,670 triangles.

| Slot and preview | Blender mount (X, Y, Z) | Roblox mount (X, Y, Z) | Wooden meshes / triangles | Jet meshes / triangles |
| --- | --- | --- | ---: | ---: |
| [Hull](previews/JetHull.png) | 0, 0, 0 | 0, 0, 0 | 13 / 1,024 | 10 / 800 |
| [Engine](previews/JetEngine.png) | 0, −5.6, 0 | 0, 0, −5.6 | 7 / 794 | 7 / 552 |
| [Wings](previews/JetWings.png) | 0, −0.5, −0.3 | 0, −0.3, −0.5 | 7 / 1,824 | 5 / 588 |
| [FuelTank](previews/JetFuelTank.png) | 0, 0.5, −1.4 | 0, −1.4, 0.5 | 6 / 324 | 5 / 192 |
| [Weapon](previews/JetWeapon.png) | 0, −3.5, −0.6 | 0, −0.6, −3.5 | 5 / 528 | 5 / 704 |
| **Total** | | | **38 / 4,494** | **32 / 2,836** |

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
