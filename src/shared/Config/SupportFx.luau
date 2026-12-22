--!strict
-- How each support shoots (task 75): what flies out, the muzzle blast, the hit, and for lasers the beam.
-- The shot models are assets/models/unique-supports/src/shots.py (Shot<SupportId>), the shapes thrown
-- around by blasts are its Fx_<Name>. client/Supports/Shots draws all this, client/Supports/Sounds plays
-- the sounds (made by assets/audio/supports/synth.py; Shared.Art.SupportSounds says where each slice is).
--
-- Move    how the shot flies: Straight, Spin (around its nose), Tumble (end over end), Flat (like a
--         thrown plate), Wobble (weaves), Flap (rocks like a wingbeat)
-- Muzzle, Hit: any of
--         Flash   a spiky star out of the barrel      Ring, Rings  hoops of light
--         Glow    a ball that flares and shrinks      Puff         soft smoke
--         Spray   Bits thrown forward                 Burst        Bits thrown everywhere
--         Arcs    little lightning                    Suck         Bits pulled in to a point
--         Swirl   Bits spiralling outward             Fountain     Bits thrown up, falling back
--         Pillar  a column of light                   Fire         the game's own fireball

export type Beam = {
	Style: string, -- Cone, Pulse, Lance, Crystal, Fire, Lightning, Dragon, Rainbow, Gravity, Halo, Dotted, Ghost, Helix
	Width: number, -- studs
	Riders: number, -- charms travelling along the beam
	RiderSpeed: number, -- studs per second
}

export type Fx = {
	Colors: { Color3 }, -- brightest first
	Move: string,
	Turn: number, -- turns (or wobbles) per second
	Muzzle: { string },
	Hit: { string },
	Bits: string, -- Fx shape the muzzle throws
	HitBits: string, -- Fx shape the hit throws
	Beam: Beam?,
	Barrels: number?, -- two barrels this far from the middle, firing in turn
	Tune: { number }?, -- each shot plays the next pitch
}

local function colors(list: string): { Color3 }
	local out = {}
	for hex in string.gmatch(list, "%x+") do
		table.insert(out, Color3.fromHex(hex))
	end
	return out
end

local function words(list: string): { string }
	return string.split(list, " ")
end

local function fx(
	palette: string,
	move: string,
	turn: number,
	muzzle: string,
	bits: string,
	hit: string,
	hitBits: string?
): Fx
	return {
		Colors = colors(palette),
		Move = move,
		Turn = turn,
		Muzzle = words(muzzle),
		Bits = bits,
		Hit = words(hit),
		HitBits = hitBits or bits,
	}
end

local function laser(
	palette: string,
	style: string,
	width: number,
	riders: number,
	speed: number,
	turn: number,
	muzzle: string,
	bits: string,
	hit: string
): Fx
	local f = fx(palette, "Spin", turn, muzzle, bits, hit)
	f.Beam = { Style = style, Width = width, Riders = riders, RiderSpeed = speed }
	return f
end

local function with(f: Fx, extra: { [string]: any }): Fx
	for k, v in extra do
		(f :: any)[k] = v
	end
	return f
end

