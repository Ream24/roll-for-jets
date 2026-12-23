--!strict
-- Astra's hangar kits (tasks 24 and 25, assets/hangar/): how each mesh is painted and where each
-- kit stands. Ids are in Config/Models (Hangar). Offsets are from the hangar's floor center, in
-- studs, with the doors at -Z; each kit's origin is its assembly datum (assets/hangar/README.md).

export type Paint = { Color: Color3, Material: Enum.Material, Transparency: number? }
export type Place = { Kit: string, At: Vector3, Yaw: number?, Scale: number? }

local HangarArt = {}

-- Mesh names are <Piece>_<Paint>; a few screens use their whole name as the key.
HangarArt.Palette = {
	Paint = { Color = Color3.fromRGB(34, 66, 128), Material = Enum.Material.Metal },
	PaintDark = { Color = Color3.fromRGB(22, 44, 92), Material = Enum.Material.Metal },
	Trim = { Color = Color3.fromRGB(255, 138, 28), Material = Enum.Material.Metal },
	Steel = { Color = Color3.fromRGB(184, 192, 204), Material = Enum.Material.Metal },
	SteelDark = { Color = Color3.fromRGB(70, 78, 92), Material = Enum.Material.Metal },
	Edge = { Color = Color3.fromRGB(227, 236, 245), Material = Enum.Material.Metal },
	Black = { Color = Color3.fromRGB(24, 30, 44), Material = Enum.Material.SmoothPlastic },
	Rubber = { Color = Color3.fromRGB(35, 40, 52), Material = Enum.Material.SmoothPlastic },
	Slate = { Color = Color3.fromRGB(105, 130, 157), Material = Enum.Material.Metal },
	Line = { Color = Color3.fromRGB(250, 200, 30), Material = Enum.Material.SmoothPlastic },
	Light = { Color = Color3.fromRGB(255, 240, 215), Material = Enum.Material.Neon },
	Glow = { Color = Color3.fromRGB(81, 237, 255), Material = Enum.Material.Neon },
	Glass = { Color = Color3.fromRGB(139, 207, 249), Material = Enum.Material.Glass, Transparency = 0.35 },
	Window = { Color = Color3.fromRGB(74, 152, 196), Material = Enum.Material.Glass, Transparency = 0.08 },
	Concrete = { Color = Color3.fromRGB(158, 158, 162), Material = Enum.Material.Concrete },
	FloorTile = { Color = Color3.fromRGB(120, 124, 132), Material = Enum.Material.Slate },
	Red = { Color = Color3.fromRGB(222, 49, 46), Material = Enum.Material.SmoothPlastic },
	Gold = { Color = Color3.fromRGB(255, 196, 48), Material = Enum.Material.Metal },
	Brass = { Color = Color3.fromRGB(167, 103, 23), Material = Enum.Material.Metal },
	PaleGold = { Color = Color3.fromRGB(255, 230, 139), Material = Enum.Material.Metal },
	Wood = { Color = Color3.fromRGB(172, 117, 64), Material = Enum.Material.WoodPlanks },
	Oak = { Color = Color3.fromRGB(222, 171, 103), Material = Enum.Material.Wood },
	Fabric = { Color = Color3.fromRGB(77, 143, 224), Material = Enum.Material.Fabric },
	Cloud = { Color = Color3.fromRGB(242, 245, 240), Material = Enum.Material.Fabric },
	Signal = { Color = Color3.fromRGB(255, 103, 18), Material = Enum.Material.Fabric },
	Panel = { Color = Color3.fromRGB(191, 204, 218), Material = Enum.Material.Metal },
	Drum = { Color = Color3.fromRGB(22, 44, 92), Material = Enum.Material.Metal },
	Ring = { Color = Color3.fromRGB(81, 237, 255), Material = Enum.Material.Neon },
	Base = { Color = Color3.fromRGB(70, 78, 92), Material = Enum.Material.DiamondPlate },
	NameSign = { Color = Color3.fromRGB(12, 18, 36), Material = Enum.Material.SmoothPlastic },
	ConsoleScreen = { Color = Color3.fromRGB(81, 237, 255), Material = Enum.Material.Neon },
	LeaderboardScreen = { Color = Color3.fromRGB(8, 12, 28), Material = Enum.Material.SmoothPlastic },
} :: { [string]: Paint }

