--!strict
-- Enemy planes (task 14): the four kinds, how they fight, and how they scale with distance.
-- Each player's enemies belong to their run only. The server simulates them (src/server/Enemies);
-- clients draw them from the same path math (src/shared/EnemyPath, src/client/Enemies).
-- Speeds are studs per second; +Z is toward the player (the track runs along -Z).

export type Kind = {
	Id: string,
	Health: number,
	Radius: number, -- hit size, studs
	Speed: number, -- toward the player
	RamDamage: number, -- damage if it flies into you (it's destroyed too, no bounty)
	Bounty: number, -- coins for shooting it down
	Weave: number?, -- side-to-side amplitude, studs (Interceptor)
	WeaveRate: number?, -- radians per second
	AimsAtYou: boolean?, -- flies toward where you were when it spawned (Scout)
	Height: number?, -- flies this far above you (Bomber)
	OverYou: boolean?, -- spawns over your flight path, so its bombs fall in front of you (Bomber)
	-- Gunship bursts
	BurstShots: number?,
	BurstEvery: number?, -- seconds
	BulletDamage: number?,
	-- Bomber bombs
	BombEvery: number?,
	BombDamage: number?,
}

local Enemies = {}

Enemies.Kinds = {
	Scout = {
		Id = "Scout",
		Health = 18,
		Radius = 7,
		Speed = 70,
		RamDamage = 20,
		Bounty = 5,
		AimsAtYou = true,
	},
	Gunship = {
		Id = "Gunship",
		Health = 60,
		Radius = 10,
		Speed = 25,
		RamDamage = 30,
		Bounty = 12,
		BurstShots = 3,
		BurstEvery = 1.6,
		BulletDamage = 4,
	},
	Interceptor = {
		Id = "Interceptor",
		Health = 35,
		Radius = 7,
		Speed = 110,
		RamDamage = 20,
		Bounty = 15,
		Weave = 45,
		WeaveRate = 2.2,
		AimsAtYou = true,
		BurstShots = 2,
		BurstEvery = 2.2,
		BulletDamage = 3,
	},
	Bomber = {
		Id = "Bomber",
		Health = 140,
		Radius = 14,
		Speed = 15,
		RamDamage = 40,
		Bounty = 40,
		Height = 45,
		OverYou = true,
		BombEvery = 0.9,
		BombDamage = 25,
	},
} :: { [string]: Kind }

-- Which kinds spawn in each biome, by weight.
Enemies.Spawns = {
	Meadow = { Scout = 70, Gunship = 30 },
	Canyon = { Scout = 30, Gunship = 25, Interceptor = 30, Bomber = 15 },
	Glacier = { Scout = 15, Gunship = 25, Interceptor = 35, Bomber = 25 },
} :: { [string]: { [string]: number } }

-- Spawning: how far ahead, and how often (seconds between spawns shrinks with distance).
Enemies.SpawnAhead = 650
Enemies.SpawnSideRange = 100 -- inside the clear corridor
Enemies.FirstSpawnSeconds = 2
Enemies.SpawnEvery = 2.6
Enemies.SpawnEveryMin = 0.9
Enemies.SpawnFasterPerMeter = 1 / 1500 -- seconds removed per meter flown
Enemies.MaxAlive = 12

-- Scaling with distance d (meters): health and damage x (1 + d / Per), bounty x (1 + d / BountyPer).
Enemies.HealthPer = 1000
Enemies.DamagePer = 1500
Enemies.BountyPer = 2000

-- Your weapon: fires forward on its own; aim by steering. Damage per shot = Firepower.
Enemies.FireRate = 5 -- shots per second
Enemies.FireRange = 450
Enemies.FireConeDegrees = 9

-- Enemy shots.
Enemies.BulletSpeed = 320
Enemies.BulletHitRadius = 5
Enemies.BulletSpread = 6 -- studs of random aim error per bullet
Enemies.BombGravity = 70
Enemies.BombHitRadius = 12
Enemies.ShotLifetime = 4

-- The plane's own hit size for rams, bullets and bombs.
Enemies.PlaneRadius = 5

return Enemies
