--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioSettings = require(Shared:WaitForChild("Config"):WaitForChild("AudioSettings"))
local Parts = require(Shared:WaitForChild("Config"):WaitForChild("Parts"))
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))
local PlaneSets = require(Shared:WaitForChild("PlaneSets"))
local Supports = require(Shared:WaitForChild("Supports"))
require(Shared:WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local Profiles = require(script.Profiles)
local Store = require(script.Store)

export type Profile = Profiles.Profile
type Session = {
	token: string,
	profile: Profile?,
	inMemory: boolean,
	closing: boolean,
	saving: boolean,
}

local AUTOSAVE_SECONDS = 60
local sessions: { [Player]: Session } = {}
local stopping = false
local changed = Instance.new("BindableEvent")
local Data = { Changed = changed.Event }

-- Outbound only. Roblox serializes the snapshot into a separate client table.
local function publish(player: Player, profile: Profile)
	local snapshot = Profiles.snapshot(profile)
	-- The lifetime roll counts, for the special-roll panel beside each lever (client Hangar/Levers).
	player:SetAttribute("Rolls", profile.Rolls)
	player:SetAttribute("SupportRolls", profile.SupportRolls)
	player:SetAttribute("ManualFire", profile.ManualFire)
	player:SetAttribute("Audio", HttpService:JSONEncode(profile.Audio))
	updated:FireClient(player, snapshot)
	changed:Fire(player, snapshot)
end

function Data.get(player: Player): Profile?
	local session = sessions[player]
	return if session and not session.closing then session.profile else nil
end

function Data.waitFor(player: Player): Profile
	while not stopping and player.Parent == Players do
		local session = sessions[player]
		if session and session.closing then
			break
		end
		local profile = Data.get(player)
		if profile then
			return profile
		end
		task.wait()
	end
	error("Player left or session ended before profile became available")
end

function Data.addPart(player: Player, partId: string)
	local p = Data.get(player)
	local part = type(partId) == "string" and Parts.ById[partId]
	if p and part and part.Rollable then
		local count = (p.Inventory[partId] or 0) + 1
		if Profiles.count(count) then
			p.Inventory[partId] = count
			publish(player, p)
		end
	end
end

function Data.equip(player: Player, partId: string): boolean
	local p = Data.get(player)
	local part = type(partId) == "string" and Parts.ById[partId]
	if not p or not part or (p.Inventory[partId] or 0) < 1 then
		return false
	end
	if p.Equipped[part.SlotId] ~= partId then
		p.Equipped[part.SlotId] = partId
		publish(player, p)
	end
	return true
end

-- Empties a slot (building from scratch, Config/Build). The part stays in the inventory.
function Data.unequip(player: Player, slotId: string): boolean
	local p = Data.get(player)
	if not p or p.Equipped[slotId] == nil then
		return false
	end
	if p.Equipped[slotId] ~= "" then
		p.Equipped[slotId] = ""
		publish(player, p)
	end
	return true
end

-- Admin "Infinite resources" (task 55): the server sets this player attribute; buying then costs
-- nothing. Clients can't set it (their attribute changes never reach the server).
local function free(player: Player): boolean
	return player:GetAttribute("InfiniteResources") == true
end
function Data.addCoins(player: Player, amount: number)
	local p = Data.get(player)
	if p and Profiles.count(amount) and amount > 0 and Profiles.count(p.Coins + amount) then
		p.Coins += amount
		publish(player, p)
	end
end

function Data.spendCoins(player: Player, amount: number): boolean
	local p = Data.get(player)
	if not p or not Profiles.count(amount) or amount <= 0 or (p.Coins < amount and not free(player)) then
		return false
	end
	if not free(player) then
		p.Coins -= amount
	end
	publish(player, p)
	return true
end

function Data.setBestDistance(player: Player, distance: number): boolean
	local p = Data.get(player)
	if not p or not Profiles.validNumber(distance) or distance <= p.BestDistance then
		return false
	end
	p.BestDistance = distance
	publish(player, p)
	return true
end

-- The server shop selects the upgrade and level after checking its config and cost.
function Data.setUpgradeLevel(player: Player, upgradeId: string, level: number)
	local p = Data.get(player)
	if p and Profiles.validUpgrade(upgradeId, level) and p.Upgrades[upgradeId] ~= level then
		p.Upgrades[upgradeId] = level
		publish(player, p)
	end
end

-- The Index's plane reward (task 51): once per tier, only when every part of that tier is owned.
-- Returns the reward paid, or nil.
function Data.claimPlane(player: Player, rarityId: string): PlaneSets.Reward?
	local p = Data.get(player)
	if not p or type(rarityId) ~= "string" or not Rarities.ById[rarityId] or p.Planes[rarityId] then
		return nil
	end
	if not PlaneSets.complete(p.Inventory, rarityId) then
		return nil
	end
	local reward = PlaneSets.reward(rarityId)
	if not Profiles.count(p.Coins + reward.Coins) then
		return nil
	end
	p.Planes[rarityId] = true
	p.Coins += reward.Coins
	publish(player, p)
	return reward
end

-- Skill tree currencies (task 52): "Gems" or "Sapphires".
local CURRENCIES = { Gems = true, Sapphires = true }

function Data.addCurrency(player: Player, currency: string, amount: number)
	local p = Data.get(player) :: any
	if
		p
		and CURRENCIES[currency]
		and Profiles.count(amount)
		and amount > 0
		and Profiles.count(p[currency] + amount)
	then
		p[currency] += amount
		publish(player, p)
	end
end

-- Buys one skill node level: takes the price and sets the level in one step, or does nothing.
function Data.buySkill(player: Player, nodeId: string, currency: string, price: number, level: number): boolean
	local p = Data.get(player) :: any
	if
		not p
		or not CURRENCIES[currency]
		or not Profiles.count(price)
		or (p[currency] < price and not free(player))
		or not Profiles.validUpgrade(nodeId, level)
	then
		return false
	end
	if not free(player) then
		p[currency] -= price
	end
	p.Upgrades[nodeId] = level
	publish(player, p)
	return true
end

-- `lever` is "Parts" (default) or "Supports": each lever counts its own special rolls (task 69).
local function rollField(lever: string?): string
	return if lever == "Supports" then "SupportRolls" else "Rolls"
end

function Data.incrementRolls(player: Player, lever: string?)
	local p = Data.get(player) :: any
	local field = rollField(lever)
	if p and Profiles.count(p[field] + 1) then
		p[field] += 1
		publish(player, p)
	end
end

-- Studio tests only (Admin's DevSetRolls hook): set a lifetime roll count.
function Data.setRolls(player: Player, count: number, lever: string?)
	local p = Data.get(player) :: any
	if p and Profiles.count(count) then
		p[rollField(lever)] = count
		publish(player, p)
	end
end

-- Supports (task 69) -------------------------------------------------------------------------

function Data.addSupport(player: Player, supportId: string)
	local p = Data.get(player)
	local s = type(supportId) == "string" and Supports.ById[supportId]
	if p and s and s.Rollable then
		local count = (p.Supports[supportId] or 0) + 1
		if Profiles.count(count) then
			p.Supports[supportId] = count
			publish(player, p)
		end
	end
end

-- Puts an owned support on a mount ("" empties it). The mount must be open (skill tree), and a
-- support sits on as many mounts as you own copies of it. Returns true on success.
function Data.mount(player: Player, mountId: string, supportId: string): boolean
	local p = Data.get(player)
	local mount = type(mountId) == "string" and Supports.mount(mountId)
	if not p or not mount or not Supports.mountOpen(mount, p.Upgrades) or type(supportId) ~= "string" then
		return false
	end
	if supportId ~= "" then
		if not Supports.ById[supportId] then
			return false
		end
		local elsewhere = 0
		for id, used in p.Mounts do
			if id ~= mountId and used == supportId then
				elsewhere += 1
			end
		end
		if (p.Supports[supportId] or 0) <= elsewhere then
			return false
		end
	end
	if p.Mounts[mountId] ~= supportId then
		p.Mounts[mountId] = supportId
		publish(player, p)
	end
	return true
end

-- Settings (task 77): weapons fire only while the trigger is held.
function Data.setManualFire(player: Player, on: boolean)
	local p = Data.get(player)
	if p and p.ManualFire ~= on then
		p.ManualFire = on
		publish(player, p)
	end
end

-- Settings > Audio (task 83). The client already plays it this way, so nobody needs telling.
function Data.setAudio(player: Player, raw: unknown)
	local p = Data.get(player)
	if p then
		p.Audio = AudioSettings.clean(raw)
		player:SetAttribute("Audio", HttpService:JSONEncode(p.Audio))
	end
end

-- One writer per session. A departure during a load or autosave queues a final
-- snapshot here, so an older write can never race the release.
local function save(player: Player, session: Session)
	local profile = session.profile
	if not profile or session.saving or sessions[player] ~= session then
		return
	end
	session.saving = true
	repeat
		local final = session.closing
		local failure = Store.save(player.UserId, session.token, profile, session.inMemory, final)
		if failure then
			warn("[Data] Save failed for", player.UserId, failure)
		end
		if final or failure == "lock lost" or failure == "invalid record" then
			sessions[player] = nil
			if not session.closing then
				player:Kick("Your data session ended. Please rejoin.")
			end
			return
		end
	until not session.closing
	session.saving = false
end

local function close(player: Player)
	local session = sessions[player]
	if session and not session.closing then
		session.closing = true
		save(player, session)
	end
end

local function join(player: Player)
	if stopping or sessions[player] or player.Parent ~= Players then
		return
	end
	local session: Session = {
		token = HttpService:GenerateGUID(false),
		profile = nil,
		inMemory = false,
		saving = false,
		closing = false,
	}
	sessions[player] = session
	local profile, status = Store.load(player.UserId, session.token)
	if not profile then
		sessions[player] = nil
		warn("[Data] Load failed for", player.UserId, status)
		if not session.closing then
			player:Kick("Could not safely load your progress. Please rejoin shortly.")
		end
		return
	end
	session.profile = profile
	session.inMemory = status == "memory"
	if session.closing or player.Parent ~= Players then
		session.closing = true
		save(player, session)
		return
	end
	publish(player, profile)
	while sessions[player] == session and not session.closing do
		task.wait(AUTOSAVE_SECONDS)
		if not session.closing then
			save(player, session)
		end
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(close)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

game:BindToClose(function()
	stopping = true
	for player in sessions do
		task.spawn(close, player)
	end
	while next(sessions) do
		task.wait()
	end
end)

return Data
