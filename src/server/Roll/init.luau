--!strict
-- Server roll system: handles RequestRoll, checks the cooldown, picks a part (special rolls such as
-- the Gold roll get extra luck), stores it through the Data module (task 3) and tells the player
-- with RollResult.
-- The client only asks; every result is decided here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PlaneSets = require(Shared:WaitForChild("PlaneSets"))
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

-- One roll for a player, from a hangar lever. Checks the cooldown, picks the part (with the special
-- roll's luck when this roll is one, Config/Game Roll.Special), saves it and tells the client.
-- Returns the result or nil.
function Roll.request(player: Player): { [string]: any }?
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
	local special = RollShow.special(profile.Rolls + 1, profile.Upgrades)
	local luck = if special then special.Luck else 1
	-- The Luck upgrade (task 15) applies to every roll.
	local upgrades = script.Parent:FindFirstChild("Upgrades")
	if upgrades then
		luck *= (require(upgrades) :: any).multiplier(player, "Luck")
	end
	-- Completed planes claimed in the Index add permanent luck (task 51).
	luck *= 1 + PlaneSets.luckBonus(profile.Planes)
	lastRoll[player] = now

	local part = Picker.pickPart(luck, rng)
	-- Admins can force the next rolls' rarity (AdminForceRarity, set by the server from the admin
	-- panel), and in Studio tests can too (DevForceRarity), to check the roll show for each tier.
	local forced = player:GetAttribute("AdminForceRarity")
		or (RunService:IsStudio() and player:GetAttribute("DevForceRarity"))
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
		Kind = if special then special.Id else "Normal",
		Equipped = equipped,
	}
	Remotes.RollResult:FireClient(player, result)
	-- Mythic and up: tell the whole server once the roller's own show has landed, so the shout
	-- never spoils the reveal for them.
	if part.RarityId and RollShow.is(part.RarityId, RollShow.ShoutFrom) then
		local fast = player:GetAttribute("FastSpin") == true
		local delay = RollShow.landSeconds(part.RarityId, fast) + RollShow.cinematicSeconds(part.RarityId, fast) * 0.5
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

	Remotes.RequestRoll.OnServerEvent:Connect(function(player: Player)
		-- Phase 2: rolling happens at your hangar's lever. Only players without a hangar (more
		-- players than hangars) still roll from the dock.
		local hangar = player:GetAttribute("Hangar")
		if not HangarsConfig.DockRollButtons and type(hangar) == "number" and hangar > 0 then
			return
		end
		Roll.request(player)
	end)

	-- The AUTO button: the hangar's lever then rolls by itself (server Hangars/Stations).
	Remotes.SetAutoRoll.OnServerEvent:Connect(function(player: Player, on: unknown)
		if type(on) == "boolean" then
			player:SetAttribute("AutoRoll", on)
		end
	end)
	-- The FAST button (task 57): the roll show plays RollShow.FastSpin.Speed times faster.
	Remotes.SetFastSpin.OnServerEvent:Connect(function(player: Player, on: unknown)
		if type(on) == "boolean" then
			player:SetAttribute("FastSpin", on or nil)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRoll[player] = nil
	end)
end

return Roll
