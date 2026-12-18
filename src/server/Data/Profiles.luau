--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local Game = require(Config:WaitForChild("Game"))
local Parts = require(Config:WaitForChild("Parts"))
local Slots = require(Config:WaitForChild("Slots"))

export type Profile = {
	Version: number,
	Coins: number,
	BestDistance: number,
	Rolls: number,
	Inventory: { [string]: number },
	Equipped: { [string]: string },
}

local Profiles = {}

function Profiles.validNumber(n: number): boolean
	return type(n) == "number" and n >= 0 and n <= 2 ^ 53 - 1
end

function Profiles.count(n: number): boolean
	return Profiles.validNumber(n) and n % 1 == 0
end

-- Reject malformed records and future versions instead of saving defaults over them.
function Profiles.read(raw: any): Profile?
	local profile: Profile = {
		Version = 1,
		Coins = Game.Economy.StartingCoins,
		BestDistance = 0,
		Rolls = 0,
		Inventory = {},
		Equipped = {},
	}
	if raw ~= nil then
		if
			type(raw) ~= "table"
			or raw.Version ~= 1
			or not Profiles.count(raw.Coins)
			or not Profiles.count(raw.Rolls)
			or not Profiles.validNumber(raw.BestDistance)
			or type(raw.Inventory) ~= "table"
			or type(raw.Equipped) ~= "table"
		then
			return nil
		end
		profile.Coins = raw.Coins
		profile.Rolls = raw.Rolls
		profile.BestDistance = raw.BestDistance
		for id, count in raw.Inventory do
			if type(id) ~= "string" or not Profiles.count(count) then
				return nil
			end
			profile.Inventory[id] = count
		end
	end
	for _, slot in Slots.List do
		local starter = Parts.WoodenId(slot.Id)
		profile.Inventory[starter] = 1
		local id = raw and raw.Equipped[slot.Id]
		local part = type(id) == "string" and Parts.ById[id]
		profile.Equipped[slot.Id] = if part
				and part.SlotId == slot.Id
				and (profile.Inventory[id] or 0) > 0
			then id
			else starter
	end
	return profile
end

function Profiles.snapshot(profile: Profile): Profile
	local copy = table.clone(profile)
	copy.Inventory = table.freeze(table.clone(profile.Inventory))
	copy.Equipped = table.freeze(table.clone(profile.Equipped))
	return table.freeze(copy)
end

return Profiles
