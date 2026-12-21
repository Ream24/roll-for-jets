--!strict
-- The skill tree at the Upgrades station (task 52). It starts as one node in the middle; buying a
-- node reveals its children, so the tree grows outward as you play.
--
-- Two currencies, both earned by flying (server Run):
--   Gems      every run, from distance and kills. Normal nodes cost gems, more each level.
--   Sapphires rare: a small chance per enemy kill, and one each time your best distance first
--             passes another Economy.SapphireEveryMeters. Special nodes cost exactly 1 sapphire.
--
-- To add a node: one row in Nodes. Parent is the node it hangs off; Angle (degrees, 0 = right,
-- 90 = up) and Length place it relative to its parent. Effect names one of Effects below.
-- A node's level is saved in the profile's Upgrades table under its Id; the first three Ids are
-- the old coin upgrades, so levels bought before the tree carry over.

export type Node = {
	Id: string,
	Name: string,
	Parent: string?, -- nil only for the root
	Angle: number,
	Length: number,
	Effect: string,
	PerLevel: number, -- added to the effect per level (0.05 = +5%)
	MaxLevel: number,
	Cost: number?, -- gems for level 1; nil for sapphire nodes
	Growth: number?, -- cost multiplier per level (default DefaultGrowth)
	Sapphire: boolean?, -- special: costs 1 sapphire, one level
	Icon: string, -- short label on the node, or "part:<PartId>" for a 3D part icon
	Text: string?, -- tooltip line instead of "+N% effect" (unlock nodes)
}

-- What each effect does, for tooltips. Where it applies is noted for programmers.
local Effects: { [string]: { Text: string } } = {
	Thrust = { Text = "thrust" }, -- Run.launch: plane speed
	Handling = { Text = "handling" }, -- Run.launch: turn rate
	Fuel = { Text = "fuel tank size" }, -- Run.launch: fuel stat
	Health = { Text = "plane health" }, -- Run.launch
	Firepower = { Text = "support damage" }, -- Run.launch: every support's damage (task 69)
	FuelEfficiency = { Text = "fuel time" }, -- Run.launch: fuel seconds (old coin upgrade)
	CoinBonus = { Text = "distance coins" }, -- Run.finish (old coin upgrade)
	BountyBonus = { Text = "coins from kills" }, -- Run.finish
	GemBonus = { Text = "gems per run" }, -- Run.finish
	Luck = { Text = "roll luck" }, -- Roll.request (old coin upgrade)
	BoostCooldown = { Text = "boost recharge speed" }, -- Run.launch: shorter boost cooldown
	SapphireChance = { Text = "sapphire drop chance" }, -- Run.finish
	RollMode = { Text = "unlocks a roll mode" }, -- Roll.request: Config/Game Roll.Special rows with this Unlock
	SupportMount = { Text = "opens a support mount" }, -- Data.mount: Config/Supports Mounts with this Unlock (task 69)
}

