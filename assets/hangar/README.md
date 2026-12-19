# Hangar art for tasks 24 and 25

![Closed hangar and office](previews/Exterior.png)

| Build bay from the entrance | Lever station |
| --- | --- |
| [![Inside the hangar](previews/Interior.png)](previews/Interior.png) | [![Levers and reveal pad](previews/Stations.png)](previews/Stations.png) |

These are Blender renders. The assembly previews use the layout in [PR #40](https://github.com/Ream24/roll-for-jets/pull/40). Lights, cameras, sign text and the preview ground only exist in the renders. The three exported screens are blank.

## Upload map

Import each FBX as one model with separate material meshes. Its editable Blender source sits beside it with the same stem. The dimensions below include trim, handles, footings and other projections. They are **local width × height × depth** in studs before yaw. Locations are **Roblox (X, Y, Z)** offsets from the hangar floor center. All static origins use the model's assembly datum, including asymmetric props. Preserve relative positions and avoid recentering each mesh or fitting the overall bounding box to the nominal footprint.

| FBX and PNG | Full bounds | Meshes | Triangles | Assembly datum and placement |
| --- | --- | ---: | ---: | --- |
| [Shell](Building/Shell.fbx) · [view](previews/Shell.png) | 93.96 × 50.98 × 117.29 | 16 | 17,624 | Floor center (0, 0, 0) |
| [Frame](Building/Frame.fbx) · [view](previews/Frame.png) | 69 × 44.095 × 3.86 | 9 | 2,348 | Threshold (0, 0, −58) |
| [Door](Building/Door.fbx) · [view](previews/Door.png) | 66.89 × 34.465 × 3.766 | 9 | 4,928 | Shutter line (0, 0, −60.4), top pivot below |
| [Office](Building/Office.fbx) · [view](previews/Office.png) | 11.798 × 14.81 × 25.78 | 11 | 2,056 | Annex base (51, 0, −40) |
| [Floodlight](Building/Floodlight.fbx) · [view](previews/Floodlight.png) | 4.78 × 23.784 × 3.862 | 8 | 1,096 | Pole foot (±49, 0, −61) |
| [Windsock](Building/Windsock.fbx) · [view](previews/Windsock.png) | 14.425 × 18.365 × 3.053 | 6 | 1,956 | Mast foot (50, 11.76, −45) |
| [Crate](Building/Crate.fbx) · [view](previews/Crate.png) | 4.04 × 4 × 4.04 | 7 | 900 | Base (−51, 0, −37), stack second at y = 4, scale 0.75 |
| [Barrel](Building/Barrel.fbx) · [view](previews/Barrel.png) | 2.42 × 3.5 × 2.42 | 7 | 1,484 | Base x = −50 at z = −48, −45.2, −42.4 and x = −36 at z = 52, 49.2 |
| [ToolCart](Building/ToolCart.fbx) · [view](previews/ToolCart.png) | 5.229 × 3.85 × 2.76 | 6 | 1,340 | Base (20, 0.45, 50) |
| [ToolWall](Building/ToolWall.fbx) · [view](previews/ToolWall.png) | 16 × 7 × 1.01 | 9 | 2,220 | Board bottom (22, 2.5, 57.1) |
| [CableReel](Building/CableReel.fbx) · [view](previews/CableReel.png) | 1.66 × 4 × 4.018 | 6 | 1,312 | Base (36, 0.45, 38), axle along X |
| [HangingLamp](Building/HangingLamp.fbx) · [view](previews/HangingLamp.png) | 4.08 × 9 × 4.08 | 6 | 1,308 | Bottom of lens at x = ±16, y ≈ 38.13, z = −34, −10, 14, 38 |
| [Banner](Building/Banner.fbx) · [view](previews/Banner.png) | 5.84 × 9.116 × 0.37 | 3 | 364 | Cloth bottom at x = ±37, y ≈ 18.83, z = −44, −22, 0, facing inward |
| [RollLever](Stations/RollLever.fbx) · [view](previews/RollLever.png) | 4 × 9 × 3 | 16 | 1,856 | Base (−37, 0.45, −35), face +X |
| [LuckyLever](Stations/LuckyLever.fbx) · [view](previews/LuckyLever.png) | 4 × 9 × 3 | 16 | 1,856 | Base (−37, 0.45, −17), face +X |
| [RollPad](Stations/RollPad.fbx) · [view](previews/RollPad.png) | 15.4 × 1.175 × 15.4 | 10 | 2,864 | Disc axis (−25, 0, −26) |
| [BuildStand](Stations/BuildStand.fbx) · [view](previews/BuildStand.png) | 26.54 × 1.936 × 26.57 | 10 | 2,024 | Deck base (0, 0, 14) |
| [Gantry](Stations/Gantry.fbx) · [view](previews/Gantry.png) | 36 × 30 × 6 | 11 | 2,880 | Between feet (0, 0.45, 14) |
| [BuildConsole](Stations/BuildConsole.fbx) · [view](previews/BuildConsole.png) | 4.38 × 5.262 × 2.67 | 9 | 1,092 | Base (0, 0.45, −2), face entrance |
| [ShopCounter](Stations/ShopCounter.fbx) · [view](previews/ShopCounter.png) | 9 × 6.18 × 6.072 | 10 | 2,252 | Base (31, 0.45, −32), face −X |
| [UpgradeBench](Stations/UpgradeBench.fbx) · [view](previews/UpgradeBench.png) | 7 × 6.275 × 4.01 | 12 | 2,360 | Base (33, 0.45, −10), face −X |
| [LeaderboardFrame](Stations/LeaderboardFrame.fbx) · [view](previews/LeaderboardFrame.png) | 16 × 17 × 2.859 | 10 | 1,252 | Base (36, 0.45, 34), face −X |

The 13 building files use **38,936 triangles** once each. One dressed building uses **57,844** with two floodlights, two crates, five barrels, eight lamps and six banners. The nine station files use **18,436** together. The largest single mesh is `Door_Panel` at **4,400**.

## Import and paint

- The files use centimeter FBX units. Apply the 0.01 conversion once, keeping the model's proportions. Blender −Y is forward and +Z is up. Check −Z forward and +Y up in Roblox. Check that the annex windows face outward, the name faces the runway and the console faces approaching players.
- Preserve `<Piece>_<Material>` exactly. Look up the suffix in [materials.json](materials.json) for RGB bytes in `color`, the Roblox `material` and optional `transparency` (defaults to zero). The named UI meshes use their entire name as the key. `Panel`, `Drum`, `Ring` and `Base` are also palette keys. Paint the meshes individually. No vertex colors or image textures are needed.
- Upload each kit once under Ream's account and reuse the asset for each hangar. Cache the complete model under its numeric ID in `ServerStorage.ModelCache` for `Assets.load`. Remove the size multipliers for the placeholder props. Use simple separate collision parts for the floor, walls and shutter so the arch and gantry stay walkable. Keep visual meshes out of proximity and flight queries.

## Moving parts and surfaces

| Object | Import notes |
| --- | --- |
| Shell | The slab is 92 × 116. The roof radius is 46 with its axis 4 above the floor. Ribs and rims project beyond it. The tile top is at 0.45. `Floor_*` includes the yellow lanes and build bay outline. Avoid drawing a second set of lines. |
| Frame | `NameSign` has a 42 × 7 front face centered 39.5 above the threshold. Attach the player's name and light here. Keep the rear logo and the roof number in code. |
| Door | One 64 × 31 shutter. `Door_Panel` and `Door_Drum` have origins at the upper edge (0, 31, 0) in local Roblox coordinates. `Hood_*` uses the ground datum. Keep the drum and hood fixed. Shrink the panel vertically about its top. If import recenters it, place the panel center at 31 minus half its current height. |
| Both levers | Keep `Base_*` and `Housing_*` fixed. Group all `Arm_*` and `Knob_*` meshes on the common hinge at Blender (0, 0, 5), or Roblox (0, 5, 0) above the base. The axle is local X. Pull toward the front of the prop. After facing +X the axle runs along world Z. The knob center is 3.25 above the hinge at rest. Replace the old six-stud arm offsets. |
| Pad | `Pad_Ring` is a separate annulus with outer radius 7. Recolor only that mesh for rarity. `Pad_Base` has a 7.7 radius and the rest of the pad is fixed. Keep the beam and floating preview in code. |
| Stand and crane | The platform body is 26 × 26. The gantry is 36 × 30 × 6 and straddles the deck. Check wing and hook clearance against the largest fitted plane. |
| Console | `ConsoleScreen` is 3.6 × 2.2, tilted up 25°. The preview faces the entrance at −Z. PR #40 turns the original screen toward +Z. Check the approach from spawn before choosing the final yaw. |
| Leaderboard | `LeaderboardScreen` is 14.18 × 13.71. Use the existing screen for task 26. Avoid a duplicate overlay. |
| Lights and banners | Attach lights to `Floodlight_Light` and `HangingLamp_Light`. Tint `Banner_Fabric` by rarity. Suspension rods are part of the shell. |

After upload, verify the three SurfaceGui faces, scale, hinge pivots, shutter travel, collision clearance, prompt distance and mobile performance with all six hangars present.

## Rebuild and verify

Run in Blender 5.3.1 from the repository root. Generation replaces the named files. For a subset, append `-- Shell Door` to the first command. Use `-- preview RollPad` to render only a preview or `-- export RollPad` to export without rendering.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/hangar/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/hangar/src/showcase.py
blender -b --factory-startup --python-exit-code 1 -P assets/hangar/src/verify.py
```

The verifier reopens every source, checks the FBX units and axes, reimports the export and compares the materials, pivots and oriented triangles. It also checks mesh topology, budgets, screen sizes, shutter clearance, the pad radius and both 100° lever sweeps at 5° intervals. Each output row gives mesh count, triangle count, width, height, depth and largest mesh in triangles.
