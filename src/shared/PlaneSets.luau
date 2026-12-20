--!strict
-- Plane sets for the Index's Planes tab (task 51): a tier's plane is complete when you own that
-- tier's part in every slot (Engine_Epic, Wings_Epic, ...). Completing one pays a one-time reward
-- (Config/Index PlaneRewards), claimed in the Index: coins plus a permanent roll-luck bonus.
-- Shared so the client shows exactly what the server checks.
-- New tiers and slots join automatically; a tier without a reward row gets one from the formula.

local Config = script.Parent:WaitForChild("Config")
local IndexConfig = require(Config:WaitForChild("Index")) :: any
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))

local PlaneSets = {}

export type Reward = { Coins: number, Luck: number }

-- How many of a tier's parts you own, out of how many, and which slots are still missing.
function PlaneSets.progress(inventory: { [string]: number }, rarityId: string): (number, number, { string })
	local got, missing = 0, {}
	for _, slot in Slots.List do
		local part = Parts.BySlotAndRarity[slot.Id] and Parts.BySlotAndRarity[slot.Id][rarityId]
		if part and (inventory[part.Id] or 0) > 0 then
			got += 1
		else
			table.insert(missing, slot.Id)
		end
	end
	return got, #Slots.List, missing
end

function PlaneSets.complete(inventory: { [string]: number }, rarityId: string): boolean
	local got, total = PlaneSets.progress(inventory, rarityId)
	return got == total
end

-- The reward for completing a tier's plane: its row in Config/Index, else the formula.
function PlaneSets.reward(rarityId: string): Reward
	local row = IndexConfig.PlaneRewards[rarityId]
	if row then
		return { Coins = row.Coins, Luck = row.Luck or 0 }
	end
	local tier = Rarities.ById[rarityId]
	local order = if tier then tier.Order else 1
	local f = IndexConfig.PlaneRewardFormula
	return {
		Coins = math.round(f.Coins * f.CoinsGrowth ^ (order - 1)),
		Luck = math.max(0, f.LuckPerOrder * (order - f.LuckFromOrder)),
	}
end

-- The total roll-luck bonus from claimed planes, as a fraction (0.25 = +25% luck).
function PlaneSets.luckBonus(claimed: { [string]: boolean }?): number
	local total = 0
	for rarityId, done in claimed or {} do
		if done and Rarities.ById[rarityId] then
			total += PlaneSets.reward(rarityId).Luck
		end
	end
	return total
end

return PlaneSets
