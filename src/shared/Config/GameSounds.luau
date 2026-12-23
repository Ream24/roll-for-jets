--!strict
-- Every sound that isn't a weapon (task 81): takeoff, engine and wind, enemies, the lock-on and the roll.
-- All real recordings from Pro Sound Effects on the Creator Store. Clips and cue texts are written as
-- in Config/SupportSounds, and cues may use its clips too; client/Supports/Sounds plays them.
--
-- Sounds that repeat a lot (reel ticks, the lock, enemy guns) are kept quiet on purpose.

export type Hearing = { Full: number, Gone: number }
export type Cue = {
	Text: string,
	Volume: number,
	Hearing: Hearing,
	Gap: number?, -- at most one per this many seconds
	Voices: number?, -- copies loaded ahead, for cues that overlap themselves
}

local Pad: Hearing = { Full = 35, Gone = 130 } -- a hangar's own sounds stay in and around it
local Sky: Hearing = { Full = 260, Gone = 1300 }

local GameSounds = {
	-- { asset, start, stop, loudness, fade out seconds }
	Clips = {
		-- Takeoff: a turbine winding up into a blast, the burner lighting, a long climbing roar
		Turbine = { 9125772427, 3.7, 8.3, 0.55, 1.2 },
		Burner = { 9114431341, 0.2, 1.9, 0.77, 0.8 },
		Climb = { 9113044263, 2.5, 7.6, 0.2, 1.2 },
		GearUp = { 9114854551, 0.2, 1.6, 0.77, 0.2 },
		-- Aircraft passing close, cut so each is loudest about 0.7 s in
		JetPass1 = { 9113064554, 1.4, 3.4, 0.33, 0.5 },
		JetPass2 = { 9113065502, 0.85, 2.6, 0.1, 0.5 },
		JetPass3 = { 9117255282, 0.25, 1.7, 0.7, 0.5 },
		PropPass1 = { 9113226831, 1.4, 4, 0.2, 0.8 },
		PropPass2 = { 9113226821, 1.3, 4, 0.13, 0.8 },
		Whistle = { 9114447096, 1.2, 2.9, 0.4, 0.5 },
		-- The lock: one short, soft cockpit tone
		Tone = { 9117060349, 0.02, 0.11, 0.13, 0.04 },
		-- The lever and the reel
		LeverPull = { 9116259834, 0.01, 0.35, 0.51 },
		LeverCrank = { 9125626281, 0.26, 1, 0.22, 0.2 },
		LeverStop = { 9116260154, 0.08, 0.4, 0.37 },
		Tick = { 9120658649, 0.02, 0.12, 0.49, 0.03 },
		-- Reveals
		Build = { 9125626856, 2.27, 3.07, 0.57, 0.03 },
		Boom = { 9125484743, 0.01, 1.6, 1.2, 0.8 },
		Crash = { 9113966184, 0.03, 1.5, 0.39, 0.9 },
		Gong = { 9114630316, 0.02, 4, 0.34, 1.8 },
		Sparkle = { 9119447936, 0.6, 2.7, 0.09, 0.6 },
		Glow = { 9116394876, 0.05, 1.8, 0.08, 0.5 },
	} :: { [string]: { number } },

	Cues = {
		Takeoff = { Text = "Turbine Burner:0.7@0.75 Climb:0.7@0.3", Volume = 0.5, Hearing = Sky },
		GearUp = { Text = "GearUp", Volume = 0.14, Hearing = { Full = 80, Gone = 500 } },
		Boost = { Text = "Burner*1.15", Volume = 0.35, Hearing = Sky, Gap = 0.5 },

		FlyBy = { Text = "JetPass1 | JetPass2 | JetPass3", Volume = 0.4, Hearing = Sky, Gap = 0.4, Voices = 2 },
		HeavyFlyBy = { Text = "PropPass1 | PropPass2", Volume = 0.6, Hearing = Sky, Gap = 0.4, Voices = 2 },
		EnemyGun = { Text = "Auto1 | Auto2 | Auto1*0.94", Volume = 0.26, Hearing = Sky, Gap = 0.09, Voices = 3 },
		BombDrop = { Text = "Whistle*0.85", Volume = 0.16, Hearing = Sky, Gap = 0.6 },
		BombBlast = { Text = "Blast2*0.9 Boom:0.5 | Blast3*0.95 Boom:0.5", Volume = 0.45, Hearing = Sky, Gap = 0.12 },
		Lock = { Text = "Tone*0.8", Volume = 0.1, Hearing = Sky, Gap = 0.6 },

		Lever = { Text = "LeverPull:0.6 LeverCrank:0.6@0.05 LeverStop@0.25", Volume = 0.4, Hearing = Pad },
		LeverFast = { Text = "LeverPull*1.2:0.6 LeverStop@0.15", Volume = 0.4, Hearing = Pad },
		Tick = { Text = "Tick", Volume = 0.22, Hearing = Pad, Gap = 0.045, Voices = 4 },
		LastTick = { Text = "Tick*0.85 LeverStop*1.3:0.6", Volume = 0.25, Hearing = Pad },
		Build = { Text = "Build", Volume = 0.35, Hearing = Pad },
	} :: { [string]: Cue },

	-- The reveal, by rarity: a solid clunk for everyday items, then bigger and longer.
	Reveal = {
		Wooden = "LeverStop:0.8 Wood:0.5",
		Common = "LeverStop:0.8 Boom*1.3:0.4",
		Uncommon = "LeverStop:0.8 Boom*1.2:0.5",
		Rare = "Boom*1.1:0.6 Sparkle:0.4",
		Epic = "Boom:0.8 Crash:0.4 Sparkle:0.5",
		Legendary = "Boom Crash:0.6 Sparkle:0.6 Gong*1.2:0.4",
		Mythic = "Boom Crash:0.7 Gong:0.7 Glow:0.4@0.3",
		Exotic = "Boom Crash:0.7 Gong*1.1:0.7 Sparkle:0.6@0.3",
		Chromatic = "Boom Crash*1.1:0.7 Gong*1.2:0.6 Sparkle:0.7@0.2 Glow:0.5@0.6",
		DarkMatter = "Boom*0.75 DarkBell:0.8 Quake:0.5",
		Godly = "Boom Bell:0.7 Gong:0.7 Thunder2:0.6@0.2",
		Astral = "Boom*0.85 Gong*0.85 Glow:0.6@0.3 Sparkle*0.8:0.6@0.6",
		Ethereal = "Boom*0.9:0.8 Gong*1.3:0.6 Ghost*0.8:0.5 Glow:0.7@0.2",
		Infinite = "BigBoom Crash:0.8 Gong*0.8 Thunder1:0.6@0.4 Sparkle:0.6@0.8",
	} :: { [string]: string },
	RevealVolume = 0.5,
	BuildFrom = "Epic", -- a rising sound just before the land, with the pad's charge

	-- Sounds that run the whole flight. Speed is studs per second, Fast is where they are fullest.
	-- Volume and Pitch run from the first value (standing still) to the second (at Fast).
	Beds = {
		Fast = 420,
		Roar = { Asset = 9119414091, Loudness = 0.22, Volume = { 0.1, 0.16 }, Pitch = { 0.85, 1.2 } },
		Rumble = { Asset = 9125970753, Loudness = 0.33, Volume = { 0.09, 0.12 }, Pitch = { 0.9, 1.15 } },
		Wind = { Asset = 9120610374, Loudness = 0.4, Volume = { 0, 0.13 }, Pitch = { 0.8, 1.15 } },
		Boost = 1.4, -- engine volume while boosting
		Glide = 0.12, -- engine volume with an empty tank: mostly wind
		Ease = 4, -- how quickly they follow the plane, per second
		OtherVolume = 2, -- other pilots' engines, heard from where they are
		OtherHearing = { Full = 60, Gone = 700 } :: Hearing,
	},
	FlyByLead = 0.7, -- a pass is started this long before the enemy is closest
	FlyByWithin = 260, -- studs: only enemies that pass this close
}

return GameSounds
