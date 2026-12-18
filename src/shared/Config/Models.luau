--!strict
-- Roblox asset ids of Astra's Blender models (task 11), uploaded to Ream's account.
-- Source files: assets/models/. Re-upload after a rebuild and paste the new ids here.

return {
	-- The FBX files are in centimeters; this brings them to studs.
	ImportScale = 0.01,

	-- Player planes: each model holds one MeshPart per slot, named after the slot.
	Wooden = 129756769107377,
	Jet = {
		Hull = 75410764360331,
		Engine = 77292467326464,
		Wings = 136494172493991,
		FuelTank = 139575225788634,
		Weapon = 84002676895723,
	},

	-- Enemy planes (task 14): one mesh each.
	Enemies = {
		Scout = 74696723019803,
		Gunship = 136849954037067,
		Interceptor = 131689857573777,
		Bomber = 108548295871482,
	},
}
