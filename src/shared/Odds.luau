--!strict
-- Base roll odds (no luck), matching server Roll/Picker: the rarest tier is checked first and hits
-- with 1 / OneIn; Common gets what is left. Then one slot is picked evenly. So a tier's real chance
-- is its own 1 / OneIn times the chance every rarer tier missed, and one part's chance is that
-- divided by the number of slots.

local Config = script.Parent:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))

local Odds = {}

local tierChance: { [string]: number } = {}
do
	local missedRarer = 1
	for i = #Rarities.List, 1, -1 do
		local tier = Rarities.List[i]
		local own = if tier.OneIn then 1 / tier.OneIn else 1
		tierChance[tier.Id] = missedRarer * own
		missedRarer *= 1 - own
	end
end

-- The chance one roll gives a tier (0..1).
function Odds.tier(rarityId: string): number
	return tierChance[rarityId] or 0
end

-- The chance one roll gives this exact part: its tier, then its slot.
function Odds.part(rarityId: string): number
	return Odds.tier(rarityId) / #Slots.List
end

-- The chance one supports-lever roll gives this exact support (task 69): its tier, then its kind
-- by weight (Config/Supports).
function Odds.support(rarityId: string, kindId: string): number
	local Supports = require(script.Parent:WaitForChild("Supports")) :: any
	return Odds.tier(rarityId) * Supports.kindShare(kindId)
end

-- "1 in N" as N, rounded.
function Odds.oneIn(chance: number): number
	return if chance > 0 then math.max(1, math.round(1 / chance)) else math.huge
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- "1 in 72", "1 in 2,075", "1 in 15K", "1 in 50M". Numbers from `shortenFrom` up are shortened.
function Odds.label(chance: number, shortenFrom: number?): string
	local n = Odds.oneIn(chance)
	if n == math.huge then
		return "—"
	end
	if n >= (shortenFrom or math.huge) then
		for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
			if n >= unit[1] then
				local v = n / unit[1]
				local text = if v < 10 then (string.gsub(("%.1f"):format(v), "%.0$", "")) else tostring(math.round(v))
				return "1 in " .. text .. unit[2]
			end
		end
	end
	return "1 in " .. commas(n)
end

return Odds
