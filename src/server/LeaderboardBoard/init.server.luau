--!strict
-- Read only. Task 10 remains the single writer for BestDistance_v1.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")
local Settings =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Game")).Leaderboard
local Data = require(script.Parent:WaitForChild("Data"))
local Standings = require(script.Standings)

type Row = Standings.Row
type Scan = {
	Pages: DataStorePages,
	Cursor: Standings.Cursor,
	Waiting: { [number]: boolean },
}

local top: { Row } = {}
local firstPage: { [number]: Row } = {}
local deeper: { [number]: Row } = {}
local scan: Scan? = nil
local mode = "Loading"
local offline = false
local names: { [number]: string } = {}
local bests: { [number]: number } = {}

local function resolveNames(rows: { Row })
	-- Batch just the missing names and keep the cache bounded to the current top ten.
	local missing = {}
	local current: { [number]: string } = {}
	for _, row in rows do
		local player = Players:GetPlayerByUserId(row.UserId)
		local name = if player then player.Name else names[row.UserId]
		if name then
			current[row.UserId] = name
		elseif row.UserId > 0 then
			table.insert(missing, row.UserId)
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				current[info.Id] = info.Username
			end
		end
	end
	names = current
	for _, row in rows do
		row.Name = names[row.UserId] or ("Pilot " .. row.UserId)
	end
end

local function publish()
	-- One replicated snapshot also serves late joins and streamed-in screens.
	-- Only public distances and ranks are included, never profiles.
	local pilots = {}
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local row = firstPage[id] or deeper[id]
		local meters = bests[id] or 0
		if row and row.Meters >= meters then
			pilots[tostring(id)] = { Rank = row.Rank, Meters = row.Meters }
		elseif meters > 0 then
			pilots[tostring(id)] = { Meters = meters }
		end
	end
	ReplicatedStorage:SetAttribute("HangarBoard", HttpService:JSONEncode({ Mode = mode, Top = top, Pilots = pilots }))
end

local function setLeaders(rows: { Row })
	local leaders: { Row } = {}
	local byId: { [number]: Row } = {}
	for _, row in rows do
		byId[row.UserId] = row
		if #leaders < Settings.BoardRows then
			table.insert(leaders, row)
		end
	end
	resolveNames(leaders)
	top = leaders
	firstPage = byId
end

local function localStandings()
	local entries: { Standings.Entry } = {}
	for _, player in Players:GetPlayers() do
		table.insert(entries, { key = tostring(player.UserId), value = bests[player.UserId] or 0 })
	end
	table.sort(entries, function(a, b)
		return if a.value == b.value then a.key < b.key else a.value > b.value
	end)
	setLeaders(Standings.read(Standings.cursor(), entries, Settings.MaxMeters, true))
	mode = "Server"
	publish()
end

local function profileChanged(player: Player, profile: Data.Profile)
	if player.Parent ~= Players then
		return
	end
	local score = math.floor(profile.BestDistance)
	if score > Settings.MaxMeters then
		return
	end
	if bests[player.UserId] == score then
		return
	end
	bests[player.UserId] = score
	if mode == "Server" then
		localStandings()
	else
		-- Profiles often load just after the first page. Let a joining pilot
		-- use this minute's remaining reads if we haven't passed their score.
		local active = scan
		if
			active
			and score > 0
			and not firstPage[player.UserId]
			and score <= (active.Cursor.Last or Settings.MaxMeters)
		then
			active.Waiting[player.UserId] = true
		end
		publish()
	end
end

local function refresh()
	local store = DataStoreService:GetOrderedDataStore(Settings.StoreName)
	-- Zero is the writer's join placeholder, not a completed distance.
	local pages = store:GetSortedAsync(false, 100, 1, Settings.MaxMeters)
	local cursor = Standings.cursor()
	local rows = Standings.read(cursor, pages:GetCurrentPage(), Settings.MaxMeters, false)
	setLeaders(rows)
	mode = "Global"

	-- Never restart an unfinished deep scan just because a minute elapsed.
	-- A fresh first page always takes priority over an older personal rank.
	local waiting: { [number]: boolean } = {}
	for id, score in bests do
		if firstPage[id] or pages.IsFinished then
			deeper[id] = nil
			if scan then
				scan.Waiting[id] = nil
			end
		elseif score > 0 then
			waiting[id] = true
		end
	end
	if scan and not next(scan.Waiting) then
		scan = nil
	end
	if not scan and not pages.IsFinished then
		scan = { Pages = pages, Cursor = cursor, Waiting = waiting }
	end
	publish()
end

local function advance()
	local active = scan
	if not active or not next(active.Waiting) then
		return
	end
	active.Pages:AdvanceToNextPageAsync()
	local rows = Standings.read(active.Cursor, active.Pages:GetCurrentPage(), Settings.MaxMeters, false)
	local changed = false
	for _, row in rows do
		if active.Waiting[row.UserId] then
			deeper[row.UserId] = row
			active.Waiting[row.UserId] = nil
			changed = true
		end
	end
	if active.Pages.IsFinished or not next(active.Waiting) then
		scan = nil
	end
	if changed then
		publish()
	end
end

Data.Changed:Connect(profileChanged)
Players.PlayerRemoving:Connect(function(player)
	local id = player.UserId
	bests[id] = nil
	deeper[id] = nil
	if scan then
		scan.Waiting[id] = nil
	end
	if mode == "Server" then
		task.defer(localStandings)
	end
end)
for _, player in Players:GetPlayers() do
	local profile = Data.get(player)
	if profile then
		profileChanged(player, profile)
	end
end

-- Reserve one read per minute for the leaders. Space out the remaining reads
-- so a low-ranked player cannot create an unbounded burst of datastore calls.
local interval = Settings.BoardRefreshSeconds / Settings.BoardPagesPerMinute
while not offline do
	local start = os.clock()
	local ok, err = pcall(refresh)
	if not ok then
		if mode ~= "Server" and mode ~= "Cached" then
			warn("[LeaderboardBoard] Global standings unavailable", err)
		end
		if mode == "Global" or mode == "Cached" then
			mode = "Cached"
			publish()
		else
			localStandings()
			offline = RunService:IsStudio()
		end
	end
	for i = 1, Settings.BoardPagesPerMinute do
		if offline then
			break
		end
		task.wait(math.max(0, start + interval * i - os.clock()))
		if ok and scan and i < Settings.BoardPagesPerMinute then
			local advanced, problem = pcall(advance)
			if not advanced then
				warn("[LeaderboardBoard] Rank lookup interrupted", problem)
				scan = nil
			end
		end
	end
end
