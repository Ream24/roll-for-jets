--!strict
-- Task 10: the leaderboard. Best distance shows in Roblox's built-in player list:
-- - Here: each player's `leaderstats` column, set from their saved best.
-- - Friends and Global: read by Roblox from the OrderedDataStore below, once that store is
--   registered and set active in Creator Hub (Experience > Leaderboard). No custom UI needed.
-- The best distance itself is saved by Data (task 3) and only set by Run for unassisted
-- runs, so admin cheats never reach the board. Here we only mirror it.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Game = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Game"))
local Units = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Units"))
local Data = require(script.Parent:WaitForChild("Data"))

local Settings = Game.Leaderboard
local ATTEMPTS = 3
local CLOSE_WAIT_SECONDS = 10
local studio = RunService:IsStudio()

local Leaderboard = {}
local stats: { [Player]: IntValue } = {}
local stored: { [number]: number } = {} -- the best this server knows is in the store, per user
local pending: { [number]: number } = {} -- newest score waiting to be written, per user
local writing = false
local disabled = false
local store: OrderedDataStore? = nil

-- Whole meters, 0 to MaxMeters. Anything else is not a score.
local function toScore(value: any): number?
	if type(value) ~= "number" or value ~= value or value < 0 then
		return nil
	end
	local meters = math.floor(value)
	if meters > Settings.MaxMeters then
		warn("[Leaderboard] Ignored a best distance over the cap:", meters)
		return nil
	end
	return meters
end

local function write(userId: number, meters: number): (boolean, string?)
	local ok, err = pcall(function()
		if not store then
			store = DataStoreService:GetOrderedDataStore(Settings.StoreName)
		end
		-- Keyed by the plain user ID, as the Friends/Global tabs expect. Never lowers a score.
		(store :: OrderedDataStore):UpdateAsync(tostring(userId), function(old: any): number?
			if type(old) == "number" and old >= meters then
				return nil
			end
			return meters
		end)
	end)
	return ok, if ok then nil else tostring(err)
end

-- One writer for the whole server; a player's newer score replaces an unwritten older one.
local function flush()
	if writing then
		return
	end
	writing = true
	while not disabled do
		local userId, meters = next(pending)
		if userId == nil or meters == nil then
			break
		end
		pending[userId] = nil
		local ok, err = false, nil
		for attempt = 1, ATTEMPTS do
			ok, err = write(userId, meters)
			if ok or studio then
				break
			end
			task.wait(2 ^ attempt)
		end
		if ok then
			if Players:GetPlayerByUserId(userId) then
				stored[userId] = math.max(stored[userId] or 0, meters)
			end
		elseif studio then
			-- Usually "Enable Studio Access to API Services" is off. Stop trying for this session.
			disabled = true
			warn("[Leaderboard] DataStores unavailable in Studio; Friends/Global scores not written.", err)
		else
			-- Dropped for now; the next new best or the next join writes it again.
			warn("[Leaderboard] Score write failed for", userId, err)
		end
	end
	writing = false
end

function Leaderboard.submit(player: Player, value: number)
	local meters = toScore(value)
	local userId = player.UserId
	if meters == nil or disabled or userId <= 0 then
		return
	end
	local known = stored[userId]
	if (known and known >= meters) or (pending[userId] and pending[userId] >= meters) then
		return
	end
	pending[userId] = meters
	task.spawn(flush)
end

local function addStats(player: Player)
	if stats[player] then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local best = Instance.new("IntValue")
	best.Name = Settings.StatName
	best.Value = 0
	local primary = Instance.new("BoolValue")
	primary.Name = "IsPrimary"
	primary.Value = true
	primary.Parent = best
	best.Parent = folder
	folder.Parent = player
	stats[player] = best
end

-- Data publishes a snapshot on load and on every change, so a joining player's saved best
-- (0 for a new player) is written once, which also gives every player a default entry.
local function onProfile(player: Player, snapshot: any)
	if player.Parent ~= Players or type(snapshot) ~= "table" then
		return
	end
	local meters = toScore(snapshot.BestDistance)
	if meters == nil then
		return
	end
	addStats(player)
	stats[player].Value = Units.studs(meters) -- shown in studs; the saved score stays in meters
	Leaderboard.submit(player, meters)
end

function Leaderboard.start()
	Data.Changed:Connect(onProfile)
	Players.PlayerAdded:Connect(addStats)
	Players.PlayerRemoving:Connect(function(player)
		stats[player] = nil
		stored[player.UserId] = nil
	end)
	for _, player in Players:GetPlayers() do
		addStats(player)
		local profile = Data.get(player)
		if profile then
			onProfile(player, profile)
		end
	end
	game:BindToClose(function()
		local deadline = os.clock() + CLOSE_WAIT_SECONDS
		while (writing or next(pending)) and not disabled and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Leaderboard