local Nodes: { Node } = {
	-- Root
	{
		Id = "EngineTuning",
		Name = "Engine Tuning",
		Angle = 0,
		Length = 0,
		Effect = "Thrust",
		PerLevel = 0.03,
		MaxLevel = 5,
		Cost = 5,
		Icon = "part:Engine_Common",
	},

	-- Engine branch (up)
	{
		Id = "TurboIntake",
		Name = "Turbo Intake",
		Parent = "EngineTuning",
		Angle = 90,
		Length = 120,
		Effect = "Thrust",
		PerLevel = 0.03,
		MaxLevel = 5,
		Cost = 25,
		Icon = "part:Engine_Rare",
	},
	{
		Id = "Afterburn",
		Name = "Afterburn",
		Parent = "TurboIntake",
		Angle = 70,
		Length = 105,
		Effect = "Thrust",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 120,
		Icon = "part:Engine_Legendary",
	},
	{
		Id = "SapphireCore",
		Name = "Sapphire Core",
		Parent = "Afterburn",
		Angle = 95,
		Length = 95,
		Effect = "Thrust",
		PerLevel = 0.12,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:Engine_Astral",
	},
	{
		Id = "BoostCoolers",
		Name = "Boost Coolers",
		Parent = "TurboIntake",
		Angle = 125,
		Length = 105,
		Effect = "BoostCooldown",
		PerLevel = 0.05,
		MaxLevel = 5,
		Cost = 60,
		Icon = "part:Boost_Epic",
	},
	{
		Id = "SapphireNozzles",
		Name = "Sapphire Nozzles",
		Parent = "BoostCoolers",
		Angle = 115, -- clear of Sapphire Clover (they overlapped at 150)
		Length = 95,
		Effect = "BoostCooldown",
		PerLevel = 0.2,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:Boost_Godly",
	},

	-- Wings branch (up right)
	{
		Id = "Trim",
		Name = "Wing Trim",
		Parent = "EngineTuning",
		Angle = 30,
		Length = 120,
		Effect = "Handling",
		PerLevel = 0.03,
		MaxLevel = 5,
		Cost = 10,
		Icon = "part:Wings_Uncommon",
	},
	{
		Id = "Flaps",
		Name = "Sharp Flaps",
		Parent = "Trim",
		Angle = 25,
		Length = 105,
		Effect = "Handling",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 70,
		Icon = "part:Wings_Epic",
	},
	{
		Id = "Ailerons",
		Name = "Ace Ailerons",
		Parent = "Flaps",
		Angle = 50,
		Length = 95,
		Effect = "Handling",
		PerLevel = 0.05,
		MaxLevel = 5,
		Cost = 250,
		Icon = "part:Wings_Mythic",
	},

	-- Fuel branch (down right)
	{
		Id = "FuelEfficiency",
		Name = "Fuel Efficiency",
		Parent = "EngineTuning",
		Angle = 330,
		Length = 120,
		Effect = "FuelEfficiency",
		PerLevel = 0.05,
		MaxLevel = 10,
		Cost = 10,
		Growth = 1.35,
		Icon = "part:FuelTank_Common",
	},
	{
		Id = "LongTanks",
		Name = "Long Range Tanks",
		Parent = "FuelEfficiency",
		Angle = 340,
		Length = 105,
		Effect = "Fuel",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 80,
		Icon = "part:FuelTank_Rare",
	},
	{
		Id = "SapphireReserve",
		Name = "Sapphire Reserve",
		Parent = "LongTanks",
		Angle = 305,
		Length = 95,
		Effect = "FuelEfficiency",
		PerLevel = 0.2,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:FuelTank_Ethereal",
	},

	-- Hull branch (down)
	{
		Id = "Rivets",
		Name = "Riveted Plates",
		Parent = "EngineTuning",
		Angle = 270,
		Length = 120,
		Effect = "Health",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 10,
		Icon = "part:Hull_Uncommon",
	},
	{
		Id = "ArmorWeave",
		Name = "Armor Weave",
		Parent = "Rivets",
		Angle = 280,
		Length = 105,
		Effect = "Health",
		PerLevel = 0.05,
		MaxLevel = 5,
		Cost = 70,
		Icon = "part:Hull_Epic",
	},
	{
		Id = "SapphirePlating",
		Name = "Sapphire Plating",
		Parent = "ArmorWeave",
		Angle = 245,
		Length = 95,
		Effect = "Health",
		PerLevel = 0.2,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:Hull_DarkMatter",
	},

	-- Supports branch (down left; weapons became supports, task 69)
	{
		Id = "GunOil",
		Name = "Gun Oil",
		Parent = "EngineTuning",
		Angle = 210,
		Length = 120,
		Effect = "Firepower",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 12,
		Icon = "part:Autocannon_Uncommon",
	},
	{
		Id = "HotRounds",
		Name = "Hot Rounds",
		Parent = "GunOil",
		Angle = 195,
		Length = 105,
		Effect = "Firepower",
		PerLevel = 0.05,
		MaxLevel = 5,
		Cost = 90,
		Icon = "part:Missiles_Legendary",
	},
	{
		Id = "SapphireRounds",
		Name = "Sapphire Rounds",
		Parent = "HotRounds",
		Angle = 165,
		Length = 95,
		Effect = "Firepower",
		PerLevel = 0.2,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:Laser_Chromatic",
	},
	{
		Id = "BountyHunter",
		Name = "Bounty Hunter",
		Parent = "GunOil",
		Angle = 240,
		Length = 105,
		Effect = "BountyBonus",
		PerLevel = 0.1,
		MaxLevel = 5,
		Cost = 50,
		Icon = "KO",
	},

	-- Economy branch (up left)
	{
		Id = "CoinBonus",
		Name = "Coin Bonus",
		Parent = "EngineTuning",
		Angle = 150,
		Length = 120,
		Effect = "CoinBonus",
		PerLevel = 0.1,
		MaxLevel = 10,
		Cost = 10,
		Growth = 1.35,
		Icon = "$",
	},
	{
		Id = "GemMagnet",
		Name = "Gem Magnet",
		Parent = "CoinBonus",
		Angle = 170,
		Length = 105,
		Effect = "GemBonus",
		PerLevel = 0.05,
		MaxLevel = 10,
		Cost = 40,
		Icon = "GEM",
	},
	{
		Id = "SapphireLens",
		Name = "Sapphire Lens",
		Parent = "GemMagnet",
		Angle = 200,
		Length = 95,
		Effect = "GemBonus",
		PerLevel = 0.3,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "GEM",
	},
	{
		Id = "SapphireVault",
		Name = "Sapphire Vault",
		Parent = "GemMagnet",
		Angle = 150,
		Length = 95,
		Effect = "CoinBonus",
		PerLevel = 0.3,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "$$",
	},
	{
		Id = "Luck",
		Name = "Luck",
		Parent = "CoinBonus",
		Angle = 115,
		Length = 105,
		Effect = "Luck",
		PerLevel = 0.05,
		MaxLevel = 10,
		Cost = 30,
		Icon = "LCK",
	},
	{
		Id = "GoldRush",
		Name = "Gold Rush",
		Parent = "Luck",
		Angle = 140,
		Length = 95,
		Effect = "CoinBonus",
		PerLevel = 0.06,
		MaxLevel = 5,
		Cost = 60,
		Icon = "$+",
	},
	{
		Id = "SapphireClover",
		Name = "Sapphire Clover",
		Parent = "Luck",
		Angle = 95,
		Length = 95,
		Effect = "Luck",
		PerLevel = 0.15,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "LCK",
	},
	{
		Id = "SapphireSense",
		Name = "Sapphire Sense",
		Parent = "GoldRush",
		Angle = 165,
		Length = 90,
		Effect = "SapphireChance",
		PerLevel = 0.5,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "SAP",
	},

	-- Roll modes (task 56): special rolls you unlock with sapphires. Rainbow off the luck branch;
	-- Ultra two steps further, behind a pricey gem node, so it comes later.
	{
		Id = "RainbowRoll",
		Name = "Rainbow Roll",
		Parent = "SapphireClover",
		Angle = 120,
		Length = 100,
		Effect = "RollMode",
		PerLevel = 0,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "RBW",
		Text = "Unlocks the Rainbow roll", -- the tooltip adds the numbers from Config/Game
	},
	{
		Id = "LuckyStars",
		Name = "Lucky Stars",
		Parent = "RainbowRoll",
		Angle = 150,
		Length = 100,
		Effect = "Luck",
		PerLevel = 0.04,
		MaxLevel = 5,
		Cost = 400,
		Icon = "LK+",
	},
	{
		Id = "UltraRoll",
		Name = "Ultra Roll",
		Parent = "LuckyStars",
		Angle = 120,
		Length = 100,
		Effect = "RollMode",
		PerLevel = 0,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "ULT",
		Text = "Unlocks the Ultra roll",
	},
	-- Supports (task 69): the third support mount, under the plane's belly.
	{
		Id = "BellyMount",
		Name = "Belly Mount",
		Parent = "SapphireRounds",
		Angle = 185,
		Length = 95,
		Effect = "SupportMount",
		PerLevel = 0,
		MaxLevel = 1,
		Sapphire = true,
		Icon = "part:Flak_Epic",
		Text = "Opens a third support mount, under the belly",
	},
}

