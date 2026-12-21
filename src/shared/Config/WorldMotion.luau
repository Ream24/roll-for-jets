--!strict
-- Scenery motion (#94, client/WorldMotion): how far from the camera things move at render cadence.
-- Looks only: nothing here changes collisions or runs.
local rgb = Color3.fromRGB
local v = Vector3.new
type Climate = {
	Tint: Color3,
	Decay: Color3,
	Haze: number,
	Fog: number,
	Offset: number,
	Glare: number,
	Size: Vector3,
	Velocity: Vector3,
	Alpha: number,
	Glow: boolean,
}
return {
	Weather = {
		Meadow = {
			Tint = rgb(255, 244, 171),
			Decay = rgb(197, 218, 237),
			Haze = 1.85,
			Fog = 0.095,
			Offset = 0.18,
			Glare = 0.18,
			Size = v(0.56, 0.23, 0.26),
			Velocity = v(14, 1, 3),
			Alpha = 0.55,
			Glow = true,
		},
		Canyon = {
			Tint = rgb(255, 195, 112),
			Decay = rgb(198, 107, 58),
			Haze = 4.15,
			Fog = 0.19,
			Offset = 0.02,
			Glare = 0.04,
			Size = v(3.9, 0.26, 0.28),
			Velocity = v(88, -9, 10),
			Alpha = 0.73,
			Glow = false,
		},
		Glacier = {
			Tint = rgb(243, 252, 255),
			Decay = rgb(155, 191, 227),
			Haze = 3.1,
			Fog = 0.12,
			Offset = 0.12,
			Glare = 0.14,
			Size = v(0.75, 0.74, 0.56),
			Velocity = v(22, -23, 8),
			Alpha = 0.88,
			Glow = true,
		},
		Lagoon = {
			Tint = rgb(195, 255, 255),
			Decay = rgb(100, 190, 202),
			Haze = 2.3,
			Fog = 0.09,
			Offset = 0.19,
			Glare = 0.24,
			Size = v(0.47, 0.67, 0.40),
			Velocity = v(19, -4, 4),
			Alpha = 0.50,
			Glow = true,
		},
		Caldera = {
			Tint = rgb(255, 135, 44),
			Decay = rgb(101, 68, 82),
			Haze = 3.85,
			Fog = 0.12,
			Offset = 0.05,
			Glare = 0.09,
			Size = v(0.48, 0.84, 0.39),
			Velocity = v(12, 21, 5),
			Alpha = 0.85,
			Glow = true,
		},
		Celestia = {
			Tint = rgb(255, 182, 214),
			Decay = rgb(208, 170, 219),
			Haze = 2.75,
			Fog = 0.14,
			Offset = 0.15,
			Glare = 0.21,
			Size = v(0.98, 0.49, 0.34),
			Velocity = v(-16, -9, 3),
			Alpha = 0.81,
			Glow = false,
		},
	} :: { [string]: Climate },
	-- Studs from the camera. Rows farther away stay at their rest pose.
	MoveRadius = 2200, -- windmill sails, train, boats, balloons, birds, koi, lanterns, clouds
	SwayRadius = 600, -- trees, palms and blossoms
	-- Phones (and low graphics settings) use these instead.
	LowMoveRadius = 1200,
	LowSwayRadius = 0, -- no tree sway
	LowQualityBelow = 4, -- graphics level 1-10; below this counts as low
	FadeFraction = 0.12, -- drifting things fade out and back in over this part of their loop
	-- Recycling distance (studs) for things that travel in a straight line, so long sessions loop
	-- instead of flying off. Each fades out at one end and back in at the other.
	Drift = {
		Cirrus = 900,
		Cloud = 900,
		Train = 420,
		Boat = 300,
		Lantern = 140,
		FlightBird = 520,
	},
	-- Dolphin jumps: how far before and after the jump the dolphin is drawn underwater (fraction
	-- of the jump), and the splash at the nose contacts.
	DolphinUnderwater = 0.18,
	SplashColor = Color3.fromRGB(225, 248, 255),
}
