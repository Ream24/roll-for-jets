--!strict
-- Pure roll logic: picks a rarity, then a slot (or a support kind), and returns the item. No state,
-- no remotes, so it can be tested on its own.
--
-- Rarity: check the rarest tier first; each tier hits with chance luck / OneIn (capped at 1).
-- If none hit, the result is Common. Both levers use the same rarity odds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Parts = require(Config:WaitForChild("Parts"))
local Supports = require(Shared:WaitForChild("Supports"))

local Picker = {}

function Picker.pickRarity(luck: number, rng: Random): Rarities.Rarity
	local list = Rarities.List
	for i = #list, 2, -1 do
		local oneIn = list[i].OneIn
		if oneIn and rng:NextNumber() < math.min(1, luck / oneIn) then
			return list[i]
		end
	end
	return list[1]
end

-- A part from the parts lever. `slotId` (the lever's category, task 69) limits it to one slot;
-- nil rolls any slot.
function Picker.pickPart(luck: number, rng: Random, slotId: string?): Parts.Part
	local rarity = Picker.pickRarity(luck, rng)
	local slot = if slotId and Slots.ById[slotId]
		then Slots.ById[slotId]
		else Slots.List[rng:NextInteger(1, #Slots.List)]
	return Parts.BySlotAndRarity[slot.Id][rarity.Id]
end

-- A support from the supports lever (task 69): rarity first, then a kind by its Weight.
function Picker.pickSupport(luck: number, rng: Random): Supports.Support
	local rarity = Picker.pickRarity(luck, rng)
	return Supports.ByKindAndRarity[Supports.pickKind(rng)][rarity.Id]
end

return Picker
