--!strict
-- Roblox asset ids of Astra's Blender models (task 11), uploaded to Ream's account.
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
}
