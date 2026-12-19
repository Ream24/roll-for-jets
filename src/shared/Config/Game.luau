--!strict
-- Tuning numbers for rolling and the economy. Flight and enemy numbers get their own files
-- (tasks 6 and 14).

return {
	Roll = {
		CooldownSeconds = 1.5,
		LuckyRollCost = 25, -- coins
		LuckyRollLuck = 2, -- multiplies every chance except Common
		AutoEquipBetter = true, -- fit a rolled part if it is rarer than the one in its slot
	},
	Economy = {
		StartingCoins = 0,
		CoinsPerDistance = 0.1, -- coins per distance unit flown, paid when the run ends
	},
	Leaderboard = {
		-- The OrderedDataStore registered in Creator Hub for the player list's Friends and
		-- Global tabs. Renaming it starts an empty board, so change it only on purpose.
		StoreName = "BestDistance_v1",
		StatName = "Best (m)", -- column in the player list (Here tab)
		MaxMeters = 1000000, -- sanity cap; a score above this is ignored and warned about
		BoardRows = 10,
		BoardRefreshSeconds = 60,
		BoardPagesPerMinute = 5, -- shared by every screen and pilot in this server
		BoardMaxDistance = 150, -- studs
	},
}
