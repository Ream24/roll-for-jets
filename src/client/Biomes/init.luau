--!strict
-- Biome looks (task 7), client only: as the camera moves down the track, the haze and ambient
-- light blend toward the current biome's look, and a banner announces each new biome.
-- Only this player's Lighting changes; nothing here affects the server.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Track = require(Config:WaitForChild("Track"))

local Biomes = {}

local BLEND_SECONDS = 2.5

local function atmosphere(): Atmosphere
	local a = Lighting:FindFirstChildOfClass("Atmosphere")
	if not a then
		local created = Instance.new("Atmosphere")
		created.Offset = 0.2
		created.Glare = 0.2
		created.Haze = 1.2
		created.Parent = Lighting
		return created
	end
	return a
end

local function banner(): TextLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "BiomeBanner"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.3)
	label.Size = UDim2.fromOffset(700, 90)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 64
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	label.Text = ""
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return label
end

local function announce(label: TextLabel, name: string)
	label.Text = name
	local show = TweenInfo.new(0.4)
	TweenService:Create(label, show, { TextTransparency = 0, TextStrokeTransparency = 0.3 }):Play()
	task.delay(2.2, function()
		if label.Text == name then
			TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function apply(biome: Track.Biome)
	local info = TweenInfo.new(BLEND_SECONDS)
	TweenService:Create(atmosphere(), info, { Color = biome.Haze, Density = biome.HazeDensity }):Play()
	TweenService:Create(Lighting, info, { OutdoorAmbient = biome.Ambient }):Play()
end

function Biomes.start()
	local label = banner()
	local current: Track.Biome? = nil
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.25 then
			return
		end
		elapsed = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local meters = math.max(0, (Flight.LaunchPosition.Z - camera.CFrame.Position.Z) / Flight.StudsPerMeter)
		local biome = Track.biomeAt(meters)
		if biome ~= current then
			local first = current == nil
			current = biome
			apply(biome)
			if not first then
				announce(label, string.upper(biome.Name))
			end
		end
	end)
end

return Biomes
