--!strict
-- The Boost part (task 48, #67). Ream: "boost is separate from the fuel or engine, its got no limit
-- but a cooldown." Press it while flying for a burst of speed; it never uses fuel and works while
-- gliding. A rarer boost pushes harder, lasts longer and recharges sooner. The part's stat (Config/Slots
-- BaseValue × the rarity's multiplier: Common 10 … Infinite 650) drives all three.

local Boost = {
	-- Speed while boosting = the plane's speed × (1 + bonus), and never above SpeedMax.
	-- bonus = BaseBonus + stat × BonusPerPoint, bent toward BonusMax past BonusSoft (Flight.soften).
	BaseBonus = 0.3,
	BonusPerPoint = 0.01, -- Common +40%, Mythic +75%, Godly +220% before the bend
	BonusSoft = 0.8,
	BonusMax = 1.5,
	SpeedMax = 700, -- studs per second; normal flight tops out at Flight.SpeedMax (450)

	-- How long one boost lasts, in seconds.
	BaseSeconds = 1.6,
	SecondsPerPoint = 0.004,
	SecondsMax = 3,

	-- Seconds from the start of one boost until the next is ready.
	BaseCooldown = 12,
	CooldownPerPoint = 0.025,
	CooldownMin = 4,

	-- Input (Input Action System): key, gamepad button, and an on-screen button for touch.
	Key = Enum.KeyCode.E,
	GamepadButton = Enum.KeyCode.ButtonX,
}

export type Burst = { bonus: number, seconds: number, cooldown: number }

-- The burst a boost with this stat gives (stat 0 = no boost fitted).
function Boost.burst(stat: number): Burst
	local raw = Boost.BaseBonus + stat * Boost.BonusPerPoint
	local bonus = raw
	if raw > Boost.BonusSoft then
		local room = Boost.BonusMax - Boost.BonusSoft
		bonus = Boost.BonusSoft + room * (1 - math.exp(-(raw - Boost.BonusSoft) / room))
	end
	return {
		bonus = bonus,
		seconds = math.min(Boost.SecondsMax, Boost.BaseSeconds + stat * Boost.SecondsPerPoint),
		cooldown = math.max(Boost.CooldownMin, Boost.BaseCooldown - stat * Boost.CooldownPerPoint),
	}
end

return Boost
