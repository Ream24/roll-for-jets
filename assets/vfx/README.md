# Flight and reveal effects

![Tinted flipbook samples. Top row shows the burst, Common, Uncommon and Rare. Bottom row shows Epic, Legendary, Mythic and the engine trail.](preview.png)

Each effect has an editable [Blender source](source/), a [Neon mesh](meshes/) and a matching [particle sheet](flipbooks/). The preview shows the fifth frame with the [rarity colors](../../src/shared/Config/Rarities.luau) applied.

| File stem | Mesh triangles | Sheet | Suggested playback |
| --- | ---: | ---: | --- |
| RollBurst | 640 | 1024² | OneShot over 0.6 s |
| AuraCommon | 256 | 512² | Loop at 8 fps |
| AuraUncommon | 416 | 512² | Loop at 10 fps |
| AuraRare | 648 | 512² | Loop at 12 fps |
| AuraEpic | 864 | 512² | Loop at 14 fps |
| AuraLegendary | 496 | 1024² | Loop at 16 fps |
| AuraMythic | 1,032 | 1024² | Loop at 16 fps |
| EngineTrail | 424 | 1024² | Loop at 24 fps |

## Studio handoff

- Import each FBX separately. Use the aircraft centimeter scale (`0.01` once). Set the MeshPart to Neon, turn off collisions and shadows, and tint it in Studio. The burst and auras lie flat around the origin. Turn the burst toward the camera for a frontal reveal.
- Mount EngineTrail at the tail. It starts at the nozzle origin and runs four studs aft (Blender +Y, Roblox +Z). If import recenters the mesh, place its center two studs behind the nozzle. The aircraft's `Attach_Engine` is at the nose.
- Use each white RGBA sheet as a ParticleEmitter texture with `Grid4x4`. Frames run left to right from the top left. Tint the particles separately. Set `FlipbookStartRandom` to false for the burst and emit once. The trail flows down from the top of its tile. Keep the mesh available when mobile clients disable flipbooks.

## Rebuild and verify

Run from the repo root in Blender 5.3.1. The build replaces all eight sets. The verifier reimports every FBX and checks geometry, axes, pivots, frame order, alpha padding and loop continuity.

```sh
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/src/build.py
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/src/verify.py
```
