--!strict
-- Tuning numbers for rolling and the economy. Flight and enemy numbers get their own files
-- (tasks 6 and 14).

return {
	Roll = {
		CooldownSeconds = 1.5,
		LuckyRollCost = 25, -- coins
		LuckyRollLuck = 2, -- multiplies every chance except Common
	},
	Economy = {
		StartingCoins = 0,
		CoinsPerDistance = 0.1, -- coins per distance unit flown, paid when the run ends
	},
}
