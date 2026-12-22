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
	SlotId: string?, -- Kind "Part": the slot whose parts it lists; Kind "Support": every support (task 69)
	Icon: string?, -- item id whose preview is the tab's icon
}

-- Plural headings for the part slots; a slot without one uses its own name.
local PLURAL: { [string]: string } = {
	Engine = "Engines",
	FuelTank = "Fuel Tanks",
	Hull = "Hulls",
	Boost = "Boosts",
}

local Categories: { Category } = {
	-- Every tier's whole plane: parts owned, and the reward for completing it (shared/PlaneSets).
	{ Id = "Planes", Name = "Planes", Kind = "Plane", Icon = "Plane_Legendary" },
}
for _, slot in Slots.List do
	table.insert(Categories, {
		Id = slot.Id,
		Name = PLURAL[slot.Id] or slot.Name,
		Kind = "Part",
		SlotId = slot.Id,
		Icon = slot.Id .. "_Legendary",
	})
end
-- Supports (task 69): every support, grouped by kind, from the supports lever.
table.insert(Categories, { Id = "Supports", Name = "Supports", Kind = "Support", Icon = "Missiles_Legendary" })

return {
	Categories = Categories,
	-- The Supports tab is split into one titled block per kind, in Config/Supports Order.
	KindHeadings = {
		Autocannon = "Autocannons",
		Missiles = "Missiles",
		Laser = "Lasers",
		Flak = "Flak Cannons",
		Drone = "Drones",
		PointDefense = "Point Defense",
	} :: { [string]: string },
	Columns = 4, -- cards per row (fewer on narrow screens, see client UI/Index/View)
	-- Starter parts are in the Index too (shown first, always found); slots with no starter skip it.
	ShowStarters = true,
	-- Odds above this many are shortened ("1 in 15K", "1 in 50M").
	ShortenFrom = 100000,

	-- One-time reward for owning every part of a tier (Planes tab). Coins, plus Luck: a permanent
	-- roll-luck bonus that adds up across claimed planes (0.05 = +5%). First guesses; tune freely.
	PlaneRewards = {
		Common = { Coins = 100, Luck = 0 },
		Uncommon = { Coins = 250, Luck = 0 },
		Rare = { Coins = 600, Luck = 0.02 },
		Epic = { Coins = 1500, Luck = 0.03 },
		Legendary = { Coins = 4000, Luck = 0.05 },
		Mythic = { Coins = 10000, Luck = 0.08 },
		Exotic = { Coins = 25000, Luck = 0.12 },
		Chromatic = { Coins = 60000, Luck = 0.16 },
		DarkMatter = { Coins = 150000, Luck = 0.22 },
		Godly = { Coins = 400000, Luck = 0.3 },
		Astral = { Coins = 1000000, Luck = 0.4 },
		Ethereal = { Coins = 2500000, Luck = 0.55 },
		Infinite = { Coins = 10000000, Luck = 0.75 },
	} :: { [string]: { Coins: number, Luck: number? } },
	-- For a tier added later without a row above.
	PlaneRewardFormula = { Coins = 100, CoinsGrowth = 2.6, LuckPerOrder = 0.05, LuckFromOrder = 2 },
}
