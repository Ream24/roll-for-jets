--!strict
-- Tuning numbers for rolling and the economy. Flight and enemy numbers get their own files
-- (tasks 6 and 14).

return {
	Roll = {
		CooldownSeconds = 1.5,
		AutoEquipBetter = true, -- fit a rolled part if it is rarer than the one in its slot
		-- Special rolls (task 42): every Nth roll of a player's lifetime count is special. When two
		-- line up on the same roll, the one with the larger Every wins. Add a row for a new kind; the
		-- client reads Name and Color for the pad and the lever counter.
		Special = {
			{ Id = "Gold", Name = "GOLD ROLL", Every = 35, Luck = 5, Color = Color3.fromHex("#FFC83D") },
			-- Unlock: the skill tree node that turns this roll on (task 56); without it the roll is normal.
			{
				Id = "Rainbow",
				Name = "RAINBOW ROLL",
				Every = 50,
				Luck = 12,
				Color = Color3.fromHex("#FF6AD5"),
				Rainbow = true,
				Unlock = "RainbowRoll",
			},
			{
				Id = "Ultra",
				Name = "ULTRA ROLL",
				Every = 75,
				Luck = 30,
				Color = Color3.fromHex("#FF3B3B"),
				Unlock = "UltraRoll",
			},
		},
	},
	Economy = {
		StartingCoins = 0,
		CoinsPerDistance = 0.1, -- coins per distance unit flown, paid when the run ends
	},
	Leaderboard = {
		-- The OrderedDataStore registered in Creator Hub for the player list's Friends and
		-- Global tabs. Renaming it starts an empty board, so change it only on purpose.
		StoreName = "BestDistance_v1",
		StatName = "Best (studs)", -- column in the player list (Here tab), in studs (shared/Units)
		MaxMeters = 1000000, -- sanity cap; a score above this is ignored and warned about
		BoardRows = 10,
		BoardRefreshSeconds = 60,
		BoardPagesPerMinute = 5, -- shared by every screen and pilot in this server
		BoardMaxDistance = 150, -- studs
	},
}
