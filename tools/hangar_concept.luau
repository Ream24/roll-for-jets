-- Hangar concept (task 18): Edit-mode builder for workspace.HangarConcept. Run it in Studio
-- (command bar or MCP execute_luau). Needs ServerStorage.HangarProps and ModelCache. The reel
-- faces and Lucky lever were placed by hand after faceProp; task 19 rebuilds all of this as
-- src/server/Hangars/.
local SS = game:GetService("ServerStorage")

local old = workspace:FindFirstChild("HangarConcept")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "HangarConcept"

local STEEL = Color3.fromRGB(176, 186, 198)
local STEEL_DARK = Color3.fromRGB(88, 96, 108)
local BLUE = Color3.fromRGB(34, 66, 128)
local ORANGE = Color3.fromRGB(255, 138, 28)
local CONCRETE = Color3.fromRGB(150, 150, 154)
local ASPHALT = Color3.fromRGB(52, 54, 58)

local function P(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function sign(part, face, text, color, font)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.Brightness = 1.4
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color
	t.FontFace = font or Font.fromEnum(Enum.Font.FredokaOne)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromRGB(10, 14, 30)
	s.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = part
end

-- Layout
local W, D, R, BASE = 90, 110, 45, 4 -- hangar width (X), depth (Z), arch radius, wall base height
local HZ = 260 -- hangar row center Z; doors face -Z, toward the track
local XS = { -275, -165, -55, 55, 165, 275 }
local FITTED = 3
local NAMES = { "Free", "Free", "Ream", "Free", "Free", "Free" }

-- Ground: apron, taxiway lines, runway to the launch point
local ground = Instance.new("Model")
ground.Name = "Apron"
ground.Parent = root
P({ Name = "Apron", Size = Vector3.new(700, 1, 420), Position = Vector3.new(0, -0.15, 200), Color = ASPHALT, Material = Enum.Material.Asphalt }, ground)
P({ Name = "Runway", Size = Vector3.new(50, 1, 260), Position = Vector3.new(0, -0.1, 0), Color = Color3.fromRGB(44, 46, 50), Material = Enum.Material.Asphalt }, ground)
for z = -120, 120, 24 do
	P({ Name = "Dash", Size = Vector3.new(2, 1, 12), Position = Vector3.new(0, -0.05, z), Color = Color3.fromRGB(235, 235, 235) }, ground)
end
for _, x in { -23, 23 } do
	P({ Name = "Edge", Size = Vector3.new(1, 1, 260), Position = Vector3.new(x, -0.05, 0), Color = Color3.fromRGB(235, 235, 235) }, ground)
end
P({ Name = "Taxiway", Size = Vector3.new(620, 1, 1.5), Position = Vector3.new(0, -0.05, 165), Color = Color3.fromRGB(250, 200, 30) }, ground)
for i, x in XS do
	P({ Name = "Lead", Size = Vector3.new(1.5, 1, 40), Position = Vector3.new(x, -0.05, 185), Color = Color3.fromRGB(250, 200, 30) }, ground)
	local pad = P({ Name = "Number", Size = Vector3.new(24, 1, 14), Position = Vector3.new(x, -0.06, 150), Transparency = 1, CanCollide = false }, ground)
	sign(pad, Enum.NormalId.Top, tostring(i), Color3.fromRGB(250, 200, 30))
end

local function hangar(i, x)
	local h = Instance.new("Model")
	h.Name = "Hangar" .. i
	local cx, cz = x, HZ
	local front, back = cz - D / 2, cz + D / 2
	local open = i == FITTED

	-- Floor
	P({ Name = "Floor", Size = Vector3.new(W, 1, D), Position = Vector3.new(cx, -0.05, cz), Color = CONCRETE, Material = Enum.Material.Concrete }, h)
	-- Side base walls
	for _, s in { -1, 1 } do
		P({ Name = "Base", Size = Vector3.new(2, BASE, D), Position = Vector3.new(cx + s * R, BASE / 2, cz), Color = BLUE, Material = Enum.Material.Metal }, h)
	end
	-- Arched roof (Quonset): 18 segments, plus outer ribs every 22 studs
	local N = 18
	local chord = 2 * R * math.sin(math.pi / (2 * N)) + 0.6
	for k = 0, N - 1 do
		local th = (k + 0.5) / N * math.pi
		local pos = Vector3.new(cx + R * math.cos(th), BASE + R * math.sin(th), cz)
		P({ Name = "Roof", Size = Vector3.new(chord, 1.2, D), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, th + math.pi / 2), Color = STEEL, Material = Enum.Material.Metal }, h)
		for z = front + 2, back - 1, 22 do
			local rp = Vector3.new(cx + (R + 0.9) * math.cos(th), BASE + (R + 0.9) * math.sin(th), z)
			P({ Name = "Rib", Size = Vector3.new(chord, 1, 2), CFrame = CFrame.new(rp) * CFrame.Angles(0, 0, th + math.pi / 2), Color = STEEL_DARK, Material = Enum.Material.Metal }, h)
		end
	end
	-- End walls, filled with vertical strips under the arch
	local DOOR_W, DOOR_H = 62, 30
	local STRIP = 2.5
	for _, endZ in { front, back } do
		for sx = -R + STRIP / 2, R - STRIP / 2, STRIP do
			local edge = math.abs(sx) + STRIP / 2
			local top = BASE + math.sqrt(math.max(0, R * R - edge * edge)) + 0.6
			local bottom = 0
			if endZ == front and math.abs(sx) < DOOR_W / 2 then
				bottom = DOOR_H
			end
			if top > bottom + 0.5 then
				P({ Name = "Wall", Size = Vector3.new(STRIP + 0.05, top - bottom, 1.5), Position = Vector3.new(cx + sx, (top + bottom) / 2, endZ), Color = if endZ == front then BLUE else STEEL, Material = Enum.Material.Metal }, h)
			end
		end
	end
	-- Door frame trim
	P({ Name = "Trim", Size = Vector3.new(DOOR_W + 4, 2, 2), Position = Vector3.new(cx, DOOR_H + 1, front - 0.4), Color = ORANGE, Material = Enum.Material.Metal }, h)
	for _, s in { -1, 1 } do
		P({ Name = "Trim", Size = Vector3.new(2, DOOR_H, 2), Position = Vector3.new(cx + s * (DOOR_W / 2 + 1), DOOR_H / 2, front - 0.4), Color = ORANGE, Material = Enum.Material.Metal }, h)
		-- hazard stripes at the door posts
		for y = 2, 12, 4 do
			P({ Name = "Hazard", Size = Vector3.new(2.2, 2, 2.2), Position = Vector3.new(cx + s * (DOOR_W / 2 + 1), y, front - 0.4), Color = Color3.fromRGB(25, 25, 25) }, h)
		end
	end
	-- Sliding doors: two panels; the fitted hangar's are open
	for _, s in { -1, 1 } do
		local offset = if open then s * (DOOR_W / 2 + DOOR_W / 4 - 2) else s * DOOR_W / 4
		local door = P({ Name = "Door", Size = Vector3.new(DOOR_W / 2, DOOR_H, 1.2), Position = Vector3.new(cx + offset, DOOR_H / 2, front - 2.2), Color = Color3.fromRGB(205, 212, 222), Material = Enum.Material.DiamondPlate }, h)
		door:SetAttribute("Side", s)
		for y = 6, DOOR_H - 4, 8 do
			P({ Name = "DoorBand", Size = Vector3.new(DOOR_W / 2, 0.8, 1.4), Position = Vector3.new(cx + offset, y, front - 2.2), Color = BLUE, Material = Enum.Material.Metal }, h)
		end
	end
	-- Name sign over the door
	local plate = P({ Name = "NameSign", Size = Vector3.new(40, 7, 1), Position = Vector3.new(cx, DOOR_H + 8, front - 1.2), Color = Color3.fromRGB(12, 18, 36), Material = Enum.Material.SmoothPlastic }, h)
	sign(plate, Enum.NormalId.Front, ("HANGAR %d  ·  %s"):format(i, NAMES[i]), if NAMES[i] == "Free" then Color3.fromRGB(140, 200, 255) else ORANGE)
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Front
	glow.Color = if NAMES[i] == "Free" then Color3.fromRGB(140, 200, 255) else ORANGE
	glow.Brightness = 2
	glow.Range = 14
	glow.Parent = plate

	-- Ceiling lamps
	for _, lz in { -30, 0, 30 } do
		for _, lx in { -18, 18 } do
			local lamp = P({ Name = "Lamp", Size = Vector3.new(6, 0.6, 3), Position = Vector3.new(cx + lx, BASE + math.sqrt(R * R - lx * lx) - 6, cz + lz), Color = Color3.fromRGB(255, 244, 220), Material = Enum.Material.Neon }, h)
			local l = Instance.new("SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Angle = 110
			l.Range = 60
			l.Brightness = if open then 2.6 else 0.8
			l.Color = Color3.fromRGB(255, 240, 215)
			l.Shadows = open
			l.Parent = lamp
		end
	end

	h.Parent = root
	return h
end

local function prop(name, cf, scale, parent)
	local m = SS.HangarProps[name]:Clone()
	m:ScaleTo(m:GetScale() * scale)
	m:PivotTo(cf)
	-- sit it on the floor
	local bcf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, size.Y / 2 - bcf.Position.Y + 0.45, 0))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = parent
	return m