local FACE_X = -math.pi / 2 -- a kit built facing -Z turned to face +X (the left wall's stations)
local FACE_NEG_X = math.pi / 2 -- turned to face -X (the right wall's stations)

-- The building and its dressing. Stations are placed by Stations.luau next to their logic.
-- Kit pieces left out of every hangar (by piece name). The orange station outlines in the shell's
-- floor marked where the stations used to stand (task 69).
HangarArt.HiddenPieces = { Floor_Trim = true }

-- Kits you bump into with their own shape, so you can still walk under the crane (task 85). The others
-- keep the invisible stand-in blocks under them, or are flat, overhead or out of reach.
HangarArt.Solid = {
	Shell = true, -- wall panels and pillars; its floor stays decoration over the slab
	Frame = true,
	Gantry = true,
	ToolWall = true,
} :: { [string]: boolean }

-- Kits whose small ledges a character would climb: smooth invisible blocks instead, from corner to
-- corner, measured from the middle of the hangar's floor.
HangarArt.Blocks = {
	BuildConsole = { { Vector3.new(4.4, 0, -3.4), Vector3.new(8.9, 5.8, -0.7) } },
	UpgradeBench = {
		{ Vector3.new(30.9, 0, -14.1), Vector3.new(35.1, 4, -5.9) },
		{ Vector3.new(33.9, 4, -14.1), Vector3.new(35.1, 8.8, -5.9) }, -- the tool board at the back
	},
	ShopCounter = {
		{ Vector3.new(28, 0, -37.2), Vector3.new(34.2, 5, -26.8) },
		{ Vector3.new(32, 5, -37.2), Vector3.new(34.2, 9.8, -26.8) },
	},
	LeaderboardFrame = { { Vector3.new(34.3, 0, 25.5), Vector3.new(37.7, 17, 42.5) } },
	ToolCart = { { Vector3.new(17, 0, 48.6), Vector3.new(22.5, 4.9, 51.3) } },
	CableReel = { { Vector3.new(34.9, 0, 35.2), Vector3.new(37.1, 4.4, 40) } },
} :: { [string]: { { Vector3 } } }

HangarArt.Building = {
	{ Kit = "Shell", At = Vector3.new(0, 0, 0) },
	{ Kit = "Frame", At = Vector3.new(0, 0, -58) },
	{ Kit = "Office", At = Vector3.new(51, 0, -40) },
	{ Kit = "Windsock", At = Vector3.new(50, 11.76, -45) },
	{ Kit = "Floodlight", At = Vector3.new(49, 0, -61) },
	{ Kit = "Floodlight", At = Vector3.new(-49, 0, -61) },
	{ Kit = "Crate", At = Vector3.new(-51, 0, -37) },
	{ Kit = "Crate", At = Vector3.new(-51, 4, -37), Scale = 0.75 },
	{ Kit = "Barrel", At = Vector3.new(-50, 0, -48) },
	{ Kit = "Barrel", At = Vector3.new(-50, 0, -45.2) },
	{ Kit = "Barrel", At = Vector3.new(-50, 0, -42.4) },
	{ Kit = "Barrel", At = Vector3.new(-36, 0, 52) },
	{ Kit = "Barrel", At = Vector3.new(-36, 0, 49.2) },
	{ Kit = "ToolCart", At = Vector3.new(20, 0.45, 50) },
	{ Kit = "ToolWall", At = Vector3.new(22, 2.5, 57.1) },
	{ Kit = "CableReel", At = Vector3.new(36, 0.45, 38) },
} :: { Place }

-- Hanging lamps: the bottom of each lens. Astra gives y ≈ 38.13.
HangarArt.LampY = 38.13
HangarArt.LampX = { -16, 16 }
HangarArt.LampZ = { -34, -10, 14, 38 }

-- Rarity banners: the cloth's bottom, facing inward; tinted by rarity in order.
HangarArt.BannerY = 18.83
HangarArt.BannerX = 37
HangarArt.BannerZ = { -44, -22, 0 }

HangarArt.Stations = {
	RollLever = { Kit = "RollLever", At = Vector3.new(-37, 0.45, -47), Yaw = FACE_X }, -- placed per lever (Stations)
	RollPad = { Kit = "RollPad", At = Vector3.new(-25, 0, -42) }, -- placed per pad (Stations)
	BuildStand = { Kit = "BuildStand", At = Vector3.new(0, 0, 14) },
	Gantry = { Kit = "Gantry", At = Vector3.new(0, 0.45, 14) },
	BuildConsole = { Kit = "BuildConsole", At = Vector3.new(0, 0.45, -2) },
	ShopCounter = { Kit = "ShopCounter", At = Vector3.new(31, 0.45, -32), Yaw = FACE_NEG_X },
	UpgradeBench = { Kit = "UpgradeBench", At = Vector3.new(33, 0.45, -10), Yaw = FACE_NEG_X },
	LeaderboardFrame = { Kit = "LeaderboardFrame", At = Vector3.new(36, 0.45, 34), Yaw = FACE_NEG_X },
} :: { [string]: Place }

-- The roll-up shutter: the panel shrinks toward its top edge when the doors open.
HangarArt.DoorAt = Vector3.new(0, 0, -60.4)
HangarArt.DoorRolledHeight = 1.6

return HangarArt
