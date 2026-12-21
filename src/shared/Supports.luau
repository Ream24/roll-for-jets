--!strict
-- Every support in the game (Config/Supports × Config/Rarities, plus the starter), their stats, the
-- support roll, and the mount rules. Shared so the server (rolling, combat) and the client (UI,
-- effects) agree on every number.

local Config = script.Parent:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Rarities = require(Config:WaitForChild("Rarities"))

export type Support = {
	Id: string,
	KindId: string,
	RarityId: string?, -- nil for the starter
	Name: string,
	Rollable: boolean,
}

export type Stats = {
	Fire: string,
	Damage: number,
	Rate: number,
	Range: number,
	Cone: number,
	Splash: number,
	Pierce: number,
	Speed: number,
	Turn: number,
}

local List: { Support } = {}
local ById: { [string]: Support } = {}
local ByKindAndRarity: { [string]: { [string]: Support } } = {}

local function add(s: Support)
	assert(ById[s.Id] == nil, "duplicate support id " .. s.Id)
	table.insert(List, s)
	ById[s.Id] = s
end

local starter = SupportsConfig.Starter
for _, kindId in SupportsConfig.Order do
	local kind = SupportsConfig.Kinds[kindId]
	assert(kind, "Config/Supports Order names a missing kind: " .. kindId)
	ByKindAndRarity[kindId] = {}
	if kindId == starter.Kind then
		add({ Id = kindId .. "_Wooden", KindId = kindId, RarityId = nil, Name = starter.Name, Rollable = false })
	end
	for _, tier in Rarities.List do
		local s: Support = {
			Id = kindId .. "_" .. tier.Id,
			KindId = kindId,
			RarityId = tier.Id,
			Name = kind.Names[tier.Order] or (tier.Name .. " " .. kind.Name),
			Rollable = true,
		}
		add(s)
		ByKindAndRarity[kindId][tier.Id] = s
	end
end

local Supports = {
	List = List,
	ById = ById,
	ByKindAndRarity = ByKindAndRarity,
	StarterId = starter.Kind .. "_Wooden",
}

-- A support's numbers before skill tree bonuses (see Config/Supports for the formulas).
function Supports.stats(id: string): Stats?
	local s = ById[id]
	if not s then
		return nil
	end
	local kind = SupportsConfig.Kinds[s.KindId]
	local damage, rate, range = kind.Damage, kind.Rate, kind.Range
	if s.RarityId then
		local tier = Rarities.ById[s.RarityId]
		local steps = tier.Order - 1
		damage *= tier.StatMultiplier
		rate *= 1 + SupportsConfig.RatePerOrder * steps
		range *= 1 + SupportsConfig.RangePerOrder * steps
	else
		damage *= starter.DamageMultiplier
		rate *= starter.RateMultiplier
	end
	return {
		Fire = kind.Fire,
		Damage = damage,
		Rate = rate,
		Range = range,
		Cone = kind.Cone or 10,
		Splash = kind.Splash or 0,
		Pierce = kind.Pierce or 1,
		Speed = kind.Speed or 250,
		Turn = kind.Turn or 3,
	}
end

-- Damage per second, roughly, for UI comparisons (Defense shows its intercepts instead).
function Supports.dps(id: string): number
	local st = Supports.stats(id)
	return if st then st.Damage * st.Rate * st.Pierce else 0
end

-- The kind of a support roll: weighted by Config/Supports Kinds Weight.
function Supports.pickKind(rng: Random): string
	local total = 0
	for _, kindId in SupportsConfig.Order do
		total += SupportsConfig.Kinds[kindId].Weight
	end
	local roll = rng:NextNumber() * total
	for _, kindId in SupportsConfig.Order do
		roll -= SupportsConfig.Kinds[kindId].Weight
		if roll <= 0 then
			return kindId
		end
	end
	return SupportsConfig.Order[#SupportsConfig.Order]
end

-- The share of support rolls that give this kind (0..1), for the Index odds.
function Supports.kindShare(kindId: string): number
	local total = 0
	for _, id in SupportsConfig.Order do
		total += SupportsConfig.Kinds[id].Weight
	end
	local kind = SupportsConfig.Kinds[kindId]
	return if kind and total > 0 then kind.Weight / total else 0
end

-- Whether a mount is open for a player with these skill tree levels.
function Supports.mountOpen(mount: SupportsConfig.Mount, upgrades: { [string]: number }?): boolean
	return mount.Unlock == nil or (upgrades ~= nil and (upgrades[mount.Unlock] or 0) > 0)
end

function Supports.mount(mountId: string): SupportsConfig.Mount?
	for _, m in SupportsConfig.Mounts do
		if m.Id == mountId then
			return m
		end
	end
	return nil
end

-- Rarity order of a support id; the starter is 0.
function Supports.order(id: string?): number
	local s = id and ById[id]
	return if s and s.RarityId then Rarities.ById[s.RarityId].Order else 0
end

return Supports
