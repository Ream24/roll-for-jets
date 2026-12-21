--!strict
-- Cinder Rift lava (#94), client drawing only: the vent glows as a warning, then each stream
-- flies its arc as a glowing head with a burning trail. Positions come from Shared/Lava on the
-- shared server clock, so what you see is what the server hits (server/Run).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Config"):WaitForChild("Lava"))
local LavaShared = require(Shared:WaitForChild("Lava"))

local Lava = {}

local function ball(name: string, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 1
	p.Parent = parent
	return p
end

function Lava.start()
	local streams = LavaShared.streams()
	if #streams == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Lava"
	folder.Parent = workspace.CurrentCamera

	-- The warning glow at the vent.
	local vent = ball("Vent", Cfg.GlowColor, folder)
	local light = Instance.new("PointLight")
	light.Color = Cfg.Color
	light.Range = 60
	light.Brightness = 0
	light.Parent = vent
	vent.CFrame = CFrame.new(streams[1].origin)

	local first = math.huge
	for _, s in streams do
		first = math.min(first, s.start)
	end

	-- One head and TrailSamples trail balls per stream.
	local drawn: { { head: Part, trail: { Part } } } = {}
	for _, s in streams do
		local trail = {}
		for _ = 1, Cfg.TrailSamples do
			table.insert(trail, ball("Trail", Cfg.Color, folder))
		end
		local head = ball("Head", Cfg.GlowColor, folder)
		head.Size = Vector3.one * s.radius * 2
		table.insert(drawn, { head = head, trail = trail })
	end

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local eye = camera and camera.CFrame.Position or Vector3.zero
		local near = (streams[1].origin - eye).Magnitude < Cfg.DrawRadius
		local _, c = LavaShared.clock(workspace:GetServerTimeNow())

		-- Telegraph: the vent swells and brightens before the first stream leaves.
		local lead = first - c
		if near and lead > 0 and lead < Cfg.TelegraphSeconds then
			local k = 1 - lead / Cfg.TelegraphSeconds
			vent.Size = Vector3.one * (10 + 40 * k)
			vent.Transparency = 0.6 - 0.4 * k
			light.Brightness = 6 * k
		else
			vent.Transparency = 1
			light.Brightness = 0
		end

		for i, s in streams do
			local d = drawn[i]
			local u = near and LavaShared.progress(s, c) or nil
			if not u then
				d.head.Transparency = 1
				for _, t in d.trail do
					t.Transparency = 1
				end
				continue
			end
			local pts = LavaShared.points(s, u)
			local headU = math.min(u, s.untilU)
			d.head.CFrame = CFrame.new(LavaShared.at(s, headU))
			d.head.Transparency = if u <= s.untilU then 0 else 1
			for j, t in d.trail do
				local p = pts[j + 1]
				if p then
					local size = s.radius * 2 * (1 - j / (Cfg.TrailSamples + 1))
					t.Size = Vector3.one * size
					t.CFrame = CFrame.new(p)
					t.Transparency = 0.15 + 0.6 * j / Cfg.TrailSamples
				else
					t.Transparency = 1
				end
			end
		end
	end)
end

return Lava
