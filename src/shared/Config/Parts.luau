--!strict
-- Every part in the game, built from Slots × Rarities plus the wooden starters.
-- A part id is "<SlotId>_<RarityId>", for example "Engine_Rare", or "<SlotId>_Wooden".
-- Phase 1: one part per slot per tier (30 rollable parts). Each slot shares one model;
-- tiers differ by material, color and aura.

local Rarities = require(script.Parent.Rarities)
local Slots = require(script.Parent.Slots)

export type Part = {
	Id: string,
	SlotId: string,
	RarityId: string?, -- nil for wooden starters
	Name: string,
	Value: number, -- the slot's stat value this part gives
	Rollable: boolean,
}

-- Names per slot, in rarity order (Common → Mythic).
local NAMES: { [string]: { string } } = {
	Engine = { "Rusty Prop", "Twin Prop", "Turbo Prop", "Jet Turbine", "Afterburner", "Plasma Core" },
	Wings = { "Canvas Wings", "Alloy Wings", "Swept Wings", "Delta Wings", "Variable Sweep", "Phantom Blades" },
	FuelTank = { "Jerry Can", "Drop Tank", "Long Tank", "Aux Cell", "Fusion Cell", "Void Reservoir" },
	Hull = {
		"Plywood Plates",
		"Steel Skin",
		"Titanium Shell",
		"Composite Armor",
		"Reactive Plating",
		"Starforged Hull",
	},
	Weapon = { "Flare Gun", "Machine Gun", "Twin Cannons", "Rotary Cannon", "Rail Gun", "Ion Lance" },
}

local List: { Part } = {}
local ById: { [string]: Part } = {}
local BySlotAndRarity: { [string]: { [string]: Part } } = {}

local function add(part: Part)
	assert(ById[part.Id] == nil, "duplicate part id " .. part.Id)
	table.insert(List, part)
	ById[part.Id] = part
end

for _, slot in Slots.List do
	BySlotAndRarity[slot.Id] = {}
	add({
		Id = slot.Id .. "_Wooden",
		SlotId = slot.Id,
		RarityId = nil,
		Name = slot.WoodenName,
		Value = slot.WoodenValue,
		Rollable = false,
	})
	local names = NAMES[slot.Id]
	assert(names, "no part names for slot " .. slot.Id)
	for _, rarity in Rarities.List do
		local part: Part = {
			Id = slot.Id .. "_" .. rarity.Id,
			SlotId = slot.Id,
			RarityId = rarity.Id,
			Name = names[rarity.Order] or (rarity.Name .. " " .. slot.Name),
			Value = math.round(slot.BaseValue * rarity.StatMultiplier),
			Rollable = true,
		}
		add(part)
		BySlotAndRarity[slot.Id][rarity.Id] = part
	end
end

return {
	List = List,
	ById = ById,
	BySlotAndRarity = BySlotAndRarity,
	WoodenId = function(slotId: string): string
		return slotId .. "_Wooden"
	end,
}
