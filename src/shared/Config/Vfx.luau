--!strict
-- Effects pack 3 (tasks 38 and 39). Astra's manifest assets/vfx/vfx.json (mapped by Rojo to
-- Shared.Art.Vfx) says how each effect looks: size, speed, fades, frame rate and which tiers use it.
-- Colours are baked into the textures, so the game draws them white (untinted).
-- The images are uploaded to the group that owns the game (1094505934); images on a personal
-- account won't load in it. After Astra rebuilds a texture, re-upload it and paste the new id here.

local Art = script.Parent.Parent:WaitForChild("Art")
local Manifest = require(Art:WaitForChild("Vfx")) :: any

local Ids: { [string]: number } = {
	AuraCommon = 74632891071682,
	AuraUncommon = 100833404719963,
	AuraRare = 115016989401464,
	AuraEpic = 73353353589854,
	AuraLegendary = 90370829261364,
	AuraMythic = 140363247389596,
	AuraExotic = 137727557228351,
	AuraChromatic = 115757007146957,
	AuraDarkMatter = 77532631543842,
	AuraGodly = 74852381259020,
	AuraAstral = 126321001387596,
	AuraEthereal = 117994695584849,
	AuraInfinite = 108883793147245,
	EngineTrail = 133334899168301,
	StreamProp = 88440456987519,
	NozzleJet = 117029143138177,
	StreamJet = 87298504481530,
	NozzleBurner = 102534114914377,
	StreamBurner = 103437957149539,
	NozzleExotic = 79826412187632,
	StreamExotic = 139802817154072,
	NozzleChromatic = 78368945005889,
	StreamChromatic = 78618744089790,
	NozzleDarkMatter = 112082667454834,
	StreamDarkMatter = 80288691867256,
	NozzleGodly = 99557855875408,
	StreamGodly = 131447340779133,
	NozzleAstral = 107182991232835,
	StreamAstral = 80205912789056,
	NozzleEthereal = 119324958671738,
	StreamEthereal = 77053998046166,
	NozzleInfinite = 133369950425590,
	StreamInfinite = 134186082563944,
	TipRare = 102531918916228,
	TipEpic = 82985388736737,
	TipLegendary = 75873867259025,
	TipMythic = 88711115868693,
	TipExotic = 135772163477338,
	TipChromatic = 87571669091984,
	TipDarkMatter = 104270350279083,
	TipGodly = 103292665371069,
	TipAstral = 84524660636942,
	TipEthereal = 70399879236029,
	TipInfinite = 80209135398088,
	HitSpark = 100595097546417,
	MuzzleFlash = 90044178854862,
	Explosion = 91731585155752,
	CrashSmoke = 117936765609768,
	CoinBurst = 102166301139878,
	DoorSteam = 84328437582129,
	SpeedLines = 121228716534216,
}

export type Sheet = {
	Image: string,
	Kind: string, -- aura, nozzle, engineRibbon, wingRibbon, world (or legacy)
	Size: number, -- sheet width in pixels; 4x4 flipbooks only (frames are Size / 4)
	Fps: number,
	Loop: boolean,
	Studs: number, -- sprite size or ribbon width in studs (speed lines: a fraction of the screen)
	SizeOverLife: { { number } },
	Speed: number, -- studs per second
	Spread: { number }, -- degrees
	Rotation: number, -- degrees per second
	Glow: number, -- LightEmission
	MaxLive: number?, -- particles alive at once (auras and flames)
	Length: number?, -- ribbons: trail length in studs
	TextureLength: number?, -- ribbons: studs per texture repeat
	Transparency: { { number } }?, -- ribbons: fade along the length
	Tiers: { string },
}

local Sheets: { [string]: Sheet } = {}
for name, e in Manifest do
	local id = Ids[name]
	if id then
		Sheets[name] = {
			Image = "rbxassetid://" .. id,
			Kind = e.kind,
			Size = if e.grid[1] == 4 then 1024 else 512,
			Fps = e.fps,
			Loop = e.loop,
			Studs = e.size,
			SizeOverLife = e.sizeOverLife,
			Speed = e.speed,
			Spread = e.spread,
			Rotation = e.rotation,
			Glow = e.LightEmission,
			MaxLive = e.maxLive,
			Length = e.length,
			TextureLength = e.textureLength,
			Transparency = e.transparency,
			Tiers = e.tiers,
		}
	end
