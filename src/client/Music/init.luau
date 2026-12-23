--!strict
-- Plays the server's background music (task 78): the "Music" attribute on workspace, set by an
-- admin (server Admin), names a track in Config/Music. Changing it fades from one to the next.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Music"))

local Mix = require(script.Parent:WaitForChild("Mix"))

local Music = {}

local playing: AudioPlayer? = nil
local mixer: AudioFader -- the player's own volume, after the track's

local function fadeOut(old: AudioPlayer)
	local tween = TweenService:Create(old, TweenInfo.new(Config.Fade), { Volume = 0 })
	tween.Completed:Once(function()
		old:Destroy() -- its wire goes with it
	end)
	tween:Play()
end

local function refresh()
	local id = workspace:GetAttribute("Music")
	local track = if type(id) == "string" then Config.ById[id] else nil
	if playing then
		if track and playing.Name == track.Id then
			return
		end
		fadeOut(playing)
		playing = nil
	end
	if not track then
		return
	end
	local p = Instance.new("AudioPlayer")
	p.Name = track.Id
	p.Asset = "rbxassetid://" .. track.Asset
	p.Looping = true
	p.Volume = 0
	local wire = Instance.new("Wire")
	wire.SourceInstance = p
	wire.TargetInstance = mixer
	wire.Parent = p
	p.Parent = SoundService
	p:Play()
	TweenService:Create(p, TweenInfo.new(Config.Fade), { Volume = Config.Volume * track.Level }):Play()
	playing = p
end

function Music.start()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "MusicOutput"
	output.Parent = SoundService
	mixer = Instance.new("AudioFader")
	mixer.Name = "MusicMix"
	mixer.Volume = Mix.gain("Music")
	mixer.Parent = SoundService
	local wire = Instance.new("Wire")
	wire.SourceInstance = mixer
	wire.TargetInstance = output
	wire.Parent = mixer
	local duck = 1
	RunService.Heartbeat:Connect(function(dt)
		duck += (Mix.duck() - duck) * math.min(1, dt * 3)
		mixer.Volume = Mix.gain("Music") * duck
	end)
	workspace:GetAttributeChangedSignal("Music"):Connect(refresh)
	refresh()
end

return Music
