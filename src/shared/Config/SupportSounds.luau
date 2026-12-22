--!strict
-- What every support and plane explosion sounds like (task 76). All real recordings from the Pro Sound
-- Effects library on the Creator Store (free for any experience), named here as short clips.
-- client/Supports/Sounds plays them.
--
-- Clips: { asset id, start, stop, loudness }. Start and stop cut out the shot itself, in seconds; the last number
-- is how loud the recording is (measured in the game), so every clip can be brought to the same level.
--
-- A sound is layers played together, separated by spaces: "clip*speed:volume@delay". Speed (also the
-- pitch), volume and delay may be left out. "a | b | c" are takes: one is picked for each shot, never
-- the same twice in a row, so automatic fire doesn't sound like a loop.

export type Clip = { number }
export type Set = { Fire: string?, Hit: string?, Start: string?, Loop: string?, Stop: string? }

local Clips: { [string]: Clip } = {
	-- Slingshot, air and pops
	Sling1 = { 9119215650, 1.55, 1.95, 0.54 },
	Sling2 = { 9119215940, 1.08, 1.45, 0.35 },
	Pop1 = { 9113263647, 0.01, 0.16, 1.14 },
	Pop2 = { 9113263454, 0.01, 0.2, 1.07 },
	Puff1 = { 9117894969, 0.1, 0.8, 1.81 },
	Puff2 = { 9117896034, 0.09, 0.7, 1.44 },
	Puff3 = { 9117897320, 0.21, 0.7, 1.93 },
	-- Small arms
	Auto1 = { 9114695882, 0.03, 0.45, 0.98 },
	Auto2 = { 9114725666, 0.04, 0.45, 1.03 },
	Mini1 = { 9116922611, 0.04, 0.6, 0.18 },
	Mini2 = { 9116922611, 0.62, 1.2, 0.17 },
	Mini3 = { 9116923527, 0.03, 0.6, 0.18 },
	Mini4 = { 9116923527, 0.66, 1.3, 0.16 },
	Assault1 = { 9113189095, 0.01, 0.6, 1.18 },
	Assault2 = { 9113189405, 0.01, 0.6, 1.18 },
	Rifle1 = { 9118173988, 0.01, 0.8, 0.46 },
	Rifle2 = { 9118174539, 0.02, 0.9, 0.44 },
	Rifle3 = { 9118173739, 0.01, 0.8, 0.45 },
	Pistol = { 9117402631, 0.04, 0.6, 0.40 },
	Shotgun1 = { 9112910245, 0.06, 0.5, 0.29 },
	Shotgun2 = { 9112912936, 0.01, 0.7, 0.49 },
	Retort = { 9114725473, 0.76, 2, 1.34 },
	-- Heavy guns
	Tank1 = { 9114841991, 0.37, 1.3, 0.27 },
	Tank2 = { 9114842250, 0.38, 1.3, 0.26 },
	Tank3 = { 9114842072, 0.38, 1.3, 0.28 },
	Tank4 = { 9114842518, 0.34, 1.2, 0.25 },
	Launcher = { 9114659666, 0.01, 0.6, 0.81 },
	Mortar1 = { 9116973611, 0.02, 0.75, 0.69 },
	Mortar2 = { 9116973607, 0.04, 0.8, 0.66 },
	Mortar3 = { 9116973593, 0.01, 0.65, 0.72 },
	Artillery = { 9113169432, 0.35, 2.2, 0.21 },
	-- Explosions and fire
	Blast1 = { 9114362114, 0.01, 1.7, 0.31 },
	Blast2 = { 9114361853, 0.01, 1.5, 0.25 },
	Blast3 = { 9114362625, 0.01, 2, 0.31 },
	Quake = { 9114224354, 0.01, 4.5, 0.81 },
	BigBoom = { 9126102254, 0.01, 3.4, 1.46 },
	Fireball1 = { 9117985933, 0.28, 1.2, 0.67 },
	Fireball2 = { 9117983605, 0.38, 0.8, 1.00 },
	Fireball3 = { 9117987278, 0.42, 0.75, 0.77 },
	Fireball4 = { 9117988736, 0.14, 0.55, 0.54 },
	Flames = { 9117984897, 0.28, 3.2, 0.52 },
	Deep1 = { 9125484367, 0.04, 1.6, 0.96 },
	Thud = { 9125484367, 0.04, 0.45, 0.96 }, -- the front of Deep1: gives guns their punch
	Deep2 = { 9125404320, 0.05, 2, 0.68 },
	Sonic = { 9120769331, 0.25, 1, 1.76 },
	Torch = { 9114439212, 1.4, 5.6, 0.78 },
	-- Rockets and jets
	Rocket1 = { 9120006280, 0.04, 0.75, 0.64 },
	Rocket2 = { 9120007971, 0.25, 1.7, 0.73 },
	Rocket3 = { 9120009750, 0.18, 1.4, 0.54 },
	Rocket4 = { 9120009360, 0.2, 1.3, 0.56 },
	Rocket5 = { 9120006500, 0.01, 1.1, 0.57 },
	Firework = { 9114447104, 0.3, 1.7, 0.36 },
	JetPass = { 9114888034, 0.4, 1.7, 0.28 },
	-- Electricity
	Tesla2 = { 9119992547, 0.2, 3.7, 0.70 },
	Tesla3 = { 9119992534, 0.1, 6, 0.70 },
	Zap1 = { 9114277402, 0.14, 0.6, 0.48 },
	Zap2 = { 9114277338, 0.11, 0.45, 0.42 },
	Zap3 = { 9114277623, 0.27, 0.6, 0.51 },
	Zap4 = { 9114277709, 0.26, 0.7, 0.41 },
	Arc1 = { 9116276051, 0.05, 1, 0.57 },
	Arc2 = { 9116276946, 0.03, 1.4, 0.73 },
	Hum1 = { 9125784811, 1, 3, 0.59 },
	Hum2 = { 9125784769, 0.8, 2.3, 0.58 },
	Hum3 = { 9125785172, 0.8, 2.6, 0.62 },
	Hum4 = { 9125784796, 1.2, 3.2, 0.65 },
	Plasma1 = { 9117406326, 0.1, 0.8, 0.48 },
	Plasma2 = { 9117406165, 0.03, 0.65, 0.50 },
	Plasma3 = { 9117405979, 0.07, 0.35, 0.59 },
	-- Metal, wood, glass, ice
	Bow = { 9114001863, 0.02, 0.25, 0.37 },
	Thunk1 = { 9113998001, 0.02, 0.2, 0.47 },
	Thunk2 = { 9113999645, 0.01, 0.15, 0.42 },
	Nail1 = { 9117053526, 0.1, 0.35, 0.83 },
	Nail2 = { 9117052716, 0.08, 0.32, 0.58 },
	Nail3 = { 9117052397, 0.22, 0.5, 0.55 },
	Gavel = { 9114559389, 0.01, 0.5, 0.65 },
	Wood = { 9125573849, 0.01, 0.15, 0.29 },
	Bamboo = { 9125495506, 0.04, 0.2, 0.18 },
	Ricochet1 = { 9118168612, 0.18, 0.55, 0.49 },
	Ricochet2 = { 9118168943, 0.18, 0.7, 0.61 },
	Ricochet3 = { 9118168962, 0.18, 0.5, 0.51 },
	Hull = { 9116892160, 0.72, 2.8, 0.63 },
	Anvil = { 9125362690, 0.01, 0.25, 0.31 },
	Sword = { 9119749145, 0.03, 0.2, 0.76 },
	Servo = { 9118941667, 0.1, 0.42, 0.11 },
	Glass1 = { 9114591567, 0.06, 0.5, 0.49 },
	Glass2 = { 9114592102, 0.72, 0.95, 0.62 },
	Ice1 = { 9114858583, 0.4, 0.9, 0.93 },
	Ice2 = { 9114858761, 0.3, 0.8, 0.35 },
	Wreck1 = { 9116546593, 0.22, 2.3, 0.66 },
	Crash1 = { 9114795278, 0.1, 1.05, 1.07 },
	Crash2 = { 9114795267, 0.1, 1.5, 1.47 },
	-- Odd ones, for weapons named after them
	Drum = { 9125514525, 0.01, 0.9, 1.28 },
	Bell = { 9113804175, 0.02, 2, 0.27 },
	DarkBell = { 9114352428, 0.7, 3.4, 0.23 },
	Thunder1 = { 9120016256, 0.38, 3, 0.38 },
	Thunder2 = { 9120016037, 0.75, 3.2, 0.56 },
	Snake = { 9119302978, 3.6, 5.2, 0.47 },
	Hiss = { 9120049675, 0.3, 1.2, 0.17 },
	Wing1 = { 9120774193, 0.22, 0.38, 0.35 },
	Wing2 = { 9120771864, 0.12, 0.34, 0.42 },
	Ghost = { 9114571613, 0.3, 1.2, 0.11 },
	Whomp = { 9126088284, 0.01, 0.7, 0.21 },
	Water = { 9120502958, 0.4, 2, 0.56 },
	Whoosh = { 9126229255, 0.1, 0.36, 1.01 },
}

