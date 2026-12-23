--!strict
-- Supports (the weapon system; they replace the old Weapon slot). Supports are rolled at their own
-- lever in the hangar, never at the parts lever, and are fitted onto the plane's support mounts at
-- the build bay. Each support has a Kind (how it fights) and a rarity (how hard it hits).
--
-- A support id is "<KindId>_<RarityId>", for example "Missiles_Epic". The starter is
-- "<Starter.Kind>_Wooden" (the Slingshot), which can't be rolled or lost.
--
-- Stats at rarity order o (Common = 1):
--   Damage = Kind.Damage × the rarity's StatMultiplier (Config/Rarities)
--   Rate   = Kind.Rate × (1 + RatePerOrder × (o - 1))
--   Range  = Kind.Range × (1 + RangePerOrder × (o - 1))
-- then the skill tree's Firepower bonus multiplies Damage at launch (server Run).
--
-- Fire (what the server simulates, server/Supports/Combat; the client draws it, client/Supports):
--   Gun      hits the nearest enemy in a forward cone, Rate shots a second
--   Missile  launches a homing missile at an enemy in its lock cone; Splash damage on impact
--   Beam     a continuous laser: Rate damage ticks a second, pierces up to Pierce enemies in line
--   Flak     a shell that bursts at the target and hurts everything within Splash
--   Drone    a drone orbits the plane and shoots the nearest enemy in any direction
--   Defense  shoots down enemy bullets and bombs within Range, Rate a second (no damage)

export type Kind = {
	Id: string,
	Name: string,
	Fire: string,
	Weight: number, -- how often a support roll gives this kind (relative)
	Damage: number,
	Rate: number,
	Range: number,
	Cone: number?, -- degrees either side of straight ahead
	Splash: number?, -- studs
	Pierce: number?, -- Beam: enemies hit per tick
	Speed: number?, -- Missile: studs per second
	Turn: number?, -- Missile: radians per second it can turn
	Muzzle: Vector3, -- where shots leave the model, relative to the mount
	Color: Color3, -- tracers, beams and blasts
	Names: { string }, -- per rarity, Common to Infinite
}

export type Mount = {
	Id: string,
	Name: string,
	Side: number, -- -1 left wing, 1 right wing, 0 belly
	Offset: CFrame, -- fallback, relative to the hull root; the real seat depends on the build (shared/SupportMount)
	Unlock: string?, -- skill tree node that opens this mount
}

local Supports = {}

