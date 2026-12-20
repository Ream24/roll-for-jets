# Hangar 01

[Claude’s integration prompt for aircraft, auras, biomes and the hangar](CLAUDE-HANDOFF.md)

Open [Review.html](Review.html) locally to browse the 13 room views and 22 kit renders. Compare with original shows the earlier Blender art beside the redesign. Keep the two preview folders in their original locations when extracting the package.

![Six views](Overview.jpg)

## Inside Blender

Open [Hangar.blend](Hangar.blend) in Blender 5.3. It opens on the player view at frame 81. Use Shift + Left Arrow to return to the start, then play the timeline. Camera markers switch between the apron, workshop, build bay, shop and equipment. Frame 1 shows the closed door. It opens from frames 28 through 76. The throttle moves between 134 and 167 and reaches 100° at frame 147. The crane arms and fans are fixed.

The reference Rare jet, sample scores, station labels, cameras, lights and outdoor pavement appear only in the assembled file. The optional golden throttle and pennant are separate assets because the current game leaves them disabled. The original model folders and gameplay are unchanged.

## Import notes for Claude

Use the individual FBX files under [Building](Building/) and [Stations](Stations/). Each has a matching editable source. Retain the kit names, mesh names, individual materials and authored pivots. Keep the existing offsets and facing from HangarArt. Blender −Y faces the entrance and +Z is up. Check that the conversion to studs happens once. The floor is 92 × 116 studs and the shutter is 64 × 31. See [materials.json](materials.json) for suffix colors.

- Keep Door_Panel moving around its top edge at height 31. Door_Drum and Hood pieces stay fixed. Preserve the 1.6-stud raised panel height.
- Arm and Knob meshes share a pivot five studs above the lever base. Keep the existing pull and weld logic. Pad_Ring is the separate seven-stud radius tint surface. Preserve the blank NameSign, ConsoleScreen and LeaderboardScreen for live UI.
- The wider gantry spans 61 studs. Its center stays above the existing deck. The lowered deck clears the Infinite fuselage. The console screen sits 6.68 studs to one side of the original datum, with a conduit running back toward the center. Preserve the kit origin. Align the prompt with the visible console during integration and try approaching from both sides.
- The assembly places the aircraft root at 6.5 studs and uses the game's 1.6× display scale. The [checks](checks.txt) cover 13 original and 11 premium complete airframes. They do not cover every mixed loadout, accessory or effect.
- Reuse the current collision proxies. Test navigation, sign occlusion, GUI orientation, prompt reach, door travel, taxi clearance and performance with six occupied hangars in Studio. No asset IDs or live place settings have been changed.

## Rebuilding

Run from the atelier folder with Blender 5.3 in background mode. Save hand edits separately before regenerating. The scripts use Blender Python. The overview sheet additionally uses Pillow and Segoe UI. For the review scene, supply Plane_Rare.fbx from the premium fleet. For the clearance test, supply the two model directories.

```sh
blender -b --factory-startup --python-exit-code 1 -P src/build.py
blender -b --factory-startup --python-exit-code 1 -P src/verify.py
blender -b --factory-startup --python-exit-code 1 -P src/showroom.py -- /path/to/Plane_Rare.fbx all
blender -b --factory-startup --python-exit-code 1 -P src/check_scene.py
blender -b --factory-startup --python-exit-code 1 -P src/fit.py -- /path/to/models /path/to/premium/models
blender -b --factory-startup --python-use-system-env -P src/sheet.py
node src/gallery-test.cjs
```
