--!strict
-- All kit dimensions are base-centered, in studs (width, height, depth).
-- The Blender build reads these same sizes and material swatches.
local v = Vector3.new
local Size = {
	Pine = v(22, 43, 22),
	SnowPine = v(18, 53, 18),
	Snag = v(14, 33, 14),
	Oak = v(34, 39, 34),
	Bush = v(13, 6, 10),
	BushBloom = v(12, 6, 10),
	Boulder = v(16, 11, 13),
	Granite = v(22, 16, 15),
	Shale = v(12, 9, 15),
	Fence = v(19, 6, 1),
	Barn = v(68, 61, 85),
	Windmill = v(60, 82, 36),
	Bridge = v(320, 38, 34),
	Cliff = v(240, 218, 234),
	Mesa = v(220, 273, 240),
	Butte = v(195, 335, 234),
	Arch = v(440, 220, 80),
	Adobe = v(64, 34, 56),
	Market = v(65, 49, 56),
	Hotel = v(62, 68, 56),
	Brick = v(64, 93, 56),
	GlassTower = v(76, 151, 72),
	Spire = v(74, 202, 71),
	Highrise = v(80, 222, 73),
	Beacon = v(76, 250, 72),
	WaterTower = v(32, 74, 32),
	GasStation = v(86, 31, 56),
	Palm = v(22, 38, 22),
	Car = v(7, 6, 15),
	Billboard = v(68, 48, 9),
	Skybridge = v(320, 98, 36),
}
local Colors = {
	Bark = Color3.fromHex("#68402C"),
	Honey = Color3.fromHex("#C89051"),
	Cream = Color3.fromHex("#FFE7B7"),
	Fir = Color3.fromHex("#216453"),
	Spruce = Color3.fromHex("#38875B"),
	Snow = Color3.fromHex("#E8F7FE"),
	Leaf = Color3.fromHex("#579F42"),
	Lime = Color3.fromHex("#94BE45"),
	Stone = Color3.fromHex("#8C9291"),
	Slate = Color3.fromHex("#354861"),
	Steel = Color3.fromHex("#9DB5C8"),
	Blue = Color3.fromHex("#295484"),
	Orange = Color3.fromHex("#FF922F"),
	Glass = Color3.fromHex("#387DA3"),
	Light = Color3.fromHex("#FFDD83"),
	Red = Color3.fromHex("#BC4236"),
	Sand = Color3.fromHex("#F7BD76"),
	Rust = Color3.fromHex("#A35137"),
	Clay = Color3.fromHex("#D67B46"),
	Adobe = Color3.fromHex("#E6A270"),
	Brick = Color3.fromHex("#AC4B38"),
	Turquoise = Color3.fromHex("#1BB9B1"),
	Water = Color3.fromHex("#46BFD3"),
	Grass = Color3.fromHex("#6AA84F"),
	Road = Color3.fromHex("#434962"),
	Dirt = Color3.fromHex("#C5945A"),
	Stripe = Color3.fromHex("#64E5FD"),
	Pink = Color3.fromHex("#FF7993"),
}
local M = Enum.Material
local Materials: { [string]: Enum.Material } = {
	Bark = M.Wood,
	Honey = M.WoodPlanks,
	Fir = M.Grass,
	Leaf = M.Grass,
	Lime = M.Grass,
	Spruce = M.Grass,
	Snow = M.Snow,
	Steel = M.Metal,
	Slate = M.Slate,
	Stone = M.Rock,
	Light = M.Neon,
	Clay = M.Sandstone,
	Rust = M.Sandstone,
	Sand = M.Sandstone,
	Brick = M.Brick,
	Adobe = M.Sandstone,
	Glass = M.SmoothPlastic,
	Water = M.Glass,
	Grass = M.Grass,
	Road = M.Asphalt,
	Dirt = M.Ground,
	Stripe = M.Neon,
}

-- Positions and sizes are fractions of the kit's bounds measured from its base.
-- Solids double as stand-ins. They turn invisible when the artwork loads.
export type Piece = {
	Paint: string,
	At: Vector3,
	Size: Vector3,
	Solid: boolean,
	Round: boolean,
	Tilt: number,
	WedgeYaw: number?,
}
local Shapes: { [string]: { Piece } } = {}
local function piece(paint: string, at: Vector3, size: Vector3, solid: boolean?, round: boolean?, tilt: number?): Piece
	return { Paint = paint, At = at, Size = size, Solid = solid == true, Round = round == true, Tilt = tilt or 0 }
