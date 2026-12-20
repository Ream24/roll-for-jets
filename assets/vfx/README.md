# 3D effects

Use the [current 3D import guide](3d/README.md) and [review clips](3d/review/). The new kits use solid FBX geometry and palette colors. Their manifests are [auras](auras.json), [flames](flames.json), [one-shots](effects3d.json), [weapon sockets](muzzles.json) and [flight limits](flightBudget.json).

## Archived pack 3

The following lists the previous uploads for comparison and for the client that still loads vfx.json. Task 49 owns the Studio switch and retirement of those runtime references. Do not upload these previous sheets for the 3D player.


[![All 13 aircraft and their auras](preview.png)](previews/Flight.gif)

[Aircraft and auras](previews/Flight.gif) · [Auras alone](previews/Auras.gif) · [Exhausts in flight](previews/Engines.gif) · [Wingtip ribbons](previews/Wingtips.gif) · [Combat and world](previews/World.gif)

## Upload map

The archived upload list has 51 entries in [vfx.json](vfx.json). Each key matches a packed Blender scene in [source](source/). The 30 [flipbooks](flipbooks/) contain 16 frames each. The 21 [strips](trails/) tile horizontally. The earlier roll assets are unchanged and outside this flight pack.

| Kind | Count | Placement | Contrast proof |
| --- | ---: | --- | --- |
| aura | 13 | One locked emitter per aircraft, at most two sprites during handover | [Hangar, sky, snow](previews/aura.png) |
| nozzle | 10 | One flame locked to the outlet, root at left | [Hangar, sky, snow](previews/nozzle.png) |
| engineRibbon | 10 | One continuous stream from the outlet | [Hangar, sky, snow](previews/engineRibbon.png) |
| wingRibbon | 11 | A matching pair from Rare upward | [Hangar, sky, snow](previews/wingRibbon.png) |
| world | 7 | Five impact, smoke and reward sheets plus steam and speed lines | [Hangar, sky, snow](previews/world.png) |

### Manifest fields

- Load the relative `file` for each entry. Match the engine or wings to `tiers` on that donor part. All colors are baked into the PNG. Use a white multiplier and start with the supplied `LightEmission` so snow and sky retain colored contours. The Common heat shimmer is intentionally faint and neutral.
- `grid` is columns and rows. A 4×4 sheet is 1024×1024 with straight alpha, read from top left across each row. Use `fps` for the intended 16-frame cycle. `loop: false` starts on frame one, lasts 16/fps seconds and ends clear. On short impacts drive the sequence by the particle lifetime. The hit and muzzle last 0.2 and 0.1 seconds. A 1×1 strip is 512×128 with no frame rate.
- `size` is the nominal sprite extent or trail width in studs. SpeedLines uses a fraction of the viewport. `sizeOverLife` gives normalized time and size multiplier pairs. `speed` is studs per second, `spread` gives two angles in degrees and `rotation` is degrees per second. Fixed sprites move with their attachment.
- `length` and `textureLength` are studs, `scrollSpeed` is the desired visual scroll in studs per second. `transparency` gives normalized time and transparency pairs. Apply the fade to the length of the trail, keeping the repeated texture opaque along the centerline. The GIF boards synchronize the 16 sample frames for comparison. Use the manifest timings in Studio.

### Exhausts

| Engine tier | Locked flame | Continuous strip |
| --- | --- | --- |
| Wooden, Common | EngineTrail | StreamProp |
| Uncommon, Rare | NozzleJet | StreamJet |
| Epic, Legendary, Mythic | NozzleBurner | StreamBurner |
| Exotic through Infinite | Nozzle plus tier ID | Stream plus tier ID |

The legacy EngineTrail filename now holds the short prop flame. Aim each flame's left edge at the actual rear outlet and its right edge aft. The 3–8 stud flame overlaps the first part of the continuous ribbon. Use the aircraft's rear outlet for this effect even though the engine slot mount is near the nose. Keep both trail attachments on the aircraft. Sample the full ribbon continuously with a 52-stud target length, about 0.26 seconds at 200 studs/s or 0.116 seconds at 450. Clear old trails on teleport. The stream texture repeats over 14 studs. Scroll is a visual target for the renderer. If only a static trail texture is available, prioritize continuous tiling and the end fade.

### Wingtip positions

Use the hull-local coordinates below with +Y up, nose −Z. Each row gives the right tip. Negate X for the left. Add no second mount offset. The table follows the trailing vertex within 0.31 studs of the maximum span in the exported wing mesh. On moving wings apply the named part's transform to the rest point too.

| Wings | X | Y | Z | Anchor or note |
| --- | ---: | ---: | ---: | --- |
| Common | 7.02 | −0.10 | 0.45 | No ribbon |
| Uncommon | 7.80 | 1.27 | 3.40 | No ribbon |
| Rare | 8.64 | −0.10 | 5.08 | Paint |
| Epic | 9.07 | 1.41 | −1.48 | Paint |
| Legendary | 9.74 | −0.01 | 3.89 | Paint |
| Mythic | 11.04 | 1.76 | 6.17 | Paint |
| Exotic | 11.50 | 1.72 | 4.51 | Paint |
| Chromatic | 12.33 | 1.77 | 6.22 | BandFuchsia04 |
| DarkMatter | 13.14 | 2.29 | −6.24 | Void |
| Godly | 14.63 | 2.82 | −0.74 | FeatherRight09 / FeatherLeft09 |
| Astral | 14.79 | 1.00 | 2.52 | StarPanel |
| Ethereal | 15.64 | 1.88 | 0.88 | WispRight01 / WispLeft01 |
| Infinite | 16.00 | 2.23 | −3.81 | Void |

## Rebuild and review

Use Blender 5.3.1 with Pillow 13 on its Python path and the aircraft sources from task 37. Run from the repository root. Generation replaces the matching PNGs and Blender files. Append `-- AuraAstral` to the build command to regenerate just that entry.

```sh
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/src/build.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/src/preview.py
blender -b --factory-startup --python-use-system-env --python-exit-code 1 -P assets/vfx/src/verify.py
```

Edit the procedural strokes and aura shapes in `src/flipbooks.py`, engine and world art in `src/flight.py`, and emitter settings in `src/build.py`. Each Blender scene packs its PNG and keys the UV crop or scroll over frames 1–16. The verification script checks pixel reproduction, frame borders, loop endpoints, final transparency, ribbon coverage and seams, the packed playback scenes, existing flight fallback FBXs and the five animated comparison boards.

Studio review still needs a chase-camera pass over Meadow and Glacier, trail continuity at 200–450 studs/s, transforms on mixed wings, and a six-aircraft frame-time test on a phone. The preview boards use Blender aircraft passes and offline sprite compositing. They cannot establish Roblox performance or exact glow.
