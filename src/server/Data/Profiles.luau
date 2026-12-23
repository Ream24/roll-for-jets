--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local AudioSettings = require(Config:WaitForChild("AudioSettings"))
local Build = require(Config:WaitForChild("Build"))
local Game = require(Config:WaitForChild("Game"))
local Parts = require(Config:WaitForChild("Parts"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))

export type Profile = {
	Version: number,
	Coins: number,
	Gems: number, -- skill tree currency (task 52)
	Sapphires: number, -- rare skill tree currency (task 52)
	BestDistance: number,
	Rolls: number, -- lifetime pulls of the parts lever (its special-roll counter)
	SupportRolls: number, -- lifetime pulls of the supports lever (task 69)
	Inventory: { [string]: number },
	Equipped: { [string]: string },
	Supports: { [string]: number }, -- owned supports by id (task 69)
	Mounts: { [string]: string }, -- support id per mount id, "" when empty (task 69)
	Upgrades: { [string]: number },
	Planes: { [string]: boolean }, -- plane rewards claimed in the Index, by tier id (task 51)
	ManualFire: boolean, -- Settings: weapons fire only while the trigger is held (task 77)
	Audio: AudioSettings.Saved, -- Settings > Audio: volumes that differ from 100, mutes, switches (task 83)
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

-- Weapons became supports (task 69). A profile saved before that still holds "Weapon_<Tier>"
-- parts and maybe an equipped Weapon: each one turns into the Autocannon of the same tier, and
-- the equipped one goes on the left mount.
local function migrateWeapons(raw: any, profile: Profile)
	for id, count in profile.Inventory do
		local tier = string.match(id, "^Weapon_(.+)$")
		if tier then
			profile.Inventory[id] = nil
			local support = Supports.ByKindAndRarity.Autocannon[tier]
			if support then
				profile.Supports[support.Id] = (profile.Supports[support.Id] or 0) + count
			end
		end
	end
	local equipped = raw.Equipped and raw.Equipped.Weapon
	local tier = type(equipped) == "string" and string.match(equipped, "^Weapon_(.+)$")
	local left = SupportsConfig.Mounts[1].Id
	if tier and Supports.ByKindAndRarity.Autocannon[tier] then
		profile.Mounts[left] = Supports.ByKindAndRarity.Autocannon[tier].Id
	elseif equipped == "Weapon_Wooden" then
		profile.Mounts[left] = Supports.StarterId
	end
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
		SupportRolls = 0,
		Inventory = {},
		Equipped = {},
		Supports = {},
		Mounts = {},
		Upgrades = {},
		Planes = {},
		ManualFire = false,
		Audio = AudioSettings.clean(nil),
	}
	if raw ~= nil then
		if
			type(raw) ~= "table"
			or raw.Version ~= 1
			or not Profiles.count(raw.Coins)
			or not Profiles.count(raw.Rolls)
			or (raw.SupportRolls ~= nil and not Profiles.count(raw.SupportRolls))
			or (raw.Gems ~= nil and not Profiles.count(raw.Gems))
			or (raw.Sapphires ~= nil and not Profiles.count(raw.Sapphires))
			or not Profiles.validNumber(raw.BestDistance)
			or type(raw.Inventory) ~= "table"
			or type(raw.Equipped) ~= "table"
			or (raw.Supports ~= nil and type(raw.Supports) ~= "table")
			or (raw.Mounts ~= nil and type(raw.Mounts) ~= "table")
			or (raw.Upgrades ~= nil and type(raw.Upgrades) ~= "table")
			or (raw.Planes ~= nil and type(raw.Planes) ~= "table")
		then
			return nil
		end
		profile.Coins = raw.Coins
		profile.Rolls = raw.Rolls
		profile.SupportRolls = raw.SupportRolls or 0
		profile.Gems = raw.Gems or 0
		profile.Sapphires = raw.Sapphires or 0
		profile.BestDistance = raw.BestDistance
		profile.ManualFire = raw.ManualFire == true
		profile.Audio = AudioSettings.clean(raw.Audio) -- bad values fall back to 100, never reject the save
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
		for id, count in raw.Supports or {} do
			if type(id) ~= "string" or not Profiles.count(count) then
				return nil
			end
			profile.Supports[id] = count
		end
		for mountId, id in raw.Mounts or {} do
			if type(mountId) ~= "string" or type(id) ~= "string" then
				return nil
			end
			profile.Mounts[mountId] = id
		end
		if raw.Supports == nil then
			migrateWeapons(raw, profile)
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
	-- Supports: everyone owns the starter. A mount holds an owned support or is empty; the same
	-- support can sit on two mounts only if you own two.
	profile.Supports[Supports.StarterId] = 1
	local used: { [string]: number } = {}
	for _, mount in SupportsConfig.Mounts do
		local id = profile.Mounts[mount.Id]
		local ok = type(id) == "string" and Supports.ById[id] ~= nil and (profile.Supports[id] or 0) > (used[id] or 0)
		if ok then
			used[id :: string] = (used[id :: string] or 0) + 1
		else
			profile.Mounts[mount.Id] = Build.Empty
		end
	end
	for mountId in profile.Mounts do
		if not Supports.mount(mountId) then
			profile.Mounts[mountId] = nil
		end
	end
	return profile
end

function Profiles.snapshot(profile: Profile): Profile
	local copy = table.clone(profile)
	copy.Inventory = table.freeze(table.clone(profile.Inventory))
	copy.Equipped = table.freeze(table.clone(profile.Equipped))
	copy.Supports = table.freeze(table.clone(profile.Supports))
	copy.Mounts = table.freeze(table.clone(profile.Mounts))
	copy.Upgrades = table.freeze(table.clone(profile.Upgrades))
	copy.Planes = table.freeze(table.clone(profile.Planes))
	return table.freeze(copy)
end

return Profiles
