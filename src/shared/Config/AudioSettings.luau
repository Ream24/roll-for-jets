--!strict
-- The Audio tab in Settings (task 83): every volume a player can set. A sound's volume is
-- its own slider x its group's slider x the master, each 0 to Max percent (100 = as designed).
-- client/Mix applies them, client/UI/Settings/Audio draws them, server Data saves them.
--
-- Test is what the TEST button plays: a cue (Config/GameSounds), a weapon, an explosion, a reveal or
-- one of the plane's running sounds.
export type Test = { Cue: string?, Weapon: string?, Part: string?, Explode: string?, Reveal: string?, Bed: string? }
export type Row = { Id: string, Name: string, Hint: string, Test: Test? }
export type Group = { Id: string, Name: string, Hint: string, Rows: { Row } }
export type Saved = { Levels: { [string]: number }, Muted: { [string]: boolean }, Options: { [string]: boolean } }

local AudioSettings = {
	Max = 150,
	Step = 5, -- the - and + buttons
	SaveAfter = 0.8, -- seconds after the last change
	Master = "Master",

	Groups = {
		{ Id = "Music", Name = "Music", Hint = "The server's background music", Rows = {} },
		{
			Id = "Plane",
			Name = "Your plane",
			Hint = "Everything your own plane makes",
			Rows = {
				{ Id = "Engine", Name = "Engine", Hint = "The jet roar, louder with speed", Test = { Bed = "Roar" } },
				{ Id = "Wind", Name = "Wind", Hint = "Air rushing past in flight", Test = { Bed = "Wind" } },
				{
					Id = "Takeoff",
					Name = "Takeoff",
					Hint = "Turbine and burners on the runway",
					Test = { Cue = "Takeoff" },
				},
				{ Id = "Wheels", Name = "Landing gear", Hint = "The wheels folding in", Test = { Cue = "GearUp" } },
				{ Id = "Boost", Name = "Boost", Hint = "The burst when you boost", Test = { Cue = "Boost" } },
				{
					Id = "PlayerBoom",
					Name = "Your explosion",
					Hint = "When your plane is destroyed",
					Test = { Explode = "Player" },
				},
			},
		},
		{
			Id = "Weapons",
			Name = "Weapons",
			Hint = "All your supports and their hits",
			Rows = {
				{
					Id = "Autocannon",
					Name = "Autocannons",
					Hint = "Shots",
					Test = { Weapon = "Autocannon_Rare", Part = "Fire" },
				},
				{
					Id = "Missiles",
					Name = "Missiles",
					Hint = "Launches",
					Test = { Weapon = "Missiles_Rare", Part = "Fire" },
				},
				{
					Id = "Laser",
					Name = "Laser start and stop",
					Hint = "The beam switching on and off",
					Test = { Weapon = "Laser_Rare", Part = "Start" },
				},
				{
					Id = "LaserHum",
					Name = "Laser hum",
					Hint = "While the beam burns",
					Test = { Weapon = "Laser_Rare", Part = "Loop" },
				},
				{ Id = "Flak", Name = "Flak cannons", Hint = "Shots", Test = { Weapon = "Flak_Rare", Part = "Fire" } },
				{
					Id = "Drone",
					Name = "Drones",
					Hint = "Your drones' guns",
					Test = { Weapon = "Drone_Rare", Part = "Fire" },
				},
				{
					Id = "PointDefense",
					Name = "Point defense",
					Hint = "Shooting down bullets and bombs",
					Test = { Weapon = "PointDefense_Rare", Part = "Fire" },
				},
				{
					Id = "Impacts",
					Name = "Hits",
					Hint = "Your shots landing on an enemy",
					Test = { Weapon = "Missiles_Rare", Part = "Hit" },
				},
				{ Id = "Lock", Name = "Lock-on tone", Hint = "When an enemy is locked", Test = { Cue = "Lock" } },
			},
		},
		{
			Id = "Enemies",
			Name = "Enemies",
			Hint = "Enemy planes and what they drop",
			Rows = {
				{ Id = "EnemyEngines", Name = "Fly-bys", Hint = "Enemies tearing past you", Test = { Cue = "FlyBy" } },
				{ Id = "EnemyGuns", Name = "Enemy guns", Hint = "Bullets fired at you", Test = { Cue = "EnemyGun" } },
				{
					Id = "BombDrops",
					Name = "Falling bombs",
					Hint = "The whistle on the way down",
					Test = { Cue = "BombDrop" },
				},
				{
					Id = "BombBlasts",
					Name = "Bomb blasts",
					Hint = "Bombs hitting the ground",
					Test = { Cue = "BombBlast" },
				},
				{
					Id = "EnemyBoom",
					Name = "Enemy explosions",
					Hint = "Enemies you shoot down",
					Test = { Explode = "Enemy" },
				},
			},
		},
		{
			Id = "Hangar",
			Name = "Rolling",
			Hint = "The levers and the roll pads",
			Rows = {
				{ Id = "Lever", Name = "Lever", Hint = "The pull and the clunk", Test = { Cue = "Lever" } },
				{ Id = "Spin", Name = "Item spinning", Hint = "A click for every item", Test = { Cue = "Tick" } },
				{ Id = "Build", Name = "Build-up", Hint = "Just before an Epic or better", Test = { Cue = "Build" } },
				{ Id = "Reveal", Name = "Reveals", Hint = "Wooden to Epic items", Test = { Reveal = "Rare" } },
				{ Id = "BigReveal", Name = "Big reveals", Hint = "Legendary and better", Test = { Reveal = "Mythic" } },
			},
		},
		{
			Id = "World",
			Name = "World",
			Hint = "Other pilots and your character",
			Rows = {
				{
					Id = "OtherPlanes",
					Name = "Other pilots",
					Hint = "Engines and takeoffs of other players",
					Test = { Bed = "Other" },
				},
				{ Id = "Character", Name = "Footsteps", Hint = "Walking, jumping and landing" },
			},
		},
	} :: { Group },

	-- Which slider each cue in Config/GameSounds belongs to.
	Cues = {
		Takeoff = "Takeoff",
		GearUp = "Wheels",
		Boost = "Boost",
		FlyBy = "EnemyEngines",
		HeavyFlyBy = "EnemyEngines",
		EnemyGun = "EnemyGuns",
		BombDrop = "BombDrops",
		BombBlast = "BombBlasts",
		Lock = "Lock",
		Lever = "Lever",
		LeverFast = "Lever",
		Tick = "Spin",
		LastTick = "Spin",
		Build = "Build",
	} :: { [string]: string },
	BigRevealFrom = "Legendary",

	Options = {
		{ Id = "Duck", Name = "Lower music in fights", Hint = "The music drops while your weapons fire" },
		{ Id = "MuteAway", Name = "Mute in the background", Hint = "Silent while you are in another window" },
	},
	DuckTo = 0.4, -- music volume in a fight
	DuckHold = 1.5, -- seconds after the last shot

	-- A preset puts every slider back to 100 first, then sets these.
	Presets = {
		{ Id = "Default", Name = "DEFAULT", Levels = {} },
		{ Id = "Calm", Name = "CALM", Levels = { Plane = 60, Weapons = 45, Enemies = 40, Lock = 50 } },
		{
			Id = "Cinema",
			Name = "CINEMATIC",
			Levels = { Music = 130, Engine = 125, EnemyBoom = 130, PlayerBoom = 130, Lock = 40 },
		},
		{
			Id = "Combat",
			Name = "COMBAT",
			Levels = { Music = 40, Weapons = 120, Enemies = 125, Lock = 150, Wind = 50 },
		},
		{
			Id = "MusicOnly",
			Name = "MUSIC ONLY",
			Levels = { Plane = 0, Weapons = 0, Enemies = 0, Hangar = 0, World = 0 },
		},
	} :: { { Id: string, Name: string, Levels: { [string]: number } } },

	GroupOf = {} :: { [string]: string }, -- row id -> group id
	Known = {} :: { [string]: boolean }, -- every slider's id
}

