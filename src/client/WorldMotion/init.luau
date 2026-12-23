--!strict
-- Scenery motion (#94), client only: plays Astra's animated worlds on the kits that
-- client/WorldScenery builds. Rows that move sit in their own Model under workspace.WorldScenery with the
-- attributes World, Row, Kit and Root (the rest pivot). Nothing here touches collisions, crash
-- boxes or runs; every client moves its own copy.
--
-- Motion follows assets/scenery/motion (README, src/trajectories.py, src/surfAnimals.py,
-- src/breach.py), rewritten in game axes (Blender x, y, z -> game X, -Z, Y). The Blender clips
-- are seven seconds long; here the same curves run forever. Things that travel in a straight line
-- (clouds, the train, boats, birds, lanterns) loop over Config/WorldMotion Drift studs and fade
-- out and back in at the ends, so nothing snaps.
--
-- Flex tracks bend meshes in Blender. Roblox can't bend a plain MeshPart, so trees, palms and
-- blossoms sway as a whole from their base instead, and the aurora curtain drifts.
--
-- Weather events become particle volumes. The magma streams are hazards and live with the run
-- code, not here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Cfg = require(Config:WaitForChild("WorldMotion"))
local Flight = require(Config:WaitForChild("Flight"))
local TrackConfig = require(Config:WaitForChild("Track"))

local WorldMotion = {}

type Piece = { part: BasePart, offset: CFrame }
type Row = {
	model: Model,
	root: CFrame,
	kit: string,
	pieces: { Piece },
	family: string,
	sway: number?, -- flex sway gain (radians), nil if the row doesn't sway
	breach: any?, -- dolphin jump track
	z0: number,
	a: number, -- rest X, Blender-space x (phase input)
	b: number, -- rest -Z relative to the world start, Blender-space y (phase input)
	opacity: number,
	lastTime: number?,
	pose: Pose?, -- Astra's sampled world-space track (Kestrel, #106)
}

local rows: { [Model]: Row } = {}
-- A sampled rigid track (#106 motion.json): `hz` poses of 12 numbers (XYZ, then the row-major
-- rotation) over `seconds`, for the kit pivot in world space. The last pose is an inclusive endpoint.
type Pose = { frames: { CFrame }, hz: number, seconds: number }
local tracksByWorld: { [string]: { breach: { [number]: any }, flex: { [string]: string }, pose: { [number]: Pose } } } =
	{}

-- Flex profiles that sway, with Astra's gain turned into a lean angle at the top.
local SWAY: { [string]: number } = {
	Pines = 0.028,
	fir = 0.028,
	Spruce = 0.028,
	Orchard = 0.03,
	orchard = 0.03,
	Sakura = 0.03,
	Palms = 0.085,
	Wheat = 0.05,
	Blade = 0.08,
	field = 0.025,
	Flowers = 0.035,
	Curtain = 0, -- drifts instead, see below
}

local FAMILIES = {
	"Spinner",
	"SunKoi",
	"FlightBird",
	"Sails",
	"Engine",
	"Carriage",
	"Balloon",
	"Aerostat",
	"Dhow",
	"Boat",
	"Lantern",
	"Cirrus",
	"Cloud",
}

local function familyOf(kit: string): string
	for _, f in FAMILIES do
		if string.find(kit, f, 1, true) then
			return f
		end
	end
	return ""
end

local function worldStartZ(worldId: string): number
	for _, b in TrackConfig.Biomes do
		if b.World == worldId then
			return Flight.LaunchPosition.Z - b.StartMeters * Flight.StudsPerMeter
		end
	end
	return 0
end

local function motionOf(worldId: string)
	local cached = tracksByWorld[worldId]
	if cached then
		return cached
	end
	local entry: { breach: { [number]: any }, flex: { [string]: string }, pose: { [number]: Pose } } =
		{ breach = {}, flex = {}, pose = {} }
	local folder = Shared:WaitForChild("Art"):FindFirstChild("WorldMotion")
	local m = folder and folder:FindFirstChild(worldId)
	if m then
		local data = require(m :: ModuleScript) :: any
		for _, t in data.tracks or {} do
			if t.kind == nil and t.row and t.poses and data.hz then
				-- Kestrel-style tracks: no kind, one shared hz and length for the file.
				local frames = table.create(#t.poses)
				for i, p in t.poses do
					frames[i] = CFrame.new(p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11], p[12])
				end
				entry.pose[t.row] = { frames = frames, hz = data.hz, seconds = data.seconds }
			elseif t.kind == "breach" and t.row then
				entry.breach[t.row] = t
			elseif t.kind == "flex" and t.kit then
				entry.flex[t.kit] = t.profile
			end
		end
	end
	tracksByWorld[worldId] = entry
	return entry
end

local function add(model: Model)
	if rows[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:GetAttribute("Root")
	local kit = model:GetAttribute("Kit")
	local worldId = model:GetAttribute("World")
	local rowIndex = model:GetAttribute("Row")
	if typeof(root) ~= "CFrame" or type(kit) ~= "string" or type(worldId) ~= "string" then
		return
	end
	local pieces: { Piece } = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			table.insert(pieces, { part = d, offset = root:ToObjectSpace(d.CFrame) })
		end
	end
	if #pieces == 0 then
		return
	end
	local motion = motionOf(worldId)
	local jump = if type(rowIndex) == "number" then motion.breach[rowIndex] else nil
	if jump then
		for _, piece in pieces do
			piece.part.Size *= jump.scale
			local cf = piece.offset
			piece.offset = cf.Rotation + cf.Position * jump.scale
		end
	end
	local profile = motion.flex[kit]
	local pose = if type(rowIndex) == "number" then motion.pose[rowIndex] else nil
	local z0 = worldStartZ(worldId)
	rows[model] = {
		model = model,
		root = root,
		kit = kit,
		pieces = pieces,
		-- A sampled track replaces the family curves, so turning sails or cloud banks never move twice.
		family = if pose then "" else familyOf(kit),
		pose = pose,
		sway = profile and SWAY[profile] or nil,
		breach = jump,
		z0 = z0,
		a = root.X,
		b = -(root.Z - z0),
		opacity = 1,
	}
end

-- A drifting offset that loops over `span` studs: returns the distance travelled within the loop
-- and how visible it is (fades near both ends).
local function drift(t: number, speed: number, span: number, phase: number): (number, number)
	local d = (speed * t + phase) % span
	local u = d / span
	local f = Cfg.FadeFraction
	local alpha = if u < f then u / f elseif u > 1 - f then (1 - u) / f else 1
	return d - span / 2, alpha
end

-- The row's pose at time t (rest pose if it has no rule), plus how visible it is.
local function poseOf(r: Row, t: number): (CFrame, number)
	local root, a, b = r.root, r.a, r.b
	local f = r.family
	local s = math.sin
	if f == "Sails" then
		-- Wrap first: CFrame angles are single precision and server time is around 1.8e9 s.
		return root * CFrame.Angles(0, 0, -((0.59 * t) % (2 * math.pi))), 1
	elseif f == "Engine" or f == "Carriage" then
		local d, alpha = drift(t, 19, Cfg.Drift.Train, 0)
		return CFrame.new(d, 0, 0) * root, alpha
	elseif f == "Balloon" or f == "Aerostat" then
		local off = Vector3.new(76 * s(t * 0.39 + b * 0.013), 29 * s(t * 0.81 + a * 0.015), 0)
		return CFrame.new(off) * root * CFrame.Angles(0, 0, -0.08 * s(t * 1.6 + a)), 1
	elseif f == "Cirrus" or f == "Cloud" then
		local d, alpha = drift(t, 11, Cfg.Drift[f], a)
		return CFrame.new(d, 0, 0) * root, alpha
	elseif f == "Dhow" or f == "Boat" then
		local d, alpha = drift(t, 12, Cfg.Drift.Boat, b)
		local off = Vector3.new(11 * s(t * 0.7), 1.4 * s(t * 2.7 + b), -d)
		return CFrame.new(off) * root * CFrame.Angles(0, 0, -0.074 * s(t * 2.2 + a)), alpha
	elseif f == "Lantern" then
		local d, alpha = drift(t, 7, Cfg.Drift.Lantern, a * 3)
		local off = Vector3.new(30 * s(t * 0.61 + b), 29 * s(a + 0.6 * t) + d, 0)
		return CFrame.new(off) * root * CFrame.Angles(0, 0, -0.16 * s(t * 1.7 + a)), alpha
	elseif f == "FlightBird" then
		-- Astra's birds climb away along +X and -Z at 45 and 32 studs/s.
		local span = Cfg.Drift.FlightBird
		local d, alpha = drift(t, 55, span, b)
		local k = (d + span / 2) / 55
		local off = Vector3.new(-129 + 45 * k, 18 * s(t * 1.8 + b * 0.01), -32 * k)
		return CFrame.new(off) * root * CFrame.Angles(0, 0, -0.21 * s(t * 2 + b)), alpha
	elseif f == "SunKoi" then
		local off = Vector3.new(74 * s(t * 0.74 + b * 0.005), 29 * s(t * 1.45 + a), -37 * math.cos(a + t * 1.1))
		return CFrame.new(off) * root * CFrame.Angles(0, 0, -0.34 * math.cos(t * 1.45 + a)), 1
	end
	return root, 1
end

-- One shared clock wrapped to the track length, linear between neighbouring samples (CFrame:Lerp
-- takes the shortest arc). Wrapping lands exactly on the first pose and never blends the last
-- pose into the first, so the train's reset stays hidden inside the tunnels.
local function samplePose(p: Pose, t: number): CFrame
	local n = #p.frames
	local k = (t % p.seconds) * p.hz
	local i = math.min(math.floor(k), n - 2)
	return p.frames[i + 1]:Lerp(p.frames[i + 2], math.clamp(k - i, 0, 1))
end

-- Dolphins (README "breach"): one jump per seven-second clip, drawn a little before and after
-- the jump underwater, hidden the rest of the time.
local function breachPose(r: Row, t: number): CFrame?
	local j = r.breach
	local clip = 7
	local u = ((t % clip) - j.start) / j.seconds
	local pad = Cfg.DolphinUnderwater
	if u < -pad or u > 1 + pad then
		return nil
	end
	local c, sn = math.cos(j.yaw), math.sin(j.yaw)
	local origin = Vector3.new(j.origin[1], j.origin[2], j.origin[3] + r.z0)
	local pos = origin + Vector3.new(j.span * u * c, 4 * j.rise * u * (1 - u), -j.span * u * sn)
	local tangent = Vector3.new(j.span * c, 4 * j.rise * (1 - 2 * u), -j.span * sn)
	-- Local +X is the beak; keep the dorsal fin up.
	local look = tangent.Unit
	local right = look:Cross(Vector3.yAxis)
	if right.Magnitude < 1e-3 then
		right = Vector3.zAxis
	end
	right = right.Unit
	local up = right:Cross(look)
	local frame = CFrame.fromMatrix(pos, look, up, look:Cross(up))
	return frame
end

local splashTemplate: ParticleEmitter = (function()
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Cfg.SplashColor)
	e.LightEmission = 0.2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(18, 34)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, -40, 0)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 0
	return e
end)()

