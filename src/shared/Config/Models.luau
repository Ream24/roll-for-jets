--!strict
-- Roblox asset ids of Astra's Blender models. Planes and enemies (task 11) are on Ream's account;
-- newer kits are uploaded to the group that owns the game.
-- Source files: assets/models/. Re-upload after a rebuild and paste the new ids here.

return {
	-- The FBX files are in centimeters; this brings them to studs.
	ImportScale = 0.01,

	-- Player planes: one MeshPart per slot and material, named <Slot>_<Material> (see Config/Materials).
	Wooden = 90588795655967,
	Jet = {
		Hull = 137868874736471,
		Engine = 94601194777793,
		Wings = 130575055311295,
		FuelTank = 119691318062473,
		Weapon = 99330904108928,
	},

	-- A plane per rarity (task 33, #50): each tier has its own shape and is split into the same five
	-- slots on shared mounts, so parts from different tiers mix. Rescaled to studs and uploaded to the
	-- group. Tiers missing here borrow the rarest plane below them (see server/Plane/Meshes).
	Planes = {
		Common = 134625439065826,
		Uncommon = 103804686317590,
		Rare = 115946237590264,
		Epic = 112672868625161,
		Legendary = 124514427031206,
		Mythic = 87656419052483,
		-- Super-rare planes (task 34, #51; animated rebuild task 37, #57), animated by the client from assets/models/animations.json (Shared/PlaneMotion).
		Exotic = 91084015634740,
		Chromatic = 92243213064331,
		DarkMatter = 92607989279878,
		Godly = 108824246073577,
		Astral = 82668707011425,
		Ethereal = 82261677426024,
		Infinite = 91084917924773,
	},

	-- 3D flight auras (task 40, #62): one kit per tier, all meshes on the hull origin, rescaled to studs
	-- and uploaded to the group. Motion and particles: assets/vfx/auras.json. Common has no meshes,
	-- only particles, so it has no kit.
	Auras = {
		Uncommon = 106944118498955,
		Rare = 94611599836768,
		Epic = 91476519436179,
		Legendary = 139451216545450,
		Mythic = 115938140981360,
		Exotic = 76299011388416,
		Chromatic = 78642192627472,
		DarkMatter = 97453625789873,
		Godly = 125212029196105,
		Astral = 75984099268818,
		Ethereal = 116938125250251,
		Infinite = 120423697693422,
	},

	-- Enemy planes (task 14): one MeshPart per material, named <Enemy>_<Material>.
	Enemies = {
		Scout = 107836054563570,
		Gunship = 78096132152079,
		Interceptor = 137227819728526,
		Bomber = 133785488778203,
	},

	-- Track scenery kits (task 29): Astra's FBXs, rescaled to studs (tools/upload/rescale_fbx.py) and
	-- uploaded to the group. Keys match the stand-ins in Config/Scenery.
	Scenery = {
		Pine = 137297556305543,
		SnowPine = 115452410278990,
		Snag = 120496490806132,
		Oak = 79316926905229,
		Bush = 133038803137230,
		BushBloom = 85525855409144,
		Boulder = 123202922913816,
		Granite = 138897866274489,
		Shale = 100726421397992,
		Fence = 127342296002780,
		Barn = 138011856536076,
		Windmill = 139153770908167,
		Bridge = 99398843543119,
		Cliff = 79430349394157,
		Mesa = 106431948993383,
		Butte = 130378550731463,
		Arch = 130755672922010,
		Adobe = 104318425719917,
		Market = 74934167123568,
		Hotel = 134240097916482,
		Brick = 87682671006150,
		GlassTower = 85923828453672,
		Spire = 139939640802271,
		Highrise = 95314301738910,
		Beacon = 129106696021577,
		WaterTower = 104239011822628,
		GasStation = 92977838113331,
		Palm = 121063858307171,
		Car = 126859001046177,
		Billboard = 72441869026666,
		Skybridge = 71356164625627,
	},

	-- Hangar building and station kits (tasks 24 and 25): rescaled to studs and uploaded to the group.
	-- Placement lives in Config/HangarArt.
	Hangar = {
		Shell = 77224338990978,
		Frame = 119923737134408,
		Door = 106035466963696,
		Office = 135999852713671,
		Floodlight = 89908509844201,
		Windsock = 131259289951520,
		Crate = 120667214277865,
		Barrel = 94721069873512,
		ToolCart = 77424033243037,
		ToolWall = 73613593179229,
		CableReel = 85284127942392,
		HangingLamp = 128658589532480,
		Banner = 122235642724708,
		RollLever = 83259217982534,
		LuckyLever = 112121101132036, -- unused since the Gold roll (task 42); kept for a future station
		RollPad = 105489122372717,
		BuildStand = 104996098409945,
		Gantry = 85571505261000,
		BuildConsole = 140023487341904,
		ShopCounter = 124974826761885,
		UpgradeBench = 137936383658297,
		LeaderboardFrame = 78591215126362,
	},
}
