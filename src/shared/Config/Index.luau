--!strict
-- The Index (task 51): every collectable in the game, one tab per category, discovered ones in
-- color and the rest as black silhouettes. Built from data, so new things show up by themselves:
--   * a new rarity tier (Config/Rarities) or a new slot (Config/Slots) appears with no change here;
--   * a new kind of collectable (auras, trails, pets...) is one more entry in Categories with a new
--     Kind, plus one item source for that Kind in client UI/Index (see Sources there).
-- Order in this list is the order of the tabs.

local Slots = require(script.Parent.Slots)

export type Category = {
	Id: string,
	Name: string, -- tab label and section heading
	Kind: string, -- which item source fills it (client UI/Index Sources)
	SlotId: string?, -- Kind "Part": the slot whose parts it lists
	Icon: string?, -- item id whose preview is the tab's icon
}

-- Plural headings for the part slots; a slot without one uses its own name.
local PLURAL: { [string]: string } = {
	Engine = "Engines",
	FuelTank = "Fuel Tanks",
	Hull = "Hulls",
	Weapon = "Weapons",
	Boost = "Boosts",
}

local Categories: { Category } = {}
for _, slot in Slots.List do
	table.insert(Categories, {
		Id = slot.Id,
		Name = PLURAL[slot.Id] or slot.Name,
		Kind = "Part",
		SlotId = slot.Id,
		Icon = slot.Id .. "_Legendary",
	})
end

return {
	Categories = Categories,
	Columns = 4, -- cards per row (fewer on narrow screens, see client UI/Index/View)
	-- Starter parts are in the Index too (shown first, always found); slots with no starter skip it.
	ShowStarters = true,
	-- Odds above this many are shortened ("1 in 15K", "1 in 50M").
	ShortenFrom = 100000,
}
