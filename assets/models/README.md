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

Each player plane contains five mesh objects. The hull owns all five `Attach_<Slot>` empties. The jet assembly is a fit reference. Its five standalone FBXs use the same positions and material names. Keep the same import scale for every file. The heaviest mixed build uses 4,670 triangles.

| Slot and preview | Blender mount (X, Y, Z) | Roblox mount (X, Y, Z) | Jet triangles |
| --- | --- | --- | ---: |
| [Hull](previews/JetHull.png) | 0, 0, 0 | 0, 0, 0 | 800 |
| [Engine](previews/JetEngine.png) | 0, −5.6, 0 | 0, 0, −5.6 | 552 |
| [Wings](previews/JetWings.png) | 0, −0.5, −0.3 | 0, −0.3, −0.5 | 588 |
| [FuelTank](previews/JetFuelTank.png) | 0, 0.5, −1.4 | 0, −1.4, 0.5 | 192 |
| [Weapon](previews/JetWeapon.png) | 0, −3.5, −0.6 | 0, −0.6, −3.5 | 704 |

- All mesh origins coincide at the hull center. The slot offset is already in the vertices. Align these origins once. If using attachment-relative coordinates, subtract the mount from the mesh position before attaching it.
- Match the nose to Roblox −Z and the top to +Y. Blender uses −Y for the nose and +Z for the top. Check the conversion against the table and the [plane builder](../../src/server/Plane/init.luau).
- Recolor `Paint` and `Glow` per rarity. Leave the canopy, trim and markings unchanged. These are Blender material slots. If Studio combines them, separate those faces by material in an import copy before applying individual colors.
- Each enemy is a single mesh. The render lights, camera and floor exist only during preview generation.

## Rebuild and verify

Run these commands from the repo root with Blender 5.3.1. Generation replaces the named files. Omit the model list to rebuild the whole set.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py -- JetEngine JetPlane
blender -b --factory-startup --python-exit-code 1 -P assets/models/src/verify.py
```

Edit `src/players.py` for the starter and jet parts, `src/enemies.py` for enemies and `src/shapes.py` for shared geometry and colors. Rebuild both the standalone part and the assembled plane after changing a jet part.

The verifier regenerates the meshes in memory, compares them with the saved Blender files, and reimports each FBX. It checks mesh names, mounts, transforms, bounds, normals, materials, preview headers and triangle budgets. The final placement and appearance still need review in Studio.
