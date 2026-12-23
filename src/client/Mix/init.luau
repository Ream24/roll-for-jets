--!strict
-- The player's audio mix (task 83): what every slider in Settings > Audio is set to, and how loud that
-- makes each sound. Everything that plays a sound asks Mix.gain(slider id). The choices are kept here
-- and sent to the server to save a moment after the last change.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("AudioSettings"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer
local changed = Instance.new("BindableEvent")
local Mix = {
	Changed = changed.Event,
	version = 0, -- goes up on every change, for code that checks each frame
}

local saved: Config.Saved = Config.clean(nil)
local gains: { [string]: number } = {}
local away = false -- the game window isn't in front
local lastAction = -math.huge
local pending = 0
local dirty = false

local function own(id: string): number
	return if saved.Muted[id] then 0 else (saved.Levels[id] or 100) / 100
end

local function update()
	table.clear(gains)
	Mix.version += 1
	changed:Fire()
end

-- How loud slider `id` makes its sounds: 1 is as designed.
function Mix.gain(id: string): number
	if away and saved.Options.MuteAway then
		return 0
	end
	local known = gains[id]
	if known then
		return known
	end
	local group = Config.GroupOf[id]
	local gain = own(Config.Master)
	if id ~= Config.Master then
		gain *= own(id) * (if group then own(group) else 1)
	end
	gains[id] = gain
	return gain
end

function Mix.level(id: string): number
	return saved.Levels[id] or 100
end

function Mix.muted(id: string): boolean
	return saved.Muted[id] == true
end

function Mix.option(id: string): boolean
	return saved.Options[id] == true
end

-- Sends the choices to be saved, if any changed.
function Mix.flush()
	if dirty then
		dirty = false
		Remotes.SetAudio:FireServer(saved)
	end
end

local function touched()
	dirty = true
	update()
	pending += 1
	local mine = pending
	task.delay(Config.SaveAfter, function()
		if mine == pending then
			Mix.flush()
		end
	end)
end

function Mix.set(id: string, percent: number)
	local level = math.clamp(math.round(percent), 0, Config.Max)
	if level ~= Mix.level(id) or saved.Muted[id] then
		saved.Levels[id] = if level == 100 then nil else level
		saved.Muted[id] = nil -- moving a muted slider means you want to hear it
		touched()
	end
end

function Mix.mute(id: string, on: boolean)
	saved.Muted[id] = if on then true else nil
	touched()
end

function Mix.setOption(id: string, on: boolean)
	saved.Options[id] = if on then true else nil
	touched()
end

-- Every slider to 100 and unmuted, then `levels`. The switches stay as they are.
function Mix.apply(levels: { [string]: number })
	saved = Config.clean({ Levels = levels, Options = saved.Options })
	touched()
end

-- Whether the sliders are exactly `levels`.
function Mix.matches(levels: { [string]: number }): boolean
	if next(saved.Muted) then
		return false
	end
	for id in Config.Known do
		if Mix.level(id) ~= (levels[id] or 100) then
			return false
		end
	end
	return true
end

-- Your weapons fired or something blew up: music may duck under it.
function Mix.action()
	lastAction = os.clock()
end

function Mix.duck(): number
	return if saved.Options.Duck and os.clock() - lastAction < Config.DuckHold then Config.DuckTo else 1
end

-- Roblox's own footsteps and jumps are plain Sounds in the character: one group sets them all.
local function watchCharacter()
	local group = Instance.new("SoundGroup")
	group.Name = "CharacterSounds"
	group.Volume = Mix.gain("Character")
	group.Parent = SoundService
	Mix.Changed:Connect(function()
		group.Volume = Mix.gain("Character")
	end)
	local function watch(character: Model)
		local function take(d: Instance)
			if d:IsA("Sound") then
				d.SoundGroup = group
			end
		end
		for _, d in character:GetDescendants() do
			take(d)
		end
		character.DescendantAdded:Connect(take)
	end
	local function follow(p: Player)
		p.CharacterAdded:Connect(watch)
		if p.Character then
			watch(p.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do
		follow(p)
	end
end

function Mix.start()
	-- The saved choices arrive with the player's data. After that this client leads.
	local loaded = false
	local function read()
		local text = player:GetAttribute("Audio")
		if loaded or type(text) ~= "string" then
			return
		end
		loaded = true
		if dirty then
			return -- already changed something while the data loaded
		end
		local ok, raw = pcall(HttpService.JSONDecode, HttpService, text)
		saved = Config.clean(if ok then raw else nil)
		update()
	end
	player:GetAttributeChangedSignal("Audio"):Connect(read)
	read()
	UserInputService.WindowFocusReleased:Connect(function()
		away = true
		update()
	end)
	UserInputService.WindowFocused:Connect(function()
		away = false
		update()
	end)
	watchCharacter()
end

return Mix
