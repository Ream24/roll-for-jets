--!strict
-- Scenery motion (#94, client/WorldMotion): how far from the camera things move, and how often.
-- Looks only: nothing here changes collisions or runs.
return {
	-- Studs from the camera. Rows farther away stay at their rest pose.
	MoveRadius = 2200, -- windmill sails, train, boats, balloons, birds, koi, lanterns, clouds
	SwayRadius = 600, -- trees, palms and blossoms
	-- Phones (and low graphics settings) use these instead.
	LowMoveRadius = 1200,
	LowSwayRadius = 0, -- no tree sway
	LowQualityBelow = 4, -- graphics level 1-10; below this counts as low
	Hz = 30, -- motion updates per second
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
