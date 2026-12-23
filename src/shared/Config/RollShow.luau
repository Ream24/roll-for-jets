--!strict
-- The roll show (task 31): how long each part of a roll takes, by rarity. Server and client both
-- read this: the server waits until the part has landed before it puts the part on the pad, colours
-- the ring and tells the server (so nothing spoils the reveal); the client plays the show.
--
-- Timeline from the lever pull:
--   lever (Lever.Seconds) -> reel spin and slowdown (reel) -> LAND: the part appears -> cinematic
--   (Mythic and up) -> result card holds -> gone.
local Rarities = require(script.Parent:WaitForChild("Rarities"))
local Game = require(script.Parent:WaitForChild("Game"))

local RollShow = {
	Lever = {
		Seconds = 0.4, -- the reel starts this long after the pull
		-- The arm's swing (task 69, client Hangar/Levers): a quick wind-up, an accelerating pull into
		-- the bottom stop, a rebound off it, then a damped spring back up. WindUp + Down should stay
		-- under Seconds, so the arm hits the bottom as the reel starts.
		WindUp = 0.07, -- seconds lifting back before the pull
		WindUpAngle = 6, -- degrees behind upright at the top of the wind-up
		Down = 0.2, -- seconds from the wind-up to the bottom stop
		Angle = 100, -- degrees of travel
		Hold = 0.22, -- seconds bouncing off the stop
		Bounce = 7, -- degrees of the first rebound
		Settle = 1.2, -- longest the spring back up may take
		Spring = 11, -- spring stiffness (radians per second): higher snaps back faster
		Damping = 0.6, -- 0..1: lower overshoots upright more (0.6 is about 10%)
		FastScale = 0.6, -- Fast Spin plays the swing in this share of the time
		CameraKick = 0.35, -- studs the camera dips when you pull
	},
	-- Reel seconds: Common Base, plus PerOrder for each tier above Common.
	Reel = {
		Base = 1.5,
		PerOrder = 0.12,
		Tease = 0.8, -- extra slow-down on the last cards, from TeaseFrom up
		Cards = 26, -- cards that scroll past before the result (more on longer reels)
		FakeOutEvery = 5, -- roughly one card in this many is a rarer near miss
	},
	TeaseFrom = "Epic", -- the reel slows extra and the pad charges
	FlashFrom = "Epic", -- a screen flash and card shake at the land
	CinematicFrom = "Mythic", -- a full cinematic after the land
	ShoutFrom = "Mythic", -- everyone in the server is told
	Cinematic = {
		Base = 2.6, -- seconds for Mythic
		PerOrder = 0.3, -- more for each tier above Mythic (Infinite: 4.4 s)
		Darken = 0.55, -- screen darkness, 0 to 1
		CameraDistance = 16, -- studs from the pad when the camera pulls in
		CameraHeight = 7,
		MaxCameraRange = 70, -- only pull the camera when you're this close to your pad
	},
	Rise = { Normal = 0.6, Cinematic = 2.0 }, -- seconds the part takes to rise out of the pad
	Hold = { Normal = 2.0, Flash = 2.6, Cinematic = 1.8 }, -- result card stays this long after the show
	SkipAfter = 1, -- seconds before a tap can skip
	-- After a part lands (and its cinematic ends), you see it this long before the lever works again,
	-- so a quick second pull never replaces it unseen (Ream). Auto roll waits the same.
	MinView = 1.5,
	-- The reel on the pad (task 42): black silhouettes of parts flash over the pad, slowing down,
	-- then the real part rises. Built by server/Plane/Shadows, played by client Hangar/RollShow.
	Shadow = {
		Color = Color3.fromRGB(8, 8, 12),
		Size = 7, -- studs across for a Common part
		GrowPerOrder = 0.07, -- each tier up is this much bigger (Infinite: 1.84x)
		RareBias = 0.7, -- 0 = shadows as common as real rolls, 1 = every tier equally often
		FirstGap = 0.06, -- seconds between shadows at the start
		LastGap = 0.42, -- and at the end
		Outline = Color3.fromRGB(235, 240, 255), -- the rim light that makes the shape readable
		Tilt = 30, -- degrees each shadow is tipped toward you as it turns, so flat items show their shape
		RimOnTopWithin = 45, -- studs: closer than this, the rim draws over the pad's glass column
	},
	-- The label over the pad when the part lands, seen by everyone near the hangar.
	Label = { MaxDistance = 110, Height = 6 },
	-- Fast spin (task 57): the FAST button. While on, every step of your roll show (reel, rise,
	-- cinematic, result card, the wait before the lever works again) runs this many times faster.
	FastSpin = { Speed = 3 },
}

local function order(id: string): number
	return Rarities.ById[id].Order
end

-- How much to stretch a roll show's times: 1 normally, 1 / FastSpin.Speed with fast spin on.
function RollShow.pace(fast: boolean?): number
	return if fast then 1 / RollShow.FastSpin.Speed else 1
end

function RollShow.reelSeconds(rarityId: string, fast: boolean?): number
	local o = order(rarityId)
	local r = RollShow.Reel
	return (r.Base + r.PerOrder * (o - 1) + (if o >= order(RollShow.TeaseFrom) then r.Tease else 0))
		* RollShow.pace(fast)
end

-- Seconds from the lever pull until the part lands (appears on the pad).
function RollShow.landSeconds(rarityId: string, fast: boolean?): number
	return RollShow.Lever.Seconds + RollShow.reelSeconds(rarityId, fast)
end

function RollShow.cinematicSeconds(rarityId: string, fast: boolean?): number
	local o, from = order(rarityId), order(RollShow.CinematicFrom)
	if o < from then
		return 0
	end
	return (RollShow.Cinematic.Base + RollShow.Cinematic.PerOrder * (o - from)) * RollShow.pace(fast)
end

function RollShow.is(rarityId: string, from: string): boolean
	return order(rarityId) >= order(from)
end

-- Whether special roll `s` is on for a player with these skill tree levels: rows with an Unlock
-- (Rainbow, Ultra; task 56) need that node bought.
function RollShow.unlocked(s: any, upgrades: { [string]: number }?): boolean
	return s.Unlock == nil or (upgrades ~= nil and (upgrades[s.Unlock] or 0) > 0)
end

-- The special roll (Config/Game Roll.Special) that a player's `count`th roll is, or nil. The rarest
-- (largest Every) wins when two line up. Locked kinds are skipped.
function RollShow.special(count: number, upgrades: { [string]: number }?): any
	local best = nil
	for _, s in Game.Roll.Special do
		if
			count > 0
			and count % s.Every == 0
			and RollShow.unlocked(s, upgrades)
			and (best == nil or s.Every > best.Every)
		then
			best = s
		end
	end
	return best
end

-- Rolls left until the next roll of special kind `s`, after `count` rolls (1 = the next one).
function RollShow.untilSpecial(count: number, s: any): number
	return s.Every - (count % s.Every)
end

return RollShow