end

for _, name in { "Pine", "SnowPine", "Snag", "Oak", "Palm" } do
	local parts = { piece("Bark", v(0, 0.39, 0), v(0.095, 0.78, 0.095), true) }
	if name == "Snag" then
		for _, s in { -1, 1 } do
			table.insert(
				parts,
				piece("Bark", v(0.21 * s, 0.7 + 0.08 * s, 0), v(0.07, 0.43, 0.075), false, false, -s * 44)
			)
		end
	elseif name == "Oak" or name == "Palm" then
		table.insert(parts, piece("Leaf", v(0, 0.75, 0), v(1, 0.5, 1), false, true))
		table.insert(parts, piece("Lime", v(0.15, 0.83, 0), v(0.64, 0.36, 0.78), false, true))
	else
		for _, s in { -1, 1 } do
			local lower = piece("Fir", v(0.25 * s, 0.43, 0), v(0.7, 0.5, 0.5))
			local upper = piece(if name == "Pine" then "Spruce" else "Snow", v(0.17 * s, 0.715, 0), v(0.48, 0.57, 0.34))
			lower.WedgeYaw = -90 * s
			upper.WedgeYaw = -90 * s
			table.insert(parts, lower)
			table.insert(parts, upper)
		end
	end
	Shapes[name] = parts
end
for _, name in { "Bush", "BushBloom", "Granite", "Shale", "Boulder" } do
	Shapes[name] = {
		piece(
			if name == "Bush"
				then "Leaf"
				elseif name == "BushBloom" then "Lime"
				elseif name == "Shale" then "Slate"
				else "Stone",
			v(0, 0.5, 0),
			v(1, 1, 1),
			false,
			true
		),
	}
end
Shapes.Fence = {
	piece("Honey", v(0, 0.38, 0), v(1, 0.12, 0.52)),
	piece("Honey", v(0, 0.8, 0), v(1, 0.12, 0.52)),
	piece("Bark", v(0.46, 0.5, 0), v(0.08, 1, 1)),
}
Shapes.Barn = {
	piece("Red", v(0, 0.26, 0), v(0.91, 0.52, 0.94), true),
	piece("Slate", v(0.25, 0.62, 0), v(0.65, 0.067, 1), false, false, -34),
	piece("Slate", v(-0.25, 0.62, 0), v(0.65, 0.067, 1), false, false, 34),
	piece("Bark", v(0, 0.22, -0.48), v(0.47, 0.44, 0.03)),
	piece("Cream", v(0, 0.22, -0.5), v(0.03, 0.44, 0.02)),
	piece("Red", v(0, 0.89, 0), v(0.16, 0.22, 0.11)),
}
Shapes.Windmill = {
	piece("Cream", v(0, 0.32, 0), v(0.29, 0.64, 0.6), true),
	piece("Red", v(0, 0.64, 0), v(0.38, 0.16, 0.68), false, true),
	piece("Honey", v(0, 0.55, -0.39), v(0.1, 0.77, 0.08), false, false, 35),
	piece("Honey", v(0, 0.55, -0.4), v(0.1, 0.77, 0.08), false, false, 125),
}
Shapes.Bridge = { piece("Honey", v(0, 0.76, 0), v(1, 0.09, 1), true) }
Shapes.Skybridge = {}
Shapes.Arch =
	{ piece("Clay", v(0, 0.845, 0), v(0.77, 0.17, 0.55), true), piece("Sand", v(0, 0.965, 0), v(0.79, 0.07, 0.63)) }
