--!strict
-- Admin tools (server side). Every action is checked here: the client panel only asks.
-- Flags live per player for this server session; nothing is saved.
--
-- Flags:
--   InfiniteFuel: fuel doesn't drain during runs. Such runs still pay coins but never set a
--   best distance, so testing can't spoil the leaderboard.
--   NoDamage: enemies, bullets and bombs don't hurt your plane (crashing into scenery still ends the run).
--   InfiniteResources: buying costs nothing (skill tree, coins); sets the player attribute Data reads.
--
-- Value actions (WalkSpeed, ForceRarity, Give, Skills, Music): see VALUE_ACTIONS below.
--
-- Part actions (EquipPart, EquipSet, GiveAll): see PART_ACTIONS below.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Admins = require(Config:WaitForChild("Admins"))
local Music = require(Config:WaitForChild("Music"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Admin = {}

local FLAGS = { InfiniteFuel = true, NoDamage = true, InfiniteResources = true } -- known flag names
local flags: { [Player]: { [string]: boolean } } = {}

-- The owner and the people in Config/Admins: named admins, who wear the hammer tag.
function Admin.isNamed(player: Player): boolean
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	return table.find(Admins.UserIds, player.UserId) ~= nil
end

function Admin.isAdmin(player: Player): boolean
	-- Only people who can edit the place can playtest it in Studio, so every Studio player is
	-- an admin there. The live game uses the named admins only.
	if game:GetService("RunService"):IsStudio() then
		return true
	end
	return Admin.isNamed(player)
end

-- A hammer tag over a named admin's head, seen by everyone.
local function tag(character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "AdminTag"
	gui.Size = UDim2.fromOffset(110, 30)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(14, 22, 44)
	label.BackgroundTransparency = 0.15
	label.Text = Admins.TagText
	label.TextColor3 = Admins.TagColor
	label.TextScaled = true
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = label
	label.Parent = gui
	gui.Parent = head
end

function Admin.flag(player: Player, name: string): boolean
	local f = flags[player]
	return f ~= nil and f[name] == true
end

local function sendState(player: Player)
	local state: { [string]: any } = table.clone(flags[player] or {})
	state.WalkSpeed = player:GetAttribute("AdminWalkSpeed") or Admins.NormalWalkSpeed
	state.ForceRarity = player:GetAttribute("AdminForceRarity") or "None"
	Remotes.AdminState:FireClient(player, state)
end

-- Part actions: equip any part (owned or not), a whole plane of one tier, or get one of everything.
-- Changes show on your next flight. Parts given here go into your saved inventory like rolled ones.
local function data(): any?
	local m = script.Parent:FindFirstChild("Data")
	return if m then require(m) :: any else nil
end

local function equipPart(player: Player, partId: string)
	local Data = data()
	local part = Parts.ById[partId]
	local profile = Data and Data.get(player)
	if not Data or not part or not profile then
		return
	end
	if part.Rollable and (profile.Inventory[partId] or 0) < 1 then
		Data.addPart(player, partId)
	end
	Data.equip(player, partId)
end

local PART_ACTIONS: { [string]: (Player, string) -> () } = {
	EquipPart = function(player, partId)
		if Parts.ById[partId] then
			equipPart(player, partId)
		end
	end,
	-- "Wooden" or a rarity id: equips that tier in every slot.
	EquipSet = function(player, tier)
		if tier ~= "Wooden" and not Rarities.ById[tier] then
			return
		end
		for _, slot in Slots.List do
			equipPart(player, slot.Id .. "_" .. tier)
		end
	end,
	GiveAll = function(player, _)
		local Data = data()
		local profile = Data and Data.get(player)
		if not profile then
			return
		end
		for _, part in Parts.List do
			if part.Rollable and (profile.Inventory[part.Id] or 0) < 1 then
				Data.addPart(player, part.Id)
			end
		end
		-- Every support too (task 69).
		local Supports = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Supports")) :: any
		for _, s in Supports.List do
			if s.Rollable and (profile.Supports[s.Id] or 0) < 1 then
				Data.addSupport(player, s.Id)
			end
		end
	end,
}

-- Player actions (task 55): walk speed, forced roll rarity, currencies and the skill tree.
local Tree = require(Config:WaitForChild("SkillTree"))

local function applyWalkSpeed(player: Player)
	local speed = player:GetAttribute("AdminWalkSpeed")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and type(speed) == "number" then
		humanoid.WalkSpeed = speed
	end
end

local VALUE_ACTIONS: { [string]: (Player, any) -> () } = {
	WalkSpeed = function(player, speed)
		if type(speed) == "number" and table.find(Admins.WalkSpeeds, speed) then
			player:SetAttribute("AdminWalkSpeed", speed)
			applyWalkSpeed(player)
		end
	end,
	-- A rarity id forces every roll to that tier until turned off ("None").
	ForceRarity = function(player, rarityId)
		if rarityId == "None" then
			player:SetAttribute("AdminForceRarity", nil)
		elseif type(rarityId) == "string" and Rarities.ById[rarityId] then
			player:SetAttribute("AdminForceRarity", rarityId)
		end
	end,
	Give = function(player, currency)
		local Data = data()
		local amount = type(currency) == "string" and Admins.Give[currency]
		if not Data or not amount then
			return
		end
		if currency == "Coins" then
			Data.addCoins(player, amount)
		else
			Data.addCurrency(player, currency, amount)
		end
	end,
	-- The background music for everyone in this server: a track id or "Off" (client/Music).
	Music = function(_player, trackId)
		if trackId == "Off" or (type(trackId) == "string" and Music.ById[trackId]) then
			workspace:SetAttribute("Music", trackId)
		end
	end,
	-- "Max" fills every skill tree node; "Reset" empties the tree (no refund).
	Skills = function(player, mode)
		local Data = data()
		if not Data or (mode ~= "Max" and mode ~= "Reset") then
			return
		end
		for _, node in Tree.Nodes do
			Data.setUpgradeLevel(player, node.Id, if mode == "Max" then node.MaxLevel else 0)
		end
	end,
}

function Admin.start()
	workspace:SetAttribute("Music", Music.Default)
	-- Every character spawns with this speed; anyone who spawned before this line gets it now.
	game:GetService("StarterPlayer").CharacterWalkSpeed = Admins.NormalWalkSpeed
	for _, p in Players:GetPlayers() do
		local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = Admins.NormalWalkSpeed
		end
	end
	-- Studio only: lets tests give and equip parts through the game's own Data module.
	if game:GetService("RunService"):IsStudio() then
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevGive"
		hook.Event:Connect(function(player: Player, partIds: { string })
			local dataModule = script.Parent:FindFirstChild("Data")
			if not dataModule then
				return
			end
			local Data = require(dataModule) :: any
			for _, id in partIds do
				Data.addPart(player, id)
				Data.equip(player, id)
			end
		end)
		hook.Parent = game:GetService("ServerStorage")
		-- Studio only: set a player's lifetime roll count, to test the special rolls (Gold every 35).
		local setRolls = Instance.new("BindableEvent")
		setRolls.Name = "DevSetRolls"
		setRolls.Event:Connect(function(player: Player, count: number, lever: string?)
			local dataModule = script.Parent:FindFirstChild("Data")
			if dataModule then
				(require(dataModule) :: any).setRolls(player, count, lever)
			end
		end)
		setRolls.Parent = game:GetService("ServerStorage")
	end
	local function joined(player: Player)
		if Admin.isAdmin(player) then
			flags[player] = {}
			sendState(player)
			-- Keep the admin walk speed across respawns.
			player.CharacterAdded:Connect(function(character)
				character:WaitForChild("Humanoid", 10)
				applyWalkSpeed(player)
			end)
		end
		if Admin.isNamed(player) then
			player.CharacterAdded:Connect(tag)
			if player.Character then
				task.spawn(tag, player.Character)
			end
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, p in Players:GetPlayers() do
		joined(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		flags[player] = nil
	end)

	Remotes.AdminAction.OnServerEvent:Connect(function(player: Player, name: unknown, value: unknown)
		if not Admin.isAdmin(player) then
			return
		end
		if name == "Refresh" then
			sendState(player)
			return
		end
		local partAction = type(name) == "string" and PART_ACTIONS[name]
		if partAction then
			if type(value) == "string" then
				partAction(player, value)
			end
			return
		end
		local valueAction = type(name) == "string" and VALUE_ACTIONS[name]
		if valueAction then
			valueAction(player, value)
			sendState(player)
			return
		end
		if type(name) ~= "string" or not FLAGS[name] or type(value) ~= "boolean" then
			return
		end
		local f = flags[player] or {}
		flags[player] = f
		f[name] = value
		if name == "InfiniteResources" then
			player:SetAttribute("InfiniteResources", value or nil)
		end
		sendState(player)
	end)
end

return Admin
