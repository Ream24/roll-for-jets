# Six animated biomes · Claude handoff

Open a world's `.blend` in Blender 5.3 and play frames 1–211 at 30 fps. Each file contains a seven-second study with cameras, keyed objects, deformations, procedural surfaces and atmosphere. The full route is present even where the camera covers a short section. No external texture files or script execution are needed for playback.

[![Windmill Vale airfield](previews/Meadow_Airfield.png)](Meadow/Meadow.blend)

| World and source | Distance in metres | What to look for |
| --- | ---: | --- |
| [Windmill Vale](Meadow/Meadow.blend) | 0–1,500 | Hangars set back in the valley, wider river, village ahead, train, eight working mills and drifting balloons |
| [Redstone Narrows](Canyon/Canyon.blend) | 1,500–4,000 | Suspended bridge, dust devils and blowing sand |
| [Frostline Reach](Glacier/Glacier.blend) | 4,000–9,000 | Ice arch, aurora, snow and geysers |
| [Jade Lagoon](Lagoon/Lagoon.blend) | 9,000–11,500 | Two pods of dolphins, spray, gulls and moving sailboats |
| [Cinder Rift](Caldera/Caldera.blend) | 11,500–14,000 | Eruption flash, smoke and six lava streams crossing the flight zone |
| [Cloudspire](Celestia/Celestia.blend) | 14,000–16,500 | Flying koi, blossoms, lanterns and waterfall spray |

## Review material

The [world tour](previews/World-Tour.mp4), [airfield tour](previews/Airfield-Tour.mp4), [Lagoon motion study](previews/Jade-Lagoon.mp4) and [lava dodge](previews/Lava-Hazard.mp4) are the approved preview footage. Download the MP4s if GitHub only offers a raw view. The [surface comparison](previews/Three-versions.jpg), [buildings](previews/Buildings.jpg), [jump](previews/Jump.jpg) and [flight view](previews/In-Flight.jpg) show the art direction. Use the middle amount of surface detail on natural materials. Keep buildings solid with no grid.

The PNGs are Cycles stills from the actual saved Blender files. Lighting, atmosphere density and framing differ from the preview footage. The plane and gameplay overlays in previews are for context.

[![Jade Lagoon](previews/Lagoon_Waterline.png)](Lagoon/Lagoon.blend)

[Village](previews/Meadow_Landmark.png) · [Bridge](previews/Canyon_Route.png) · [Ice arch](previews/Glacier_Route.png) · [Volcano](previews/Caldera_Landmark.png) · [Cloudspire](previews/Celestia_Landmark.png)

## Import one world at a time

1. In an isolated Studio test place, use **only** the six [Upload](Upload) FBXs for import. Each is a static kit library split by colour, chunked and scaled by 0.01 using the existing upload tool. Keep the existing import settings and internal offsets. The larger FBX beside each .blend is the unsplit source at rest. Importing both will duplicate geometry.
2. Follow the existing `src/server/Track/Worlds.luau` loader. Replace each world's matching `Models.Worlds` kits and `Shared.Art.Worlds` layout together using that world's `layout.json`. Keep the names and pivots of all `Kit__Paint_hex` and `Kit__Glow_hex` parts including optional `__cN` chunks. Retain the kit's relative part transforms when scaling and rotating.
3. Each instance is `[kit, group, x, y, z, uniformScale, yawRadians]` in game coordinates. Compute `z0 = Flight.LaunchPosition.Z - layout.studsPerMeter * layout.startMeters`. Place the scaled kit at `CFrame.new(x, y, z0 + z) * CFrame.Angles(0, yawRadians, 0)`. One metre is 3.5 studs. Apply the biome offset once, including for all motion and events.
4. FBX carries the rest geometry. Use the palette and finish metadata for colour and recreate the Blender surface detail, volume effects, keyframes and deformations in the client. Keep decorative motion local, cull by distance and exclude moving decor and the airfield from solid scenery proxies. Keep the bridge and ice arch openings clear of bounding-box collisions. Test performance and biome transitions in Studio.

## Move the existing airfield as a unit

