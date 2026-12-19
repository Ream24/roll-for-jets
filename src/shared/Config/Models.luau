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
}
