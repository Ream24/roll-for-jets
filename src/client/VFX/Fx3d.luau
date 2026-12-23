--!strict
-- Astra's 3D effects (task 49; her packs #69 and #70, contracts in assets/vfx/3d/README.md).
-- Every effect is real meshes: the server shares the kits (server/Plane/Auras), this module clones
-- and moves them every frame on this client only.
--   Fx3d.play      one-shot programs from assets/vfx/effects3d.json (hits, explosions, coins, crash
--                  smoke, door steam, muzzle flashes, wingtip streams, speed streaks, the roll pad)
--   Fx3d.flames    a plane's engine flame, boost burn and ignition, and its trail of segments,
--                  from assets/vfx/flames.json
-- Curves are { {age, value}, ... } over the piece's normalized age, interpolated linearly.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Art = Shared:WaitForChild("Art")
local Programs = require(Art:WaitForChild("Effects3d")) :: any
local FlameArt = require(Art:WaitForChild("Flames")) :: any
local Muzzles = require(Art:WaitForChild("Muzzles")) :: any
local BoostMount = require(Shared:WaitForChild("BoostMount"))

local JetBlast = require(script.Parent:WaitForChild("JetBlast"))
local Fx3d = {}

local TAU = 2 * math.pi
local CRUISE = 450 -- studs/s: Astra's previews fly at this speed (speedStretch reaches max here)

-- Which bank holds each program (the Weapon_<Tier> banks are picked by the caller).
local BANK_OF: { [string]: string } = {
	HitSpark = "Flight",
	Explosion = "Flight",
	BombBlast = "Flight",
	CrashSmoke = "Flight",
	CoinBurst = "Flight",
	SpeedStreaks = "Flight",
	DoorSteam = "Steam",
	PadCharge = "Pad",
	RollBeam = "Pad",
	LandBurst = "Pad",
}
-- The direction an effect fires along (cones and rings spread around it), in the origin's space.
local AXIS: { [string]: Vector3 } = {
	MuzzleFlash = Vector3.new(0, 0, -1),
	WingtipStream = Vector3.new(0, 0, 1),
	SpeedStreaks = Vector3.new(0, 0, 1),
}
local FLIP_X: { [string]: boolean } = { CoinBurst = true } -- coins flip around X, the rest spin around Y

---------------------------------------------------------------------------------------------
-- Curves and kits

local function curve(points: { any }, u: number): number
	local prev = points[1]
	if u <= prev[1] then
		return prev[2]
	end
	for i = 2, #points do
		local p = points[i]
		if u <= p[1] then
			local span = p[1] - prev[1]
			local f = if span > 0 then (u - prev[1]) / span else 1
			return prev[2] + (p[2] - prev[2]) * f
		end
		prev = p
	end
	return prev[2]
end

local function colorCurve(points: { any }, u: number): Color3
	local function rgb(v: { number }): Color3
		return Color3.fromRGB(v[1], v[2], v[3])
	end
	local prev = points[1]
	if u <= prev[1] then
		return rgb(prev[2])
	end
	for i = 2, #points do
		local p = points[i]
		if u <= p[1] then
			local span = p[1] - prev[1]
			local f = if span > 0 then (u - prev[1]) / span else 1
			return rgb(prev[2]):Lerp(rgb(p[2]), f)
		end
		prev = p
	end
	return rgb(prev[2])
end