The Meadow reference collections show placement of the existing hangars and pavement. They are excluded from the kit exports. Keep the working hangars, doors, lever and runway. Move their shared anchors **+350 studs along game Z** and check every hard-coded spawn, taxi, camera, rail and roll reference. Avoid adding 350 twice to derived coordinates.

| Anchor | Target game position in studs |
| --- | --- |
| `src/shared/Config/Hangars.luau` RowZ | 620, previously 270 |
| Six centres | X from −375 to 375 in steps of 150 |
| Door fronts and backs | Z 562 and 678 |
| Taxi centre and speed rails | Z 522 and Z 514–536 |
| Runway | X ±25, Z 230–513.25 |
| Roll start | Z 502, previously 152 |

Keep `Flight.LaunchPosition` at (0, 60, 0) in `src/shared/Config/Flight.luau`. Extend the takeoff transition from the new strip into the existing course. Test all six door exits, rail access and alignment with the first gate.

## Read motion.json

Time starts at frame 1. Track row numbers are **one-based** indices into `layout.instances`. Use the seven seconds to match timing. Continue phases or recycle out of view for longer sessions to avoid snapping at the end of the clip.

- **rigid** — Sample `poses` at `hz` (10 Hz). Each pose is an absolute biome-local transform `[x,y,z,r00,r01,r02,r10,r11,r12,r20,r21,r22]` in CFrame constructor order. Add z0 to z and interpolate transforms. Replace the row's static pose while retaining scale and relative part offsets. Sails rotate around their local axle at 0.59 rad/s. Train parts travel together at +19 studs/s in X and boats advance at −12 studs/s in Z. See [trajectories.py](src/trajectories.py).
- **flex** — Match by kit and profile. See [keyframes.py](src/keyframes.py) and [surfAnimals.py](src/surfAnimals.py) for the bends, wingbeats and tail strokes. Apply deformation in kit space alongside rigid motion.
- **breach** — The six dolphin tracks use `u = (t - start) / seconds`. Follow `origin + (span*u*cos(yaw), 4*rise*u*(1-u), -span*u*sin(yaw))`. Aim the **local +X beak** along the tangent `(span*cos(yaw), 4*rise*(1-2*u), -span*sin(yaw))` with the dorsal fin up. Apply the track scale once. Include the submerged approach and exit, use [breach.py](src/breach.py) for the bend and sync splash effects to the recorded nose contacts in seconds and local positions. The tail clears last in both directions.
- **Weather** — Non-magma events provide 10 Hz poses `[x,y,z,rx,ry,rz]` with radii and a density reference. Match the volume and particle timing in [weather.py](src/weather.py). Clouds and wind are fly-through effects.
- **Magma** — For each stream, evaluate `u = (t - start) / seconds` from zero through `untilU`. The head follows `origin + linear*u + quadratic*u*u`. Trail the last 0.37 units of u. The lead head reaches local (0, 120, −560) at 5.15 seconds. Telegraph the eruption and leave the right dodge route open. Use the same cast time on clients and server, sweep the head with `headRadius` on the server and apply damage at most once per cast per player. Test hits, dodges and cooldowns. Damage values and live game logic remain for Claude.

## Rebuild and verify

Run in PowerShell from the repository root with Blender 5.3 on PATH. The builder uses the existing sibling `worlds` assets. It writes the six scenes and the unsplit libraries. Split the new exports before validating.

```powershell
$root = (Resolve-Path assets/scenery/motion).Path
blender -b --factory-startup --python-exit-code 1 -P "$root/src/assemble.py" --
$inputs = (Get-ChildItem "$root/*/*_Kits.fbx" -File).FullName
blender -b --factory-startup --python-exit-code 1 -P tools/upload/split_kits.py -- "$root/Upload" @inputs
blender -b --factory-startup --python-exit-code 1 -P "$root/src/validate.py" --
blender -b --factory-startup --python-exit-code 1 -P "$root/src/stills.py" --
```

[Recorded Blender checks](checks.txt) cover 160 closed kits, 2,560 placements, 959 split pieces, 251 rigid tracks, 34 flexible meshes, runway and landmark clearances, all 12 nose-first contacts and six lava arcs. These checks cover the art files. Studio integration and gameplay tests remain open.

Next: Claude imports each matching kit and layout, ports the motion and tests the moved airfield, dolphins and lava in Studio.