local ById: { [string]: Set } = {
	-- Autocannons
	Autocannon_Wooden = { Fire = "Sling1 | Sling2 | Sling1*1.06 | Sling2*0.95", Hit = "Wood Thunk1:0.6" },
	Autocannon_Common = { Fire = "Pop2:0.6 Puff3*1.5:0.4 | Pop1:0.6 Puff3*1.4:0.4", Hit = "Thunk2*1.2:0.6" },
	Autocannon_Uncommon = {
		Fire = "Assault1 | Assault2 | Assault1*0.97 | Assault2*1.03",
		Hit = "Ricochet1:0.7 | Ricochet2:0.7 | Ricochet3:0.7 | Thunk2",
	},
	Autocannon_Rare = {
		Fire = "Tank1*1.25 Assault2:0.35 Thud*1.3:0.7 | Tank2*1.25 Assault1:0.35 Thud*1.3:0.7 | Tank3*1.3 Assault2:0.35 Thud*1.3:0.7",
		Hit = "Mortar1:0.8 | Mortar3:0.8",
	},
	Autocannon_Epic = {
		Fire = "Mini1 Assault1*0.9:0.35 Thud*1.6:0.4 | Mini3 Assault2*0.9:0.35 Thud*1.6:0.4 | Mini2 Assault1*0.88:0.35 Thud*1.6:0.4 | Mini4 Assault2*0.92:0.35 Thud*1.6:0.4",
		Hit = "Ricochet1:0.6 Thunk2 | Ricochet3:0.6 Thunk2",
	},
	Autocannon_Legendary = {
		Fire = "Zap4:0.6 Tank3*1.1 Sonic*1.2:0.4 Thud*1.3:0.7 | Zap4*1.08:0.6 Tank2*1.1 Sonic*1.15:0.4 Thud*1.3:0.7",
		Hit = "Hull*1.3:0.7 Zap3:0.5",
	},
	Autocannon_Mythic = {
		Fire = "Zap1 Rifle2:0.6 | Zap2 Rifle2*1.05:0.6 | Zap3 Rifle2*0.96:0.6",
		Hit = "Arc1*1.2:0.6",
	},
	Autocannon_Exotic = {
		Fire = "Puff2*1.3:0.4 Bow | Puff3*1.2:0.35 Nail2:0.8 | Puff2*1.2:0.4 Bow*1.1",
		Hit = "Thunk1 | Thunk2",
	},
	Autocannon_Chromatic = {
		Fire = "Auto1:0.7 Mini3:0.7 | Auto2:0.7 Mini1:0.7 | Auto1*1.05:0.7 Mini4:0.7 | Auto2*0.96:0.7 Mini2:0.7",
		Hit = "Glass2:0.7 Ricochet3:0.5 | Ricochet1:0.6",
	},
	Autocannon_DarkMatter = {
		Fire = "Whomp*0.8 Deep2*1.3:0.7 | Whomp*0.74 Deep2*1.2:0.7",
		Hit = "Deep1*0.8:0.8",
	},
	Autocannon_Godly = {
		Fire = "Gavel*0.8 Retort Thud:0.9 | Gavel*0.86 Retort*0.95 Thud:0.9",
		Hit = "Mortar2:0.8 Bell*1.2:0.4",
	},
	Autocannon_Astral = {
		Fire = "Rifle1 Rocket5*1.5:0.4 | Rifle3 Rocket1*1.4:0.4 | Rifle1*0.95 Rocket5*1.4:0.4",
		Hit = "Fireball4 Mortar1:0.5",
	},
	Autocannon_Ethereal = {
		Fire = "Pistol*0.85 Ghost*1.2:0.35 | Pistol*0.8 Hiss*1.3:0.35 | Pistol*0.9",
		Hit = "Hiss:0.5 Thunk1",
	},
	Autocannon_Infinite = {
		Fire = "Tank4*0.85 Retort*0.8:0.7 Thud:0.9 | Tank1*0.82 Retort*0.76:0.7 Thud:0.9 | Tank2*0.85 Retort*0.84:0.7 Thud:0.9",
		Hit = "Blast2 Deep1:0.5",
	},

	-- Missiles
	Missiles_Common = { Fire = "Firework*1.15 Fireball4:0.3 | Firework*1.3 Fireball4:0.3", Hit = "Pop1*0.6 Fireball4" },
	Missiles_Uncommon = { Fire = "Rocket1 Launcher:0.8 | Rocket1*0.93 Launcher:0.8", Hit = "Blast2" },
	Missiles_Rare = { Fire = "Rocket3 Launcher:0.6 Wing1:0.5 | Rocket3*1.06 Launcher:0.6", Hit = "Blast1" },
	Missiles_Epic = {
		Fire = "Rocket5*1.25 Launcher*1.2:0.6 | Rocket1*1.3 Launcher*1.2:0.6",
		Hit = "Blast2*1.15 Mortar3:0.6",
	},
	Missiles_Legendary = { Fire = "Snake*1.2:0.6 Rocket4 | Snake*1.3:0.6 Rocket4*0.94", Hit = "Blast1 Fireball1:0.7" },
	Missiles_Mythic = { Fire = "Plasma1 Rocket2*1.1:0.8 | Plasma2 Rocket2:0.8", Hit = "Blast2 Arc1:0.6" },
	Missiles_Exotic = { Fire = "Bamboo:0.8 Rocket1*1.2 | Bamboo*0.9:0.8 Rocket5*1.2", Hit = "Blast2*1.1 Bamboo:0.6" },
	Missiles_Chromatic = {
		Fire = "Whoosh*0.8:0.6 Rocket3*1.1 | Whoosh*0.7:0.6 Rocket4*1.1",
		Hit = "Blast1*1.1 Glass1:0.6",
	},
	Missiles_DarkMatter = { Fire = "Whomp*0.7 Rocket2*0.75 | Whomp*0.65 Rocket2*0.8", Hit = "Deep1*0.8 Blast3*0.8:0.8" },
	Missiles_Godly = {
		Fire = "JetPass Launcher Sword*0.8:0.4 | JetPass*0.94 Launcher Sword*0.7:0.4",
		Hit = "Blast3 Thunder1*1.2:0.5",
	},
	Missiles_Astral = { Fire = "Rocket2*0.85 Fireball1:0.6 | Rocket3*0.8 Fireball1:0.6", Hit = "Blast3 Fireball1" },
	Missiles_Ethereal = {
		Fire = "Ghost*0.8:0.6 Rocket4*0.85 | Ghost*0.7:0.6 Rocket3*0.85",
		Hit = "Blast2*0.85 Hiss:0.6",
	},
	Missiles_Infinite = {
		Fire = "Rocket2*0.8 Tank4*0.9:0.7 | Rocket3*0.78 Tank1*0.88:0.7",
		Hit = "BigBoom:0.8 Blast1",
	},

	-- Lasers
	Laser_Common = { Start = "Servo Zap2:0.4 Whomp*1.5:0.5", Loop = "Hum1*1.5:0.5", Stop = "Servo*0.8" },
	Laser_Uncommon = {
		Start = "Zap2 Hum2*1.6:0.5 Whomp*1.5:0.5",
		Loop = "Hum2*1.4 Tesla2*1.2:0.3",
		Stop = "Zap2*0.7:0.5",
	},
	Laser_Rare = { Start = "Zap4 Sword*0.7:0.4 Whomp*1.2:0.8", Loop = "Hum3*1.3 Tesla3*1.3:0.4", Stop = "Zap3*0.7:0.5" },
	Laser_Epic = { Start = "Ice1:0.7 Zap1 Whomp*1.2:0.8", Loop = "Hum4*1.5 Tesla2*1.5:0.4", Stop = "Ice2:0.6" },
	Laser_Legendary = { Start = "Fireball2 Zap4:0.5", Loop = "Torch Hum1:0.6", Stop = "Fireball4*0.7:0.6" },
	Laser_Mythic = { Start = "Arc2 Zap4 Whomp*1.2:0.8", Loop = "Tesla3 Hum2:0.6", Stop = "Arc1*0.8:0.6" },
	Laser_Exotic = { Start = "Fireball1 Hiss*0.7:0.5", Loop = "Torch*1.2 Hum3*0.8:0.6", Stop = "Hiss*0.7:0.6" },
	Laser_Chromatic = {
		Start = "Glass1*1.2:0.5 Zap4*1.1 Whomp*1.2:0.8",
		Loop = "Hum4*1.2 Hum1*1.8:0.4",
		Stop = "Glass2:0.5",
	},
	Laser_DarkMatter = { Start = "Whomp*0.6 Zap4*0.6", Loop = "Hum2*0.6 Tesla2*0.6:0.4", Stop = "Whomp*0.5:0.8" },
	Laser_Godly = {
		Start = "Thunder2*1.4:0.5 Zap4*0.9 Whomp*1.2:0.8",
		Loop = "Hum4 Hum3*1.5:0.4",
		Stop = "Bell*1.1:0.4",
	},
	Laser_Astral = { Start = "Plasma1 Zap3", Loop = "Hum3*1.6 Hum1*0.8:0.5", Stop = "Plasma3*0.8:0.6" },
	Laser_Ethereal = { Start = "Ghost*0.8:0.6 Plasma2*0.8", Loop = "Hum1*0.8 Tesla2*0.8:0.3", Stop = "Hiss*0.6:0.5" },
	Laser_Infinite = {
		Start = "Arc2*0.7 Sonic*0.8:0.6 Whomp*1.2:0.8",
		Loop = "Hum4*0.7 Tesla3*0.8:0.6",
		Stop = "Deep2:0.6",
	},

	-- Flak
	Flak_Common = { Fire = "Pop1*0.8 Puff1:0.5 | Pop2*0.75 Puff1:0.5", Hit = "Pop1 Wood:0.6" },
	Flak_Uncommon = { Fire = "Mortar2 Shotgun2:0.7 | Mortar1 Shotgun2*0.94:0.7", Hit = "Blast2*1.2 Mortar3:0.5" },
	Flak_Rare = {
		Fire = "Tank1 Thud*1.2:0.8 | Tank2 Thud*1.2:0.8 | Tank3 Thud*1.2:0.8",
		Hit = "Blast2*1.2 | Blast1*1.25",
	},
	Flak_Epic = {
		Fire = "Shotgun2 Tank2*1.2:0.8 Thud*1.2:0.8 | Shotgun1 Tank3*1.2:0.8 Thud*1.2:0.8",
		Hit = "Mortar3 Nail1:0.6 Ricochet2:0.6",
	},
	Flak_Legendary = {
		Fire = "Tank3*0.9 Drum Thud:0.9 | Tank1*0.9 Drum*0.94 Thud:0.9",
		Hit = "Thunder1*1.3:0.8 Blast2",
	},
	Flak_Mythic = { Fire = "Tank2*0.95 Fireball3:0.8 | Tank4*0.95 Fireball3*0.9:0.8", Hit = "Blast1 Fireball1" },
	Flak_Exotic = { Fire = "Mortar1*0.9 Bamboo:0.7 | Mortar2*0.9 Bamboo*0.9:0.7", Hit = "Blast2*1.1 Fireball4:0.6" },
	Flak_Chromatic = {
		Fire = "Tank1*1.1 Glass2:0.4 Thud*1.2:0.8 | Tank3*1.1 Glass2*0.9:0.4 Thud*1.2:0.8",
		Hit = "Blast1*1.2 Glass1",
	},
	Flak_DarkMatter = { Fire = "Tank4*0.75 Whomp*0.7 | Tank2*0.75 Whomp*0.65", Hit = "Deep1*0.75 Blast3*0.85:0.8" },
	Flak_Godly = {
		Fire = "Tank4*0.85 Thunder1*1.4:0.6 Thud:0.9 | Tank1*0.85 Thunder2*1.5:0.6 Thud:0.9",
		Hit = "Thunder2*1.1 Blast3:0.7",
	},
	Flak_Astral = { Fire = "Artillery*1.1 Tank2*0.85 | Artillery Tank3*0.85", Hit = "Quake*1.5:0.7 Blast3" },
	Flak_Ethereal = { Fire = "Mortar2*0.8 Ghost*0.7:0.5 | Mortar1*0.8 Hiss*0.7:0.4", Hit = "Blast2*0.8 Water*0.8:0.5" },
	Flak_Infinite = {
		Fire = "Tank1*0.75 Arc2:0.5 Thud:0.9 | Tank3*0.75 Arc1:0.5 Thud:0.9",
		Hit = "Thunder1 BigBoom:0.7",
	},

	-- Drones
	Drone_Common = { Fire = "Pop2:0.6 Servo:0.4 | Pop1:0.6", Hit = "Thunk2:0.6" },
	Drone_Uncommon = { Fire = "Pistol*1.1:0.8 | Pistol*1.16:0.8", Hit = "Ricochet1:0.6" },
	Drone_Rare = { Fire = "Assault1*1.12:0.8 | Assault2*1.12:0.8", Hit = "Ricochet2:0.6 | Ricochet3:0.6" },
	Drone_Epic = { Fire = "Rifle2*1.1 Hiss*1.5:0.3 | Rifle2*1.16", Hit = "Thunk1 Ricochet1:0.5" },
	Drone_Legendary = {
		Fire = "Nail1 Wing1:0.6 Rifle3:0.6 | Nail3 Wing2:0.6 Rifle3*1.06:0.6",
		Hit = "Thunk1 Ricochet3:0.4",
	},
	Drone_Mythic = { Fire = "Plasma3 Pistol:0.5 | Plasma2*1.2 Pistol*1.05:0.5", Hit = "Zap3:0.7" },
	Drone_Exotic = { Fire = "Bamboo Nail2:0.7 | Bamboo*1.1 Nail3:0.7", Hit = "Bamboo*0.8 Thunk2:0.6" },
	Drone_Chromatic = { Fire = "Assault2*1.2:0.6 Glass2:0.4 | Assault1*1.2:0.6 Glass2*1.1:0.4", Hit = "Glass1*1.2:0.6" },
	Drone_DarkMatter = { Fire = "Whomp Wing2*0.7:0.6 | Whomp*0.9 Wing1*0.7:0.6", Hit = "Deep2*1.3:0.6" },
	Drone_Godly = { Fire = "Rifle1 Sword:0.4 | Rifle3 Sword*0.9:0.4", Hit = "Mortar3:0.6" },
	Drone_Astral = { Fire = "Rifle2*0.9 Plasma3:0.5 | Rifle2*0.86 Plasma3*0.9:0.5", Hit = "Fireball4:0.7" },
	Drone_Ethereal = { Fire = "Sword*0.8:0.7 Ghost:0.4 | Whoosh Hiss*1.2:0.4", Hit = "Sword Thunk1:0.6" },
	Drone_Infinite = { Fire = "Tank4*1.3:0.8 Fireball3:0.5 | Tank1*1.3:0.8 Fireball3*0.9:0.5", Hit = "Mortar2:0.7" },

	-- Point defense
	PointDefense_Common = { Fire = "Shotgun1 Thud*1.6:0.4 | Shotgun1*0.94 Thud*1.6:0.4", Hit = "Ricochet1 Anvil:0.6" },
	PointDefense_Uncommon = {
		Fire = "Launcher Fireball4*1.2:0.7 | Launcher*0.93 Fireball4*1.1:0.7",
		Hit = "Fireball2:0.8",
	},
	PointDefense_Rare = {
		Fire = "Mini3 Mini1:0.6 Thud*1.6:0.4 | Mini1 Mini4:0.6 Thud*1.6:0.4 | Mini2 Mini3:0.6 Thud*1.6:0.4",
		Hit = "Mortar3*1.3:0.6 Ricochet2:0.5",
	},
	PointDefense_Epic = { Fire = "Shotgun2 Anvil:0.7 | Shotgun2*0.94 Anvil*0.9:0.7", Hit = "Hull*1.6:0.6" },
	PointDefense_Legendary = {
		Fire = "Tank2*1.4:0.8 Zap3:0.5 Thud*1.2:0.8 | Tank1*1.4:0.8 Zap2:0.5 Thud*1.2:0.8",
		Hit = "Zap4 Mortar3:0.6",
	},
	PointDefense_Mythic = { Fire = "Plasma1 Arc1:0.5 | Plasma2 Arc1*1.1:0.5", Hit = "Arc1:0.7 Fireball4:0.5" },
	PointDefense_Exotic = { Fire = "Shotgun1*0.9 Bamboo:0.7 | Shotgun1*0.86 Bamboo*0.9:0.7", Hit = "Hull*1.8:0.5" },
	PointDefense_Chromatic = {
		Fire = "Assault1*0.9 Glass1:0.4 | Assault2*0.9 Glass1*1.1:0.4",
		Hit = "Glass1 Mortar3:0.5",
	},
	PointDefense_DarkMatter = {
		Fire = "Whomp*0.8 Glass1*0.6:0.5 | Whomp*0.74 Glass1*0.55:0.5",
		Hit = "Deep2:0.7 Glass1:0.4",
	},
	PointDefense_Godly = { Fire = "Retort*1.1 Bell*1.4:0.3 | Retort*1.05 Bell*1.5:0.3", Hit = "Hull:0.6 Bell:0.3" },
	PointDefense_Astral = {
		Fire = "Rifle2*0.8 Rocket1*1.4:0.5 | Rifle2*0.76 Rocket5*1.4:0.5",
		Hit = "Fireball2 Mortar1:0.5",
	},
	PointDefense_Ethereal = {
		Fire = "Shotgun2*0.75 Ghost*0.7:0.5 | Shotgun2*0.7 DarkBell*1.4:0.3",
		Hit = "Hiss*0.7:0.6 Mortar3*0.8:0.5",
	},
	PointDefense_Infinite = {
		Fire = "Tank3*1.1:0.8 Arc1*0.8:0.5 Thud*1.2:0.8 | Tank4*1.1:0.8 Arc1*0.7:0.5 Thud*1.2:0.8",
		Hit = "Blast2 Zap4:0.5",
	},
}