AudioSettings.Known[AudioSettings.Master] = true
for _, group in AudioSettings.Groups do
	AudioSettings.Known[group.Id] = true
	for _, row in group.Rows do
		AudioSettings.Known[row.Id] = true
		AudioSettings.GroupOf[row.Id] = group.Id
	end
end

-- A safe copy of what a client or the data store sent: known ids, whole percents in range. Sliders at
-- 100 and switches that are off are left out.
function AudioSettings.clean(raw: unknown): Saved
	local saved: Saved = { Levels = {}, Muted = {}, Options = {} }
	if type(raw) ~= "table" then
		return saved
	end
	local from = raw :: any
	local levels = if type(from.Levels) == "table" then from.Levels else {}
	local muted = if type(from.Muted) == "table" then from.Muted else {}
	local options = if type(from.Options) == "table" then from.Options else {}
	for id in AudioSettings.Known do
		local level = levels[id]
		if type(level) == "number" and level == level then
			level = math.clamp(math.round(level), 0, AudioSettings.Max)
			if level ~= 100 then
				saved.Levels[id] = level
			end
		end
		if muted[id] == true then
			saved.Muted[id] = true
		end
	end
	for _, option in AudioSettings.Options do
		if options[option.Id] == true then
			saved.Options[option.Id] = true
		end
	end
	return saved
end

return AudioSettings
