--!strict
-- Client-built world scenery (client/WorldScenery). Every client builds Astra's world art around
-- its own camera instead of streaming it from the server (phones streamed it in too late at flight
-- speed and showed empty sky). Distances in studs along the track (-Z).
return {
	SectionStuds = 1750, -- 500 m; the unit built or cleared at once
	-- How far ahead of and behind the camera sections are kept. Planes fly toward -Z, so "ahead"
	-- needs room for the top speed (about 450 studs/s) plus build time.
	Ahead = 7000,
	Behind = 2200,
	-- Phones and low graphics settings (Config/WorldMotion LowQualityBelow).
	LowAhead = 5250,
	LowBehind = 1750,
	PiecesPerFrame = 400, -- parts created per frame while building; keeps frames smooth
	LowPiecesPerFrame = 250,

	-- Props around the hangars you can't walk through (task 85), by a word in the kit's name. Only where
	-- players walk: at or behind the launch point (z above SolidFromZ), and never rows that move.
	SolidFromZ = 0,
	Solid = {
		"Ready",
		"Patrol",
		"Gear",
		"Securityfence",
		"Apronlighting",
		"Windmast",
		"FLIGHTOPS",
		"RESCUE",
		"LOGISTICS",
		"DEPOT",
		"Jetfuel",
		"Vault",
		"Lookout",
		"Controlglazed",
		"AirrescueH07",
	},
	-- Smaller props get one plain block instead, down to the ground, because their own shapes have gaps a
	-- small character slips through: { share of the kit's width, share of its length }.
	SolidBlocks = {
		Staged = { 1, 1 }, -- trucks
		Stores = { 1, 1 },
		Groundpower = { 1, 1 },
		Ready = { 0.28, 0.95 }, -- a parked jet's body; its wings keep their own shape
	},
	BlockDepth = 3, -- studs a block reaches below the kit, for jets that stand on wheels
}
