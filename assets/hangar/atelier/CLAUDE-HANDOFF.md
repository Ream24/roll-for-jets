# Claude — integrate the Roll for Jets art updates

Please integrate Astra’s aircraft and auras, six biomes, and full hangar redesign into Ream24/roll-for-jets. Start from current main, read AGENTS.md, INTRO.md, TASKS.md and DESIGN.md, and review the three art branches below. Check which PRs have merged first. Bring any unmerged assets into a separate integration worktree for testing. Keep all handoff notes if TASKS.md conflicts. Follow the repository’s review and release process.

## 1. Aircraft and animated auras

Read [PR #87](https://github.com/Ream24/roll-for-jets/pull/87), issue #66 and [the aircraft guide](https://github.com/Ream24/roll-for-jets/blob/2bfc2a577e91d251e088628eddf968a812a69c0c/assets/premium/README.md). Branch `astra/premium-crystal-fleet` contains 11 redesigned aircraft and 11 matching auras under `assets/premium/`, Rare through Infinite. Keep the starter, Common and Uncommon as they are.

- Import the FBXs at their shared hull origin. Keep the sharp jet silhouettes, connected closed 3D aura shells and distinct moving crystal formations. Use the supplied PlaneMotion tracks and material keys. Keep each crystal group attached to its own sockets through banking and turns. Avoid floating rings, flat effects and wingtip-only placement.
- Switch aircraft and aura IDs together with the matching rows in animations.json, auras.json and muzzles.json. Apply the full flightBudget.json table as documented. Keep unaffected tiers intact. Ref_ markers are authoring guides.
- Retain Boost as the separate sixth slot. For the new Wings donors, preserve one booster under each wing. Update BoostMount on both client and server so the existing tail relocation does not move the pods or their nozzles. Test the main flame, auxiliary outlets, weapon directions, mixed parts and remote-player view.

## 2. Hangar and all stations

Use the `astra/hangar-redesign` branch and [hangar guide](https://github.com/Ream24/roll-for-jets/blob/astra/hangar-redesign/assets/hangar/atelier/README.md). Open `assets/hangar/atelier/Review.html` locally for 35 views. Hangar.blend shows the assembly. Import the individual Building and Stations FBXs. The demo aircraft, labels and scores are preview content.

- The 22 kits cover the shell and marked floor, entrance, shutter, office, exterior lights, windsock, cargo cases, drums, tool cart and wall, cable reel, pendant lights, banner, both levers, display pad, lift, gantry, console, shop, upgrade bench and leaderboard. Keep the optional golden lever and banners disabled.
- Preserve pivots, mesh names, palette and live UI surfaces. Verify the throttle’s 100° travel, separate pad tint, shutter top pivot, 1.6-stud raised panel and 64 × 31 opening. Retain the 61-stud gantry, lower lift and offset screen. Align the prompt to the visible console, 6.68 studs off the original center. Test reach from both sides.
- Check every tier at 1.6× display scale, then mixed equipment, boosters and auras. Walk the aisles and test the shop, upgrades, records, part swapping, launch, taxi and return with six populated hangars.

## 3. Biomes

Read [PR #88](https://github.com/Ream24/roll-for-jets/pull/88) and [the scenery guide](https://github.com/Ream24/roll-for-jets/blob/e0e22f47b91a0a3ecec06cfc9bc84bc8bbf91fda/assets/scenery/worlds/README.md). Branch `astra/biome-worlds` contains 102 reusable models. Rebuild Meadow, Canyon and Glacier at their existing distances. Stage Jade Lagoon, Cinder Rift and Cloudspire over the proposed 9–16.5 km extension.

- Separate each FBX library by kit name. Use each layout.json with the authored pivots, yaw, uniform scale and distance offset applied exactly once. Preserve the 240-stud flight lane. Keep decorative meshes out of crash queries and retain dedicated collision proxies, gates and distance markers.
- Match the sky and lighting references. Check transitions at 1.5, 4, 9, 11.5 and 14 km, including ground detection below the floating islands and behavior past 16.5 km. Flag any unresolved route decisions.

## Review and testing

The supplied checks cover Blender geometry, FBX reimport and selected clearances. Verify the actual assets in a Studio test place. Check client and server agreement, mobile performance and existing saves. Keep unrelated gameplay unchanged. Report the integration PRs, imported IDs, remaining blockers, and before-and-after clips of the hangar, lever, launch and six biomes. Distinguish Studio results from Blender previews.

Next: Claude reviews the three packages and tests the integrated build before release.
