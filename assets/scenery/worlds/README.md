# Roll for Jets • World tour

Open a biome's .blend in Blender 5.3. Press Space in the camera view for an eight-second path through the first section. F12 renders with the native sky, lighting and distance haze. The artwork is self-contained, with flat-shaded closed meshes and named solid colors. Linked duplicates share mesh data. Make a single-user copy before sculpting an individual instance.

![The six native Blender renders](Worlds.jpg)

[30-second chase flight](previews/Flight.mp4) · [Chase views](previews/Worlds_Chase.jpg) · [High views](previews/Worlds_High.jpg) · [Full-resolution renders](previews/) · [Validation results](checks.txt)

| Scene | Route in meters | Landmarks |
| --- | ---: | --- |
| Meadow • Windmill Vale | 0–1,500 | Wheat paddocks, windmills, balloon festival, alpine farms |
| Canyon • Redstone Narrows | 1,500–4,000 | Sandstone window, stratified mesas, water towers, cliff city |
| Glacier • Frostline Reach | 4,000–9,000 | Aurora, polar observatory, ice floes and blue seracs |
| Lagoon • Jade Lagoon | 9,000–11,500 | Palms, sailboats, limestone stacks and a coastal lighthouse |
| Caldera • Cinder Rift | 11,500–14,000 | Erupting vents, furnace stacks, lava channels and basalt |
| Celestia • Cloudspire | 14,000–16,500 | Waterfalls, pink blossom groves, lanterns and hillside temples above clouds |

The last three ranges are proposed extensions. All six scenes are independent art assets. The game still uses its existing biomes. Claude handles runtime placement, integration, transitions and testing.

## Assembly

- Each FBX is a library with one named object per kit at its local origin. Overlap in a raw library import is expected. Use the .blend to inspect the assembled route. Preserve pivots and material assignments. Group material splits by the exported object name. Paint_ and Glow_ suffixes are sRGB hex. The latter marks emissive accents.
- Each layout.json stores kit names, material palettes, sky colors in zenith, horizon and sun order, and deterministic transforms. The instance fields give the kit name, collection, X, Y, Z, scale and yaw in radians. The layout already uses game coordinates in studs. Blender coordinates become (-X, Z, Y). At scale one a watercourse spans 2,400 studs across and 1,750 along the track. Check the import scale once against these dimensions.
- Scale about the authored local pivot, rotate around game +Y, then translate by (X, Y, Z − 3.5 × startMeters). Never center a kit on its bounding box. Treat every 1,750 studs as one 500 m section for streaming. Allow overlap at the edges for scenery silhouettes.
- Use Track.Decor with collision, queries and touch disabled. Keep gameplay collision proxies separate. Preserve the middle 240 studs for flying. Suppress the old visible ground in these sections so it cannot hide the waterways or the drop under Cloudspire. Keep ground detection, gates and distance markers independent. The turn from lava to sky needs a game-side transition and an agreed ground rule.
- The supplied checks measure Blender geometry and FBX reimport. Actual device performance, Studio import, flight physics, boundaries and sky changes need in-game testing. Material sections are counts before Studio import.

## Rebuild

Run from the worlds directory. Rebuilding replaces the generated files, so back up hand edits first.

```sh
blender -b --factory-startup --python-exit-code 1 -P src/build.py
blender -b --factory-startup --python-exit-code 1 -P src/verify.py
blender -b --factory-startup --python-exit-code 1 -P src/stills.py -- Cycles
```

The optional review scripts use Blender Python with Pillow, ModernGL, imageio-ffmpeg and Windows Segoe UI. views.py loads the saved meshes and uses a separate preview lighting pass. The chase camera uses the Rare model from the aircraft branch for scale. This video samples five seconds per world and does not simulate game physics.

```sh
blender -b --factory-startup --python-use-system-env -P src/views.py -- review
blender -b --factory-startup --python-use-system-env -P src/views.py -- review movie /path/to/Plane_Rare.fbx
blender -b --factory-startup --python-use-system-env -P src/atlas.py -- review
```