local splashAnchor: Part? = nil
local function splash(at: Vector3)
	if not splashAnchor then
		local p = Instance.new("Part")
		p.Name = "DolphinSplash"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.one
		splashTemplate.Parent = p
		p.Parent = workspace.CurrentCamera
		splashAnchor = p
	end
	local anchor = splashAnchor :: Part
	anchor.CFrame = CFrame.new(at)
	splashTemplate:Emit(14)
end

local function setVisible(r: Row, alpha: number)
	if r.opacity == alpha then
		return
	end
	r.opacity = alpha
	for _, p in r.pieces do
		p.part.LocalTransparencyModifier = 1 - alpha
	end
end

local function lowQuality(): boolean
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return true
	end
	local ok, level = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return ok and level > 0 and level < Cfg.LowQualityBelow
end

-- Weather volumes: one box emitter per event, following its 10 Hz poses on a seven-second loop.
local WEATHER: { [string]: { color: Color3, texture: string, speed: number, size: number } } = {
	Sand = { color = Color3.fromRGB(226, 170, 112), texture = "smoke_main", speed = 52, size = 48 },
	Spindrift = { color = Color3.fromRGB(245, 250, 255), texture = "sparkles_main", speed = 8, size = 1.5 },
	Spray = { color = Color3.fromRGB(230, 248, 255), texture = "smoke_main", speed = 6, size = 6 },
	Steam = { color = Color3.fromRGB(240, 240, 240), texture = "smoke_main", speed = 10, size = 14 },
	Vortex = { color = Color3.fromRGB(214, 160, 110), texture = "smoke_main", speed = 28, size = 32 },
	Cloudbank = { color = Color3.fromRGB(255, 255, 255), texture = "smoke_main", speed = 4, size = 86 },
	Ash = { color = Color3.fromRGB(90, 84, 84), texture = "smoke_main", speed = 9, size = 22 },
	PassThrough = { color = Color3.fromRGB(255, 255, 255), texture = "smoke_main", speed = 5, size = 74 },
}