Shapes.WaterTower = {
	piece("Bark", v(0, 0.71, 0), v(0.8, 0.35, 0.8), true),
	piece("Red", v(0, 0.93, 0), v(1, 0.14, 1), false, true),
	piece("Steel", v(0, 0.65, 0), v(0.84, 0.04, 0.84)),
}
Shapes.GasStation = {
	piece("Cream", v(0, 0.34, 0.3), v(0.83, 0.68, 0.38), true),
	piece("Red", v(0, 0.91, -0.22), v(1, 0.18, 0.55), true),
	piece("Turquoise", v(0, 0.87, -0.22), v(1.01, 0.045, 0.57)),
}
for _, s in { -1, 1 } do
	table.insert(Shapes.Bridge, piece("Bark", v(0.43 * s, 0.38, 0), v(0.035, 0.76, 0.8), true))
	table.insert(Shapes.Bridge, piece("Cream", v(0, 0.94, 0.46 * s), v(1, 0.06, 0.05)))
	table.insert(Shapes.Skybridge, piece("Steel", v(0.465 * s, 0.45, 0), v(0.035, 0.88, 0.83), true))
	table.insert(Shapes.Skybridge, piece("Blue", v(0, 0.45 + 0.37 * s, 0), v(1, 0.15, 1), true))
	table.insert(Shapes.Skybridge, piece("Light", v(0, 0.48 + 0.37 * s, 0.51), v(1, 0.035, 0.02)))
	table.insert(Shapes.Arch, piece("Rust", v(0.37 * s, 0.39, 0), v(0.17, 0.78, 0.8), true))
	table.insert(Shapes.Arch, piece("Clay", v(0.37 * s, 0.42, 0), v(0.2, 0.14, 0.87)))
	table.insert(Shapes.WaterTower, piece("Steel", v(0.3 * s, 0.27, 0), v(0.08, 0.54, 0.11), true))
	table.insert(Shapes.GasStation, piece("Red", v(0.31 * s, 0.19, -0.25), v(0.14, 0.38, 0.08)))
end
Shapes.Car = { piece("Turquoise", v(0, 0.4, 0), v(1, 0.56, 1)), piece("Glass", v(0, 0.77, 0), v(0.86, 0.43, 0.57)) }
Shapes.Billboard =
	{ piece("Steel", v(0, 0.25, 0), v(0.095, 0.5, 0.5)), piece("Orange", v(0, 0.75, 0), v(1, 0.5, 0.55)) }
for _, id in { "Cliff", "Mesa", "Butte" } do
	Shapes[id] = {
		piece("Rust", v(0, 0.18, 0), v(1, 0.36, 1), true),
		piece("Clay", v(0, 0.51, 0), v(0.86, 0.3, 0.9), true),
		piece("Sand", v(0, 0.69, 0), v(0.73, 0.06, 0.78), true),
		piece("Clay", v(0, 0.86, 0), v(0.59, 0.28, 0.69), true),
	}
end
for i, id in { "Adobe", "Market", "Hotel", "Brick", "GlassTower", "Spire", "Highrise", "Beacon" } do
	local urban = i > 4
	local parts = {
		piece(
			({ "Adobe", "Clay", "Cream", "Brick", "Glass", "Blue", "Slate", "Steel" })[i],
			v(0, 0.45, 0.05),
			v(0.94, 0.9, 0.82),
			true
		),
		piece(if urban then "Steel" else "Cream", v(0, 0.92, 0.05), v(1, 0.04, 0.9)),
		piece(if urban then "Slate" else "Adobe", v(-0.14, 0.97, 0.14), v(0.28, 0.06, 0.22)),
	}
	for level = 1, ({ 2, 3, 4, 6, 6, 7, 8, 8 })[i] do
		local y = if urban then 0.107 * level else (0.8 / ({ 2, 3, 4, 6 })[i]) * level
		table.insert(
			parts,
			piece(if urban and level % 3 == 0 then "Light" else "Glass", v(0, y, -0.365), v(0.75, 0.041, 0.015))
		)
	end
	if urban then
		table.insert(parts, piece("Steel", v(0.36, 0.96, 0.21), v(0.017, 0.07, 0.017)))
		table.insert(parts, piece("Light", v(0.36, 0.995, 0.21), v(0.035, 0.018, 0.035)))
		for _, x in { -0.32, 0.32 } do
			table.insert(parts, piece("Steel", v(x, 0.45, -0.38), v(0.028, 0.9, 0.023)))
		end
	else
		table.insert(parts, piece("Turquoise", v(0, 0.21, -0.415), v(0.8, 0.041, 0.17)))
	end
	Shapes[id] = parts
