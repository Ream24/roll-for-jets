--!strict
-- A level is the number of purchases already made. Round each price once,
-- starting from the base so client previews and server charges stay identical.
export type Upgrade = {
	Id: string,
	Name: string,
	Description: string,
	Effect: string,
	MaxLevel: number,
	PerLevel: number,
	BasePrice: number,
	PriceGrowth: number,
}

local List: { Upgrade } = {
	{
		Id = "FuelEfficiency",
		Name = "Fuel efficiency",
		Description = "Fly longer on each tank.",
		Effect = "fuel time",
		MaxLevel = 10,
		PerLevel = 0.05,
		BasePrice = 50,
		PriceGrowth = 1.6,
	},
	{
		Id = "CoinBonus",
		Name = "Coin bonus",
		Description = "Earn more from distance.",
		Effect = "distance coins",
		MaxLevel = 10,
		PerLevel = 0.10,
		BasePrice = 50,
		PriceGrowth = 1.6,
	},
	{
		Id = "Luck",
		Name = "Luck",
		Description = "Applies to every roll.",
		Effect = "luck",
		MaxLevel = 10,
		PerLevel = 0.05,
		BasePrice = 50,
		PriceGrowth = 1.6,
	},
}

local ById: { [string]: Upgrade } = {}
for _, upgrade in List do
	ById[upgrade.Id] = upgrade
end

local function price(id: string, level: number): number?
	local upgrade = ById[id]
	if not upgrade or level < 0 or level % 1 ~= 0 or level >= upgrade.MaxLevel then
		return nil
	end
	return math.round(upgrade.BasePrice * upgrade.PriceGrowth ^ level)
end

local function multiplier(id: string, level: number): number
	local upgrade = ById[id]
	if not upgrade then
		return 1
	end
	return 1 + upgrade.PerLevel * math.clamp(level, 0, upgrade.MaxLevel)
end

return {
	List = List,
	ById = ById,
	price = price,
	multiplier = multiplier,
}
