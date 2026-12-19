--!strict
-- Effects (tasks 13 and 32): Astra's flipbook sheets from assets/vfx/flipbooks (tasks 12 and 30), uploaded to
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
	-- Pack 1 (task 12): only the roll burst is still in use.
	RollBurst = { Image = "rbxassetid://99710454525729", Size = 1024, Fps = 16 / 0.6, Loop = false },
	-- Pack 2 (task 30, assets/vfx/README.md upload map).
	AuraCommon = { Image = "rbxassetid://140257268122933", Size = 512, Fps = 8, Loop = true },
	AuraUncommon = { Image = "rbxassetid://82501048427354", Size = 512, Fps = 10, Loop = true },
	AuraRare = { Image = "rbxassetid://85800226861514", Size = 512, Fps = 12, Loop = true },
	AuraEpic = { Image = "rbxassetid://138207514800549", Size = 512, Fps = 14, Loop = true },
	AuraLegendary = { Image = "rbxassetid://128262263806018", Size = 1024, Fps = 16, Loop = true },
	AuraMythic = { Image = "rbxassetid://93361337169711", Size = 1024, Fps = 16, Loop = true },
	EngineTrail = { Image = "rbxassetid://124643030158051", Size = 1024, Fps = 24, Loop = true },
	HitSpark = { Image = "rbxassetid://98280227899792", Size = 512, Fps = 80, Loop = false },
	MuzzleFlash = { Image = "rbxassetid://128502399331147", Size = 512, Fps = 40, Loop = true },
	Explosion = { Image = "rbxassetid://98854222996841", Size = 1024, Fps = 16, Loop = false },
	CrashSmoke = { Image = "rbxassetid://108782949078993", Size = 1024, Fps = 16 / 1.5, Loop = false },
	CoinBurst = { Image = "rbxassetid://101935619665113", Size = 512, Fps = 20, Loop = false },
	DoorSteam = { Image = "rbxassetid://93750750325193", Size = 512, Fps = 20, Loop = false },
	SpeedLines = { Image = "rbxassetid://85184018417015", Size = 1024, Fps = 24, Loop = true },
}

return {
	Sheets = Sheets,

	Reveal = {
		-- Both are drawn behind the result card, sized as a multiple of the card's width.
		AuraScale = 1.25, -- every rarity loops its aura while the card is up
		BurstScale = 1.7, -- the burst plays once as the card lands
		BurstMinRarity = 3, -- Rarities Order: Rare and up get the burst
	},

	-- One-shot effects in the world: size in studs, color, LightEmission (glow), and an optional
	-- lifetime (default: the sheet's 16 frames at its fps).
	Bursts = {
		HitSpark = { Size = 4, Color = Color3.fromRGB(255, 214, 140), Glow = 1 },
		MuzzleFlash = { Size = 2.2, Color = Color3.fromRGB(255, 200, 110), Glow = 1, Lifetime = 0.1 },
		Explosion = { Size = 16, Color = Color3.fromRGB(255, 150, 60), Glow = 0.55 },
		BombBlast = { Sheet = "Explosion", Size = 22, Color = Color3.fromRGB(255, 120, 50), Glow = 0.55 },
		CrashSmoke = { Size = 20, Color = Color3.fromRGB(150, 146, 140), Glow = 0.1 },
		CoinBurst = { Size = 8, Color = Color3.fromRGB(255, 214, 80), Glow = 0.6 },
		DoorSteam = { Size = 16, Color = Color3.fromRGB(225, 232, 240), Glow = 0.1 },
	} :: { [string]: { Sheet: string?, Size: number, Color: Color3, Glow: number, Lifetime: number? } },
	DoorSteamSpread = 22, -- studs: steam puffs at -spread, 0 and +spread across the doorway

	-- Speed lines over the screen while you fly fast. Studs per second.
	SpeedLines = {
		From = 100, -- starts fading in
		Full = 300, -- fully shown
		Transparency = 0.35, -- at full speed (1 = invisible)
		Color = Color3.fromRGB(210, 235, 255),
	},
	Flight = {
		TrailColorWooden = Color3.fromRGB(255, 196, 120), -- exhaust tint for a wooden engine
		TrailRate = 60, -- particles per second
		TrailLifetime = 0.35, -- seconds
		TrailSize = 2.6, -- studs at the nozzle, shrinking to a third
		TrailGlow = 0.3, -- LightEmission: higher is brighter but washes the color toward white
		AuraMinRarity = 3, -- Rarities Order: Rare and up glow in flight
		AuraSize = 11, -- studs
		AuraTransparency = 0.6, -- 0 = solid, 1 = invisible
		AuraGlow = 0.25, -- LightEmission, as for the trail
	},

	-- Floating pieces on the super-rare planes (task 35, Astra's handoff in #55). Keyed by mesh name
	-- (<Slot>_<Material>). Each turns around Pivot (hull-local studs) about Axis: Spin radians per
	-- second, plus a Rock of that many radians swinging at RockSpeed, plus a Bob offset at BobSpeed.
	-- Animated on each client, so it costs no network; skipped with Reduced Motion.
	Floats = {
		Engine_FloatJade = { Pivot = Vector3.new(0, 0, -7.98), Axis = Vector3.zAxis, Spin = 0.7 },
		Engine_FloatChrome = { Pivot = Vector3.new(0, 0, -8.36), Axis = Vector3.zAxis, Rock = 0.45, RockSpeed = 1.6 },
		Engine_FloatCore = {
			Pivot = Vector3.new(0, 0, -7.21),
			Axis = Vector3.yAxis,
			Spin = 1.6,
			Bob = Vector3.new(0, 0.25, 0),
			BobSpeed = 2.2,
		},
		Engine_FloatGold = { Pivot = Vector3.new(0, 0, -8.27), Bob = Vector3.new(0, 0, 0.22), BobSpeed = 1.5 },
		Engine_FloatOrbit = { Pivot = Vector3.new(0, 0, -8.52), Axis = Vector3.zAxis, Spin = 0.45 },
		Engine_FloatPrism = { Pivot = Vector3.new(0, 0, -9.17), Axis = Vector3.zAxis, Spin = 0.9 },
		Engine_FloatEclipse = { Pivot = Vector3.new(0, 0, -9.16), Axis = Vector3.zAxis, Spin = 2.2 },
		Wings_FloatLight = { Pivot = Vector3.new(0, 3.12, 1.84), Bob = Vector3.new(0, 0.4, 0), BobSpeed = 1.1 },
	} :: {
		[string]: {
			Pivot: Vector3,
			Axis: Vector3?,
			Spin: number?,
			Rock: number?,
			RockSpeed: number?,
			Bob: Vector3?,
			BobSpeed: number?,
		},
	},

	-- Chromatic parts: Paint and Glow cycle through the rainbow.
	Rainbow = { CyclesPerSecond = 0.15, Saturation = 0.6, Value = 1 },
}
