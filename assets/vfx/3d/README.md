# Volumetric flight assets

## Boost • task 44

Import the 13 separate [Boost files](../../models/) as a sixth slot. Keep mesh names and split by material. Studio's centimeter import takes scale 0.01 once. The conversion from Roblox studs to Blender is (−x, z, y), including every pivot and locator. The plane in each source is an unselectable modeling guide. Export only the selected kit and empties. All kit meshes have the hull origin.

Equip one matched pair per roll. The left and right pylons seat into the wings at X = ±4.6, Y = −0.12, Z = 0.54. The size limit applies per pod and the triangle limit covers the pair. Keep both pods aligned to the hull origin, even when the wings and Boost come from different tiers. Use [the donor's outlets](../../models/boosts.json) unchanged on mixed aircraft. Keep indexed suffixes for animation but remove the last two digits for palette lookup. Apply the donor tier tint to Paint and Glow.

Review [the synchronized clips](review/Boost). Each MP4 shows the chase camera, a six-second orbit, profile, moving detail camera, Glacier and Canyon contrast tests, and matched before/after views. This is the first Boost, so the baseline is the original five-slot plane. The renderer reads the exported triangles and plays the JSON on the GPU preview scene. Lighting, bloom and procedural terrain approximate the look for review. Studio checks belong to tasks 48 and 49.

## Reproduction

Run Blender 5.3 in background from the repository root with these arguments. The last step needs Pillow, ModernGL and imageio-ffmpeg installed on Blender's Python path, a desktop OpenGL context and Segoe UI Bold on Windows. The generator and checker use only Blender's bundled Python packages.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/3d/src/boost.py
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/3d/src/check.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/3d/src/review.py -- Boost
```

The checker's moving count includes pieces with position, orientation or scale tracks. Pure color animation does not move a part. The triangle total counts each exported triangle once. Keep the legacy aircraft verifier for the original five slots. The new checker extends its BVH pair test to the accessory on all 169 pairings.

## Wing wraps • task 45

Run `aura.py` with the generator options above, then `review.py -- Aura` with the preview options. Comparisons read the original chase GIFs at commit ec93159 via Git. [Review all tiers](review/Aura).

[The manifest](../auras.json) binds each tier's 3D kit to the best equipped part. Read its tracks in order. Ten light sections chase from left wingtip to tail to right wingtip. Six rock tracks form a traveling wave hinged on the upper cable. The core pulses inside a fading colored Glass sheath. Interpolate fade values cyclically, with speed in cycles per second. Every ornament roots in the conductor or the aircraft. Infinite crosses over the cockpit and below the keel, with two colors wound around its main lobes.

Keep the six landmarks visible in Blender for edits. The tip locations follow the matching tier. On a mixed plane the root pinches and keel bridge keep the kit attached even when wings are shorter. The checker verifies actual wing and body triangle contacts separately for every donor. Its clearance boxes include the entire sweep of each rock hinge.