local ById: { [string]: Fx } = {
	-- Autocannons
	Autocannon_Wooden = fx("fff3d6 d8452f 9aa3ab", "Tumble", 3, "Puff", "Rock", "Puff Burst", "Rock"),
	Autocannon_Common = fx("dcff8a b9e35a 4f9d3a", "Tumble", 4, "Puff Ring", "Leaf", "Burst", "Splat"),
	Autocannon_Uncommon = fx("fff2c4 e0a53a 2fa88f", "Spin", 2, "Flash Spray", "Paper", "Burst", "Paper"),
	Autocannon_Rare = with(
		fx("eaf3fb 6fb4ff 3b7fd9", "Flap", 5, "Flash Spray", "Splat", "Burst Ring", "Tooth"),
		{ Barrels = 0.35 }
	),
	Autocannon_Epic = fx("f3d5ff e08bff f0a92e", "Spin", 9, "Flash Spray", "Cog", "Burst Ring", "Cog"),
	Autocannon_Legendary = fx(
		"fffbd0 fff27a ff6a13",
		"Spin",
		5,
		"Flash Rings Arcs",
		"Shard",
		"Arcs Ring Burst",
		"Shard"
	),
	Autocannon_Mythic = fx("fff0fa ff8fd6 ff9238", "Spin", 6, "Glow Ring", "Ball", "Swirl Glow", "Ball"),
	Autocannon_Exotic = fx("d8ff5e 3fe08a e83e6b", "Spin", 4, "Puff Spray", "Leaf", "Burst Puff", "Leaf"),
	Autocannon_Chromatic = with(
		fx("ffffff ff4d5e ff9330 ffdd3c 3fd47a 3f9bff a65bff", "Spin", 3, "Flash Spray", "Cube", "Burst", "Cube"),
		{ Tune = { 1, 1.1225, 1.2599, 1.4983, 1.6818, 1.4983, 1.2599, 1.1225 } }
	),
	Autocannon_DarkMatter = fx("f3d5ff b77bff 7a55e6", "Spin", 3, "Suck Ring", "Shard", "Suck Glow", "Shard"),
	Autocannon_Godly = fx("fffbe0 fff3a0 ffc42e", "Tumble", 4, "Flash Ring", "Coin", "Pillar Burst", "Coin"),
	Autocannon_Astral = fx("ffffff 8fd9ff ffe27a", "Spin", 5, "Flash Spray", "Star", "Burst Glow", "Star"),
	Autocannon_Ethereal = fx("f0fff9 6dffd8 6aa7a5", "Wobble", 3, "Puff Spray", "Note", "Fountain Puff", "Note"),
	Autocannon_Infinite = with(
		fx("ffffff 59f3ff ffcf4a", "Spin", 4, "Flash Rings", "Shard", "Swirl Ring", "Shard"),
		{ Barrels = 0.4 }
	),

	-- Missiles
	Missiles_Common = fx(
		"fff7e8 ffd23f ff5a4d 3f8fe0 59c26a",
		"Wobble",
		3,
		"Puff Spray",
		"Star",
		"Burst Fountain",
		"Star"
	),
	Missiles_Uncommon = fx("ffe9b0 ff9a3d 8fa3a0", "Spin", 1, "Flash Puff", "Shard", "Fire Ring Puff", "Shard"),
	Missiles_Rare = fx("ffe66b 3f78d8 eaf1fb", "Flap", 3, "Puff Spray", "Feather", "Fire Burst", "Feather"),
	Missiles_Epic = fx("ff6bf2 ffb92e cdbcff", "Wobble", 6, "Glow Spray", "Scale", "Burst Ring Puff", "Scale"),
	Missiles_Legendary = fx("eaff9a c8ff3d ffb21e", "Wobble", 4, "Puff Spray", "Tooth", "Burst Puff", "Tooth"),
	Missiles_Mythic = fx("fff0fb ff9be6 ff4f96", "Spin", 1, "Ring Spray", "Ball", "Glow Swirl Ring", "Ball"),
	Missiles_Exotic = fx("d6ff6b 2fd69a 7fc25a", "Spin", 4, "Puff Spray", "Leaf", "Swirl Burst", "Leaf"),
	Missiles_Chromatic = fx(
		"ffffff ff4d5e ffdd3c 3fd47a 3f9bff a65bff",
		"Flap",
		5,
		"Spray Ring",
		"Paper",
		"Burst Fountain",
		"Paper"
	),
	Missiles_DarkMatter = fx("fbe2ff b77bff 6f4bd8", "Flap", 2, "Suck Puff", "Tooth", "Suck Ring Glow", "Tooth"),
	Missiles_Godly = fx("ffffff fff3a0 58b8ff", "Spin", 2, "Flash Rings", "Feather", "Pillar Ring Burst", "Feather"),
	Missiles_Astral = fx("fff6c8 ffd35c b5e8ff", "Tumble", 1, "Glow Spray", "Star", "Fire Swirl Ring", "Star"),
	Missiles_Ethereal = fx("f0fff9 6dffd8 7fdcd0", "Wobble", 2, "Puff Spray", "Ghost", "Fountain Puff Glow", "Ghost"),
	Missiles_Infinite = fx(
		"ffffff 59f3ff ffcf4a",
		"Tumble",
		1.5,
		"Rings Glow",
		"Cube",
		"Suck Glow Rings Burst",
		"Cube"
	),

	-- Lasers
	Laser_Common = laser("ffffff fff0a0 f2c14e", "Cone", 0.5, 2, 45, 0, "Glow", "Ball", "Glow"),
	Laser_Uncommon = laser("ffd9e0 ff6b86 e83f5b", "Pulse", 0.45, 4, 110, 0, "Glow", "Heart", "Fountain"),
	Laser_Rare = laser("ffffff 8fdcff 2f6fe0", "Lance", 0.5, 6, 330, 0, "Ring", "Shard", "Ring Burst"),
	Laser_Epic = laser("ffffff b9ecff a65bff", "Crystal", 0.4, 4, 90, 0.6, "Glow", "Flake", "Burst"),
	Laser_Legendary = laser("fffbd8 ffc21a ff8a1f", "Fire", 0.8, 3, 130, 0.8, "Glow Ring", "Petal", "Fountain Glow"),
	Laser_Mythic = laser("ffe9fb ff7ad9 ff2f7e", "Lightning", 0.32, 3, 160, 1.5, "Arcs Glow", "Ball", "Arcs Glow"),
	Laser_Exotic = laser("f2ffc0 caff6b 2fc48c", "Dragon", 0.6, 3, 150, 0.7, "Glow Spray", "Flame", "Fountain"),
	Laser_Chromatic = laser(
		"ffffff ff4d5e ff9f2e ffe94a 4dff88 4aa8ff b45cff",
		"Rainbow",
		0.24,
		3,
		140,
		0.5,
		"Glow",
		"Shard",
		"Burst"
	),
	Laser_DarkMatter = laser("ffd0ff b77bff 6f4bd8", "Gravity", 0.5, 3, 70, 0.5, "Suck", "Shard", "Suck Ring"),
	Laser_Godly = laser("ffffff fff3a0 ffc42e", "Halo", 0.7, 7, 100, 0, "Ring Glow", "Feather", "Ring Fountain"),
	Laser_Astral = laser("ffffff 8fd9ff ffd35c", "Dotted", 0.4, 3, 85, 0.4, "Glow Spray", "Star", "Burst"),
	Laser_Ethereal = laser("f2fff9 6dffd8 7fdcd0", "Ghost", 0.35, 3, 60, 0, "Puff Glow", "Ghost", "Fountain"),
	Laser_Infinite = laser("ffffff 59f3ff ffcf4a", "Helix", 0.45, 4, 120, 0.4, "Rings Glow", "Cube", "Swirl"),

	-- Flak
	Flak_Common = fx("fff3d6 e5484d 3f8fe0", "Tumble", 2, "Puff Spray", "Paper", "Burst Puff", "Paper"),
	Flak_Uncommon = fx("ffe0a0 ff9a3d 8a8078", "Tumble", 2, "Flash Puff", "Shard", "Fire Puff", "Shard"),
	Flak_Rare = fx("fff7dc ffd23f f28a2e 2f86e8", "Tumble", 1, "Ring Spray", "Ball", "Burst Ring", "Tooth"),
	Flak_Epic = fx("ffffff c4ccda ff8bf0", "Spin", 3, "Flash Spray", "Nail", "Fire Burst Burst", "Nail"),
	Flak_Legendary = fx("fffbd0 fff27a d9382e", "Spin", 1, "Rings Puff", "Bolt", "Arcs Ring Burst", "Bolt"),
	Flak_Mythic = fx("fff2c8 ff8a5c ff2f74", "Tumble", 2, "Flash Glow", "Shard", "Fire Glow Rings Burst", "Shard"),
	Flak_Exotic = fx("fff27a ff9fc4 ffd6e6 2fc48c", "Spin", 1.5, "Ring Spray", "Petal", "Swirl Burst Glow", "Petal"),
	Flak_Chromatic = fx(
		"ffffff ff4d5e ffdd3c 3fd47a 3f9bff a65bff",
		"Spin",
		1.5,
		"Flash Spray",
		"Cube",
		"Burst Rings Fountain",
		"Cube"
	),
	Flak_DarkMatter = fx("f3d5ff b77bff 8f86b8", "Tumble", 2, "Flash Suck", "Shard", "Suck Glow Ring", "Rock"),
	Flak_Godly = fx("ffffff fff27d 4fb4ff", "Straight", 0, "Arcs Flash Ring", "Bolt", "Pillar Arcs Ring Burst", "Bolt"),
	Flak_Astral = fx("fff0a8 ffb347 4a5a92", "Tumble", 1.5, "Flash Puff", "Flame", "Fire Burst Ring", "Rock"),
	Flak_Ethereal = fx("f0fff9 6dffd8 7dffcf", "Wobble", 2, "Puff Spray", "Ball", "Fountain Puff Glow", "Ghost"),
	Flak_Infinite = fx(
		"ffffff 59f3ff ffcf4a 8fa2d6",
		"Tumble",
		1,
		"Rings Arcs",
		"Cube",
		"Arcs Swirl Glow Ring",
		"Bolt"
	),

	-- Drones
	Drone_Common = fx("fff3d6 e5484d 3f8fe0", "Spin", 2, "Puff", "Ball", "Ring Burst", "Star"),
	Drone_Uncommon = fx("ffffff 8dfcff 35c98f", "Straight", 0, "Ring", "Ball", "Ring Glow", "Ball"),
	Drone_Rare = fx("eaf1fb 7fd6ff ff7a4d", "Spin", 2, "Glow Spray", "Ball", "Burst", "Ball"),
	Drone_Epic = fx("ffd0fb ff7af0 a97bff", "Spin", 5, "Flash", "Splat", "Burst Puff", "Splat"),
	Drone_Legendary = fx("fff27a ffb81e 8a4a1c", "Spin", 3, "Spray", "Feather", "Burst Ring", "Feather"),
	Drone_Mythic = fx("fff0fb ff9be6 ff2f74", "Flap", 3, "Glow", "Ball", "Arcs Glow", "Ball"),
	Drone_Exotic = fx("f2ffc0 caff6b 1fae7a", "Spin", 3, "Glow Spray", "Leaf", "Burst", "Leaf"),
	Drone_Chromatic = fx("ffffff ff4d5e ffdd3c 3fd47a 3f9bff", "Flap", 6, "Spray", "Petal", "Swirl", "Petal"),
	Drone_DarkMatter = fx("efe6ff d06bff 8d6bff", "Straight", 0, "Rings", "Crescent", "Rings Burst", "Crescent"),
	Drone_Godly = fx("ffffff fff3a0 8fdcff", "Straight", 0, "Ring Glow", "Heart", "Fountain Ring", "Heart"),
	Drone_Astral = fx("ffffff 8fd9ff ffe27a", "Spin", 2, "Spray", "Star", "Fountain", "Star"),
	Drone_Ethereal = fx("f0fff9 6dffd8 b9d6d2", "Flat", 6, "Puff", "Crescent", "Burst Puff", "Crescent"),
	Drone_Infinite = fx("ffffff 59f3ff ffcf4a", "Spin", 4, "Flash Ring", "Flame", "Swirl Glow", "Flame"),

	-- Point defense
	PointDefense_Common = fx("ffffff b4bcc6 d98a4a", "Flat", 4, "Ring", "Star", "Ring Burst", "Star"),
	PointDefense_Uncommon = fx("ffe0c0 ff7a4d 4fb8e8", "Flap", 6, "Puff Spray", "Feather", "Fountain Puff", "Feather"),
	PointDefense_Rare = fx("ffffff 7fd6ff 3f8cff", "Spin", 5, "Flash", "Shard", "Burst Glow", "Shard"),
	PointDefense_Epic = fx("ffffff ff8bf0 f0bd62", "Spin", 1, "Flash Ring", "Coin", "Ring Burst", "Coin"),
	PointDefense_Legendary = fx("ffffff fff27a ff8a1f", "Tumble", 3, "Ring", "Ball", "Rings Burst", "Ball"),
	PointDefense_Mythic = fx("fff0fa ff8fd6 ff2f74", "Flat", 3, "Spray", "Petal", "Swirl Ring", "Petal"),
	PointDefense_Exotic = fx("f2ffc0 caff6b 3fd49a", "Flat", 5, "Ring", "Scale", "Burst Ring", "Scale"),
	PointDefense_Chromatic = fx(
		"ffffff ff4d5e ff9f2e ffe94a 4dff88 4aa8ff b45cff",
		"Spin",
		2,
		"Glow",
		"Shard",
		"Burst Burst",
		"Shard"
	),
	PointDefense_DarkMatter = fx("f3d5ff b77bff d9d0ff", "Spin", 3, "Suck", "Shard", "Suck Burst", "Shard"),
	PointDefense_Godly = fx("ffffff fff3a0 ffc42e", "Spin", 3, "Flash Ring", "Feather", "Pillar Ring", "Feather"),
	PointDefense_Astral = fx("ffffff 8fd9ff e8b04a", "Spin", 2, "Ring Spray", "Star", "Rings Burst", "Star"),
	PointDefense_Ethereal = fx("f0fff9 6dffd8 7fdcd0", "Wobble", 2, "Puff", "Ghost", "Puff Burst", "Ghost"),
	PointDefense_Infinite = fx("ffffff 59f3ff b9b4ff", "Tumble", 2, "Rings", "Cube", "Suck Rings Burst", "Cube"),
}

