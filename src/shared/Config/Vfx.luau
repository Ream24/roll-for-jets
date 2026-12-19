--!strict
-- Effects (task 13): Astra's flipbook sheets from assets/vfx/flipbooks (task 12), uploaded to
-- the group that owns the game (1094505934); images on a personal account won't load in it.
-- Each sheet is white on transparent, 4x4 frames read left to right from the top left, tinted
-- in game. Re-upload after a rebuild and paste the new ids here.

export type Sheet = {
	Image: string,
	Size: number, -- sheet width and height in pixels (frames are Size / 4)
	Fps: number,
	Loop: boolean,
}

local Sheets: { [string]: Sheet } = {
	RollBurst = { Image = "rbxassetid://99710454525729", Size = 1024, Fps = 16 / 0.6, Loop = false },
	AuraCommon = { Image = "rbxassetid://113608944395421", Size = 512, Fps = 8, Loop = true },
	AuraUncommon = { Image = "rbxassetid://120051717162890", Size = 512, Fps = 10, Loop = true },
	AuraRare = { Image = "rbxassetid://130757590805696", Size = 512, Fps = 12, Loop = true },
	AuraEpic = { Image = "rbxassetid://134050532080874", Size = 512, Fps = 14, Loop = true },
	AuraLegendary = { Image = "rbxassetid://139948522220860", Size = 1024, Fps = 16, Loop = true },
	AuraMythic = { Image = "rbxassetid://132154060434062", Size = 1024, Fps = 16, Loop = true },
	EngineTrail = { Image = "rbxassetid://122864180040822", Size = 1024, Fps = 24, Loop = true },
}

return {
	Sheets = Sheets,

	Reveal = {
		-- Both are drawn behind the result card, sized as a multiple of the card's width.
		AuraScale = 1.25, -- every rarity loops its aura while the card is up
		BurstScale = 1.7, -- the burst plays once as the card lands
		BurstMinRarity = 3, -- Rarities Order: Rare and up get the burst
	},

	Flight = {
		TrailColorWooden = Color3.fromRGB(255, 196, 120), -- exhaust tint for a wooden engine
		TrailRate = 60, -- particles per second
		TrailLifetime = 0.35, -- seconds
		TrailSize = 3.4, -- studs at the nozzle, shrinking to a third
		TrailGlow = 0.45, -- LightEmission: higher is brighter but washes the color toward white
		AuraMinRarity = 3, -- Rarities Order: Rare and up glow in flight
		AuraSize = 11, -- studs
		AuraTransparency = 0.6, -- 0 = solid, 1 = invisible
		AuraGlow = 0.25, -- LightEmission, as for the trail
	},
}
