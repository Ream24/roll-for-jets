--!strict
-- Auto lock (task 77). The server locks an enemy before any of your weapons may fire at it
-- (server Supports/Combat); the client draws the red square (client/Targeting).
return {
	LockSeconds = 0.5, -- from spotting an enemy to being allowed to shoot it
	LoseSeconds = 0.4, -- an enemy out of reach for this long loses its lock
	-- An enemy is spotted a little before a weapon can reach it, so the lock is usually ready in time.
	LeadStuds = 150,
	LeadDegrees = 5,

	-- Manual fire (Settings): hold one of these, or the on-screen FIRE button on touch.
	Key = Enum.KeyCode.F,
	MouseButton = Enum.KeyCode.MouseLeftButton,
	GamepadButton = Enum.KeyCode.ButtonR2,

	-- The square: the enemy's size x SizePerRadius studs, plus Pixels so far enemies still show one.
	Color = Color3.fromRGB(255, 36, 36),
	SizePerRadius = 2.2,
	Pixels = 34,
	MaxPixels = 220,
	StartScale = 1.9, -- it closes in from this size while locking
}
