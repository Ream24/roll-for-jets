# Phase 1 aircraft

| Wooden starter · 4,494 triangles | Assembled jet · 2,836 triangles |
| --- | --- |
| ![WoodenPlane](previews/WoodenPlane.png) | ![JetPlane](previews/JetPlane.png) |
| **Scout · 1,632** | **Gunship · 2,520** |
| ![Scout](previews/Scout.png) | ![Gunship](previews/Gunship.png) |
| **Interceptor · 1,580** | **Bomber · 2,712** |
| ![Interceptor](previews/Interceptor.png) | ![Bomber](previews/Bomber.png) |

[View the open bomber bay from below](previews/BomberBay.png)

## Swapping parts

The editable Blender sources keep five slot meshes. Each FBX splits the faces of a slot by material. Weld all meshes with the same slot prefix as one unit. The non-rendering `Hull` empty owns the five `Attach_<Slot>` mounts. The assembled jet is a fit reference. The heaviest mixed build uses 4,670 triangles.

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
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/verify.py
```

Edit `src/players.py` for the starter and jet parts, `src/enemies.py` for enemies and `src/shapes.py` for shared geometry and colors. Rebuild both the standalone part and the assembled plane after changing a jet part.

Use `--fbx-only` to regenerate the FBXs and palette while preserving the source files and previews. The verifier rebuilds the meshes in memory, compares them with the saved Blender files and reimports each FBX. It checks every triangle and its material, winding, origins, mounts, units, axes, palette, preview headers and triangle budgets. The final placement and appearance still need review in Studio.

## In the game: model ids and the place's model cache

The uploaded ids live in `src/shared/Config/Models.luau`. `InsertService:LoadAsset` only works for the account that owns the models (Ream), so the place keeps a copy of each one in `ServerStorage.ModelCache`, named by asset id. That copy is what every collaborator's playtest uses (`src/server/Assets.luau`). After uploading new versions, paste the new ids into `Models.luau`. Then, in Ream's Studio, load each new id into `ModelCache` (`InsertService:LoadAsset(id)`, rename the result to the id) and delete the old entries. Until that's done, the new ids still load for Ream, and collaborators see blocks.