return {
	ById = ById,

	-- Sizes in studs. Shot: scale of the shot model; Muzzle and Hit: how wide the blasts are (missile
	-- and flak hits use the weapon's own splash instead, times SplashSize). Speed: studs per second.
	Kinds = {
		Autocannon = { Shot = 2, Muzzle = 2.4, Hit = 6, Speed = 900, Trail = 16 },
		Missiles = { Shot = 1.9, Muzzle = 4, Hit = 0, Speed = 280, Trail = 26 },
		Laser = { Shot = 1.6, Muzzle = 2.2, Hit = 4, Speed = 0, Trail = 0 },
		Flak = { Shot = 2.3, Muzzle = 5, Hit = 0, Speed = 700, Trail = 22 },
		Drone = { Shot = 1.8, Muzzle = 2, Hit = 5, Speed = 600, Trail = 12 },
		PointDefense = { Shot = 1.9, Muzzle = 2.6, Hit = 6, Speed = 650, Trail = 14 },
	} :: { [string]: { Shot: number, Muzzle: number, Hit: number, Speed: number, Trail: number } },
	SplashSize = 1.1,
	-- Shots, beams and hits are drawn bigger far from the camera, or they would be a few pixels at the
	-- distance enemies are fought: normal size up to From studs, one size more every Step, Most at most.
	Far = { From = 60, Step = 150, Most = 3.5 },
	RarityGrowth = 0.03, -- blasts grow by this much per rarity
	-- Effect pieces alive at once; new ones are skipped past this. Touch screens get fewer.
	MaxPieces = 320,
	MaxPiecesTouch = 150,

	-- Sounds: one audio file per kind (group 1094505934), slices in assets/models/supportSounds.json.
	Sounds = {
		Autocannon = 132614546969947,
		Missiles = 93122614122958,
		Laser = 93072022105981,
		Flak = 112148160740409,
		Drone = 138569078392181,
		PointDefense = 125544900800895,
	} :: { [string]: number },
	Volume = 0.5,
	IdleGunVolume = 0.35, -- guns firing with no enemy in reach, times Volume
	PartVolume = { Fire = 1, Hit = 0.8, Start = 0.9, Loop = 0.8, Stop = 0.8 } :: { [string]: number },
	Voices = { Autocannon = 8, Missiles = 6, Laser = 3, Flak = 6, Drone = 5, PointDefense = 4 } :: { [string]: number },
	HitGap = 0.14, -- seconds between two hit sounds of one weapon
	PitchSpread = 0.05,
	Hearing = { Full = 140, Gone = 1100 }, -- studs: full volume within, silent beyond
	BeamLinger = 0.3, -- a laser keeps burning this long after losing its target: no stutter, and one-tick kills still show
}
