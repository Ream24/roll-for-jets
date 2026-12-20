--!strict
-- The part slots on a plane. Each slot raises one stat.
-- BaseValue is a Common part's stat; other tiers multiply it (see Rarities).
-- WoodenValue is the starter part every player owns from the start. A slot with NoStarter has no
-- wooden part to hand out: it stays empty until you roll one (the Boost, task 48).

export type Slot = {
	Id: string,
	Name: string,
	Stat: string,
	BaseValue: number,
	WoodenValue: number,
	WoodenName: string,
	NoStarter: boolean?,
}

local List: { Slot } = {
	{ Id = "Engine", Name = "Engine", Stat = "Thrust", BaseValue = 12, WoodenValue = 8, WoodenName = "Wooden Prop" },
	{ Id = "Wings", Name = "Wings", Stat = "Handling", BaseValue = 12, WoodenValue = 8, WoodenName = "Wooden Wings" },
	{
		Id = "FuelTank",
		Name = "Fuel Tank",
		Stat = "Fuel",
		BaseValue = 12,
		WoodenValue = 8,
		WoodenName = "Wooden Barrel",
	},
	{ Id = "Hull", Name = "Hull", Stat = "Health", BaseValue = 100, WoodenValue = 60, WoodenName = "Wooden Frame" },
	{ Id = "Weapon", Name = "Weapon", Stat = "Firepower", BaseValue = 10, WoodenValue = 6, WoodenName = "Slingshot" },
	-- A burst of speed on a cooldown, separate from fuel and engine (task 48, #67; numbers in Config/Boost).
	{
		Id = "Boost",
		Name = "Boost",
		Stat = "Boost",
		BaseValue = 10,
		WoodenValue = 0,
		WoodenName = "No Boost",
		NoStarter = true,
	},
}

local ById: { [string]: Slot } = {}
for _, slot in List do
	ById[slot.Id] = slot
end

return {
	List = List,
	ById = ById,
}
