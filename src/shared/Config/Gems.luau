--!strict
-- Gem pickups during a run (task 53, reworked in 54). Single big gems float ahead of your plane;
-- fly through one to collect it. Each gem carries a multiplier that grows the farther you get,
-- shown above it ("x3"), so long runs pay much more. Gems come often early on so the first skill
-- tree nodes are quick to buy.
export type Tier = { FromMeters: number, Multiplier: number, Color: Color3 }

return {
	AheadStuds = 320, -- gems appear this far in front of the plane
	PickupRadius = 16, -- studs from the hull's center that count as a pickup
	DespawnBehind = 60, -- studs behind the plane before an uncollected gem is dropped
	Size = 7, -- studs across

	-- How often a gem appears, by distance flown. The first band is the "easy start".
	Spacing = {
		{ UpTo = 300, Every = 25 }, -- meters between gems
		{ UpTo = 1500, Every = 45 },
		{ UpTo = math.huge, Every = 70 },
	},
	FirstAtMeters = 8,
	SideReach = 24, -- a gem appears at most this far left/right/up/down of where the plane is

	BaseValue = 2, -- gems one pickup is worth before its multiplier
	-- The multiplier steps up as you fly farther; the gem's color and label change with it.
	Tiers = {
		{ FromMeters = 0, Multiplier = 1, Color = Color3.fromHex("#5CD6FF") },
		{ FromMeters = 150, Multiplier = 2, Color = Color3.fromHex("#5CFF8F") },
		{ FromMeters = 400, Multiplier = 3, Color = Color3.fromHex("#FFE45C") },
		{ FromMeters = 800, Multiplier = 5, Color = Color3.fromHex("#FF9A3D") },
		{ FromMeters = 1500, Multiplier = 8, Color = Color3.fromHex("#FF4D6D") },
		{ FromMeters = 2500, Multiplier = 12, Color = Color3.fromHex("#C77DFF") },
		{ FromMeters = 4000, Multiplier = 20, Color = Color3.fromHex("#FFFFFF") },
	} :: { Tier },

	MinAltitude = 25,
	MaxAltitude = 360,
}
