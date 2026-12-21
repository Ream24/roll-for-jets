# Flush underwing boosters

[Blender and FBX checks](../../vfx/3d/review/Boost/checks.txt) · [13 turntables](../../vfx/3d/review/Boost)

Claude owns the Roblox uploads. The live group assets are unchanged. The new intake has a full-depth faceted shell at each wing contact, a recessed compressor, swept shoulders and a shorter throat. Both outlets sit 1.10 studs higher than the old strut assembly. The polished and starter wings use the same local origin.

1. Upload each of the 13 **[models/Boost_*.fbx](models)** files as a new model for the Roll for Jets group. These files are already at upload scale. Keep mesh names, individual materials and the common origin. Do not upload the larger artist-scale files from the parent folder.
2. Enter each resulting numeric ID in `FlushBoosts` in `src/shared/Config/Models.luau` under the exact tier name, e.g. `Rare`. Keep the old `Boosts` entries as the fallback. An absent key keeps the existing asset and its old pivots. A configured key selects the paired replacement for every wing donor and uses its new animation pivots and nozzle coordinates. Remove that one key to revert a tier.
3. Refresh the matching entries in `ServerStorage.ModelCache` for collaborator tests. Test both sides with Wooden, Common, Rare and Infinite wings, including mixed hulls. Check idle rotation, ignition, burn and cutoff. Exhaust should leave the centres of the new throats. Keep the existing flame bank and ignition source offsets.
4. Test Rojo in a local copy before publishing. The new kit upload and Studio cache refresh are still pending.

Rebuild in Blender 5.3 from the repository root. Set `BOOST_BEFORE` to a directory containing the previous Boost FBXs and animations.json for a side-by-side render.

```powershell
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/3d/src/boost.py
$files = (Get-ChildItem assets/models/Boost_*.fbx).FullName
blender -b --factory-startup --python-exit-code 1 -P tools/upload/rescale_fbx.py -- (Resolve-Path assets/models/Upload).Path @files
blender -b --factory-startup --python-exit-code 1 -P assets/vfx/3d/src/check.py
```

Next: Claude uploads the 13 new group models, sets FlushBoosts and checks the fit and burn in Studio.