Supports.Kinds = {
	Autocannon = {
		Id = "Autocannon",
		Name = "Autocannon",
		Fire = "Gun",
		Weight = 30,
		Damage = 4,
		Rate = 6,
		Range = 450,
		Cone = 9,
		Muzzle = Vector3.new(0, -0.55, -2.3),
		Color = Color3.fromRGB(255, 225, 90),
		Names = {
			"Pea Shooter",
			"Machine Gun",
			"Twin Cannons",
			"Rotary Cannon",
			"Rail Gun",
			"Ion Repeater",
			"Thorn Spitter",
			"Spectrum Gatling",
			"Graviton Gun",
			"Judgement Gun",
			"Starfall Array",
			"Phantom Repeater",
			"Omega Cannon",
		},
	},
	Missiles = {
		Id = "Missiles",
		Name = "Missile Pod",
		Fire = "Missile",
		Weight = 18,
		Damage = 22,
		Rate = 0.7,
		Range = 750,
		Cone = 40,
		Splash = 30,
		Speed = 280,
		Turn = 3.5,
		Muzzle = Vector3.new(0, -0.6, -1.9),
		Color = Color3.fromRGB(255, 120, 60),
		Names = {
			"Bottle Rockets",
			"Rocket Pod",
			"Seeker Pod",
			"Hornet Rack",
			"Viper Swarm",
			"Plasma Seekers",
			"Jade Wasps",
			"Prism Seekers",
			"Void Hunters",
			"Seraph Javelins",
			"Comet Swarm",
			"Wraith Seekers",
			"Infinity Barrage",
		},
	},
	Laser = {
		Id = "Laser",
		Name = "Laser",
		Fire = "Beam",
		Weight = 14,
		Damage = 1.6,
		Rate = 10,
		Range = 380,
		Cone = 6,
		Pierce = 3,
		Muzzle = Vector3.new(0, -0.5, -2.6),
		Color = Color3.fromRGB(90, 230, 255),
		Names = {
			"Spot Lamp",
			"Pulse Laser",
			"Beam Lance",
			"Ion Lance",
			"Solar Lance",
			"Plasma Ray",
			"Jade Ray",
			"Spectrum Ray",
			"Graviton Beam",
			"Halo Beam",
			"Starlight Lance",
			"Phantom Beam",
			"Omega Lance",
		},
	},
	Flak = {
		Id = "Flak",
		Name = "Flak Cannon",
		Fire = "Flak",
		Weight = 16,
		Damage = 10,
		Rate = 1.4,
		Range = 380,
		Cone = 22,
		Splash = 28,
		Muzzle = Vector3.new(0, -0.7, -2.1),
		Color = Color3.fromRGB(255, 170, 70),
		Names = {
			"Popgun Flak",
			"Flak Gun",
			"Burst Cannon",
			"Shrapnel Battery",
			"Thunder Flak",
			"Nova Flak",
			"Jade Burst",
			"Prism Burst",
			"Dark Flak",
			"Divine Thunder",
			"Meteor Flak",
			"Spirit Burst",
			"Infinity Storm",
		},
	},
	Drone = {
		Id = "Drone",
		Name = "Drone",
		Fire = "Drone",
		Weight = 12,
		Damage = 5,
		Rate = 2.5,
		Range = 260,
		Muzzle = Vector3.new(0, -0.9, 0),
		Color = Color3.fromRGB(140, 255, 140),
		Names = {
			"Toy Drone",
			"Scout Drone",
			"Gun Drone",
			"Hunter Drone",
			"Falcon Drone",
			"Plasma Drone",
			"Jade Sprite",
			"Prism Wisp",
			"Void Familiar",
			"Seraph Guardian",
			"Star Sentinel",
			"Wraith Drone",
			"Infinity Warden",
		},
	},
	PointDefense = {
		Id = "PointDefense",
		Name = "Point Defense",
		Fire = "Defense",
		Weight = 10,
		Damage = 0,
		Rate = 2.5,
		Range = 110,
		Muzzle = Vector3.new(0, -0.9, -0.4),
		Color = Color3.fromRGB(120, 180, 255),
		Names = {
			"Tin Shield",
			"Flare Dispenser",
			"CIWS Turret",
			"Aegis Turret",
			"Interceptor Grid",
			"Plasma Screen",
			"Jade Ward",
			"Prism Ward",
			"Event Shield",
			"Divine Ward",
			"Celestial Screen",
			"Phantom Ward",
			"Infinity Bulwark",
		},
	},
} :: { [string]: Kind }

-- Kinds in display order (Index tabs, build bay list, shadows).
Supports.Order = { "Autocannon", "Missiles", "Laser", "Flak", "Drone", "PointDefense" }

-- Rarer supports also fire faster and reach farther (see the top of this file).
Supports.RatePerOrder = 0.05
Supports.RangePerOrder = 0.03

-- The starter every player owns: a weak Autocannon.
Supports.Starter = { Kind = "Autocannon", Name = "Slingshot", DamageMultiplier = 0.6, RateMultiplier = 0.8 }

-- Where supports hang on the plane. Left and Right are open from the start; Belly opens with the
-- "Belly Mount" skill tree node.
Supports.Mounts = {
	{ Id = "Left", Name = "Left wing", Side = -1, Offset = CFrame.new(-4.4, -0.9, -0.4) },
	{ Id = "Right", Name = "Right wing", Side = 1, Offset = CFrame.new(4.4, -0.9, -0.4) },
	{ Id = "Belly", Name = "Belly", Side = 0, Offset = CFrame.new(0, -1.6, -2.2), Unlock = "BellyMount" },
} :: { Mount }

-- Drones (Fire "Drone") orbit the plane while you fly.
-- DockSeconds: how long one takes to leave its rack, and to come back.
Supports.Drone = { OrbitRadius = 9, OrbitHeight = 2.5, OrbitSpeed = 1.6, DockSeconds = 0.6 }

-- Missiles: how long one flies before it bursts on its own.
Supports.MissileLifetime = 3.5

-- The supports lever and pad (task 69): a theme color so the two levers read apart.
Supports.LeverColor = Color3.fromRGB(176, 92, 255)

return Supports