end
-- One MeshPart per material, including the independent windmill rotor.
local MeshCounts: { [string]: number } = {
	Pine = 3,
	SnowPine = 4,
	Snag = 1,
	Oak = 3,
	Bush = 2,
	BushBloom = 3,
	Boulder = 1,
	Granite = 2,
	Shale = 2,
	Fence = 3,
	Barn = 5,
	Windmill = 9,
	Bridge = 3,
	Cliff = 3,
	Mesa = 3,
	Butte = 3,
	Arch = 3,
	Adobe = 5,
	Market = 5,
	Hotel = 4,
	Brick = 5,
	GlassTower = 5,
	Spire = 5,
	Highrise = 4,
	Beacon = 5,
	WaterTower = 4,
	GasStation = 5,
	Palm = 3,
	Car = 5,
	Billboard = 5,
	Skybridge = 4,
}
local Meadow = {
	-- All route points below are { X studs, meters down the track }.
	River = {
		{ -1170, 680 },
		{ -790, 690 },
		{ -510, 766 },
		{ -290, 752 },
		{ -75, 812 },
		{ 0, 870 },
		{ 0, 936 },
		{ 130, 990 },
		{ 260, 1052 },
		{ 315, 1135 },
	},
	WaterWidth = 63,
	BankWidth = 79,
	WaterDepth = 0.34,
	BankDepth = 0.21,
	Road = {
		{ -700, 270 },
		{ -339, 306 },
		{ -166, 380 },
		{ -124, 492 },
		{ -99, 577 },
		{ -157, 695 },
		{ -202, 807 },
		{ -260, 915 },
		{ 260, 915 },
		{ 197, 832 },
		{ 300, 790 },
		{ 614, 670 },
	},
	RoadWidth = 22,
	RoadDepth = 0.33,
	BridgeAt = 915,
	CrossingSegment = 9,
	RampLength = 100,
	Lake = v(386, 1, 510),
	LakeX = 314,
	LakeAt = 1140,
	JettyX = 155,
	JettyAt = 1136,
	DockSize = v(140, 1.3, 18),
	DockHeight = 3,
	Posts = 6,
	PostSize = v(2, 5, 2),
	BarnX = -232,
	BarnAt = 397,
	MillX = -215,
	MillAt = 467,
	FieldX = -289,
	FieldAt = 435,
	FieldSize = v(110, 0.28, 117),
	Furrows = 7,
	FurrowSize = v(8, 0.4, 115),
	FenceCount = 6,
	FenceX = -203,
	FenceAt = 427,
	HaySize = v(9, 8, 11),
	HayCount = 6,
	HayX = -171,
	HayAt = 411,
	HayGap = 13,
	Oaks = {
		{ -167, 359 },
		{ -152, 456 },
		{ -276, 464 },
		{ -292, 399 },
		{ 165, 1088 },
		{ 164, 1186 },
		{ 196, 1235 },
		{ -180, 949 },
	},
	Clearings = { { -1, 243, 493 }, { -1, 655, 928 }, { 1, 640, 998 }, { 1, 1000, 1255 } },
	-- Adjacent inner and outer hill bands. Every tree is seated on its hill's ellipsoid.
	Bands = {
		{ Count = 21, X = 355, Width = 382, Depth = 292, Low = 49, High = 96, Trees = 7 },
		{ Count = 15, X = 749, Width = 510, Depth = 390, Low = 127, High = 218, Trees = 3 },
	},
	HillJitter = 17,
	HillTint = 0.45,
	CoreWidth = 0.56,
	CoreHeight = 0.62,
	CrownWidth = 0.33,
	CrownHeight = 0.86,
	TreeInset = 2,
	TreeRadius = 0.77,
	TreeScale = { 0.83, 1.48 },
	TreeYaw = 25,
	GroveCount = 16,
	GroveSize = 4,
	GroveX = 144,
	GroveWidth = 12,
	PeakCap = 0.28,
	LakeDepth = 0.65,
	FlowerHeight = 1,
	GroveSpread = 98,
	MarkerClearance = 6,
	GroveMinMeters = 48,
	GroveMaxMeters = 1450,
	Species = { "Pine", "Pine", "Pine", "SnowPine", "Snag" },
	Peaks = 8,
	PeakX = 1030,
	PeakWidth = 299,
	PeakDepth = 458,
	PeakLow = 240,
	PeakHigh = 418,
	Patches = 27,
	PatchX = { 47, 119 },
	PatchMeters = { 37, 1463 },
	PatchRadius = 11,
	Flowers = 3,
	FlowerSize = v(3, 1.8, 3),
	Blossoms = { "Cream", "Pink", "Orange" },
	Shrubs = { "Bush", "BushBloom", "Boulder", "Granite", "Shale" },
}
local Canyon = {
	Setback = 62,
	StreetClearance = 18,
	BridgeClearance = 30,
	RoadSections = 5,
	SignEvery = 3,
	RoofRatio = 0.945,
	HelipadSetback = 13,
	CityPalms = 8,
	WallCount = 43,
	WallX = 398,
	CityWallX = 540,
	WallJitter = 16,
	WallKits = { "Cliff", "Mesa", "Butte" },
	WallScale = { 1, 1.12 },
	OuterCount = 18,
	OuterX = { 790, 1016 },
	OuterScale = { 1.2, 1.47 },
	-- Static encounters leave a continuous safe line at x=0, y=60.
	Arches = { 1650, 2650, 3950 },
	BridgeAt = 3460,
	BridgeBase = 80,
	BridgeTowerX = 174,
	TowerObstacles = { { -91, 3150 }, { 91, 3710 } },
	MesaObstacle = { 90, 2170 },
	Town = {
		Start = 1900,
		Finish = 2400,
		X = 203,
		BackX = 326,
		Blocks = 13,
		RearBlocks = 9,
		Types = {
			"Adobe",
			"Market",
			"Hotel",
			"Brick",
		},
	},
	City = {
		Start = 3200,
		Finish = 3700,
		X = 208,
		BackX = 331,
		Blocks = 14,
		RearBlocks = 11,
		Types = { "GlassTower", "Spire", "Highrise", "Beacon" },
	},
	RoadX = 114,
	RoadWidth = 40,
	RoadDepth = 0.33,
	Dash = v(1, 0.08, 27),
	Dashes = 76,
	Crossings = { 1970, 2140, 2310, 3280, 3460, 3630 },
	StreetSize = v(835, 0.4, 42),
	Creek = {
		{ -44, 1512 },
		{ 40, 1630 },
		{ -58, 1756 },
		{ 21, 1880 },
		{ -35, 2014 },
		{ 52, 2132 },
		{ -28, 2328 },
		{ 53, 2470 },
		{ -54, 2674 },
		{ 32, 2832 },
		{ -35, 2960 },
		{ 57, 3147 },
		{ -10, 3330 },
		{ 35, 3590 },
		{ -48, 3780 },
		{ 41, 3988 },
	},
	BedWidth = 62,
	BedDepth = 0.16,
	ChannelWidth = 42,
	ChannelDepth = 0.22,
	Signs = {
		{ X = -164, At = 1840, Text = "MESA TOWN" },
		{ X = 187, At = 2465, Text = "ROLL FOR JETS" },
		{ X = -164, At = 3080, Text = "CANYON CITY" },
		{ X = 173, At = 3785, Text = "GLACIER  ↑" },
	},
	SignSize = v(64, 19, 0.25),
	SignHeight = 36,
	SignOffset = 5,
	SignRange = 950,
	SignPixelsPerStud = 10,
	SignTextScale = 0.92,
	WaterX = -329,
	WaterAt = 2125,
	GasX = 202,
	GasAt = 1954,
	GasSign = v(59, 7, 0.35),
	Palms = 14,
	PalmX = 157,
	Cars = 7,
	CarX = 135,
	Neon = { "DINER", "MOTEL", "CAFE", "REPAIR" },
	NeonSize = v(42, 8, 1),
	NeonHeight = 22,
	PowerStart = 2420,
	PowerEnd = 3130,
	Poles = 15,
	PoleX = -233,
	PoleSize = v(2, 53, 2),
	ArmSize = v(19, 1.5, 2),
	WireGap = 7,
	WireSize = 0.51,
	RunwayX = 203,
	RunwayAt = 2835,
	RunwaySize = v(98, 0.48, 980),
	Lights = 16,
	LightSize = v(2, 1.6, 3),
	RunwayMark = v(2, 0.1, 29),
	HelipadSize = v(28, 0.4, 28),
	HelipadBar = v(2, 0.18, 15),
	HelipadOffset = 5,
}
return {
	Size = Size :: { [string]: Vector3 },
	Colors = Colors :: { [string]: Color3 },
	Materials = Materials,
	Shapes = Shapes,
	Meadow = Meadow,
	Canyon = Canyon,
	Ground = 0.2,
	JoinOverlap = 2,
	Sides = { -1, 1 },
	MeshCounts = MeshCounts,
}
