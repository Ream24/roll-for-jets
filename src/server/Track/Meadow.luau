--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local TrackConfig = require(Config:WaitForChild("Track"))
local Flight = require(Config:WaitForChild("Flight"))
local Models = require(Config:WaitForChild("Models"))
local S = require(Config:WaitForChild("Scenery"))
local Assets = require(script.Parent.Parent:WaitForChild("Assets"))
local Meadow = {}
local M = S.Meadow
local v = Vector3.new

-- Both biomes use the same material-split FBX convention as Plane/Meshes.
-- Keep it here so neither the shared config nor Track's dispatch needs server assets.
local function template(name: string): { MeshPart }?
	local ids = (Models :: any).Scenery
	local id = ids and ids[name]
	if type(id) ~= "number" or id <= 0 then
		return nil
	end
	local model, problem = Assets.load(id)
	if not model then
		warn("[Track] Using stand-in for", name, problem)
		return nil
	end
	local pieces: { MeshPart } = {}
	local bounds = Instance.new("Model")
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") then
			local prefix, paint = string.match(item.Name, "^([^_]+)_(.+)$")
			if paint and S.Colors[paint] and (prefix == name or (name == "Windmill" and prefix == "Blades")) then
				local part = item:Clone()
				part:ClearAllChildren()
				part.TextureID = ""
				part.Color = S.Colors[paint]
				part.Material = S.Materials[paint] or Enum.Material.SmoothPlastic
				part.Parent = bounds
				table.insert(pieces, part)
			end
		end
	end
	model:Destroy()
	if #pieces ~= S.MeshCounts[name] then
		bounds:Destroy()
		warn("[Track] Incomplete scenery kit", name)
		return nil
	end
	-- Large FBXs may need uniform downscaling in Studio. Fit the entire kit
	-- once by height, retaining the relative offsets of all material pieces.
	local center, extent = bounds:GetBoundingBox()
	local origin = center.Position - Vector3.yAxis * extent.Y / 2
	local ratio = S.Size[name].Y / extent.Y
	for _, part in pieces do
		part.Parent = nil
		part.Size *= ratio
		part.CFrame = part.CFrame.Rotation + (part.Position - origin) * ratio
	end
	bounds:Destroy()
	return pieces
end

