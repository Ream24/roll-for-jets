# Flight effects • pack 2

![Tinted flight auras, exhaust, combat effects, run rewards, door steam and speed lines](preview.png)

These 14 effects use white RGBA [sheets](flipbooks/) with 16 frames each, ordered left to right from the top left. The preview tints a sample from every sheet. The first six colors come from [Rarities.luau](../../src/shared/Config/Rarities.luau). Each [Blender source](source/) includes its packed PNG, animated UVs, an editable tint and a camera. Play frames 1–16 in Material Preview or render the camera with transparency.

## Upload map

Upload the linked PNGs under the group for task 32. Each square tile is 128 or 256 pixels. Use `Grid4x4` with the first frame fixed on one-shots. FPS is the nominal rate for all 16 frames. For one-shots, let the particle lifetime drive playback. Durations and dimensions below are starting points for Studio.

| Effect | Pixels | Mode | FPS | Lifetime or full cycle | Suggested size | Motion |
| --- | ---: | --- | ---: | --- | --- | --- |
| [AuraCommon](flipbooks/AuraCommon.png) | 512² | Loop | 8 | 2 s | 9 studs | Breathing halo and tiny beads |
| [AuraUncommon](flipbooks/AuraUncommon.png) | 512² | Loop | 10 | 1.6 s | 10 studs | Three tapered slipstreams |
| [AuraRare](flipbooks/AuraRare.png) | 512² | Loop | 12 | 1.33 s | 11 studs | Six turning crystals and a dial |
| [AuraEpic](flipbooks/AuraEpic.png) | 512² | Loop | 14 | 1.14 s | 11 studs | Forked plasma rotating against its outer arcs |
| [AuraLegendary](flipbooks/AuraLegendary.png) | 1024² | Loop | 16 | 1 s | 13 studs | Swept wings with staggered feather motion |
| [AuraMythic](flipbooks/AuraMythic.png) | 1024² | Loop | 16 | 1 s | 14 studs | Pulsing rings, crossing orbits and moving sparks |
| [EngineTrail](flipbooks/EngineTrail.png) | 1024² | Loop | 24 | 0.67 s cycle, 0.35 s particle | 3.4 studs | Hot nozzle and shock cells flowing into soft smoke |
| [HitSpark](flipbooks/HitSpark.png) | 512² | OneShot | 80 | 0.2 s | 2 studs | Impact flash and spreading fragments |
| [MuzzleFlash](flipbooks/MuzzleFlash.png) | 512² | Loop | 40 | 0.1 s per flash, 0.4 s cycle | 1.25 studs | Four alternating pulses per sheet |
| [Explosion](flipbooks/Explosion.png) | 1024² | OneShot | 16 | 1 s | 13 studs | Fireball, debris and a lifting smoke crown |
| [CrashSmoke](flipbooks/CrashSmoke.png) | 1024² | OneShot | 10⅔ | 1.5 s | 17 studs | Ground dust with a drifting smoke column |
| [CoinBurst](flipbooks/CoinBurst.png) | 512² | OneShot | 20 | 0.8 s | 6 studs | Nine spinning coins for bounties and end-of-run rewards |
| [DoorSteam](flipbooks/DoorSteam.png) | 512² | OneShot | 20 | 0.8 s | 9 studs | Twin jets and a dust skirt at the threshold |
| [SpeedLines](flipbooks/SpeedLines.png) | 1024² | Loop | 24 | 0.67 s | One full-screen overlay | Radial streaks and a clear central sightline |

## Studio handoff

- One sprite carries the complete pattern, including coins, debris and smoke. Use one live particle per aura or muzzle and one emit per impact, explosion, reward or plume. For the trail, 60 emissions/s with a 0.35 s lifetime gives about 21 live particles per nozzle. The tile flows from top to bottom. Keep the aggregate budget in mind when several jets share the camera.
- Use warm tints for impacts and coins. For the explosion, transition from pale yellow through orange to gray as the fire dissipates. Give crash smoke and steam low glow. For speed lines, crop one cell at a time in screen space, fade with speed and keep the center clear.
- The six auras and exhaust retain their [Neon fallback meshes](meshes/). Their sources keep the mesh hidden while the preview plane plays. Import the FBXs at 0.01 scale once. Disable collisions and shadows. Auras lie in Blender XY. The exhaust extends four studs from the nozzle along Blender +Y, or Roblox +Z. New sheet-only effects require no mesh.
- Confirm upload fidelity, tint, timing at phone frame rates, aircraft attachment orientation and particle counts in Studio. The previous pack's `RollBurst` files are unchanged and outside this build.

## Rebuild and verify

Run with Blender 5.3.1 from the repository root. Generation replaces the listed sources, PNGs and preview. It creates missing fallback FBXs. Append `-- --meshes` to regenerate the existing fallback FBXs too.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/src/verify.py -- --render
```

The verifier checks every frame against the generated mask, the packed PNG bytes, keyed UV order, white pixels, padding, one-shot fade, loop continuity, clear center of the speed overlay and existing FBX geometry. The optional `--render` check compares a camera render from each scene to the selected frame.
