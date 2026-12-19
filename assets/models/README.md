# Modular aircraft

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

### Mixed builds

Each preview combines five different aircraft. B and C use a fixed sample seed. B shows the underside.

| Preview | Hull | Engine | Wings | FuelTank | Weapon |
| --- | --- | --- | --- | --- | --- |
| [A](previews/MixedA.png) | Common | Rare | Mythic | Epic | Legendary |
| [B](previews/MixedB.png) | Epic | Rare | Legendary | Mythic | Common |
| [C](previews/MixedC.png) | Mythic | Epic | Rare | Common | Uncommon |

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

Edit `src/rarity.py` for the six new designs. Run `gallery.py` for the lineup and mixed previews. The verifier checks size against the corresponding jet slot and tests mesh intersections between each new part and every hull. Check visible clearance separately in Studio.

Edit `src/players.py` for the starter and jet parts, `src/enemies.py` for enemies and `src/shapes.py` for shared geometry and colors. Rebuild both the standalone part and the assembled plane after changing a jet part.

Use `--fbx-only` to regenerate the FBXs and palette while preserving the source files and previews. The verifier rebuilds the meshes in memory, compares them with the saved Blender files and reimports each FBX. It checks every triangle and its material, winding, origins, mounts, units, axes, palette, preview headers and triangle budgets. The final placement and appearance still need review in Studio.

## In the game: model ids and the place's model cache

The uploaded ids live in `src/shared/Config/Models.luau`. `InsertService:LoadAsset` only works for the account that owns the models (Ream), so the place keeps a copy of each one in `ServerStorage.ModelCache`, named by asset id. That copy is what every collaborator's playtest uses (`src/server/Assets.luau`). After uploading new versions, paste the new ids into `Models.luau`. Then, in Ream's Studio, load each new id into `ModelCache` (`InsertService:LoadAsset(id)`, rename the result to the id) and delete the old entries. Until that's done, the new ids still load for Ream, and collaborators see blocks.
