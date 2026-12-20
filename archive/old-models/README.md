# Old models (archive)

These are the planes, auras and hangar kits the game used until 2026-12-20. They were replaced by Astra's redesigns: the premium fleet (PR #87/#90), the hangar (PR #89/#92). Nothing in the game loads them any more, and their cached copies were removed from the place's `ServerStorage.ModelCache`.

The Roblox assets themselves still exist in the group, so any of them can come back: put its ID into `src/shared/Config/Models.luau` again, or load it in Studio with `InsertService:LoadAsset(id)`.

- `planes/`: Plane_Rare to Plane_Infinite, `.blend` source plus the exported `.fbx`. Common, Uncommon and the other airframes were not replaced and stay in `assets/models/`.
- `auras/`: Aura_Rare to Aura_Infinite, the same way. Common and Uncommon stay in `assets/vfx/auras/`.
- `hangar/Building`, `hangar/Stations`: the first hangar kit set. Its build scripts and previews stay in `assets/hangar/` (`src/`, `previews/`) and still write to the old `Building/` and `Stations/` paths, so move these folders back before rebuilding.

## Old asset IDs

| Kind | Name | Asset ID |
|---|---|---|
| Planes | Rare | 115946237590264 |
| Planes | Epic | 112672868625161 |
| Planes | Legendary | 124514427031206 |
| Planes | Mythic | 87656419052483 |
| Planes | Exotic | 91084015634740 |
| Planes | Chromatic | 92243213064331 |
| Planes | DarkMatter | 92607989279878 |
| Planes | Godly | 108824246073577 |
| Planes | Astral | 82668707011425 |
| Planes | Ethereal | 82261677426024 |
| Planes | Infinite | 91084917924773 |
| Auras | Rare | 104716435340636 |
| Auras | Epic | 77872937648103 |
| Auras | Legendary | 89714090040277 |
| Auras | Mythic | 129851056955693 |
| Auras | Exotic | 120397865883015 |
| Auras | Chromatic | 116164056567696 |
| Auras | DarkMatter | 116887876543016 |
| Auras | Godly | 102571715319101 |
| Auras | Astral | 118887292569499 |
| Auras | Ethereal | 125600653795864 |
| Auras | Infinite | 105252509348302 |
| Hangar | Shell | 77224338990978 |
| Hangar | Frame | 119923737134408 |
| Hangar | Door | 106035466963696 |
| Hangar | Office | 135999852713671 |
| Hangar | Floodlight | 89908509844201 |
| Hangar | Windsock | 131259289951520 |
| Hangar | Crate | 120667214277865 |
| Hangar | Barrel | 94721069873512 |
| Hangar | ToolCart | 77424033243037 |
| Hangar | ToolWall | 73613593179229 |
| Hangar | CableReel | 85284127942392 |
| Hangar | HangingLamp | 128658589532480 |
| Hangar | Banner | 122235642724708 |
| Hangar | RollLever | 83259217982534 |
| Hangar | LuckyLever | 112121101132036 |
| Hangar | RollPad | 105489122372717 |
| Hangar | BuildStand | 104996098409945 |
| Hangar | Gantry | 85571505261000 |
| Hangar | BuildConsole | 140023487341904 |
| Hangar | ShopCounter | 124974826761885 |
| Hangar | UpgradeBench | 137936383658297 |
| Hangar | LeaderboardFrame | 78591215126362 |

Next: nothing; this folder is for reference only.