return {
	Clips = Clips,
	ById = ById,

	-- Planes blowing up: a hard crack, a deep body, then burning wreckage.
	Explosions = {
		Enemy = "Blast1 Crash1:0.7 Fireball1:0.7@0.05 | Blast3 Crash2:0.6 Fireball2:0.7@0.04 | Blast2*0.9 Deep2:0.7 Crash1*0.9:0.7",
		Player = "BigBoom Blast3 Crash2@0.06 Wreck1:0.8@0.35 Flames:0.6@0.5 Quake*0.9:0.7@0.1",
	} :: { [string]: string },
	ExplosionVolume = { Enemy = 0.85, Player = 1 } :: { [string]: number },

	Level = 0.7, -- the loudness every clip is brought to before the volumes below
	Volume = 0.55,
	IdleGunVolume = 0.35, -- guns firing with no enemy in reach
	PartVolume = { Fire = 1, Hit = 0.6, Start = 0.8, Loop = 0.45, Stop = 0.6 } :: { [string]: number },
	MaxVoices = 5, -- copies of one recording at once; the oldest is cut for a new one
	HitGap = 0.14, -- seconds between two hit sounds of one weapon
	PitchSpread = 0.03,
	Fade = 0.05, -- seconds a clip fades out at its cut
	LoopFade = 0.3, -- seconds a hum crosses into its next round
	Hearing = { Full = 140, Gone = 1100 }, -- studs: full volume within, silent beyond
	ExplosionHearing = { Full = 450, Gone = 2600 },
}
