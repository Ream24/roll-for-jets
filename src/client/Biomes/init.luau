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

local Route = require(script:WaitForChild("Route"))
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

-- The authored weather volumes cover individual landmarks. This layer follows
-- the flight corridor so weather continues between them and at low graphics.
local Cfg = require(Config:WaitForChild("WorldMotion"))
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local function skyLayer()
	local layer = Instance.new("Folder")
	layer.Name = "LocalClimate"
	layer.Parent = workspace
	local count = if UserInputService.TouchEnabled then 40 else 88
	local motes: { Part } = {}
	for i = 1, count do
		local p = Instance.new("Part")
		p.Name = "Drift"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Shape = Enum.PartType.Ball
		p.Parent = layer
		motes[i] = p
	end
	return motes
end

function Biomes.start()
	Route.start()
	local label = banner()
	local current: Track.Biome? = nil
	local air = atmosphere()
	local motes = skyLayer()
	local clock = 0
	local lastLight = -1
	local gust = 0
	local frames: { CFrame } = {}
	local function change(biome: Track.Biome)
		local profile = Cfg.Weather[biome.Id]
		if current then
			announce(label, string.upper(biome.Name))
		end
		current = biome
		local info = TweenInfo.new(BLEND_SECONDS)
		TweenService:Create(
			air,
			info,
			{ Color = biome.Haze, Decay = profile.Decay, Offset = profile.Offset, Glare = profile.Glare }
		):Play()
		TweenService:Create(Lighting, info, { OutdoorAmbient = biome.Ambient }):Play()
		for i, p in motes do
			local size = 0.75 + 0.5 * ((i * 0.3721) % 1)
			p.Shape = if biome.Id == "Canyon" then Enum.PartType.Block else Enum.PartType.Ball
			p.Color = if i % 4 == 0 then profile.Decay else profile.Tint
			p.Size = profile.Size * size
			p.Material = if profile.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	RunService.PreRender:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		clock += dt
		local eye = camera.CFrame.Position
		local meters = math.max(0, (Flight.LaunchPosition.Z - eye.Z) / Flight.StudsPerMeter)
		local biome = Track.biomeAt(meters)
		if current ~= biome then
			change(biome)
		end
		local profile = Cfg.Weather[biome.Id]
		-- Wind fronts recur by course distance, even when crossing a long biome.
		local wave = math.sin((meters - biome.StartMeters) * 0.012 + clock * 0.19)
		local front = math.clamp(0.52 + wave * 0.61, 0, 1)
		gust += (front - gust) * (1 - math.exp(-dt * 2))
		if clock - lastLight >= 0.05 then
			local k = 1 - math.exp(-math.min(clock - lastLight, 0.2) * 2)
			lastLight = clock
			air.Density += (biome.HazeDensity + profile.Fog * (0.32 + 0.68 * gust) - air.Density) * k
			air.Haze += (profile.Haze * (0.7 + 0.3 * gust) - air.Haze) * k
		end
		-- Wrap an absolute 3D field around the eye. Translation is world wind,
		-- independent of camera or plane rotation. Fade at the wrap boundaries.
		local reduced = GuiService.ReducedMotionEnabled
		local velocity = profile.Velocity
		local span = Vector3.new(270, 165, 310)
		local centre = eye - Vector3.zAxis * 109
		for i, p in motes do
			local d = clock * (0.73 + (i * 0.673) % 0.52)
			local x = (i * 0.75487766 + (velocity.X * d - centre.X) / span.X) % 1 - 0.5
			local y = (i * 0.56984029 + (velocity.Y * d - centre.Y) / span.Y) % 1 - 0.5
			local z = (i * 0.437861 + (velocity.Z * d - centre.Z) / span.Z) % 1 - 0.5
			local offset = Vector3.new(x, y, z) * span
			local pos = centre + offset + Vector3.yAxis * (2 * math.sin(1.7 * d + i))
			local alpha = math.clamp((0.5 - math.max(math.abs(x), math.abs(y), math.abs(z))) * 9, 0, 1)
			alpha *= math.clamp(((pos - eye).Magnitude - 9) / 20, 0, 1)
			local angle = if biome.Id == "Canyon" then -0.10 else d + i
			frames[i] = CFrame.new(pos) * CFrame.Angles(0, 0, angle)
			p.Transparency = if reduced then 1 else 1 - alpha * profile.Alpha * (0.46 + 0.54 * gust)
		end
		workspace:BulkMoveTo(motes, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Biomes
