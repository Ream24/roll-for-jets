--!strict
-- The hangar area (phase 2, tasks 19-23): six hangars, one per player, built by code at server
-- start behind the launch point. Distances in studs; the track runs along -Z from z = 0, and the
-- hangars face it.

local Hangars = {}

Hangars.Count = 6
Hangars.Spacing = 150 -- center to center; leaves a clear gap with both neighbours' doors open
Hangars.RowZ = 620 -- hangar centers; doors at RowZ - Depth/2 (moved +350 into Windmill Vale, #94)
Hangars.Width = 92
Hangars.Depth = 116
Hangars.Radius = 46 -- the arched roof
Hangars.WallBase = 4
Hangars.DoorWidth = 64
Hangars.DoorHeight = 31
Hangars.DoorOpenSeconds = 1.6

Hangars.Colors = {
	Steel = Color3.fromRGB(184, 192, 204),
	SteelDark = Color3.fromRGB(70, 78, 92),
	Paint = Color3.fromRGB(34, 66, 128),
	PaintDark = Color3.fromRGB(22, 44, 92),
	Trim = Color3.fromRGB(255, 138, 28),
	Concrete = Color3.fromRGB(158, 158, 162),
	FloorTile = Color3.fromRGB(120, 124, 132),
	Asphalt = Color3.fromRGB(52, 54, 58),
	Line = Color3.fromRGB(250, 200, 30),
	Light = Color3.fromRGB(255, 240, 215),
	SignFree = Color3.fromRGB(140, 200, 255),
	SignOwned = Color3.fromRGB(255, 138, 28),
}

-- Stations, as offsets from the hangar's floor center. +X is the hangar's left as you walk in
-- (doors at -Z). Each station faces the middle of the hangar.
Hangars.Stations = {
	BuildBay = Vector3.new(0, 0, 14),
	-- The two roll levers (task 69) stand in one line along the side wall, near the doors: parts
	-- nearest the doors, supports behind it. Each has its pad, lever and special-roll panel, laid
	-- out the same way (lever behind-left of its pad, panel past the lever).
	RollPad = Vector3.new(-25, 0, -42),
	RollLever = Vector3.new(-37, 0, -47),
	RollPanel = Vector3.new(-41, 0, -53),
	SupportPad = Vector3.new(-25, 0, -21),
	SupportLever = Vector3.new(-37, 0, -26),
	SupportPanel = Vector3.new(-41, 0, -32),
	Shop = Vector3.new(31, 0, -32),
	Upgrades = Vector3.new(33, 0, -10),
	Leaderboard = Vector3.new(36, 0, 34), -- on the right wall, facing the middle
}

-- Rolling moved into the hangars: false hides the old Roll button in the dock.
Hangars.DockRollButtons = false

-- Two speed rails along the front of the hangar row, one each way (Ream, task 50). Stand on one
-- and it carries you to the other hangars. FromDoor: studs from the doors to the first rail.
Hangars.SpeedRails = {
	Speed = 70, -- studs per second
	Width = 5,
	Gap = 1.5,
	FromDoor = 34.25, -- puts the two rails either side of the yellow taxiway line (40 studs out)
	ChevronEvery = 20,
	Colors = { Color3.fromRGB(70, 225, 250), Color3.fromRGB(255, 170, 40) }, -- toward +X, toward -X
}

-- The rarity banners inside the hangars (Ream: remove the flags). true brings them back.
Hangars.Banners = false

-- The roll pad: the rolled part floats over it, turning, with its rarity's color.
Hangars.RollPad = {
	Radius = 7,
	FloatHeight = 6,
	ShowSeconds = 6, -- how long the item floats before it goes into your inventory
}

-- How close a player must be for a station's prompt.
Hangars.PromptDistance = 10

return Hangars