type Weather = {
	part: Part,
	poses: { any },
	emitter: ParticleEmitter,
	rate: number,
	z0: number,
	active: boolean,
	repeats: number,
	span: number,
}
local weather: { Weather } = {}

local function buildWeather(low: boolean)
	local folder = Shared:WaitForChild("Art"):FindFirstChild("WorldMotion")
	if not folder then
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = "WorldWeather"
	for _, m in folder:GetChildren() do
		local data = require(m :: ModuleScript) :: any
		local z0 = worldStartZ(m.Name)
		local span = 0
		for _, biome in TrackConfig.Biomes do
			if biome.World == m.Name then
				span = (biome.EndMeters - biome.StartMeters) * Flight.StudsPerMeter
			end
		end
		for _, ev in data.events or {} do
			local look = WEATHER[ev.type]
			if look and ev.poses and #ev.poses > 0 then
				local p = Instance.new("Part")
				p.Name = ev.type
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Transparency = 1
				local p0 = ev.poses[1]
				p.Size = Vector3.new(p0[4] * 2, p0[5] * 2, p0[6] * 2)
				p.CFrame = CFrame.new(p0[1], p0[2], p0[3] + z0)
				local e = Instance.new("ParticleEmitter")
				e.Shape = Enum.ParticleEmitterShape.Box
				e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
				e.Texture = `rbxasset://textures/particles/{look.texture}.dds`
				e.Color = ColorSequence.new(look.color)
				e.Size = NumberSequence.new(look.size)
				e.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.3, 0.55),
					NumberSequenceKeypoint.new(1, 1),
				})
				e.Lifetime = NumberRange.new(3, 5)
				e.Speed = NumberRange.new(look.speed * 0.5, look.speed)
				e.RotSpeed = NumberRange.new(-20, 20)
				if ev.type == "Sand" then
					e.EmissionDirection = Enum.NormalId.Right
					e.SpreadAngle = Vector2.new(14, 22)
					e.Acceleration = Vector3.new(14, 1, 1)
				end
				e.LightInfluence = 0.6
				-- Astra's density is per cubic stud of the volume; capped to keep phones happy.
				local volume = p.Size.X * p.Size.Y * p.Size.Z
				local cap = if ev.type == "Cloudbank" or ev.type == "PassThrough" then 9 else 24
				local rate = math.clamp(ev.density * volume * 0.004, 2, if low then 7 else cap)
				e.Rate = 0
				e.Parent = p
				p.Parent = holder
				-- Repeat weather fronts down long stretches using the same emitter pool.
				local repeatFront = ev.type == "Sand"
					or ev.type == "Vortex"
					or ev.type == "Spindrift"
					or ev.type == "PassThrough"
					or ev.type == "Cloudbank"
				local period = if repeatFront then 2800 else 0
				table.insert(weather, {
					part = p,
					poses = ev.poses,
					emitter = e,
					rate = rate,
					z0 = z0,
					active = false,
					repeats = period,
					span = span,
				})
			end
		end
	end
	holder.Parent = workspace
