--!strict
-- Track builder (task 7). Builds the whole route at server start from Config/Track, with a fixed
-- seed, so every server (and both of our Studio copies) gets the same track.
--
-- workspace.Track
--   Ground   flat slabs, one color per biome (top at y = 0.2, just above the baseplate)
--   Scenery  trees, hills, canyon walls, arches: solid, flying into them crashes the run
--   Markers  distance signs and gates: fly-through, never crash
--
-- The track runs along -Z from the launch point: z = -meters * StudsPerMeter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local TrackConfig = require(Config:WaitForChild("Track"))

local Track = {}

local GROUND_TOP = 0.2
local folder: Folder? = nil
local scenery: Folder? = nil

local function zAt(meters: number): number
	return Flight.LaunchPosition.Z - meters * Flight.StudsPerMeter
end

local function part(props: { [string]: any }, parent: Instance): BasePart
	local className = props.ClassName or "Part"
	local p = Instance.new(className) :: BasePart
	p.Anchored = true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "ClassName" then
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function vary(rng: Random, c: Color3, amount: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + rng:NextNumber(-amount, amount), 0, 1))
end

-- A side position outside the corridor: x in [corridor + margin, half width], on either side.
local function sideX(rng: Random, margin: number, maxX: number): number
	local x = rng:NextNumber(TrackConfig.CorridorHalfWidth + margin, maxX)
	return if rng:NextNumber() < 0.5 then -x else x
end

