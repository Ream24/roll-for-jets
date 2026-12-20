--!strict
-- Every part in the game, built from Slots × Rarities plus the wooden starters.
-- A part id is "<SlotId>_<RarityId>", for example "Engine_Rare", or "<SlotId>_Wooden".
-- One part per slot per tier (78 rollable parts). Each tier has its own plane model (Config/Models.Planes);
-- parts from different tiers mix.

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

-- Names per slot, in rarity order (Common → Infinite).
local NAMES: { [string]: { string } } = {
	Engine = {
		"Rusty Prop",
		"Twin Prop",
		"Turbo Prop",
		"Jet Turbine",
		"Afterburner",
		"Plasma Core",
		"Jade Lobes",
		"Prism Drive",
		"Singularity Core",
		"Halo Turbine",
		"Orbit Engine",
		"Crystal Wake",
		"Eclipse Drive",
	},
	Wings = {
		"Canvas Wings",
		"Alloy Wings",
		"Swept Wings",
		"Delta Wings",
		"Variable Sweep",
		"Phantom Blades",
		"Spine Fan",
		"Spectrum Vanes",
		"Void Claws",
		"Seraph Feathers",
		"Constellation Wings",
		"Wisp Spires",
		"Infinity Crown",
	},
	FuelTank = {
		"Jerry Can",
		"Drop Tank",
		"Long Tank",
		"Aux Cell",
		"Fusion Cell",
		"Void Reservoir",
		"Jade Flask",
		"Prism Cell",
		"Dark Reservoir",
		"Ambrosia Tank",
		"Nebula Cell",
		"Spirit Vessel",
		"Endless Well",
	},
	Hull = {
		"Plywood Plates",
		"Steel Skin",
		"Titanium Shell",
		"Composite Armor",
		"Reactive Plating",
		"Starforged Hull",
		"Jade Carapace",
		"Mirror Shell",
		"Event Horizon",
		"Divine Aegis",
		"Celestial Frame",
		"Phantom Shell",
		"Infinity Hull",
	},
	Weapon = {
		"Flare Gun",
		"Machine Gun",
		"Twin Cannons",
		"Rotary Cannon",
		"Rail Gun",
		"Ion Lance",
		"Thorn Spitter",
		"Spectrum Ray",
		"Graviton Lance",
		"Judgement Bolt",
		"Starfall Array",
		"Phantom Beam",
		"Omega Lance",
	},
	Boost = {
		"Spark Pods",
		"Twin Boosters",
		"Ram Jets",
		"Pulse Jets",
		"Nitro Burners",
		"Nova Boosters",
		"Jade Thrusters",
		"Prism Boosters",
		"Void Thrusters",
		"Seraph Boosters",
		"Comet Boosters",
		"Wraith Boosters",
		"Infinity Boosters",
	},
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
