--!strict
-- Server roll system: handles RequestRoll, checks the cooldown and Lucky Roll cost, picks a part,
-- stores it through the Data module (task 3) and tells the player with RollResult.
-- The client only asks; every result is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Game = require(Config:WaitForChild("Game"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Parts = require(Config:WaitForChild("Parts"))
local Picker = require(script:WaitForChild("Picker"))

local Roll = {}

local rng = Random.new()
local lastRoll: { [Player]: number } = {}

-- Rarity order of a part id; wooden starters are 0, so any rolled part beats them.
local function orderOf(partId: string?): number
	local part = partId and Parts.ById[partId]
	if not part or not part.RarityId then
		return 0
	end
	return Rarities.ById[part.RarityId].Order
end

function Roll.start()
	local dataModule = script.Parent:FindFirstChild("Data")
	if not dataModule then
		warn("[Roll] Data module (task 3) not found; rolling is off until it exists")
		return
	end
	local Data = require(dataModule) :: any

	Remotes.RequestRoll.OnServerEvent:Connect(function(player: Player, lucky: unknown)
		if type(lucky) ~= "boolean" then
			return
		end
		local now = os.clock()
		if now - (lastRoll[player] or -math.huge) < Game.Roll.CooldownSeconds then
			return
		end
		local profile = Data.get(player)
		if not profile then
			return
		end
		local luck = 1
		if lucky then
			if not Data.spendCoins(player, Game.Roll.LuckyRollCost) then
				return
			end
			luck = Game.Roll.LuckyRollLuck
		end
		luck *= require(script.Parent.Upgrades).multiplier(player, "Luck")
		lastRoll[player] = now

		local part = Picker.pickPart(luck, rng)
		Data.addPart(player, part.Id)
		Data.incrementRolls(player)

		local equipped = false
		if Game.Roll.AutoEquipBetter and orderOf(part.Id) > orderOf(profile.Equipped[part.SlotId]) then
			equipped = Data.equip(player, part.Id)
		end

		Remotes.RollResult:FireClient(player, {
			PartId = part.Id,
			SlotId = part.SlotId,
			RarityId = part.RarityId,
			Lucky = lucky,
			Equipped = equipped,
		})
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRoll[player] = nil
	end)
end

return Roll