local ById: { [string]: Node } = {}
local Children: { [string]: { Node } } = {}
local Root: Node? = nil
for _, node in Nodes do
	assert(ById[node.Id] == nil, "duplicate skill node " .. node.Id)
	assert(Effects[node.Effect], "unknown effect " .. node.Effect)
	ById[node.Id] = node
	if node.Parent then
		Children[node.Parent] = Children[node.Parent] or {}
		table.insert(Children[node.Parent], node)
	else
		Root = node
	end
end

-- Positions in tree units (1 unit = 1 pixel at zoom 1), from the root at (0, 0); +y is down.
local Positions: { [string]: Vector2 } = {}
local function place(node: Node, at: Vector2)
	Positions[node.Id] = at
	for _, child in Children[node.Id] or {} do
		local a = math.rad(child.Angle)
		place(child, at + Vector2.new(math.cos(a), -math.sin(a)) * child.Length)
	end
end
place(Root :: Node, Vector2.zero)

return {
	Nodes = Nodes,
	ById = ById,
	Children = Children,
	Root = (Root :: Node).Id,
	Positions = Positions,
	Effects = Effects,
	DefaultGrowth = 1.45,

	Economy = {
		GemsPerMeters = 40, -- 1 gem per this many meters flown
		GemsPerKill = 1,
		SapphireKillChance = 1 / 120, -- per enemy shot down
		SapphireEveryMeters = 2000, -- 1 sapphire each time your best distance first passes a multiple
	},
}