end
-- Pack 1 (task 12): the roll burst, a white sheet tinted to the rarity. Astra's roll set replaces it.
Sheets.RollBurst = {
	Image = "rbxassetid://99710454525729",
	Kind = "legacy",
	Size = 1024,
	Fps = 16 / 0.6,
	Loop = false,
	Studs = 1,
	SizeOverLife = { { 0, 1 }, { 1, 1 } },
	Speed = 0,
	Spread = { 0, 0 },
	Rotation = 0,
	Glow = 1,
	Tiers = {},
}

-- Which effect each tier uses, by kind: ByTier.nozzle.Godly == "NozzleGodly". Wooden is the starter engine.
local ByTier: { [string]: { [string]: string } } = {}
for name, sheet in Sheets do
	local kind = ByTier[sheet.Kind] or {}
	ByTier[sheet.Kind] = kind
	for _, tier in sheet.Tiers do
		kind[tier] = name
	end
end

return {
	Sheets = Sheets,
	ByTier = ByTier,

	Reveal = {
		-- Both are drawn behind the result card, sized as a multiple of the card's width.
		AuraScale = 1.25, -- every rarity loops its aura while the card is up
		BurstScale = 1.7, -- the burst plays once as the card lands
		BurstMinRarity = 3, -- Rarities Order: Rare and up get the burst
	},

	-- One-shot effects in the world. Size and motion come from the manifest; Scale multiplies the
	-- size, Lifetime overrides the default (the sheet's 16 frames at its fps).
	Bursts = {
		HitSpark = { Lifetime = 0.2 },
		MuzzleFlash = { Lifetime = 0.1 },
		Explosion = { Scale = 1 },
		BombBlast = { Sheet = "Explosion", Scale = 1.4 },
		CrashSmoke = { Scale = 1 },
		CoinBurst = { Scale = 1 },
		DoorSteam = { Scale = 1 },
	} :: { [string]: { Sheet: string?, Scale: number?, Lifetime: number? } },
	DoorSteamSpread = 22, -- studs: steam puffs at -spread, 0 and +spread across the doorway

	-- Speed lines over the screen while you fly fast. Studs per second.
	SpeedLines = {
		From = 100, -- starts fading in
		Full = 300, -- fully shown
		Transparency = 0.35, -- at full speed (1 = invisible)
		StreakEvery = 0.12, -- seconds between 3D speed streak rings at full speed (task 49)
	},

	Flight = {
		AuraLifetime = 1.6, -- seconds each aura sprite lives (fading in and out), looping its frames
		AuraTransparency = 0.15, -- at the middle of its life (0 = solid)
		FlameLifetime = 0.5, -- seconds each nozzle flame sprite lives
		-- The engine ribbon's lifetime is its length over the plane's speed, never below this speed,
		-- so it stays the same length at any speed.
		RibbonMinSpeed = 60,
		WingRibbonMinRarity = 3, -- Rarities Order: Rare and up
	},

	-- Right wingtip of each wings tier in the hull's space (Astra's measured table in
	-- assets/vfx/README.md, "Wingtip positions"); the left tip mirrors X. Anchor: on wings that move,
	-- the ribbon rides that piece (the right one; Right becomes Left for the other side).
	WingTips = {
		Rare = { Tip = Vector3.new(8.64, -0.10, 5.08) },
		Epic = { Tip = Vector3.new(9.07, 1.41, -1.48) },
		Legendary = { Tip = Vector3.new(9.74, -0.01, 3.89) },
		Mythic = { Tip = Vector3.new(11.04, 1.76, 6.17) },
		Exotic = { Tip = Vector3.new(11.50, 1.72, 4.51) },
		Chromatic = { Tip = Vector3.new(12.33, 1.77, 6.22) },
		DarkMatter = { Tip = Vector3.new(13.14, 2.29, -6.24) },
		Godly = { Tip = Vector3.new(14.63, 2.82, -0.74), Anchor = "Wings_FeatherRight09" },
		Astral = { Tip = Vector3.new(14.79, 1.00, 2.52) },
		Ethereal = { Tip = Vector3.new(15.64, 1.88, 0.88), Anchor = "Wings_WispRight01" },
		Infinite = { Tip = Vector3.new(16.00, 2.23, -3.81) },
	} :: { [string]: { Tip: Vector3, Anchor: string? } },

	-- Chromatic parts: Paint and Glow cycle through the rainbow.
	Rainbow = { CyclesPerSecond = 0.15, Saturation = 0.6, Value = 1 },
}
