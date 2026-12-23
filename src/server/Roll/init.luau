--!strict
-- Server roll system: two levers (task 69). The parts lever rolls a part, from every slot or from the
-- slot the player picked (SetRollCategory, the RollCategory attribute); the supports lever rolls a
-- support (Config/Supports). Each lever has its own cooldown and its own special-roll count (Gold,
-- Rainbow, Ultra: Config/Game Roll.Special), and luck, auto roll and fast spin apply to both. The
-- result is stored through Data and told to the player with RollResult.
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
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local Items = require(Shared:WaitForChild("Items"))
local RollShow = require(Config:WaitForChild("RollShow"))
local Picker = require(script:WaitForChild("Picker"))

local Roll = {}

local rng = Random.new()
local lastRoll: { [Player]: { [string]: number } } = {} -- per lever

-- Rarity order of a part id; wooden starters are 0, so any rolled part beats them.
local function orderOf(partId: string?): number
	local part = partId and Parts.ById[partId]
	if not part or not part.RarityId then
		return 0
	end
	return Rarities.ById[part.RarityId].Order
end

local Data: any = nil

-- A rolled support goes straight onto the plane when Game.Roll.AutoEquipBetter is on: into an
-- empty open mount, else in place of a less rare support of the same kind. Empty mounts are only
-- filled once the player has fitted a support themselves, so a new player still sets up their
-- plane at the build bay (like empty part slots). Returns true if it was fitted.
local function autoMount(player: Player, supportId: string): boolean
	local profile = Data.get(player)
	if not Game.Roll.AutoEquipBetter or not profile then
		return false
	end
	local new = Supports.ById[supportId]
	local started, empty = false, nil
	local weakest: string?, weakestOrder = nil, math.huge
	for _, mount in SupportsConfig.Mounts do
		if not Supports.mountOpen(mount, profile.Upgrades) then
			continue
		end
		local current = profile.Mounts[mount.Id]
		if current == nil or current == "" then
			empty = empty or mount.Id
			continue
		end
		started = true
		local s = Supports.ById[current]
		local order = Supports.order(current)
		if s and s.KindId == new.KindId and order < weakestOrder then
			weakest, weakestOrder = mount.Id, order
		end
	end
	if started and empty then
		return Data.mount(player, empty, supportId)
	elseif weakest and Supports.order(supportId) > weakestOrder then
		return Data.mount(player, weakest, supportId)
	end
	return false
end

-- What the parts lever rolls (task 69): "All", or one slot id the player picked.
function Roll.category(player: Player): string?
	local c = player:GetAttribute("RollCategory")
	return if type(c) == "string" and Slots.ById[c] then c else nil
end

-- One roll for a player, from a hangar lever: "Parts" (default) or "Supports" (task 69). The two
-- levers share the luck, the special rolls (each counts its own pulls), fast spin and auto roll.
-- Checks the cooldown (per lever), picks the item (with the special roll's luck when this roll is
-- one, Config/Game Roll.Special), saves it and tells the client. Returns the result or nil.
function Roll.request(player: Player, lever: string?): { [string]: any }?
	if not Data then
		return nil
	end
	local supports = lever == "Supports"
	local key = if supports then "Supports" else "Parts"
	local now = os.clock()
	local clocks = lastRoll[player] or {}
	lastRoll[player] = clocks
	if now - (clocks[key] or -math.huge) < Game.Roll.CooldownSeconds then
		return nil
	end
	local profile = Data.get(player)
	if not profile then
		return nil
	end
	local count = if supports then profile.SupportRolls else profile.Rolls
	local special = RollShow.special(count + 1, profile.Upgrades)
	local luck = if special then special.Luck else 1
	-- The Luck upgrade (task 15) applies to every roll.
	local upgrades = script.Parent:FindFirstChild("Upgrades")
	if upgrades then
		luck *= (require(upgrades) :: any).multiplier(player, "Luck")
	end
	-- Completed planes claimed in the Index add permanent luck (task 51).
	luck *= 1 + PlaneSets.luckBonus(profile.Planes)
	clocks[key] = now

	-- Admins can force the next rolls' rarity (AdminForceRarity, set by the server from the admin
	-- panel), and in Studio tests can too (DevForceRarity), to check the roll show for each tier.
	local forced = player:GetAttribute("AdminForceRarity")
		or (RunService:IsStudio() and player:GetAttribute("DevForceRarity"))
	local forcedTier = if type(forced) == "string" and Rarities.ById[forced] then forced else nil

	local itemId: string, rarityId: string?
	local equipped = false
	if supports then
		local s = Picker.pickSupport(luck, rng)
		if forcedTier then
			s = Supports.ByKindAndRarity[s.KindId][forcedTier] or s
		end
		itemId, rarityId = s.Id, s.RarityId
		Data.addSupport(player, s.Id)
		Data.incrementRolls(player, "Supports")
		equipped = autoMount(player, s.Id)
	else
		local part = Picker.pickPart(luck, rng, Roll.category(player))
		if forcedTier then
			part = Parts.BySlotAndRarity[part.SlotId][forcedTier] or part
		end
		itemId, rarityId = part.Id, part.RarityId
		Data.addPart(player, part.Id)
		Data.incrementRolls(player)
		local current = profile.Equipped[part.SlotId]
		-- Auto-equip only replaces a fitted part; an empty slot is the player's to fill at the build bay.
		if Game.Roll.AutoEquipBetter and current ~= "" and orderOf(part.Id) > orderOf(current) then
			equipped = Data.equip(player, part.Id)
		end
	end

	local item = Items.get(itemId) :: Items.Item
	local result = {
		ItemId = itemId,
		Lever = key,
		Type = item.Type,
		RarityId = rarityId,
		Kind = if special then special.Id else "Normal",
		Equipped = equipped,
	}
	Remotes.RollResult:FireClient(player, result)
	-- Mythic and up: tell the whole server once the roller's own show has landed, so the shout
	-- never spoils the reveal for them.
	if rarityId and RollShow.is(rarityId, RollShow.ShoutFrom) then
		local fast = player:GetAttribute("FastSpin") == true
		local delay = RollShow.landSeconds(rarityId, fast) + RollShow.cinematicSeconds(rarityId, fast) * 0.5
		task.delay(delay, function()
			Remotes.RollShout:FireAllClients({ UserId = player.UserId, Name = player.DisplayName, ItemId = itemId })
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
	-- The parts lever's category (task 69): "All" or a slot id. The server keeps it on the player;
	-- the lever's sign and the client's category bar read it from there.
	Remotes.SetRollCategory.OnServerEvent:Connect(function(player: Player, category: unknown)
		if category == "All" then
			player:SetAttribute("RollCategory", nil)
		elseif type(category) == "string" and Slots.ById[category] then
			player:SetAttribute("RollCategory", category)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRoll[player] = nil
	end)
end

return Roll