end

local function findPart(model, word)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name:lower():find(word, 1, true) then
			return d
		end
	end
	error(word .. " not found in " .. model.Name)
end
local function stationSign(parent, text, pos, face)
	local p = P({ Name = "StationSign", Size = Vector3.new(if face == Enum.NormalId.Front then 18 else 1, 4, if face == Enum.NormalId.Front then 1 else 18), Position = pos, Color = Color3.fromRGB(12, 18, 36) }, parent)
	sign(p, face, text, ORANGE)
	return p
end

local function fitOut(h, x)
	local cz = HZ
	local stations = Instance.new("Model")
	stations.Name = "Stations"
	stations.Parent = h
	-- Floor markings: yellow bay outline around the build bay
	for _, s in { -1, 1 } do
		P({ Name = "BayLine", Size = Vector3.new(1.2, 1, 46), Position = Vector3.new(x + s * 22, 0, cz + 2), Color = Color3.fromRGB(250, 200, 30) }, stations)
		P({ Name = "BayLine", Size = Vector3.new(44, 1, 1.2), Position = Vector3.new(x, 0, cz + 2 + s * 23), Color = Color3.fromRGB(250, 200, 30) }, stations)
	end
	-- Build bay: assembly stand, the plane, the gantry over it
	P({ Name = "Stand", Size = Vector3.new(30, 2, 30), Position = Vector3.new(x, 1, cz + 2), Color = STEEL_DARK, Material = Enum.Material.DiamondPlate }, stations)
	P({ Name = "StandTrim", Size = Vector3.new(30.4, 0.4, 30.4), Position = Vector3.new(x, 2.1, cz + 2), Color = ORANGE, Material = Enum.Material.Metal }, stations)
	local plane = SS.ModelCache["90588795655967"]:Clone()
	plane.Name = "Plane"
	plane:ScaleTo(plane:GetScale() * 0.016)
	plane:PivotTo(CFrame.new(x, 0, cz + 2))
	local pcf, psize = plane:GetBoundingBox()
	plane:PivotTo(plane:GetPivot() + Vector3.new(0, 2.3 + psize.Y / 2 - pcf.Position.Y + 3, 0))
	local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
	for _, d in plane:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			local look = Materials[d.Name:match("_(%w+)$") or ""]
			if look then
				d.Color = look.Color
				d.Material = look.Material
				d.Transparency = look.Transparency
			end
		end
	end
	plane.Parent = stations
	prop("Gantry", CFrame.new(x, 0, cz + 2), 1.9, stations)
	stationSign(stations, "BUILD BAY", Vector3.new(x, 1.2, cz - 22.5) + Vector3.new(0, 0, 0), Enum.NormalId.Front)

	-- Left wall: roll machine and upgrade bench, facing the middle (+X)
	prop("RollMachine", CFrame.new(x - 34, 0, cz + 22) * CFrame.Angles(0, math.pi, 0), 1.5, stations)
	stationSign(stations, "ROLL", Vector3.new(x - 40, 17, cz + 22), Enum.NormalId.Right)
	prop("UpgradeBench", CFrame.new(x - 36, 0, cz - 14) * CFrame.Angles(0, math.pi, 0), 1.5, stations)
	stationSign(stations, "UPGRADES", Vector3.new(x - 40, 17, cz - 14), Enum.NormalId.Right)
	-- Right wall: shop counter, facing the middle (-X)
	prop("ShopCounter", CFrame.new(x + 34, 0, cz + 22), 1.4, stations)
	stationSign(stations, "SHOP", Vector3.new(x + 40, 17, cz + 22), Enum.NormalId.Left)
	-- Back wall: the leaderboard, with a mock top 10 on its screen
	local board = prop("Scoreboard", CFrame.new(x, 0, cz + 48), 1.6, stations)
	local screen = findPart(board, "screen")
	local face = P({ Name = "LeaderboardScreen", Size = Vector3.new(screen.Size.X * 0.92, screen.Size.Y * 0.88, 0.2), Position = Vector3.new(x, screen.Position.Y, screen.Position.Z - screen.Size.Z / 2 - 0.15), Color = Color3.fromRGB(8, 12, 28) }, stations)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0
	g.Brightness = 1.3
	g.Parent = face
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0.01, 0)
	list.Parent = g
	local rows = { { "BEST DISTANCES", "" }, { "1  SkyKing", "3 741 m" }, { "2  andrei", "2 154 m" }, { "3  Ream", "1 387 m" }, { "4  JetLag99", "895 m" }, { "5  Pilot_Pete", "691 m" }, { "6  CloudHopper", "514 m" }, { "", "" }, { "You: #3", "1 387 m" } }
	for i, r in rows do
		local row = Instance.new("Frame")
		row.BackgroundTransparency = if i == 1 or i == #rows then 0.2 else 1
		row.BackgroundColor3 = if i == 1 then ORANGE else Color3.fromRGB(36, 66, 128)
		row.BorderSizePixel = 0
		row.Size = UDim2.fromScale(1, if i == 1 then 0.16 else 0.1)
		row.LayoutOrder = i
		row.Parent = g
		for j, txt in r do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(if i == 1 then 1 else 0.6, 0.9)
			t.Position = UDim2.fromScale(if j == 1 then 0.04 else 0.6, 0.05)
			t.TextXAlignment = if j == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
			t.TextScaled = true
			t.Text = txt
			t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
			t.TextColor3 = if i == 1 then Color3.fromRGB(20, 20, 30) elseif r[1] == "3  Ream" then ORANGE else Color3.fromRGB(230, 238, 255)
			if j == 2 then
				t.Size = UDim2.fromScale(0.36, 0.9)
			end
			t.Parent = row
		end
	end
	-- Roll machine: rarity faces in its reels, and the golden Lucky lever beside it
	local machine = stations:FindFirstChild("RollMachine")
	local reels = findPart(machine, "reels")
	local rf = P({ Name = "ReelFaces", Size = Vector3.new(0.2, reels.Size.Y * 0.6, reels.Size.Z * 0.85), Position = reels.Position + Vector3.new(reels.Size.X / 2 + 0.15, 0, 0), Color = Color3.fromRGB(250, 246, 236) }, stations)
	local rg = Instance.new("SurfaceGui")
	rg.Face = Enum.NormalId.Right
	rg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	rg.PixelsPerStud = 40
	rg.LightInfluence = 0.2
	rg.Parent = rf
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.Padding = UDim.new(0.03, 0)
	rl.Parent = rg
	for _, c in { Color3.fromRGB(170, 100, 255), Color3.fromRGB(255, 196, 40), Color3.fromRGB(170, 100, 255) } do
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(0.3, 1)
		f.BackgroundColor3 = c
		f.BorderSizePixel = 0
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0.2, 0)
		cr.Parent = f
		f.Parent = rg
	end
	local mcf, msize = machine:GetBoundingBox()
	local base = Vector3.new(mcf.Position.X + 1, 0, mcf.Position.Z - msize.Z / 2 - 2.5)
	P({ Name = "LuckyPost", Size = Vector3.new(1.4, 8, 1.4), Position = base + Vector3.new(0, 4, 0), Color = Color3.fromRGB(60, 64, 72), Material = Enum.Material.Metal }, stations)
	P({ Name = "LuckyArm", Size = Vector3.new(0.6, 5, 0.6), CFrame = CFrame.new(base + Vector3.new(0.9, 9.6, 0)) * CFrame.Angles(0, 0, -0.35), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Foil }, stations)
	local ball = P({ Name = "LuckyKnob", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), Position = base + Vector3.new(1.75, 12, 0), Color = Color3.fromRGB(255, 205, 50), Material = Enum.Material.Neon }, stations)
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 200, 60)
	pl.Range = 10
	pl.Brightness = 1.5
	pl.Parent = ball