local function vec(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- A kit folder's model by name, or nil if it isn't loaded (yet). Never waits long.
local function kit(folderName: string, name: string): Model?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

function Fx3d.bank(name: string): Model?
	return kit("FxBanks", name)
end

function Fx3d.flameKit(tier: string): Model?
	return kit("FlameKits", tier)
end

local holder: Folder? = nil
local function world(): Folder
	if holder and holder.Parent then
		return holder
	end
	local f = Instance.new("Folder")
	f.Name = "Fx3d"
	f.Parent = Workspace
	holder = f
	return f
end

local function copy(template: MeshPart): MeshPart
	local p = template:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

---------------------------------------------------------------------------------------------
-- One-shot pieces: one loop moves every live piece.

type Live = {
	part: MeshPart,
	rest: CFrame, -- the piece's authored offset from the effect's origin
	size: Vector3,
	base: number, -- the material's own transparency
	origin: CFrame, -- in world space, or in `follow`'s space when following
	follow: BasePart?,
	offset: Vector3,
	dir: Vector3,
	speed: number,
	drag: number,
	gravity: number,
	spin: number, -- radians per second
	flipX: boolean,
	zturn: number, -- extra turn about the origin's Z (Infinite trail links)
	zspin: number,
	scale: number,
	born: number,
	life: number,
	spec: any, -- scale / transparency / color curves
	fixedColor: Color3?,
}

local live: { Live } = {}

local function randomUnit(rng: Random): Vector3
	return rng:NextUnitVector()
end

-- A direction within `angle` degrees of `axis`.
local function inCone(rng: Random, axis: Vector3, angle: number): Vector3
	local a = math.rad(angle)
	local cosT = 1 - rng:NextNumber() * (1 - math.cos(a))
	local sinT = math.sqrt(math.max(0, 1 - cosT * cosT))
	local phi = rng:NextNumber() * TAU
	local frame = CFrame.lookAlong(Vector3.zero, axis)
	return frame:VectorToWorldSpace(Vector3.new(sinT * math.cos(phi), sinT * math.sin(phi), -cosT))
end

local function inRing(rng: Random, axis: Vector3): Vector3
	local phi = rng:NextNumber() * TAU
	local frame = CFrame.lookAlong(Vector3.zero, axis)
	return frame:VectorToWorldSpace(Vector3.new(math.cos(phi), math.sin(phi), 0))
end

local rng = Random.new()

export type PlayOptions = {
	wings: string?,
	hull: string?,
	scale: number?,
	follow: BasePart?, -- origin is then in this part's space and the effect rides along
	only: { [string]: boolean }?, -- play only these meshes
	skip: { [string]: boolean }?, -- leave these meshes out
	rebase: Vector3?, -- subtract this point from every piece's rest offset
}

-- Plays a program on `origin` from `bankModel`. Returns false if it can't (no program or bank).
local function run(program: any, name: string, bankModel: Model, origin: CFrame, options: PlayOptions?): boolean
	local opts: PlayOptions = options or {}
	local scale = opts.scale or 1
	local axis = AXIS[name] or Vector3.yAxis
	local now = os.clock()
	local any = false
	for _, piece in program.pieces do
		if (opts.only and not opts.only[piece.mesh]) or (opts.skip and opts.skip[piece.mesh]) then
			continue
		end
		local template = bankModel:FindFirstChild(piece.mesh)
		if not (template and template:IsA("MeshPart")) then
			continue
		end
		local rest = template.CFrame
		if opts.rebase then
			rest = CFrame.new(-opts.rebase) * rest
		end
		local shape = piece.spawn.shape
		for _ = 1, piece.count do
			local dir = if shape == "cone"
				then inCone(rng, axis, piece.spawn.angle)
				elseif shape == "ring" then inRing(rng, axis)
				elseif shape == "sphere" then randomUnit(rng)
				else axis
			local offset = if shape == "point" then Vector3.zero else dir * piece.spawn.radius
			if shape == "point" and piece.speed[2] > 0 then
				dir = randomUnit(rng)
			end
			local part = copy(template)
			part.Parent = world()
			table.insert(live, {
				part = part,
				rest = rest,
				size = template.Size,
				base = template.Transparency,
				origin = origin,
				follow = opts.follow,
				offset = offset,
				dir = dir,
				speed = rng:NextNumber(piece.speed[1], piece.speed[2]),
				drag = piece.drag,
				gravity = piece.gravity,
				spin = math.rad(rng:NextNumber(piece.spin[1], piece.spin[2])),
				flipX = FLIP_X[name] == true,
				zturn = 0,
				zspin = 0,
				scale = scale,
				born = now,
				life = program.lifetime,
				spec = piece,
				fixedColor = nil,
			})
			any = true
		end
	end
	return any
end

-- Plays effects3d.json's `name` at `origin` (a CFrame or a point). `bankName` defaults to the
-- program's own bank. Returns false if the 3D version isn't available, so callers can fall back.
function Fx3d.play(name: string, origin: CFrame | Vector3, options: PlayOptions?, bankName: string?): boolean
	local program = Programs[name]
	local b = Fx3d.bank(bankName or BANK_OF[name] or (string.find(name, "^LandBurst") and "Pad") or name)
	local blast = name == "Explosion" or name == "BombBlast"
	if not program or (not b and not blast) then
		return false
	end
	if GuiService.ReducedMotionEnabled and name ~= "HitSpark" then
		return true -- handled: nothing to show
	end
	local cf = if typeof(origin) == "Vector3" then CFrame.new(origin) else origin
	if blast then
		local opts: PlayOptions = options or {}
		JetBlast.play(program, b, cf, opts.scale or 1, name == "BombBlast", opts.wings, opts.hull, world())
		return true
	end
	return if b then run(program, name, b, cf, options) else false
end

function Fx3d.has(name: string): boolean
	return Programs[name] ~= nil and Fx3d.bank(BANK_OF[name] or name) ~= nil
end

local function stepLive()
	local now = os.clock()
	JetBlast.step(now, curve, colorCurve)
	local i = 1
	while i <= #live do
		local l = live[i]
		local t = now - l.born
		if t >= l.life or (l.follow and l.follow.Parent == nil) then
			l.part:Destroy()
			live[i] = live[#live]
			live[#live] = nil
			continue
		end
		local u = t / l.life
		local spec = l.spec
		local s = curve(spec.scale, u)
		local travel = if l.drag > 0 then (1 - math.exp(-l.drag * t)) / l.drag else t
		local pos = l.offset + l.dir * l.speed * travel
		local turn = if l.flipX then CFrame.Angles(l.spin * t, 0, 0) else CFrame.Angles(0, l.spin * t, 0)
		local restScaled = l.rest - l.rest.Position + l.rest.Position * s
		local zturn = CFrame.Angles(0, 0, l.zturn + l.zspin * t)
		local here = l.origin
		if l.follow then
			here = l.follow.CFrame * l.origin
		end
		-- Scale the displacement once. Scaling both the local translation and
		-- the world displacement used to fling debris by scale squared.
		local rel = CFrame.new(pos) * zturn * turn * restScaled
		l.part.CFrame = here * (rel.Rotation + rel.Position * l.scale)
			- Vector3.new(0, 0.5 * l.gravity * t * t * l.scale, 0)
		l.part.Size = l.size * s * l.scale
		local tr = curve(spec.transparency, u)
		l.part.Transparency = 1 - (1 - l.base) * (1 - tr)
		l.part.Color = l.fixedColor or colorCurve(spec.color, u)
		i += 1
	end
end

---------------------------------------------------------------------------------------------
-- Flames on a plane (README "Flames"): the engine flame at the hull's nozzle, the boost burn at
-- each boost nozzle, ignition when a boost starts, and trail segments every 4.4 studs.

-- Astra's flicker noise: bounded, three sines.
local function flicker(phase: number, idx: number): number
	return 0.58 * math.sin(phase * 3.1 + idx) + 0.28 * math.sin(phase * 1.71) + 0.14 * math.cos(phase * 6.41)
end

type FlamePiece = {
	part: MeshPart,
	weld: Weld,
	rest: CFrame, -- the template's offset from its pivot
	size: Vector3,
	tracks: { any },
	idx: number,
	place: CFrame, -- hull space: where the pivot goes and how it is turned
	scale: number,
	burn: boolean, -- shown only while boosting
	base: number,
}

type Plane = {
	model: Model,
	hull: BasePart,
	pieces: { FlamePiece },
	trail: any?,
	trailKit: Model?,
	trailTier: string,
	outlet: Vector3, -- hull space
	last: Vector3?,
	station: number, -- trail stations emitted so far
	travelled: number, -- studs flown since the flames started
	boosting: boolean,
	boostTier: string?,
	nozzles: { { position: Vector3, direction: Vector3, side: number } },
}

local planes: { [Model]: Plane } = {}

-- Tracks per mesh name for one flame recipe.
local function tracksByMesh(list: { any }?): { [string]: { any } }
	local out: { [string]: { any } } = {}
	for _, r in list or {} do
		local mine = out[r.mesh] or {}
		table.insert(mine, r)
		out[r.mesh] = mine
	end
	return out
end

local function addPieces(
	plane: Plane,
	flameKit: Model,
	tracks: { [string]: { any } },
	suffix: string,
	pivot: Vector3,
	place: CFrame,
	scale: number,
	burn: boolean
)
	for name, list in tracks do
		if string.sub(name, -2) ~= suffix then
			continue
		end
		local template = flameKit:FindFirstChild(name)
		if not (template and template:IsA("MeshPart")) then
			continue
		end
		local part = template:Clone()
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local weld = Instance.new("Weld")
		weld.Part0 = plane.hull
		weld.Part1 = part
		weld.C0 = place * CFrame.new(-pivot) * template.CFrame
		weld.Parent = part
		part.Transparency = if burn then 1 else template.Transparency
		part.Parent = plane.model
		table.insert(plane.pieces, {
			part = part,
			weld = weld,
			rest = CFrame.new(-pivot) * template.CFrame,
			size = template.Size,
			tracks = list,
			idx = (tonumber(string.sub(name, -2)) or 1) - 1,
			place = place,
			scale = scale,
			burn = burn,
			base = template.Transparency,
		})
	end
end

-- Starts the flames for a plane. engineTier/hullTier/boost* are tier ids ("Wooden" for starters).
function Fx3d.flames(
	model: Model,
	hull: BasePart,
	engineTier: string,
	hullTier: string,
	mount: BoostMount.Mount?
): boolean
	local spec = FlameArt[engineTier] or FlameArt.Wooden
	local flameKit = Fx3d.flameKit(if FlameArt[engineTier] then engineTier else "Wooden")
	if not spec or not flameKit then
		return false
	end
	local hullSpec = FlameArt[hullTier] or FlameArt.Wooden
	local donor = vec(spec.Ref_EngineNozzle)
	local outlet = vec(hullSpec.Ref_EngineNozzle)
	local plane: Plane = {
		model = model,
		hull = hull,
		pieces = {},
		trail = spec.trail,
		trailKit = flameKit,
		trailTier = engineTier,
		outlet = outlet,
		last = nil,
		station = 0,
		travelled = 0,
		boosting = false,
		boostTier = nil,
		nozzles = {},
	}
	-- The engine flame: the donor's 01 meshes, moved from its nozzle to this hull's.
	addPieces(
		plane,
		flameKit,
		tracksByMesh(spec.engine and spec.engine.tracks),
		"01",
		donor,
		CFrame.new(outlet),
		1,
		false
	)

	-- The boost burn: the boost tier's flame at every moved boost nozzle, a size down to fit a pod.
	if mount then
		local boostSpec = FlameArt[mount.tier]
		local boostKit = Fx3d.flameKit(mount.tier)
		if boostSpec and boostKit then
			plane.boostTier = mount.tier
			plane.nozzles = BoostMount.nozzles(mount)
			local tracks = tracksByMesh(boostSpec.engine and boostSpec.engine.tracks)
			local pivot = vec(boostSpec.Ref_EngineNozzle)
			for _, n in plane.nozzles do
				local turn = if mount.kind == 2 then 0 elseif mount.kind == 0 then n.side * math.pi / 2 else math.pi
				local place = CFrame.new(n.position) * CFrame.Angles(0, 0, turn)
				addPieces(plane, boostKit, tracks, "01", pivot, place, 0.55 * mount.scale, true)
			end
		end
	end
	planes[model] = plane
	return true
end

-- `power`: the takeoff's engine ramp (client/Launch LaunchPower, 0..1), 1 in flight.
local function stepFlame(plane: Plane, t: number, speed: number, power: number)
	local stretchU = math.clamp(speed / CRUISE, 0, 1)
	local grow = 0.35 + 0.65 * power
	for _, p in plane.pieces do
		if p.burn and not plane.boosting then
			p.part.Transparency = 1
			continue
		end
		local factor = Vector3.one
		local spin = 0
		local color: Color3? = nil
		for _, r in p.tracks do
			local phase = t * (r.speed or 0)
			if r.type == "speedStretch" then
				local z = r.min + (r.max - r.min) * (if p.burn then 1 else stretchU)
				factor *= Vector3.new(1, 1, z)
			elseif r.type == "flicker" then
				factor *= Vector3.one + vec(r.scale) * flicker(phase, p.idx)
			elseif r.type == "spin" then
				spin = phase
			elseif r.type == "pulse" then
				local w = 0.5 + 0.5 * math.sin(phase)
				color = Color3.fromRGB(r.colors[1][1], r.colors[1][2], r.colors[1][3])
					:Lerp(Color3.fromRGB(r.colors[2][1], r.colors[2][2], r.colors[2][3]), w)
			end
		end
		local rest = p.rest
		factor *= grow
		local pos = rest.Position * factor * p.scale
		p.weld.C0 = p.place * CFrame.Angles(0, 0, spin) * CFrame.new(pos) * (rest - rest.Position)
		p.part.Size = p.size * factor * p.scale
		p.part.Transparency = p.base
		if color then
			p.part.Color = color
		end
	end
end

-- Trail: a stationary copy of the 90 segment group at every 4.4 studs crossed.
local function stepTrail(plane: Plane, now: number)
	local spec = plane.trail
	local flameKit = plane.trailKit
	if not spec or not flameKit then
		return
	end
	local here = plane.hull.CFrame * plane.outlet
	local last = plane.last
	plane.last = here
	if not last or (here - last).Magnitude > 200 then -- first frame or a teleport: start over
		return
	end
	local dist = (here - last).Magnitude
	if dist <= 0 then
		return
	end
	local step = spec.every
	local fromD = plane.station * step
	local travelled = plane.travelled
	travelled += dist
	plane.travelled = travelled
	local segments: { MeshPart } = {}
	for _, d in flameKit:GetChildren() do
		if d:IsA("MeshPart") and string.sub(d.Name, -2) == "90" then
			table.insert(segments, d)
		end
	end
	local spawned = 0
	while fromD + step <= travelled and spawned < 6 do
		plane.station += 1
		fromD = plane.station * step
		spawned += 1
		local back = (travelled - fromD) / dist -- 0..1 of this frame's movement behind `here`
		local at = here:Lerp(last, math.clamp(back, 0, 1))
		local frame = plane.hull.CFrame - plane.hull.Position + at
		for _, template in segments do
			local part = copy(template)
			part.Parent = world()
			local infinite = plane.trailTier == "Infinite"
			table.insert(live, {
				part = part,
				rest = CFrame.new(-vec(FlameArt[plane.trailTier].Ref_EngineNozzle)) * template.CFrame,
				size = template.Size,
				base = template.Transparency,
				origin = frame,
				follow = nil,
				offset = Vector3.zero,
				dir = Vector3.zero,
				speed = 0,
				drag = 0,
				gravity = 0,
				spin = 0,
				flipX = false,
				zturn = if infinite then plane.station * TAU / 4 else 0,
				zspin = if infinite then 3.1 else 0,
				scale = 1,
				born = now - back * (1 / 60),
				life = spec.life,
				spec = spec,
				fixedColor = if template.Name ~= spec.segment then Color3.fromRGB(179, 49, 255) else nil,
			})
		end
	end
	if fromD + step <= travelled then
		plane.station = math.floor(travelled / step) -- far behind (a lag spike): skip ahead
	end
end

-- Boost state from the plane's attributes (server: Run): ignite once on the rising edge.
local function stepBoost(plane: Plane)
	local untilT = plane.model:GetAttribute("BoostUntil")
	local on = type(untilT) == "number" and Workspace:GetServerTimeNow() < untilT
	if on and not plane.boosting and plane.boostTier then
		local spec = FlameArt[plane.boostTier]
		local flameKit = Fx3d.flameKit(plane.boostTier)
		if spec and spec.ignite and flameKit and #plane.nozzles > 0 then
			local first = vec(spec.nozzles[1].position)
			for _, n in plane.nozzles do
				run(spec.ignite, "Ignite", flameKit, CFrame.new(n.position), {
					follow = plane.hull,
					rebase = first,
				})
			end
		end
	end
	plane.boosting = on
end

local function stepPlanes()
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for model, plane in planes do
		if model.Parent == nil or plane.hull.Parent == nil then
			planes[model] = nil
			continue
		end
		stepBoost(plane)
		if (plane.hull.Position - eye).Magnitude > 600 then
			continue
		end
		local speed = plane.hull.AssemblyLinearVelocity.Magnitude
		local power = plane.model:GetAttribute("LaunchPower")
		if type(power) == "number" then
			-- Taxiing planes are anchored and moved by PivotTo, so they have no velocity: stretch
			-- the flame with the launch's engine power instead (#106).
			speed = power * CRUISE
		else
			power = 1
		end
		stepFlame(plane, t, speed, power :: number)
		stepTrail(plane, t)
	end
end

---------------------------------------------------------------------------------------------
-- Weapon and wingtip sockets (assets/vfx/muzzles.json)

-- The muzzle flash at both muzzles of a weapon tier, riding the hull, pointing -Z.
function Fx3d.muzzle(hull: BasePart, weaponTier: string): boolean
	local sockets = Muzzles[weaponTier]
	local bankName = "Weapon_" .. weaponTier
	if not sockets or not Fx3d.bank(bankName) then
		return false
	end
	local left = vec(sockets.Ref_MuzzleLeft)
	for _, key in { "Ref_MuzzleLeft", "Ref_MuzzleRight" } do
		Fx3d.play("MuzzleFlash", CFrame.new(vec(sockets[key])), { follow = hull, rebase = left }, bankName)
	end
	return true
end

-- A puff of the wingtip stream at both tips, left in the world behind the plane.
function Fx3d.wingtips(hull: BasePart, wingsTier: string): boolean
	local sockets = Muzzles[wingsTier]
	local bankName = "Weapon_" .. wingsTier
	if not sockets or not Fx3d.bank(bankName) then
		return false
	end
	local left = vec(sockets.Ref_WingtipLeft)
	for _, key in { "Ref_WingtipLeft", "Ref_WingtipRight" } do
		local at = hull.CFrame * CFrame.new(vec(sockets[key]))
		Fx3d.play("WingtipStream", at, { rebase = left }, bankName)
	end
	return true
end

function Fx3d.start()
	RunService.RenderStepped:Connect(function()
		stepPlanes()
		stepLive()
	end)
	-- Nothing to clean up per plane: welded pieces go with the model, live pieces time out.
	local _ = CollectionService
end

return Fx3d