end

function WorldMotion.start()
	task.spawn(function()
		local decor = workspace:WaitForChild("WorldScenery", 120)
		if not decor then
			return
		end
		local function consider(d: Instance)
			if d:IsA("Model") and d:GetAttribute("Kit") then
				add(d)
			end
		end
		for _, d in decor:GetDescendants() do
			consider(d)
		end
		-- client/WorldScenery builds and clears sections as the camera moves; pick rows up as they arrive.
		decor.DescendantAdded:Connect(function(d)
			if d:IsA("Model") and d:GetAttribute("Kit") then
				task.defer(add, d)
			end
		end)
		decor.DescendantRemoving:Connect(function(d)
			if d:IsA("Model") then
				rows[d] = nil
			end
		end)

		local low = lowQuality()
		buildWeather(low)
		local moveR = if low then Cfg.LowMoveRadius else Cfg.MoveRadius
		local swayR = if low then Cfg.LowSwayRadius else Cfg.SwayRadius
		-- Motion is purely local. Sample the curves once per displayed frame.
		-- A small clock avoids single-precision stepping in world transforms.
		local t = workspace:GetServerTimeNow() % 4200
		local parts: { BasePart } = {}
		local frames: { CFrame } = {}

		RunService.PreRender:Connect(function(dt)
			t += dt
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			local eye = camera.CFrame.Position
			table.clear(parts)
			table.clear(frames)
			for _, r in rows do
				local dist = (r.root.Position - eye).Magnitude
				local pose: CFrame? = nil
				local alpha = 1
				if r.breach then
					alpha = 0
					if dist < moveR then
						pose = breachPose(r, t)
						alpha = if pose then 1 else 0
						-- Each contact is authored at the beak, before and after the chest
						-- crosses the surface. Skip stale splashes after streaming or a pause.
						local previous = r.lastTime
						if previous and t - previous < 0.25 then
							for _, hit in r.breach.contacts do
								local stamp = t - (t - hit.seconds) % 7
								if stamp > previous then
									local p = hit.position
									splash(Vector3.new(p[1], p[2], p[3] + r.z0))
								end
							end
						end
						r.lastTime = t
					end
				elseif r.pose then
					-- Always played: these rows only exist near the hangars, and the train must keep
					-- its schedule through the tunnels even when the camera is far off.
					pose = samplePose(r.pose, t)
				elseif r.family ~= "" then
					if dist < moveR then
						pose, alpha = poseOf(r, t)
					end
				elseif r.sway then
					if dist < swayR and r.sway > 0 then
						local lean = r.sway * math.sin(t * 2 + r.a * 0.024 + r.b * 0.062)
						local side = r.sway * 0.5 * math.sin(t * 1.65 + r.a * 0.053)
						pose = r.root * CFrame.Angles(side, 0, lean)
					elseif r.kit:find("Curtain", 1, true) and dist < moveR then
						local t2 = t * 1.2 + r.a * 0.007
						pose = CFrame.new(0, 21 * math.sin(t * 1.35 + r.a * 0.009), -30 * math.sin(t2)) * r.root
					end
				end
				if pose then
					for _, piece in r.pieces do
						table.insert(parts, piece.part)
						table.insert(frames, pose * piece.offset)
					end
				end
				if r.breach or r.family ~= "" then
					setVisible(r, alpha)
				end
			end
			if #parts > 0 then
				workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			end
			-- Interpolate both centre and extent. The seven-second samples include
			-- both endpoints. Fade the emission across resets, leaving old mist in place.
			local k = (t % 7) * 10
			for _, w in weather do
				local n = #w.poses
				local i = math.min(math.floor(k) + 1, n)
				local a, b = w.poses[i], w.poses[math.min(n, i + 1)]
				local base = w.z0
				if w.repeats > 0 then
					local start = w.poses[1][3]
					local last = math.max(0, math.floor((w.span + start - 150) / w.repeats))
					local cycle = math.clamp(math.round((base + start - eye.Z) / w.repeats), 0, last)
					base -= cycle * w.repeats
				end
				local origin = Vector3.new(a[1], a[2], a[3] + base)
				local near = (origin - eye).Magnitude < math.min(moveR, 1350)
				if near then
					local u = k % 1
					local to = Vector3.new(b[1], b[2], b[3] + base)
					local radius = Vector3.new(a[4], a[5], a[6])
					local target = Vector3.new(b[4], b[5], b[6])
					w.part.Position = origin:Lerp(to, u)
					w.part.Size = radius:Lerp(target, u) * 2
					local edge = math.min(1, k / 3, (70 - k) / 3)
					w.emitter.Rate = w.rate * edge
					if not w.active then
						w.emitter:Emit(math.ceil(w.rate * edge))
					end
				elseif w.active then
					w.emitter.Rate = 0
				end
				w.active = near
			end
		end)
	end)
end

return WorldMotion
