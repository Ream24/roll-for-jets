# Meadow and Canyon kits

| Meadow | Red Pass |
| --- | --- |
| ![Farm and forest](previews/Meadow.png) | ![Sandstone and arch](previews/RedPass.png) |
| **Mesa Town** | **Canyon City** |
| ![Desert street](previews/MesaTown.png) | ![Skybridge and towers](previews/CanyonCity.png) |

These are Blender kit previews. The track sets placement, density and signs at runtime.

## Import and wire

1. Import each FBX as a separate model with its material meshes intact. Use centimeters, with the usual 0.01 conversion to studs once. Blender +Z is up and −Y faces forward. In Studio check +Y up, −Z forward and +X across the track. Both bridges span X. The kit origin is at the center of the footprint at ground level. The windmill's `Blades_*` pieces share a separate axle pivot.
2. Keep the names `<Kit>_<Material>`. The suffix selects a color and material in [Scenery.luau](../../src/shared/Config/Scenery.luau). Each kit needs all its pieces. Preserve their relative positions and rotation. If Studio needs a smaller import, scale the entire model uniformly. The loader fits the assembled bounds to the configured height and centers the base once before placing copies.
3. Upload each model on Ream's account. Put its numeric model ID under the matching key in a new `Scenery` table in [Models.luau](../../src/shared/Config/Models.luau). For example, use `Scenery = { Pine = 123456789 }` with the actual Pine ID. Cache a copy of the complete model in `ServerStorage.ModelCache` named by the decimal ID for collaborators. Restart the server to rebuild the track.
4. Check the first Pine, Bridge, Arch and Skybridge against the dimensions below. Check the windmill rotor and building fronts, plus the sign panels from the direction of flight. Billboard lettering comes from the game. Missing IDs, load failures and incorrect mesh counts leave the stand-in in place.

Only simple solids in `Track.Scenery` count for crashes. Artwork goes into `Track.Decor` with queries, contact and collision disabled. Do not remove the invisible solids after upload. The hills, streams, roads, utility lines, jetty, fields and other small details stay procedural.

## Upload map

Each row names the stand-in and the matching `Models.Scenery` key. The editable `.blend` sits alongside its FBX with the same stem. Dimensions are width × height × depth at scale 1, in studs.

| Stand-in | Model | Studs | Meshes | Triangles |
| --- | --- | --- | ---: | ---: |
| `Pine` | [Meadow/Pine.fbx](Meadow/Pine.fbx) | 22 × 43 × 22 | 3 | 656 |
| `SnowPine` | [Meadow/SnowPine.fbx](Meadow/SnowPine.fbx) | 18 × 53 × 18 | 4 | 1140 |
| `Snag` | [Meadow/Snag.fbx](Meadow/Snag.fbx) | 14 × 33 × 14 | 1 | 764 |
| `Oak` | [Meadow/Oak.fbx](Meadow/Oak.fbx) | 34 × 39 × 34 | 3 | 632 |
| `Bush` | [Meadow/Bush.fbx](Meadow/Bush.fbx) | 13 × 6 × 10 | 2 | 400 |
| `BushBloom` | [Meadow/BushBloom.fbx](Meadow/BushBloom.fbx) | 12 × 6 × 10 | 3 | 600 |
| `Boulder` | [Meadow/Boulder.fbx](Meadow/Boulder.fbx) | 16 × 11 × 13 | 1 | 320 |
| `Granite` | [Meadow/Granite.fbx](Meadow/Granite.fbx) | 22 × 16 × 15 | 2 | 480 |
| `Shale` | [Meadow/Shale.fbx](Meadow/Shale.fbx) | 12 × 9 × 15 | 2 | 480 |
| `Fence` | [Meadow/Fence.fbx](Meadow/Fence.fbx) | 19 × 6 × 1 | 3 | 248 |
| `Barn` | [Meadow/Barn.fbx](Meadow/Barn.fbx) | 68 × 61 × 85 | 5 | 2272 |
| `Windmill` | [Meadow/Windmill.fbx](Meadow/Windmill.fbx) | 60 × 82 × 36 | 9 | 1708 |
| `Bridge` | [Meadow/Bridge.fbx](Meadow/Bridge.fbx) | 320 × 38 × 34 | 3 | 1812 |
| `Cliff` | [Canyon/Cliff.fbx](Canyon/Cliff.fbx) | 240 × 218 × 234 | 3 | 980 |
| `Mesa` | [Canyon/Mesa.fbx](Canyon/Mesa.fbx) | 220 × 273 × 240 | 3 | 980 |
| `Butte` | [Canyon/Butte.fbx](Canyon/Butte.fbx) | 195 × 335 × 234 | 3 | 980 |
| `Arch` | [Canyon/Arch.fbx](Canyon/Arch.fbx) | 440 × 220 × 80 | 3 | 1168 |
| `Adobe` | [Canyon/Adobe.fbx](Canyon/Adobe.fbx) | 64 × 34 × 56 | 5 | 2580 |
| `Market` | [Canyon/Market.fbx](Canyon/Market.fbx) | 65 × 49 × 56 | 5 | 3396 |
| `Hotel` | [Canyon/Hotel.fbx](Canyon/Hotel.fbx) | 62 × 68 × 56 | 4 | 4212 |
| `Brick` | [Canyon/Brick.fbx](Canyon/Brick.fbx) | 64 × 93 × 56 | 5 | 5844 |
| `GlassTower` | [Canyon/GlassTower.fbx](Canyon/GlassTower.fbx) | 76 × 151 × 72 | 5 | 5592 |
| `Spire` | [Canyon/Spire.fbx](Canyon/Spire.fbx) | 74 × 202 × 71 | 5 | 6744 |
| `Highrise` | [Canyon/Highrise.fbx](Canyon/Highrise.fbx) | 80 × 222 × 73 | 4 | 7864 |
| `Beacon` | [Canyon/Beacon.fbx](Canyon/Beacon.fbx) | 76 × 250 × 72 | 5 | 7288 |
| `WaterTower` | [Canyon/WaterTower.fbx](Canyon/WaterTower.fbx) | 32 × 74 × 32 | 4 | 1604 |
| `GasStation` | [Canyon/GasStation.fbx](Canyon/GasStation.fbx) | 86 × 31 × 56 | 5 | 1532 |
| `Palm` | [Canyon/Palm.fbx](Canyon/Palm.fbx) | 22 × 38 × 22 | 3 | 528 |
| `Car` | [Canyon/Car.fbx](Canyon/Car.fbx) | 7 × 6 × 15 | 5 | 476 |
| `Billboard` | [Canyon/Billboard.fbx](Canyon/Billboard.fbx) | 68 × 48 × 9 | 5 | 256 |
| `Skybridge` | [Canyon/Skybridge.fbx](Canyon/Skybridge.fbx) | 320 × 98 × 36 | 4 | 3264 |

## Rebuild and verify

Run from the repository root with Blender 5.3.1. The build reads the sizes and colors in Scenery.luau and replaces the sources, FBXs and previews. Append `-- export` to rebuild only the kits, or `-- Meadow MesaTown` to render just those previews.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/scenery/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/scenery/src/verify.py
```

The verifier reopens each source, checks the FBX units and axes, then reimports it and compares the material groups, dimensions, origins and oriented triangles. It also checks manifold edges, winding, triangle budgets and the four preview headers. If material groups change, update `Scenery.MeshCounts` before testing in Studio.
