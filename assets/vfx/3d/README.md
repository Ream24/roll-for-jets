# Volumetric flight assets

## Boost • task 44

Use [the 13 upload-ready pairs](../../models/Upload/README.md) for the sixth slot. They already include the scale conversion. Keep mesh names and split by material. The [artist files](../../models/) need the 0.01 conversion once. The conversion from Roblox studs to Blender is (−x, z, y), including every pivot and locator. The plane in each source is an unselectable modeling guide. Export only the selected kit and empties. All kit meshes have the hull origin.

Equip one matched pair per roll. The left and right intake housings seat directly into the wings at X = ±4.6, Y = −0.12, Z = 0.54. The size limit applies per pod and the triangle limit covers the pair. Keep both pods aligned to the hull origin, even when the wings and Boost come from different tiers. Use [the donor's outlets](../../models/boosts.json) unchanged on mixed aircraft. Keep indexed suffixes for animation but remove the last two digits for palette lookup. Apply the donor tier tint to Paint and Glow.

Review [the synchronized clips](review/Boost). Each MP4 shows the chase camera, a six-second orbit, profile, moving detail camera, Glacier and Canyon contrast tests, and matched before/after views. The current baseline is the previous strut-mounted pair. Set `BOOST_BEFORE` to the directory containing the previous FBXs and animations.json to reproduce it. The renderer reads the exported triangles and plays the JSON on the GPU preview scene. Lighting, bloom and procedural terrain approximate the look for review. Studio checks belong to tasks 48 and 49.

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

## Engine, paired Boost and trail playback • task 46

Use [flames.json](../flames.json) with [these FBXs](../flames). Use the same Blender commands with `flame.py` and `review.py -- Flame`. [The 14 clips](review/Flame) show 450 studs/s, two ignition cycles per clip and a separate Wooden puff. The old panel comes from the pack 3 review at f81a92f.

* Read the engine donor's tracks, then translate by the equipped hull's Ref_EngineNozzle minus that of the donor. The engine part itself is mounted at the front. Stretch about the rear exit along +Z and scale the indicated axes by 1 plus the flicker amplitudes times bounded noise.
* Keep the underwing Boost donor independent. The numbered 02 core and sheath carry all its axial-only outlets in one mesh each. All exits share a Z plane. Use nozzle 01 as pivot for these two and nozzle N−1 for each separately spinning tongue NN. Keep burn hidden until boost begins. On the rising edge spawn ignite once at each exit. Subtract the first donor nozzle position from the two 80 meshes before instancing them, then scale about that root.
* Spawn a stationary copy of the 90 segment group every 4.4 studs, with the donor outlet subtracted. Emit at **every crossed distance**, interpolating timestamps within the frame. Allow seven copies at 450 studs/s. Follow the three normalized lifetime curves. The Dark Matter group includes SparkDarkMatter90 at fixed purple alongside the dark segment. Rotate Infinite links about Z by 3.1 radians per second plus a quarter turn per absolute station index. Clear the pool after teleports.
* Budget the equipped donors together before starting playback. When a mixed loadout would exceed 80 transforms, omit only the Wings_LoopInfinite bob and retain its running light. This frees 32 moving cells. The checker computes an independent donor upper bound including ignition and live trails.

[flightBudget.json](../flightBudget.json) contains the worst-case moving count per donor and slot, including seven live trail segments, all Boost burns and every ignition copy. Sum the equipped slots plus the active aura, applying the indicated overflow rule only above the limit. To regenerate after a mesh change, append `-- --write-costs` to the check command.

## Jet breakup

[Studio comparison](review/JetBlast/Jet-Blast.mp4) · [Blender checks](review/JetBlast/checks.txt)

The video starts with a slowed comparison at equal distance. Normal speed follows in Windmill Vale, Redstone Narrows and Glacier. The local Studio test uses the real Flight kit with Common, Rare and Infinite models on scripted paths.

- Sync `default.project.json` so Rojo includes [enemyBlast.json](../enemyBlast.json) in Shared.Art. Keep the existing Flight asset ID. No model uploads are needed.
- For enemy kills and rams, pass the final model pivot and enemy kind before destroying the model. For pilot crashes and shoot-downs, preserve the hull frame and the wings and hull donor tiers. The fuel, nozzle and wing locations come from the FBX data. The starter fallback uses Common sockets.
- [JetBlast](../../../src/client/VFX/JetBlast.luau) plays 50 closed volumes from the shared kit plus nine wreckage pieces. Two wedge-shaped wing panels and a cylindrical turbine each have a heated edge and tapered trail. These are stylized fragments, independent of the original aircraft. The 55-piece ground blast has no aircraft parts. Damage and physics stay server-owned.
- `effects.py` generates both programs and samples four enemy FBXs. `check.py` verifies the sockets and counts the extra nine pieces. Use the Studio footage here to judge the full animation. The older generic FBX viewer does not simulate the runtime fragmentation.

## Combat, world and reveal prototypes • task 47

[One-shot data](../effects3d.json) · [Weapon and wing sockets](../muzzles.json) · [Editable scenes and exports](effects) · [Review clips](review/Effects)

Run `effects.py`, then `review.py -- Effects` using the Blender options above. To render selected shots add names such as `Roll_Infinite Weapon_Rare DoorSteam`. Historical panels read the original rendered footage directly from Git. New scenes without a predecessor compare with the effect switched off.

| FBX | Placement and playback |
| --- | --- |
| Weapon_<Tier> | MuzzleFlash uses the Weapon donor. Subtract Ref_MuzzleLeft from the rest mesh and instantiate on Ref_MuzzleLeft and Ref_MuzzleRight, pointing −Z. WingtipStream uses the Wings donor. Subtract its left tip and replay on both tips toward +Z. This replaces the old Tip strips. |
| Flight | HitSpark at contact, Explosion in the last aircraft frame and BombBlast at ground impact. Both include their own smoke. Aim CoinBurst toward the player. SpeedStreaks runs along +Z from 15 studs ahead on an 11-stud radius. |
| Steam | Seven DoorSteam sources spaced eight studs apart across the shutter sill. Stagger ages within the 49-piece pool. |
| LeverSparks, GoldLeverSparks | Origin is the actual knob center. Gold includes the coin layer specified in #70. For the sparks-only behavior in #72, omit Fx_Gold54 in playback. |
| Pad | Origin is the top center of RollPad, 1.175 studs above its base. Trigger PadCharge, RollBeam and LandBurst plus the donor tier name. Plain LandBurst is the Common default. |
| Cinematic<Tier> | Use the same pad origin. Show the real risen part at Y 4.4. The eight three-second programs start at Mythic. Infinite draws 26 sequential cells by opacity, preserving the crossing in depth. |

Within each bank, bind by the exact mesh name and use the material suffix without its numeric index for palette lookup. Weapon banks reuse names across donors. Keep ignition templates in their separate flame bank. All distribution radii, speed, drag, gravity and lifetime values use studs and seconds. Use RGB bytes and normalized piece age. Interpolate curves linearly. Place each prototype at its spawn offset and apply scale and spin around the local origin, preserving authored offsets across multi-piece assemblies. Upright effects spin around Y and coins flip around X. Spawn cones and rings use the event axis. For constant drag d the launch displacement factor is (1 − exp(−dt))/d, or t at zero drag. Gravity contributes −gt²/2 vertically.

Pack 3 remains in the previous runtime path until Claude switches task 49 in Studio. The 3D banks and manifests do not depend on its textures.
