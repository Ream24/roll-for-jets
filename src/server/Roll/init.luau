--!strict
-- Server roll system: handles RequestRoll, checks the cooldown and Lucky Roll cost, picks a part,
-- stores it through the Data module (task 3) and tells the player with RollResult.
-- The client only asks; every result is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Game = require(Config:WaitForChild("Game"))
local HangarsConfig = require(Config:WaitForChild("Hangars"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Parts = require(Config:WaitForChild("Parts"))
local RollShow = require(Config:WaitForChild("RollShow"))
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

local Data: any = nil

-- One roll for a player, from the dock button or a hangar lever. Checks the cooldown and the Lucky
-- Roll cost, picks the part, saves it and tells the client (the reveal). Returns the result or nil.
function Roll.request(player: Player, lucky: boolean): { [string]: any }?
	if not Data then
		return nil
	end
	local now = os.clock()
	if now - (lastRoll[player] or -math.huge) < Game.Roll.CooldownSeconds then
		return nil
	end
	local profile = Data.get(player)
	if not profile then
		return nil
	end
	local luck = 1
	if lucky then
		if not Data.spendCoins(player, Game.Roll.LuckyRollCost) then
			return nil
		end
		luck = Game.Roll.LuckyRollLuck
	end
	-- The Luck upgrade (task 15) applies to every roll, lever or Lucky.
	local upgrades = script.Parent:FindFirstChild("Upgrades")
	if upgrades then
		luck *= (require(upgrades) :: any).multiplier(player, "Luck")
	end
	lastRoll[player] = now

	local part = Picker.pickPart(luck, rng)
	-- Studio only: a tester can force the next rolls' rarity (player attribute DevForceRarity) to
	-- check the roll show for each tier.
	local forced = RunService:IsStudio() and player:GetAttribute("DevForceRarity")
	if type(forced) == "string" and Rarities.ById[forced] then
		part = Parts.BySlotAndRarity[part.SlotId][forced] or part
	end
	Data.addPart(player, part.Id)
	Data.incrementRolls(player)

	local equipped = false
	local current = profile.Equipped[part.SlotId]
	-- Auto-equip only replaces a fitted part; an empty slot is the player's to fill at the build bay.
	if Game.Roll.AutoEquipBetter and current ~= "" and orderOf(part.Id) > orderOf(current) then
		equipped = Data.equip(player, part.Id)
	end

	local result = {
		PartId = part.Id,
		SlotId = part.SlotId,
		RarityId = part.RarityId,
		Lucky = lucky,
		Equipped = equipped,
	}
	Remotes.RollResult:FireClient(player, result)
	-- Mythic and up: tell the whole server once the roller's own show has landed, so the shout
	-- never spoils the reveal for them.
	if part.RarityId and RollShow.is(part.RarityId, RollShow.ShoutFrom) then
		local delay = RollShow.landSeconds(part.RarityId) + RollShow.cinematicSeconds(part.RarityId) * 0.5
		task.delay(delay, function()
			Remotes.RollShout:FireAllClients({ UserId = player.UserId, Name = player.DisplayName, PartId = part.Id })
		end)
	end
	return result
end

function Roll.start()
	local dataModule = script.Parent:FindFirstChild("Data")
	if not dataModule then
		warn("[Roll] Data module (task 3) not found; rolling is off until it exists")
		return
	end
	Data = require(dataModule) :: any

	Remotes.RequestRoll.OnServerEvent:Connect(function(player: Player, lucky: unknown)
		if type(lucky) ~= "boolean" then
			return
		end
		-- Phase 2: rolling happens at your hangar's levers. Only players without a hangar
		-- (more players than hangars) still roll from the dock.
		local hangar = player:GetAttribute("Hangar")
		if not HangarsConfig.DockRollButtons and type(hangar) == "number" and hangar > 0 then
			return
		end
		Roll.request(player, lucky)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRoll[player] = nil
	end)
end

return Roll
