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
		Rare = 125712581019772,
		Epic = 133265279493021,
		Legendary = 87408472100434,
		Mythic = 127032607372841,
		-- Super-rare planes (task 34, #51; animated rebuild task 37, #57), animated by the client from assets/models/animations.json (Shared/PlaneMotion).
		Exotic = 96816127208869,
		Chromatic = 138140490287037,
		DarkMatter = 107073849567672,
		Godly = 109784148996068,
		Astral = 74153468786700,
		Ethereal = 115733204492688,
		Infinite = 140554320159280,
	},

	-- 3D flight auras v2 (task 46, #68): wrapped around the planes. One kit per tier, all meshes on the hull
	-- origin, rescaled to studs and uploaded to the group. Motion: assets/vfx/auras.json.
	Auras = {
		Common = 109377016214048,
		Uncommon = 95941614231103,
		Rare = 105931179670112,
		Epic = 140382103559903,
		Legendary = 105654224432977,
		Mythic = 94155411525341,
		Exotic = 96632764922760,
		Chromatic = 139445481035040,
		DarkMatter = 119711138755881,
		Godly = 97353865994430,
		Astral = 107675678495434,
		Ethereal = 107417561519850,
		Infinite = 126483581416898,
	},

	-- Premium fleet (#87): these Wings donors have a pylon under each wing, so a Boost fitted with
	-- them stays under the wings as Astra built it instead of moving to the tail (Shared/BoostMount).
	UnderwingBoostWings = {
		"Rare",
		"Epic",
		"Legendary",
		"Mythic",
		"Exotic",
		"Chromatic",
		"DarkMatter",
		"Godly",
		"Astral",
		"Ethereal",
		"Infinite",
	},

	-- Biome worlds (#88): one kit library per world, split by colour and size before upload
	-- (tools/upload/split_kits.py). Placement: assets/scenery/motion/<World>/layout.json (#94; first set #88).
	Worlds = {
		Meadow = 118170881658818,
		Canyon = 74997463192234,
		Glacier = 78957893287718,
		Lagoon = 83136724044365,
		Caldera = 114368391677939,
		Celestia = 121732976379559,
		-- Kestrel Air Station overlay (#106): assets/scenery/kestrel/Upload/kestrel/Kestrel_Kits.fbx, cached in
		-- ServerStorage.ModelCache. Without an id Windmill Vale keeps its old start (Shared/WorldMask).
		Kestrel = 85971441250408,
	},

	-- Landing gear for the takeoff (task 86): assets/models/landing-gear/build.py.
	LandingGear = 100345836563864,

	-- Fill with new group IDs by tier as the flush kits become available.
	-- The existing Boosts table remains the fallback for tiers awaiting upload.
	FlushBoosts = {
		Common = 122036007244723,
		Uncommon = 123320230035127,
		Rare = 115468745643304,
		Epic = 133314784519342,
		Legendary = 113820434290164,
		Mythic = 125047370152210,
		Exotic = 139405575915489,
		Godly = 135890000986007,
		Chromatic = 122558381498033,
		Ethereal = 137732978937439,
		Astral = 128635250954052,
		DarkMatter = 114504226542266,
		Infinite = 84233918212747,
	} :: { [string]: number },

	-- Boost parts (task 44, #67): a pair of pods per tier. Placement per hull/wings mix: assets/models/boostMounts.json.
	Boosts = {
		Common = 81495946371862,
		Uncommon = 107752054212056,
		Rare = 132403600611398,
		Epic = 88478289566507,
		Legendary = 90252181879962,
		Mythic = 82284357833769,
		Exotic = 95146958153929,
		Chromatic = 88094450470201,
		DarkMatter = 72113878813252,
		Godly = 131778332691892,
		Astral = 137718197573183,
		Ethereal = 103114060595990,
		Infinite = 98165504796851,
	},

	-- 3D engine flames, burn and trail segments (task 47, #69). Recipe: assets/vfx/flames.json.
	Flames = {
		Wooden = 89368689534260,
		Common = 100858486095565,
		Uncommon = 137168279723487,
		Rare = 86756861291458,
		Epic = 79247411346688,
		Legendary = 119027423434108,
		Mythic = 86994938194938,
		Exotic = 135927241684335,
		Chromatic = 107057882458256,
		DarkMatter = 91491010923483,
		Godly = 89564930751053,
		Astral = 107900762126465,
		Ethereal = 86562464613871,
		Infinite = 119570039741293,
	},

	-- 3D one-shot effect banks (task 47, #70). Programs: assets/vfx/effects3d.json.
	Effects = {
		Flight = 76815910821821,
		Pad = 126833745617873,
		Steam = 94747509294976,
		CinematicMythic = 100575091409059,
		CinematicExotic = 126742039260252,
		CinematicChromatic = 114862228361782,
		CinematicDarkMatter = 79475880001603,
		CinematicGodly = 97956639874966,
		CinematicAstral = 137220927849224,
		CinematicEthereal = 100864395392379,
		CinematicInfinite = 93034785295187,
		Weapon_Common = 75380299388820,
		Weapon_Uncommon = 74770530169310,
		Weapon_Rare = 125855271214978,
		Weapon_Epic = 115339505741072,
		Weapon_Legendary = 84792082901749,
		Weapon_Mythic = 136005144628751,
		Weapon_Exotic = 88303645494483,
		Weapon_Chromatic = 90781605039099,
		Weapon_DarkMatter = 133517311331846,
		Weapon_Godly = 73754529531132,
		Weapon_Astral = 77573244836289,
		Weapon_Ethereal = 124318902931291,
		Weapon_Infinite = 121895473516425,
	},

	-- Supports (task 73): one pack per kind holding every weapon of that kind, all made in Blender
	-- (assets/models/unique-supports, packed by its src/pack.py). server/Supports sorts the pieces back
	-- into weapons by name, <Kind>_<Rarity>_<colour>; FreeDrone is the drone that flies around the plane.
	-- Colors and materials: assets/models/uniqueSupports.json. A weapon missing here uses the base model
	-- built by code (shared/SupportModels).
	SupportPacks = {
		Autocannon = 71177084884695,
		Missiles = 91044619980758,
		Laser = 131050617677099,
		Flak = 124951120010364,
		Drone = 78244338409344,
		PointDefense = 75425309803250,
		FreeDrone = 116692948293288,
		-- What they fire: Shot<SupportId> and the effect shapes Fx_<Name> (Config/SupportFx).
		Shots = 126025395841661,
	} :: { [string]: number },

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
		Shell = 102929047827691,
		Frame = 106682566522589,
		Door = 82871347526879,
		Office = 105067178798502,
		Floodlight = 91932888988418,
		Windsock = 138030379440463,
		Crate = 115502897199265,
		Barrel = 134956524557267,
		ToolCart = 87143212576727,
		ToolWall = 104367688385591,
		CableReel = 133309123948765,
		HangingLamp = 84898165449484,
		Banner = 95442071485712,
		RollLever = 75929049827538,
		LuckyLever = 113549233405930, -- unused since the Gold roll (task 42); kept for a future station
		RollPad = 139460412568989,
		BuildStand = 94635229076145,
		Gantry = 100609622783005,
		BuildConsole = 128380719907393,
		ShopCounter = 119301463170930,
		UpgradeBench = 99113533628194,
		LeaderboardFrame = 131685378009549,
	},
}