end

-- Rim arches at both ends hide the stepped wall edges (added after the first screenshots).
local function rims(h, cx)
	local N = 36
	local rimChord = 2 * R * math.sin(math.pi / (2 * N)) + 0.8
	local m = Instance.new("Model")
	m.Name = "Rims"
	for _, z in { HZ - D / 2 - 0.4, HZ + D / 2 + 0.4 } do
		for k = 0, N - 1 do
			local th = (k + 0.5) / N * math.pi
			local pos = Vector3.new(cx + (R - 0.3) * math.cos(th), BASE + (R - 0.3) * math.sin(th), z)
			P({ Name = "Rim", Size = Vector3.new(rimChord, 4, 3), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, th + math.pi / 2), Color = Color3.fromRGB(22, 44, 92), Material = Enum.Material.Metal }, m)
		end
	end
	m.Parent = h
end

-- Turns a generated prop so its front (its bounding box's look direction) faces dir.
local function faceProp(m, dir)
	local yaw = function(v) return math.atan2(-v.X, -v.Z) end
	local bcf = m:GetBoundingBox()
	local cur = Vector3.new(bcf.LookVector.X, 0, bcf.LookVector.Z).Unit
	local c = bcf.Position
	m:PivotTo(CFrame.new(c) * CFrame.Angles(0, yaw(dir) - yaw(cur), 0) * CFrame.new(-c) * m:GetPivot())
end

root.Parent = workspace
for i, x in XS do
	local h = hangar(i, x)
	rims(h, x)
	if i == FITTED then
		fitOut(h, x)
		local st = h.Stations
		faceProp(st.RollMachine, Vector3.xAxis)
		faceProp(st.UpgradeBench, Vector3.xAxis)
		faceProp(st.ShopCounter, -Vector3.xAxis)
	end
	task.wait()
end
return "built"
