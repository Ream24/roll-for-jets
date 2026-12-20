--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local Game = require(Config:WaitForChild("Game"))
local Parts = require(Config:WaitForChild("Parts"))
local Slots = require(Config:WaitForChild("Slots"))

export type Profile = {
	Version: number,
	Coins: number,
	Gems: number, -- skill tree currency (task 52)
	Sapphires: number, -- rare skill tree currency (task 52)
	BestDistance: number,
	Rolls: number,
	Inventory: { [string]: number },
	Equipped: { [string]: string },
	Upgrades: { [string]: number },
	Planes: { [string]: boolean }, -- plane rewards claimed in the Index, by tier id (task 51)
}

local Profiles = {}

function Profiles.validNumber(n: number): boolean
	return type(n) == "number" and n >= 0 and n <= 2 ^ 53 - 1
end

function Profiles.count(n: number): boolean
	return Profiles.validNumber(n) and n % 1 == 0
end

function Profiles.validUpgrade(id: string, level: number): boolean
	return type(id) == "string" and string.match(id, "^[%w_%-]+$") ~= nil and Profiles.count(level)
end

-- Reject malformed records and future versions instead of saving defaults over them.
function Profiles.read(raw: any): Profile?
	local profile: Profile = {
		Version = 1,
		Coins = Game.Economy.StartingCoins,
		Gems = 0,
		Sapphires = 0,
		BestDistance = 0,
		Rolls = 0,
		Inventory = {},
		Equipped = {},
		Upgrades = {},
		Planes = {},
	}
	if raw ~= nil then
		if
			type(raw) ~= "table"
			or raw.Version ~= 1
			or not Profiles.count(raw.Coins)
			or not Profiles.count(raw.Rolls)
			or (raw.Gems ~= nil and not Profiles.count(raw.Gems))
			or (raw.Sapphires ~= nil and not Profiles.count(raw.Sapphires))
			or not Profiles.validNumber(raw.BestDistance)
			or type(raw.Inventory) ~= "table"
			or type(raw.Equipped) ~= "table"
			or (raw.Upgrades ~= nil and type(raw.Upgrades) ~= "table")
			or (raw.Planes ~= nil and type(raw.Planes) ~= "table")
		then
			return nil
		end
		profile.Coins = raw.Coins
		profile.Rolls = raw.Rolls
		profile.Gems = raw.Gems or 0
		profile.Sapphires = raw.Sapphires or 0
		profile.BestDistance = raw.BestDistance
		for id, level in raw.Upgrades or {} do
			if not Profiles.validUpgrade(id, level) then
				return nil
			end
			profile.Upgrades[id] = level
		end
		for tier, claimed in raw.Planes or {} do
			if type(tier) ~= "string" or type(claimed) ~= "boolean" then
				return nil
			end
			profile.Planes[tier] = claimed or nil
		end
		for id, count in raw.Inventory do
			if type(id) ~= "string" or not Profiles.count(count) then
				return nil
			end
			profile.Inventory[id] = count
		end
	end
	-- Building from scratch (Config/Build): an empty slot is stored as Build.Empty. Brand-new
	-- players start with an empty frame; their wooden parts wait in the inventory.
	local startEmpty = raw == nil and Build.NewPlayersStartEmpty
	for _, slot in Slots.List do
		local starter = Parts.WoodenId(slot.Id)
		local id = raw and raw.Equipped[slot.Id]
		local part = type(id) == "string" and Parts.ById[id]
		local owned = part and part.SlotId == slot.Id and (profile.Inventory[id] or 0) > 0
		if slot.NoStarter then
			-- No wooden part to hand out (the Boost): empty until you fit one you rolled.
			profile.Inventory[starter] = nil
			profile.Equipped[slot.Id] = if owned and id ~= starter then id else Build.Empty
			continue
		end
		profile.Inventory[starter] = 1
		profile.Equipped[slot.Id] = if startEmpty or id == Build.Empty then Build.Empty elseif owned then id else starter
	end
	return profile
end

function Profiles.snapshot(profile: Profile): Profile
	local copy = table.clone(profile)
	copy.Inventory = table.freeze(table.clone(profile.Inventory))
	copy.Equipped = table.freeze(table.clone(profile.Equipped))
	copy.Upgrades = table.freeze(table.clone(profile.Upgrades))
	copy.Planes = table.freeze(table.clone(profile.Planes))
	return table.freeze(copy)
end

return Profiles
