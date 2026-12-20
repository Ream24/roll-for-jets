--!strict
-- Gem pickups during a run (task 53). The server lays short trails of gems ahead of your plane;
-- fly through them to collect. Trails come often early on so the first skill tree nodes are quick
-- to buy, then spread out while each gem grows in value with distance.
return {
	AheadStuds = 320, -- trails appear this far in front of the plane
	PickupRadius = 14, -- studs from the hull's center that count as a pickup
	DespawnBehind = 60, -- studs behind the plane before an uncollected trail is dropped

	-- How often a trail appears, by distance flown. The first band is the "easy start".
	Spacing = {
		{ UpTo = 300, Every = 30 }, -- meters between trails
		{ UpTo = 1200, Every = 50 },
		{ UpTo = math.huge, Every = 80 },
	},
	FirstAtMeters = 8,

	TrailLength = 6, -- gems per trail
	GemGap = 16, -- studs between gems in a trail along the flight direction
	SideReach = 22, -- a trail starts at most this far left/right/up/down of where the plane is
	Shapes = { "Line", "Arc", "Slalom", "Climb" },

	-- Value: every gem in a trail is worth 1 + floor(meters / ValueEveryMeters).
	ValueEveryMeters = 600,
	-- Every Nth trail ends in a big gem worth BigMultiplier times as much.
	BigEvery = 4,
	BigMultiplier = 5,

	MinAltitude = 25,
	MaxAltitude = 360,
}