function Meadow.scene(scenery: Instance, decor: Instance)
	local loaded: { [string]: { MeshPart } } = {}
	local checked: { [string]: boolean } = {}
	local function put(p: BasePart, cf: CFrame, size: Vector3, solid: boolean)
		p.Anchored = true
		p.CanCollide = solid
		p.CanTouch = false
		p.CanQuery = solid
		p.Size = size
		p.CFrame = cf
		p.Parent = if solid then scenery else decor
	end
	local function part(name: string, paint: string, cf: CFrame, size: Vector3, solid: boolean?, round: boolean?)
		local p = Instance.new("Part")
		p.Name = name
		p.Color = S.Colors[paint]
		p.Material = S.Materials[paint] or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		put(p, cf, size, solid == true)
		return p
	end

	local function kit(name: string, base: CFrame, scale: number?)
		if not checked[name] then
			checked[name] = true
			local pieces = template(name)
			if pieces then
				loaded[name] = pieces
			end
		end
		local factor = scale or 1
		local size = S.Size[name] * factor
		local pieces = loaded[name]
		for _, spec in S.Shapes[name] do
			if spec.Solid or not pieces then
				local cf = base
					* CFrame.new(size * spec.At)
					* CFrame.Angles(0, math.rad(spec.WedgeYaw or 0), math.rad(spec.Tilt))
				local p = part(name, spec.Paint, cf, size * spec.Size, spec.Solid, spec.Round)
				if spec.WedgeYaw then
					p.Shape = Enum.PartType.Wedge
				end
				if pieces then
					p.Transparency = 1
				end
			end
		end
		if pieces then
			for _, source in pieces do
				local cf = source.CFrame
				local offset = cf.Rotation + cf.Position * factor
				put(source:Clone(), base * offset, source.Size * factor, false)
			end
		end
	end

	local function at(x: number, meters: number, height: number?, yaw: number?)
		local z = Flight.LaunchPosition.Z - meters * Flight.StudsPerMeter
		return CFrame.new(x, S.Ground + (height or 0), z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end
	local function path(
		name: string,
		paint: string,
		points: { { number } },
		width: number,
		depth: number,
		skip: number?
	)
		for i = 2, #points do
			if i == skip then
				continue
			end
			local a, b = points[i - 1], points[i]
			local start = at(a[1], a[2]).Position
			local finish = at(b[1], b[2]).Position
			local mid = (start + finish) * 0.5
			local cf = CFrame.lookAt(mid, finish) + v(0, depth / 2, 0)
			part(name, paint, cf, v(width, depth, (finish - start).Magnitude + S.JoinOverlap))
			-- Round off the outer bank of each bend.
			if i < #points then
				local cap = part(
					name,
					paint,
					at(b[1], b[2], depth / 2) * CFrame.Angles(0, 0, math.pi / 2),
					v(depth, width, width)
				)
				cap.Shape = Enum.PartType.Cylinder
			end
		end
	end
	return { part = part, kit = kit, at = at, path = path, loaded = loaded }
end
local function clearing(side: number, d: number): boolean
	for _, zone in M.Clearings do
		if zone[1] == side and d >= zone[2] and d <= zone[3] then
			return true
		end
	end
	return false
end

function Meadow.build(rng: Random, biome: TrackConfig.Biome, scenery: Instance, decor: Instance)
	local scene = Meadow.scene(scenery, decor)
	local part, at, kit = scene.part, scene.at, scene.kit
	local span = biome.EndMeters - biome.StartMeters

	local function tree(base: CFrame)
		local variant = M.Species[rng:NextInteger(1, #M.Species)]
		local scale = rng:NextNumber(M.TreeScale[1], M.TreeScale[2])
		kit(variant, base * CFrame.Angles(0, math.rad(rng:NextNumber(-M.TreeYaw, M.TreeYaw)), 0), scale)
	end
	-- Query boxes are wholly inside the mound, never the corners of its visual bounds.
	local function mound(base: CFrame, w: number, h: number, d: number, peak: boolean)
		local body =
			part(if peak then "Peak" else "Hill", if peak then "Stone" else "Grass", base, v(w, 2 * h, d), false, true)
		if peak then
			local f = M.PeakCap
			part("Summit", "Snow", base * CFrame.new(0, h * (1 - f / 2), 0), v(w * f, 2 * h * f, d * f), false, true)
		else
			body.Color = biome.Ground:Lerp(S.Colors.Leaf, rng:NextNumber(0, M.HillTint))
		end
		local function core(width: number, height: number)
			local box = part(
				"Hillside",
				"Grass",
				base * CFrame.new(0, h * height / 2, 0),
				v(w * width, h * height, d * width),
				true
			)
			box.Transparency = 1
		end
		core(M.CoreWidth, M.CoreHeight)
		core(M.CrownWidth, M.CrownHeight)
	end
	for _, side in S.Sides do
		for bandIndex, band in M.Bands do
			local margin = band.Depth / (2 * Flight.StudsPerMeter)
			for i = 1, band.Count do
				local d = biome.StartMeters + math.clamp((i - 0.5) * span / band.Count, margin, span - margin)
				if bandIndex == 1 and clearing(side, d) then
					continue
				end
				local h = rng:NextNumber(band.Low, band.High)
				local base = at(side * (band.X + rng:NextNumber(-M.HillJitter, M.HillJitter)), d)
				mound(base, band.Width, h, band.Depth, false)
				-- Jitter a fan of trees, then evaluate the exact surface at each trunk.
				for j = 1, band.Trees do
					local angle = (j + rng:NextNumber()) * math.pi * 2 / band.Trees
					local r = M.TreeRadius * math.sqrt(rng:NextNumber())
					local y = h * math.sqrt(1 - r * r) - M.TreeInset
					tree(
						base * CFrame.new(math.cos(angle) * r * band.Width / 2, y, math.sin(angle) * r * band.Depth / 2)
					)
				end
			end
		end
		for i = 1, M.Peaks do
			local d = biome.StartMeters + (i - 0.5) * span / M.Peaks
			mound(at(side * M.PeakX, d), M.PeakWidth, rng:NextNumber(M.PeakLow, M.PeakHigh), M.PeakDepth, true)
		end
		for i = 1, M.GroveCount do
			local d = M.GroveMinMeters + (M.GroveMaxMeters - M.GroveMinMeters) * (i - 0.5) / M.GroveCount
			if not clearing(side, d) then
				for _ = 1, M.GroveSize do
					local x = side * rng:NextNumber(M.GroveX, M.GroveX + M.GroveWidth)
					local meters = d + rng:NextNumber(-M.GroveSpread, M.GroveSpread) / Flight.StudsPerMeter
					local marker = math.round(meters / TrackConfig.MarkerEveryMeters) * TrackConfig.MarkerEveryMeters
					if math.abs(meters - marker) < M.MarkerClearance then
						meters = marker + M.MarkerClearance
					end
					tree(at(x, meters))
				end
			end
		end
	end

	scene.path("Riverbank", "Sand", M.River, M.BankWidth, M.BankDepth)
	scene.path("River", "Water", M.River, M.WaterWidth, M.WaterDepth)
	scene.path("DirtRoad", "Dirt", M.Road, M.RoadWidth, M.RoadDepth, M.CrossingSegment)
	kit("Bridge", at(0, M.BridgeAt))
	for _, side in S.Sides do
		local deck = S.Size.Bridge.Y * S.Shapes.Bridge[1].At.Y
		local angle = math.atan2(deck, M.RampLength)
		local x = (S.Size.Bridge.X + M.RampLength) * 0.5
		part(
			"Approach",
			"Honey",
			at(side * x, M.BridgeAt, deck / 2) * CFrame.Angles(0, 0, -side * angle),
			v(M.RampLength / math.cos(angle), M.RoadDepth, M.RoadWidth)
		)
	end
	part("Lake", "Water", at(M.LakeX, M.LakeAt, M.LakeDepth), M.Lake, false, true)
	part("Jetty", "Honey", at(M.JettyX, M.JettyAt, M.DockHeight), M.DockSize)
	for i = 1, M.Posts do
		local x = M.JettyX + M.DockSize.X * ((i - 0.5) / M.Posts - 0.5)
		for _, side in S.Sides do
			part(
				"Bollard",
				"Bark",
				at(x, M.JettyAt, M.PostSize.Y / 2) * CFrame.new(0, 0, side * M.DockSize.Z / 2),
				M.PostSize
			)
		end
	end

	kit("Barn", at(M.BarnX, M.BarnAt, 0, -90))
	kit("Windmill", at(M.MillX, M.MillAt, 0, 180))
	part("Field", "Dirt", at(M.FieldX, M.FieldAt, M.FieldSize.Y / 2), M.FieldSize)
	for i = 1, M.Furrows do
		local x = M.FieldX + M.FieldSize.X * ((i - 0.5) / M.Furrows - 0.5)
		part("Crop", "Lime", at(x, M.FieldAt, M.FurrowSize.Y / 2), M.FurrowSize)
	end
	for i = 1, M.FenceCount do
		local offset = (i - 0.5 - M.FenceCount / 2) * S.Size.Fence.X
		kit("Fence", at(M.FenceX, M.FenceAt, 0, 90) * CFrame.new(offset, 0, 0))
	end
	for i = 1, M.HayCount do
		local base = at(M.HayX, M.HayAt, M.HaySize.Y / 2) * CFrame.new(0, 0, -i * M.HayGap)
		part("Bale", "Sand", base, M.HaySize).Shape = Enum.PartType.Cylinder
	end
	for _, p in M.Oaks do
		kit("Oak", at(p[1], p[2]))
	end
	-- Preserve open water and bare road at bends as well as straight segments.
	local function nearPath(pos: Vector3, points: { { number } }, width: number)
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local start = at(a[1], a[2]).Position
			local delta = at(b[1], b[2]).Position - start
			local t = math.clamp((pos - start):Dot(delta) / delta:Dot(delta), 0, 1)
			if (start + delta * t - pos).Magnitude < width / 2 + M.PatchRadius then
				return true
			end
		end
		return false
	end
	for _, side in S.Sides do
		for _ = 1, M.Patches do
			local x = rng:NextNumber(M.PatchX[1], M.PatchX[2]) * side
			local d = rng:NextNumber(M.PatchMeters[1], M.PatchMeters[2])
			local base = at(x, d)
			local id = M.Shrubs[rng:NextInteger(1, #M.Shrubs)]
			local color = M.Blossoms[rng:NextInteger(1, #M.Blossoms)]
			if nearPath(base.Position, M.River, M.BankWidth) or nearPath(base.Position, M.Road, M.RoadWidth) then
				continue
			end
			kit(id, base)
			for j = 1, M.Flowers do
				local angle = math.pi * 2 * j / M.Flowers
				part(
					"Flowers",
					color,
					base * CFrame.new(M.PatchRadius * math.cos(angle), M.FlowerHeight, M.PatchRadius * math.sin(angle)),
					M.FlowerSize,
					false,
					true
				)
			end
		end
	end
end

return Meadow
