# Kestrel Air Station

[20-second flythrough](previews/Kestrel.mp4) · [Five-second launch](previews/Takeoff.mp4) · [Blender checks](checks.txt) · [Claude brief](CLAUDE-HANDOFF.md)

![Kestrel from the approach](previews/Station.jpg)

This starter area surrounds the six existing hangars and continues for the first 500 m of Windmill Vale. It retains the current distance origin, runway and hangar positions. The far riverbank meets the next Meadow section at world Z = −1750. All reference collections in [Kestrel.blend](Kestrel.blend) are excluded from the scenery FBX, including the six hangars, the original strip, and the player's Rare demonstration plane. The new scenery includes the runway extension, operations buildings, helipads, mountain railway, ground crews, forest patches and windmill approach.

## Place the scenery

1. Use [Upload/kestrel/Kestrel_Kits.fbx](Upload/kestrel/Kestrel_Kits.fbx) for the existing material-split scenery pipeline. It already includes the repository's 0.01 scale conversion. [Kestrel_Kits.fbx](Kestrel_Kits.fbx) is the original Blender library. Choose just one path. Keep each kit's original pivot and the offsets of all its pieces, including numbered chunks. Use the Paint and Glow hex suffixes for the material. No IDs are assigned here.
2. [replace.json](replace.json) lists rows to suppress in the original [Meadow layout](../motion/Meadow/layout.json). Compare its LF-normalized SHA-256 with sha256LF before using those indices. If it differs, regenerate the mask against the current layout and inspect the boundary. Keep the original one-based indices for animation and streaming. Suppress the old rear station, train, early scenery and ground only. Keep Shore1 and Watercourse1 at −1750 and the rest of the downstream route. Do not remove active gameplay parts, spawn points, shops, hangars, taxi guides or distance triggers.
3. [layout.json](layout.json) uses the existing seven scenery fields. Coordinates are absolute in studs. Blender (x,y,z) maps to world (−x,z,y+350). The origin offset is already included. Place the new rows once, independent of the legacy procedural train and windmill drivers. Keep these visuals noncolliding and outside gameplay queries. Preserve the existing runway collision surface.
4. [mobile.json](mobile.json) lists optional Kestrel rows to omit, using the original one-based indices. Skip tracks for omitted rows. The fully detailed forest is batched spatially so Claude can stream patches. Use bounds for visibility because several kits extend well beyond their pivot. Profile on devices before selecting defaults.

## Motion

![West tunnel](previews/Tunnel.jpg)

- [motion.json](motion.json) supplies 35 world-space rigid tracks at 30 Hz for 20 seconds. Track row is the original one-based Kestrel instance index. Each pose has 12 numbers, XYZ followed by nine row-major rotation entries. Preserve the row's uniform scale. Each moving kit already contains its starting orientation. Apply each interpolated pose directly to its kit pivot. Child tracks already include parent motion.
- Use one shared elapsed time. Sample between adjacent poses every render frame using linear position and shortest-arc rotation interpolation. The last sample is an inclusive endpoint. Wrap time modulo 20 seconds. The train's reset happens entirely inside the two tunnels. Never interpolate from the last train sample back across the valley. Keep both portals and their track loaded whenever the train is visible.
- Blender's timeline has camera cuts at frames 1, 97, 193, 289, 361 and 451. Only the last shot is player launch motion. The other cameras are editorial previews.

## Launch

![Takeoff into Windmill Vale](previews/Departure.jpg)

[takeoff.json](takeoff.json) has 301 samples at 60 Hz including exactly five seconds. Each sample uses the following one-based positions.

| Values | Meaning |
| --- | --- |
| 1–12 | Plane pivot XYZ and row-major rotation |
| 13–24 | Local pilot's camera XYZ and row-major rotation |
| 25 | Gear retraction from 0 to 1 |
| 26 | Engine power for visual effects |
| 27 | Climb weight from 0 to 1 |

Use elapsed server launch time and the existing shared taxi path contract for all viewers. Sample through the final pose, clamping the last pair. Keep the current runway start at Z 502, nose rotation near Z 420 and handoff at (0,60,0) facing −Z. For a different aircraft add (its ground pivot Y − referenceGroundY) × (1 − climb) to both pivot and camera Y. Use that aircraft's gear, wing span and exhaust sockets. The Rare example uses a nose strut, two mains and twin exhausts. The keyframes are in the Reference • Launch collection and [flying.py](src/flying.py).

Apply the camera only to the launching player. Use verticalFOV for the 16:9 example and widen the framing for narrow screens or larger tiers. Ease toward the actual flight camera and flight speed at the end, preserving the endpoint. Restore player control, camera and FOV on normal handoff, death, reset or cancellation. Reduced Motion should use a steady chase view without the opening orbit.

## Rebuild with Blender 5.3

Run from this directory. Use a Blender Python environment with NumPy. The optional preview renderer also uses ModernGL, Pillow, imageio-ffmpeg and an OpenGL context.

```sh
blender -b --factory-startup --python-exit-code 1 -P src/base.py
blender -b --factory-startup --python-exit-code 1 -P src/clearance.py
blender -b --factory-startup --python-exit-code 1 -P src/export.py
blender -b --factory-startup --python-exit-code 1 -P ../../../tools/upload/split_kits.py -- Upload "$PWD/Kestrel_Kits.fbx"
blender -b --factory-startup --python-exit-code 1 -P src/verify.py
blender -b --factory-startup --python-exit-code 1 -P src/tour.py -- previews movie
ffmpeg -ss 15 -i previews/Kestrel.mp4 -c:v libx264 -crf 15 -movflags +faststart previews/Takeoff.mp4
```

The videos use a shadowed OpenGL pass over the saved Blender geometry and animation. The checks cover the swept train volume, static runway clearance, transform consistency, endpoint alignment and Blender FBX reimport. Device performance, live camera handoff, game collisions and streaming still need Studio verification.

Next: Claude reviews the layout masks and validates the launch and tunnel loop in Studio.
