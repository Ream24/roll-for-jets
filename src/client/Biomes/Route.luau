--!strict
-- Instrument pylons ahead of the pilot. Only a short stretch of route is drawn locally.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Track = require(Config:WaitForChild("Track"))
local Flight = require(Config:WaitForChild("Flight"))
local Units = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Units"))
local Route = {}
local navy = Color3.fromRGB(20, 37, 62)
local pearl = Color3.fromRGB(230, 244, 251)
local gold = Color3.fromRGB(255, 191, 55)

local function beacon(root: Instance, m: number)
	local biome = Track.biomeAt(m)
	local gate = m % Track.GateEveryMeters == 0
	local palette = Track.BeaconColor[biome.Id]
	local accent = if gate then gold else palette
	local z = Flight.LaunchPosition.Z - m * Flight.StudsPerMeter
	local folder = Instance.new("Model")
	folder.Name = tostring(m) .. "m"
	local function block(name: string, cf: CFrame, size: Vector3, color: Color3, lit: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Parent = folder
		return p
	end
	local function plate(cf: CFrame, w: number, h: number, caption: string)
		local board = block("Enamel", cf, Vector3.new(w, h, 4), navy)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(640, 640 * h / w)
		gui.LightInfluence = 0
		gui.MaxDistance = 1900
		gui.Parent = board
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromScale(0.055, 0.085)
		text.Size = UDim2.fromScale(0.89, 0.83)
		text.Font = Enum.Font.GothamBlack
		text.TextColor3 = pearl
		text.Text = caption
		text.TextScaled = true
		text.Parent = gui
		for side = -1, 1, 2 do
			block("Trim", cf * CFrame.new(0, side * (h * 0.5 + 0.7), 0), Vector3.new(w + 1, 1.5, 4.2), accent, true)
		end
	end
	local width = Track.CorridorHalfWidth + 44
	local high = if gate then 145 else 66
	local sides = if gate then { -1, 1 } else { if (m / Track.MarkerEveryMeters) % 2 == 0 then -1 else 1 }
	for _, side in sides do
		local foot = CFrame.new(side * width, 0, z)
		block("Footing", foot * CFrame.new(0, 5, 0), Vector3.new(36, 12, 24), navy)
		block(
			"Fairing",
			foot * CFrame.new(side * 6, high / 2, 0) * CFrame.Angles(0, 0, -side * 0.14),
			Vector3.new(17, high, 13),
			pearl
		)
		block(
			"Fin",
			foot * CFrame.new(side * 14, high * 0.52, 0) * CFrame.Angles(0, 0, -side * 0.14),
			Vector3.new(8, high * 1.04, 15),
			palette
		)
		for j = 0, 2 do
			for v = -1, 1, 2 do
				block(
					"Chevron",
					foot * CFrame.new(side * 6, high * 0.38 + j * 9 + v * 2.7, 8) * CFrame.Angles(0, 0, side * v * 0.44),
					Vector3.new(13, 1.65, 2.4),
					accent,
					true
				)
			end
		end
		if gate then
			block(
				"Shoulder",
				foot * CFrame.new(-side * 13, high - 7, 0) * CFrame.Angles(0, 0, -side * 0.50),
				Vector3.new(58, 13, 16),
				navy
			)
			block(
				"Approach",
				foot * CFrame.new(-side * 11, high - 2, 9) * CFrame.Angles(0, 0, -side * 0.50),
				Vector3.new(53, 3, 2),
				gold,
				true
			)
		else
			plate(foot * CFrame.new(side * 6, high + 6, 9), 60, 20, Units.distance(m))
		end
	end
	if gate then
		local top = CFrame.new(0, high + 6, z)
		block("Bridge", top, Vector3.new(width * 2 - 56, 11, 14), navy)
		block("Guide", top * CFrame.new(0, -5, 7), Vector3.new(width * 2 - 56, 2, 2), palette, true)
		plate(top * CFrame.new(0, 0, 10), 106, 30, Units.distance(m))
		if m == biome.StartMeters then
			plate(top * CFrame.new(0, 29, 10), 178, 21, string.upper(biome.Name))
		end
	end
	folder.Parent = root
	return folder
end

function Route.start()
	local holder = Instance.new("Folder")
	holder.Name = "DistanceBeacons"
	holder.Parent = workspace
	local active: { [number]: Model } = {}
	local last = Track.Biomes[#Track.Biomes].EndMeters
	local step = Track.MarkerEveryMeters
	local previous = -math.huge
	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local pos = (Flight.LaunchPosition.Z - camera.CFrame.Z) / Flight.StudsPerMeter
		local key = math.floor(pos / step) * step
		if key == previous then
			return
		end
		previous = key
		local first, finish = math.max(step, key - step), math.min(last, key + 5 * step)
		for distance, model in active do
			if
				distance < first
				or distance > finish
				or (distance > key + 3 * step and distance % Track.GateEveryMeters ~= 0)
			then
				model:Destroy()
				active[distance] = nil
			end
		end
		for distance = first, finish, step do
			if not active[distance] and (distance <= key + 3 * step or distance % Track.GateEveryMeters == 0) then
				active[distance] = beacon(holder, distance)
			end
		end
	end)
end
return Route
