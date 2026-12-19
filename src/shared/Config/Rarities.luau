--!strict
-- Rarity tiers, from most common to rarest. Odds are "1 in OneIn".
-- To add a rarer tier later, append it to the end of List; nothing else needs to change.
-- Common is the fallback: it has no OneIn of its own and gets whatever chance is left.

export type Rarity = {
	Id: string,
	Name: string,
	Order: number, -- 1 = Common; higher is rarer
	OneIn: number?, -- nil for Common
	StatMultiplier: number,
	Color: Color3,
	Rainbow: boolean?, -- Chromatic: Paint and Glow cycle colors
}

local List: { Rarity } = {
	{ Id = "Common", Name = "Common", Order = 1, OneIn = nil, StatMultiplier = 1.0, Color = Color3.fromHex("#7d8894") },
	{
		Id = "Uncommon",
		Name = "Uncommon",
		Order = 2,
		OneIn = 4,
		StatMultiplier = 1.3,
		Color = Color3.fromHex("#2fae4e"),
	},
	{ Id = "Rare", Name = "Rare", Order = 3, OneIn = 12, StatMultiplier = 1.7, Color = Color3.fromHex("#2f7cf6") },
	{ Id = "Epic", Name = "Epic", Order = 4, OneIn = 60, StatMultiplier = 2.3, Color = Color3.fromHex("#9b44ee") },
	{
		Id = "Legendary",
		Name = "Legendary",
		Order = 5,
		OneIn = 400,
		StatMultiplier = 3.2,
		Color = Color3.fromHex("#e69500"),
	},
	{
		Id = "Mythic",
		Name = "Mythic",
		Order = 6,
		OneIn = 3000,
		StatMultiplier = 4.5,
		Color = Color3.fromHex("#ff3d8b"),
	},
	-- Super-rare tiers (task 35). Odds and multipliers approved by Ream on 2026-12-19.
	-- Flight caps keep the huge stats playable; see Config/Flight.
	{
		Id = "Exotic",
		Name = "Exotic",
		Order = 7,
		OneIn = 15000,
		StatMultiplier = 6.5,
		Color = Color3.fromHex("#19d9b4"),
	},
	{
		Id = "Chromatic",
		Name = "Chromatic",
		Order = 8,
		OneIn = 50000,
		StatMultiplier = 9,
		Color = Color3.fromHex("#ff6ad5"),
		Rainbow = true, -- Paint and Glow cycle through the spectrum (client VFX)
	},
	{
		Id = "DarkMatter",
		Name = "Dark Matter",
		Order = 9,
		OneIn = 200000,
		StatMultiplier = 13,
		Color = Color3.fromHex("#7a2cff"),
	},
	{
		Id = "Godly",
		Name = "Godly",
		Order = 10,
		OneIn = 750000,
		StatMultiplier = 19,
		Color = Color3.fromHex("#ffd23f"),
	},
	{
		Id = "Astral",
		Name = "Astral",
		Order = 11,
		OneIn = 3000000,
		StatMultiplier = 28,
		Color = Color3.fromHex("#3d6bff"),
	},
	{
		Id = "Ethereal",
		Name = "Ethereal",
		Order = 12,
		OneIn = 10000000,
		StatMultiplier = 42,
		Color = Color3.fromHex("#9ff3ff"),
	},
	{
		Id = "Infinite",
		Name = "Infinite",
		Order = 13,
		OneIn = 50000000,
		StatMultiplier = 65,
		Color = Color3.fromHex("#f5f6ff"),
	},
}

local ById: { [string]: Rarity } = {}
for _, rarity in List do
	ById[rarity.Id] = rarity
end

return {
	List = List,
	ById = ById,
}
