--!strict
-- One lookup for anything a lever can roll: plane parts (Config/Parts) and supports
-- (shared/Supports). The roll show, the reveal, the pad label and the server shout read items
-- through here, so a new rollable category only needs an entry below.

local Config = script.Parent:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(script.Parent:WaitForChild("Supports"))

export type Item = {
	Id: string,
	Name: string,
	RarityId: string?,
	Lever: string, -- "Parts" or "Supports": which lever rolls it
	Type: string, -- slot id or support kind id (shadows are named "<Rarity>_<Type>")
	TypeName: string, -- "Engine", "Missile Pod"
	Rollable: boolean,
}

local Items = {}

local cache: { [string]: Item | false } = {}

function Items.get(id: any): Item?
	if type(id) ~= "string" then
		return nil
	end
	local hit = cache[id]
	if hit ~= nil then
		return hit or nil
	end
	local item: Item? = nil
	local part = Parts.ById[id]
	if part then
		item = {
			Id = id,
			Name = part.Name,
			RarityId = part.RarityId,
			Lever = "Parts",
			Type = part.SlotId,
			TypeName = Slots.ById[part.SlotId].Name,
			Rollable = part.Rollable,
		}
	else
		local s = Supports.ById[id]
		if s then
			item = {
				Id = id,
				Name = s.Name,
				RarityId = s.RarityId,
				Lever = "Supports",
				Type = s.KindId,
				TypeName = SupportsConfig.Kinds[s.KindId].Name,
				Rollable = s.Rollable,
			}
		end
	end
	cache[id] = item or false
	return item
end

return Items