local function buildGround(parent: Instance)
	local ranges: { { z0: number, z1: number, biome: TrackConfig.Biome } } = {}
	local first = TrackConfig.Biomes[1]
	local last = TrackConfig.Biomes[#TrackConfig.Biomes]
	-- A stretch of the first biome behind the launch point, so spawn sits in the meadow.
	table.insert(ranges, { z0 = zAt(0) + 1200, z1 = zAt(0), biome = first })
	for _, b in TrackConfig.Biomes do
		table.insert(ranges, { z0 = zAt(b.StartMeters), z1 = zAt(b.EndMeters), biome = b })
	end
	table.insert(ranges, { z0 = zAt(last.EndMeters), z1 = zAt(last.EndMeters) - 2000, biome = last })

	for _, r in ranges do
		local z = r.z0
		while z > r.z1 do
			local len = math.min(TrackConfig.SegmentLength, z - r.z1)
			part({
				Name = r.biome.Id .. "Ground",
				Size = Vector3.new(TrackConfig.Width, 4, len),
				Position = Vector3.new(0, GROUND_TOP - 2, z - len / 2),
				Color = r.biome.Ground,
				Material = r.biome.GroundMaterial,
				CanQuery = false,
			}, parent)
			z -= len
		end
	end
end

local function tree(rng: Random, x: number, z: number, parent: Instance)
	local h = rng:NextNumber(18, 40)
	local trunk = part({
		Name = "Trunk",
		Size = Vector3.new(3, h, 3),
		Position = Vector3.new(x, GROUND_TOP + h / 2, z),
		Color = Color3.fromRGB(110, 74, 45),
		Material = Enum.Material.Wood,
	}, parent)
	local r = rng:NextNumber(14, 24)
	part({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(r, r, r),
		Position = trunk.Position + Vector3.new(0, h / 2 + r * 0.3, 0),
		Color = vary(rng, Color3.fromRGB(62, 140, 58), 0.08),
		Material = Enum.Material.Grass,
	}, parent)
end

local function buildMeadow(rng: Random, b: TrackConfig.Biome, parent: Instance)
	local z0, z1 = zAt(b.StartMeters) + 1000, zAt(b.EndMeters)
	-- Trees in loose clumps beside the corridor.
	local z = z0
	while z > z1 do
		local cx = sideX(rng, 30, 900)
		for _ = 1, rng:NextInteger(2, 6) do
			local x = cx + rng:NextNumber(-40, 40)
			if math.abs(x) > TrackConfig.CorridorHalfWidth + 15 then
				tree(rng, x, z + rng:NextNumber(-40, 40), parent)
			end
		end
		z -= rng:NextNumber(35, 90)
	end
	-- Rolling hills: big balls sunk into the ground, away from the corridor.
	for _ = 1, 45 do
		local d = rng:NextNumber(150, 420)
		part({
			Name = "Hill",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(d, d, d),
			Position = Vector3.new(sideX(rng, d / 2 + 60, 1150), GROUND_TOP - d * 0.38, rng:NextNumber(z1, z0)),
			Color = vary(rng, b.Ground, 0.06),
			Material = Enum.Material.Grass,
		}, parent)
	end
	-- A river across the track: flat, below the crash height, just for looks.
	part({
		Name = "River",
		Size = Vector3.new(TrackConfig.Width, 0.4, 60),
		Position = Vector3.new(0, GROUND_TOP + 0.1, zAt(b.StartMeters + (b.EndMeters - b.StartMeters) * 0.6)),
		Color = Color3.fromRGB(70, 150, 220),
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		CanQuery = false,
	}, parent)
end

local ROCK = {
	Color3.fromRGB(196, 112, 62),
	Color3.fromRGB(170, 88, 52),
	Color3.fromRGB(214, 150, 96),
	Color3.fromRGB(150, 78, 48),
}

local function rock(rng: Random, size: Vector3, pos: Vector3, parent: Instance)
	part({
		Name = "Rock",
		Size = size,
		CFrame = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(-0.25, 0.25), 0),
		Color = vary(rng, ROCK[rng:NextInteger(1, #ROCK)], 0.05),
		Material = Enum.Material.Sandstone,
	}, parent)
end

-- The last biome's scenery runs on past its end, as its ground does; the others stop at their end.
local function endZ(b: TrackConfig.Biome): number
	local last = TrackConfig.Biomes[#TrackConfig.Biomes]
	return zAt(b.EndMeters) - (if b == last then 1500 else 0)
end

local function buildCanyon(rng: Random, b: TrackConfig.Biome, parent: Instance)
	local z0, z1 = zAt(b.StartMeters), endZ(b)
	local step = 110
	local z = z0
	while z > z1 do
		-- Walls on both sides, in stacked layers so they look like strata.
		for _, side in { -1, 1 } do
			local inner = TrackConfig.CorridorHalfWidth + 130 + rng:NextNumber(0, 110)
			local w = rng:NextNumber(160, 260)
			local h = rng:NextNumber(140, 320)
			local x = side * (inner + w / 2)
			local zz = z + rng:NextNumber(-20, 20)
			rock(rng, Vector3.new(w, h * 0.6, step + 30), Vector3.new(x, GROUND_TOP + h * 0.3, zz), parent)
			rock(
				rng,
				Vector3.new(w * 0.8, h * 0.45, step + 10),
				Vector3.new(x + side * w * 0.1, GROUND_TOP + h * 0.6 + h * 0.2, zz),
				parent
			)
		end
		-- Lone mesas further out.
		if rng:NextNumber() < 0.35 then
			local d = rng:NextNumber(60, 140)
			local h = rng:NextNumber(120, 380)
			rock(rng, Vector3.new(d, h, d), Vector3.new(sideX(rng, 450, 1100), GROUND_TOP + h / 2, z), parent)
		end
		z -= step
	end
	-- Natural arches high over the corridor: fly under them, or over if you climb.
	for i = 1, 3 do
		local az = zAt(b.StartMeters + (b.EndMeters - b.StartMeters) * (i / 4))
		local span = (TrackConfig.CorridorHalfWidth + 220) * 2
		rock(rng, Vector3.new(span, 40, 70), Vector3.new(0, GROUND_TOP + 190, az), parent)
	end
end

local ICE = {
	Color3.fromRGB(214, 236, 250),
	Color3.fromRGB(186, 220, 245),
	Color3.fromRGB(160, 205, 240),
	Color3.fromRGB(235, 245, 252),
}

local function ice(rng: Random, size: Vector3, cframe: CFrame, material: Enum.Material, parent: Instance)
	part({
		Name = "Ice",
		Size = size,
		CFrame = cframe,
		Color = vary(rng, ICE[rng:NextInteger(1, #ICE)], 0.04),
		Material = material,
	}, parent)
end

local function buildGlacier(rng: Random, b: TrackConfig.Biome, parent: Instance)
	local z0, z1 = zAt(b.StartMeters), endZ(b)
	local step = 140
	local z = z0
	while z > z1 do
		-- Ice cliffs on both sides: a snowy base with a sheer glacier face on top.
		for _, side in { -1, 1 } do
			local inner = TrackConfig.CorridorHalfWidth + 110 + rng:NextNumber(0, 140)
			local w = rng:NextNumber(150, 240)
			local h = rng:NextNumber(110, 260)
			local x = side * (inner + w / 2)
			local zz = z + rng:NextNumber(-25, 25)
			ice(
				rng,
				Vector3.new(w, h * 0.5, step + 30),
				CFrame.new(x, GROUND_TOP + h * 0.25, zz),
				Enum.Material.Snow,
				parent
			)
			ice(
				rng,
				Vector3.new(w * 0.7, h * 0.6, step),
				CFrame.new(x + side * w * 0.12, GROUND_TOP + h * 0.5 + h * 0.3, zz) * CFrame.Angles(0, 0, side * 0.08),
				Enum.Material.Glacier,
				parent
			)
		end
		-- Crystal spires: tall, thin, tilted shards between the corridor and the cliffs.
		for _ = 1, rng:NextInteger(0, 2) do
			local h = rng:NextNumber(60, 170)
			local t = rng:NextNumber(8, 18)
			local x = sideX(rng, 40, TrackConfig.CorridorHalfWidth + 110)
			local tilt =
				CFrame.Angles(rng:NextNumber(-0.18, 0.18), rng:NextNumber(0, math.pi), rng:NextNumber(-0.18, 0.18))
			local p = part({
				Name = "Spire",
				Size = Vector3.new(t, h, t),
				CFrame = CFrame.new(x, GROUND_TOP + h / 2 - 4, z + rng:NextNumber(-60, 60)) * tilt,
				Color = Color3.fromRGB(150, 215, 255),
				Material = Enum.Material.Ice,
				Transparency = 0.15,
			}, parent)
			p.Reflectance = 0.1
		end
		-- Snowy peaks far out, for the skyline.
		if rng:NextNumber() < 0.3 then
			local d = rng:NextNumber(220, 420)
			local h = rng:NextNumber(260, 520)
			ice(
				rng,
				Vector3.new(d, h, d),
				CFrame.new(sideX(rng, 500, 1150), GROUND_TOP + h / 2 - 20, z)
					* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Enum.Material.Snow,
				parent
			)
		end
		z -= step
	end
	-- Ice bridges across the corridor at different heights: under, over, or between them.
	local span = (TrackConfig.CorridorHalfWidth + 200) * 2
	for i, height in { 150, 95, 170, 120, 160 } do
		local bz = zAt(b.StartMeters + (b.EndMeters - b.StartMeters) * (i / 6))
		ice(rng, Vector3.new(span, 30, 60), CFrame.new(0, GROUND_TOP + height, bz), Enum.Material.Glacier, parent)
	end
	-- A frozen lake across the track: flat and below the crash height, just for looks.
	part({
		Name = "FrozenLake",
		Size = Vector3.new(TrackConfig.Width, 0.4, 400),
		Position = Vector3.new(0, GROUND_TOP + 0.1, zAt(b.StartMeters + (b.EndMeters - b.StartMeters) * 0.3)),
		Color = Color3.fromRGB(170, 215, 240),
		Material = Enum.Material.Ice,
		CanQuery = false,
	}, parent)
end

local function sign(text: string, color: Color3, size: UDim2, adornee: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = size
	gui.LightInfluence = 0
	gui.MaxDistance = 1500
	gui.AlwaysOnTop = false
	gui.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = adornee
end

local function buildMarkers(parent: Instance)
	local lastMeters = TrackConfig.Biomes[#TrackConfig.Biomes].EndMeters
	local poleX = TrackConfig.CorridorHalfWidth + 25
	for m = TrackConfig.MarkerEveryMeters, lastMeters, TrackConfig.MarkerEveryMeters do
		local z = zAt(m)
		local gate = m % TrackConfig.GateEveryMeters == 0
		local color = if gate then Color3.fromRGB(255, 200, 40) else Color3.new(1, 1, 1)
		local h = if gate then 150 else 70
		for _, side in { -1, 1 } do
			local pole = part({
				Name = "Pole",
				Size = Vector3.new(4, h, 4),
				Position = Vector3.new(side * poleX, GROUND_TOP + h / 2, z),
				Color = color,
				Material = if gate then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CanCollide = false,
				CanQuery = false,
			}, parent)
			if not gate then
				sign(`{m} m`, color, UDim2.fromScale(30, 10), pole)
				local gui = pole:FindFirstChild("Label") :: BillboardGui
				gui.StudsOffset = Vector3.new(0, h / 2 + 8, 0)
			end
		end
		if gate then
			local beam = part({
				Name = "GateBeam",
				Size = Vector3.new(poleX * 2 + 4, 6, 4),
				Position = Vector3.new(0, GROUND_TOP + h, z),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
			}, parent)
			sign(`{m} m`, color, UDim2.fromScale(80, 24), beam)
			local gui = beam:FindFirstChild("Label") :: BillboardGui
			gui.StudsOffset = Vector3.new(0, 18, 0)
		end
	end
	-- Biome name at each biome's start.
	for _, b in TrackConfig.Biomes do
		if b.StartMeters > 0 then
			local anchor = part({
				Name = b.Id .. "Sign",
				Size = Vector3.new(1, 1, 1),
				Position = Vector3.new(0, GROUND_TOP + 230, zAt(b.StartMeters)),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
			}, parent)
			sign(string.upper(b.Name), Color3.fromRGB(255, 240, 220), UDim2.fromScale(160, 40), anchor)
		end
	end
end

function Track.build()
	local old = workspace:FindFirstChild("Track")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Track"
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = root
	local scen = Instance.new("Folder")
	scen.Name = "Scenery"
	scen.Parent = root
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = root

	local rng = Random.new(TrackConfig.Seed)
	buildGround(ground)
	for _, b in TrackConfig.Biomes do
		if b.Id == "Meadow" then
			buildMeadow(rng, b, scen)
		elseif b.Id == "Canyon" then
			buildCanyon(rng, b, scen)
		elseif b.Id == "Glacier" then
			buildGlacier(rng, b, scen)
		end
	end
	buildMarkers(markers)
	root.Parent = workspace
	folder, scenery = root, scen
end

-- Is anything solid on the track inside this box? Used by Run to end a run on a crash.
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
function Track.hits(cframe: CFrame, size: Vector3): boolean
	if not scenery then
		return false
	end
	overlap.FilterDescendantsInstances = { scenery }
	return #workspace:GetPartBoundsInBox(cframe, size, overlap) > 0
end

function Track.start()
	Track.build()
	local count = 0
	for _, d in (folder :: Folder):GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	print(("[Track] built %d parts"):format(count))
end

return Track
