--!strict
-- Pure roll logic: picks a rarity, then a slot, and returns the part. No state, no remotes,
-- so it can be tested on its own.
--
-- Rarity: check the rarest tier first; each tier hits with chance luck / OneIn (capped at 1).
-- If none hit, the result is Common.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Parts = require(Config:WaitForChild("Parts"))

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

function Picker.pickPart(luck: number, rng: Random): Parts.Part
	local rarity = Picker.pickRarity(luck, rng)
	local slot = Slots.List[rng:NextInteger(1, #Slots.List)]
	return Parts.BySlotAndRarity[slot.Id][rarity.Id]
end

return Picker
