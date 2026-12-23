--!strict
-- Draws what supports fire (task 75): shot models, muzzle blasts, hits and laser beams, each weapon in its
-- own style (Config/SupportFx). Looks only: client/Supports decides when, the server decides what is hit.
-- Everything is pooled, and all pieces move in one bulk call a frame.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportFx = require(Config:WaitForChild("SupportFx"))
local Rarities = require(Config:WaitForChild("Rarities"))
local VFX = require(script.Parent.Parent:WaitForChild("VFX"))

type Fx = SupportFx.Fx

local Shots = {}

local FAR = CFrame.new(0, -5000, 0) -- where resting pieces wait
local folder: Instance
local rng = Random.new()

local function kindOf(id: string): string
	return string.match(id, "^(%a+)_") or id
end

-- Blast size multiplier for a weapon's rarity.
local function grown(id: string): number
	local tier = Rarities.ById[string.match(id, "_(%a+)$") or ""]
	return 1 + SupportFx.RarityGrowth * (if tier then tier.Order else 0)
end

local function setup(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function template(name: string): Instance?
	local kits = ReplicatedStorage:FindFirstChild("SupportShots")
	return kits and kits:FindFirstChild(name)
end

-- Pieces: single shapes that fly, spin, grow and fade ------------------------------------------
type Piece = {
	part: BasePart,
	shape: string,
	base: Vector3,
	pos: Vector3,
	vel: Vector3,
	rot: CFrame,
	spin: Vector3,
	from: number, -- size at the start and at the end
	to: number,
	age: number,
	life: number,
	delay: number,
	gravity: number,
	drag: number,
	clear: number, -- transparency at the start
	fade: number, -- share of its life after which it fades
	swirl: Vector3?, -- turns its velocity around this axis
}
type Look = {
	vel: Vector3?,
	rot: CFrame?,
	spin: number?,
	from: number,
	to: number,
	life: number,
	delay: number?,
	gravity: number?,
	drag: number?,
	clear: number?,
	fade: number?,
	swirl: Vector3?,
	stretch: Vector3?, -- a plain bar of this size instead of a shape
	soft: boolean?, -- smoke: not glowing
}

-- How much bigger to draw something at `at`, so it reads from the camera.
local function far(at: Vector3): number
	local cam = Workspace.CurrentCamera
	local dist = if cam then (at - cam.CFrame.Position).Magnitude else 0
	return math.clamp(1 + (dist - SupportFx.Far.From) / SupportFx.Far.Step, 1, SupportFx.Far.Most)
end

local pieces: { Piece } = {}
local rest: { [string]: { BasePart } } = {}
local bases: { [string]: Vector3 } = {}

local function budget(): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch
		then SupportFx.MaxPiecesTouch
		else SupportFx.MaxPieces
end

local function takePart(shape: string): BasePart
	local waiting = rest[shape]
	local p = waiting and table.remove(waiting)
	if p then
		return p
	end
	local kit = if shape == "Bar" then nil else template("Fx_" .. shape)
	local source = kit and kit:FindFirstChildWhichIsA("BasePart")
	local part: BasePart
	if source then
		part = source:Clone()
	else
		local plain = Instance.new("Part")
		plain.Shape = if shape == "Bar" then Enum.PartType.Block else Enum.PartType.Ball
		plain.Size = Vector3.one
		part = plain
	end
	setup(part)
	bases[shape] = bases[shape] or part.Size
	part.Parent = folder
	return part
end

local function piece(shape: string, color: Color3, at: Vector3, look: Look)
	if #pieces >= budget() then
		return
	end
	local name = if look.stretch then "Bar" else shape
	local part = takePart(name)
	part.Color = color
	part.Material = if look.soft then Enum.Material.SmoothPlastic else Enum.Material.Neon
	local spin = look.spin or 0
	local base = look.stretch or bases[name]
	part.Size = base * math.max(look.from, 0.01)
	part.Transparency = if look.delay then 1 else look.clear or 0
	table.insert(pieces, {
		part = part,
		shape = name,
		base = base,
		pos = at,
		vel = look.vel or Vector3.zero,
		rot = look.rot or CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		spin = Vector3.new(rng:NextNumber(-spin, spin), rng:NextNumber(-spin, spin), rng:NextNumber(-spin, spin)),
		from = look.from,
		to = look.to,
		age = -(look.delay or 0),
		life = look.life,
		delay = look.delay or 0,
		gravity = look.gravity or 0,
		drag = look.drag or 0,
		clear = look.clear or 0,
		fade = look.fade or 0.5,
		swirl = look.swirl,
	})
end

local function any(colors: { Color3 }): Color3
	return colors[rng:NextInteger(1, #colors)]
end

local function lightning(a: Vector3, b: Vector3, color: Color3, width: number, life: number, joints: number)
	local last = a
	local rough = (b - a).Magnitude * 0.16
	for i = 1, joints do
		local point = a:Lerp(b, i / joints)
		if i < joints then
			point += rng:NextUnitVector() * rough
		end
		local len = (point - last).Magnitude
		if len > 0.01 then
			piece("Bar", color, (last + point) / 2, {
				stretch = Vector3.new(width, width, len),
				rot = CFrame.lookAt(Vector3.zero, point - last),
				from = 1,
				to = 1,
				life = life,
				fade = 0.3,
			})
		end
		last = point
	end
end

-- Blasts. `s` is the size in studs, `look` the direction of fire, `vel` what it moves along with.
type Blast = { fx: Fx, bits: string, at: Vector3, look: CFrame, s: number, vel: Vector3, slow: number, still: boolean }
local Blasts: { [string]: (b: Blast) -> () } = {}

local function scatter(b: Blast, count: number, speed: number, gravity: number, dir: (i: number) -> Vector3)
	if b.still then
		count = math.ceil(count / 3)
	end
	for i = 1, count do
		piece(b.bits, any(b.fx.Colors), b.at, {
			vel = b.vel + dir(i) * b.s * speed * rng:NextNumber(0.6, 1.15),
			spin = 14,
			from = b.s * 0.3,
			to = b.s * 0.14,
			life = b.slow * rng:NextNumber(0.75, 1.2),
			gravity = gravity * b.s,
			drag = 2.5,
			fade = 0.6,
		})
	end
end

function Blasts.Flash(b)
	piece(
		"Flash",
		b.fx.Colors[1],
		b.at,
		{ vel = b.vel, rot = b.look, from = b.s * 0.35, to = b.s * 0.95, life = b.slow * 0.28, fade = 0.2 }
	)
	piece("Flash", b.fx.Colors[2] or b.fx.Colors[1], b.at, {
		vel = b.vel,
		rot = b.look * CFrame.Angles(0, 0, 0.4),
		from = b.s * 0.5,
		to = b.s * 1.25,
		life = b.slow * 0.36,
		clear = 0.35,
		fade = 0.1,
	})
end

local function ring(b: Blast, delay: number?, size: number, forward: number)
	piece("Ring", b.fx.Colors[2] or b.fx.Colors[1], b.at, {
		vel = b.vel + b.look.LookVector * b.s * forward,
		rot = b.look,
		from = b.s * 0.25,
		to = b.s * size,
		life = b.slow * 0.6,
		delay = delay,
		clear = 0.1,
		fade = 0.15,
	})
end

function Blasts.Ring(b)
	ring(b, nil, 1.6, 0.8)
end

function Blasts.Rings(b)
	for i = 0, 2 do
		ring(b, if i > 0 then i * b.slow * 0.16 else nil, 1.7 - i * 0.4, 1 + i * 1.6)
	end
end

function Blasts.Glow(b)
	piece(
		"Ball",
		b.fx.Colors[1],
		b.at,
		{ vel = b.vel, from = b.s * 0.75, to = b.s * 0.1, life = b.slow * 0.45, fade = 0.5 }
	)
	piece(
		"Ball",
		b.fx.Colors[2] or b.fx.Colors[1],
		b.at,
		{ vel = b.vel, from = b.s * 0.4, to = b.s * 1.25, life = b.slow * 0.55, clear = 0.45, fade = 0.05 }
	)
end

function Blasts.Puff(b)
	for _ = 1, if b.still then 1 else 4 do
		local color = any(b.fx.Colors):Lerp(Color3.new(1, 1, 1), 0.45)
		piece("Ball", color, b.at + rng:NextUnitVector() * b.s * 0.12, {
			vel = b.vel * 0.85 + (b.look.LookVector * 0.6 + rng:NextUnitVector() * 0.7) * b.s,
			from = b.s * 0.22,
			to = b.s * rng:NextNumber(0.45, 0.75),
			life = b.slow * rng:NextNumber(0.9, 1.4),
			drag = 2,
			clear = 0.35,
			fade = 0.05,
			soft = true,
		})
	end
end

function Blasts.Spray(b)
	scatter(b, 5, 3.4, 0, function()
		return (b.look * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), 0)).LookVector
	end)
end

function Blasts.Burst(b)
	scatter(b, 10, 2.6, 1.6, function()
		return rng:NextUnitVector()
	end)
end

function Blasts.Fountain(b)
	scatter(b, 8, 3, 5.5, function(i)
		local a = i * 2.4
		return Vector3.new(math.cos(a) * 0.45, 1, math.sin(a) * 0.45)
	end)
end

function Blasts.Swirl(b)
	for i = 1, if b.still then 3 else 10 do
		local a = i / 10 * math.pi * 2
		local dir = b.look:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), 0))
		piece(b.bits, b.fx.Colors[i % #b.fx.Colors + 1], b.at + dir * b.s * 0.1, {
			vel = b.vel + dir * b.s * 3,
			spin = 8,
			from = b.s * 0.3,
			to = b.s * 0.1,
			life = b.slow * 1.1,
			drag = 1.5,
			fade = 0.6,
			swirl = b.look.LookVector * 5 / b.slow,
		})
	end
end

function Blasts.Suck(b)
	for i = 1, if b.still then 3 else 8 do
		local dir = rng:NextUnitVector()
		local life = b.slow * 0.5
		piece(b.bits, b.fx.Colors[i % #b.fx.Colors + 1], b.at + dir * b.s * 0.9, {
			vel = b.vel - dir * b.s * 0.9 / life,
			spin = 6,
			from = b.s * 0.2,
			to = b.s * 0.03,
			life = life,
			fade = 0.9,
		})
	end
	-- What comes back out.
	piece("Ring", b.fx.Colors[2] or b.fx.Colors[1], b.at, {
		vel = b.vel,
		rot = b.look,
		from = b.s * 0.1,
		to = b.s * 1.7,
		life = b.slow * 0.6,
		delay = b.slow * 0.45,
		fade = 0.1,
	})
end

function Blasts.Arcs(b)
	for i = 1, if b.still then 1 else 4 do
		local dir = (rng:NextUnitVector() + b.look.LookVector * 0.4).Unit
		lightning(
			b.at,
			b.at + dir * b.s * rng:NextNumber(0.6, 1.1),
			b.fx.Colors[(i - 1) % 2 + 1],
			b.s * 0.05,
			b.slow * rng:NextNumber(0.3, 0.6),
			4
		)
	end
end

function Blasts.Pillar(b)
	local tall = math.min(b.s, 9) * 1.5
	piece("Bar", b.fx.Colors[1], b.at + Vector3.yAxis * tall * 0.3, {
		vel = b.vel,
		stretch = Vector3.new(tall * 0.05, tall, tall * 0.05),
		rot = CFrame.identity,
		from = 1,
		to = 1,
		life = b.slow * 0.6,
		fade = 0.2,
	})
	piece("Bar", b.fx.Colors[2] or b.fx.Colors[1], b.at + Vector3.yAxis * tall * 0.3, {
		vel = b.vel,
		stretch = Vector3.new(tall * 0.13, tall * 0.9, tall * 0.13),
		rot = CFrame.identity,
		from = 1,
		to = 1,
		life = b.slow * 0.8,
		clear = 0.7,
		fade = 0.1,
	})
end

function Blasts.Fire(b)
	VFX.burst("Explosion", b.at, b.s / VFX.size("Explosion"))
end

local function blast(
	id: string,
	list: { string },
	bits: string,
	at: Vector3,
	look: Vector3,
	size: number,
	vel: Vector3?,
	slow: number
)
	local fx = SupportFx.ById[id]
	local up = if math.abs(look.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local b: Blast = {
		fx = fx,
		bits = bits,
		at = at,
		look = CFrame.lookAt(Vector3.zero, look, up),
		s = size,
		vel = vel or Vector3.zero,
		slow = slow,
		still = GuiService.ReducedMotionEnabled,
	}
	for _, name in list do
		local fn = Blasts[name]
		if fn then
			fn(b)
		end
	end
end

-- The blast at the barrel. `vel`: the plane's velocity, so it stays with the gun.
function Shots.muzzle(id: string, at: Vector3, look: Vector3, vel: Vector3?)
	local fx = SupportFx.ById[id]
	local kind = SupportFx.Kinds[kindOf(id)]
	if fx and kind then
		blast(id, fx.Muzzle, fx.Bits, at, look, kind.Muzzle * grown(id), vel, 0.12 + kind.Muzzle * 0.05)
	end
end

-- The hit. `splash`: the weapon's blast radius, for missiles and flak.
function Shots.hit(id: string, at: Vector3, look: Vector3, splash: number?)
	local fx = SupportFx.ById[id]
	local kind = SupportFx.Kinds[kindOf(id)]
	if fx and kind then
		-- A splash shows the real blast radius, so distance only stretches it a little.
		local size = if splash
			then splash * SupportFx.SplashSize * 0.7 * (1 + (far(at) - 1) * 0.35)
			else kind.Hit * far(at)
		blast(id, fx.Hit, fx.HitBits, at, look, size * grown(id), nil, if splash then 0.75 else 0.38)
	end
end

-- Shot models ----------------------------------------------------------------------------------
export type Model = {
	id: string,
	parts: { BasePart },
	sizes: { Vector3 },
	offsets: { CFrame },
	carrier: BasePart,
	trail: Trail?,
	scale: number,
}
local restModels: { [string]: { Model } } = {}

local function takeModel(id: string, trailed: boolean): Model
	local waiting = restModels[id]
	local m = waiting and table.remove(waiting)
	if m then
		return m
	end
	local kind = SupportFx.Kinds[kindOf(id)]
	local fx = SupportFx.ById[id]
	local parts, sizes, offsets = {}, {}, {}
	local kit = template("Shot" .. id)
	for _, source in if kit then kit:GetChildren() else {} do
		if source:IsA("BasePart") then
			local p = source:Clone()
			setup(p)
			p.Size *= kind.Shot
			p.Parent = folder
			table.insert(parts, p)
			table.insert(sizes, p.Size)
			table.insert(offsets, source.CFrame.Rotation + source.CFrame.Position * kind.Shot)
		end
	end
	local carrier = Instance.new("Part")
	setup(carrier)
	carrier.Size = Vector3.one * 0.6
	carrier.Material = Enum.Material.Neon
	carrier.Color = fx.Colors[1]
	carrier.Transparency = if #parts > 0 then 1 else 0 -- the model has not loaded: a plain bright shot
	carrier.CFrame = FAR
	local trail: Trail? = nil
	if trailed and kind.Trail > 0 then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.22 * kind.Shot, 0)
		a0.Parent = carrier
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.22 * kind.Shot, 0)
		a1.Parent = carrier
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera = true
		tr.LightEmission = 0.8
		tr.LightInfluence = 0
		tr.Color = ColorSequence.new(fx.Colors[2] or fx.Colors[1], fx.Colors[3] or fx.Colors[1])
		tr.Transparency = NumberSequence.new(0.5, 1)
		tr.WidthScale = NumberSequence.new(1, 0.1)
		tr.Enabled = false
		tr.Parent = carrier
		trail = tr
	end
	carrier.Parent = folder
	return {
		id = id,
		parts = parts,
		sizes = sizes,
		offsets = offsets,
		carrier = carrier,
		trail = trail,
		scale = 1,
	}
end

local movedParts: { BasePart } = {}
local movedTo: { CFrame } = {}

local function resize(m: Model, scale: number)
	if math.abs(scale - m.scale) < 0.06 * m.scale then
		return
	end
	m.scale = scale
	for i, p in m.parts do
		p.Size = m.sizes[i] * scale
	end
	m.carrier.Size = Vector3.one * 0.6 * scale
	if m.trail then
		local wide = 0.22 * SupportFx.Kinds[kindOf(m.id)].Shot * math.sqrt(scale)
		local a0, a1 = m.trail.Attachment0, m.trail.Attachment1
		if a0 and a1 then
			a0.Position = Vector3.yAxis * wide
			a1.Position = -Vector3.yAxis * wide
		end
	end
end

local function place(m: Model, cf: CFrame, turned: CFrame)
	table.insert(movedParts, m.carrier)
	table.insert(movedTo, cf)
	for i, p in m.parts do
		table.insert(movedParts, p)
		local o = m.offsets[i]
		table.insert(movedTo, turned * (o.Rotation + o.Position * m.scale))
	end
end

local function giveBack(m: Model)
	if m.trail then
		m.trail.Enabled = false
	end
	place(m, FAR, FAR)
	local waiting = restModels[m.id]
	if not waiting then
		waiting = {}
		restModels[m.id] = waiting
	end
	table.insert(waiting, m)
end

-- How a shot turns in the air.
local function turned(fx: Fx, cf: CFrame, t: number): CFrame
	local a = t * fx.Turn * math.pi * 2
	if fx.Move == "Spin" then
		return cf * CFrame.Angles(0, 0, a)
	elseif fx.Move == "Tumble" then
		return cf * CFrame.Angles(-a, 0, 0)
	elseif fx.Move == "Flat" then
		return cf * CFrame.Angles(0, a, 0)
	elseif fx.Move == "Wobble" then
		return cf
			* CFrame.new(math.sin(a) * 0.5, math.cos(a * 0.8) * 0.3, 0)
			* CFrame.Angles(0, math.cos(a) * 0.35, math.sin(a) * 0.3)
	elseif fx.Move == "Flap" then
		return cf * CFrame.Angles(math.sin(a) * 0.18, 0, math.sin(a) * 0.45)
	end
	return cf
end

-- Shots on their way from a to b. `aim` gives the target's place while it moves.
type Flight = {
	m: Model,
	pos: Vector3,
	aim: () -> Vector3?,
	last: Vector3,
	speed: number,
	t0: number,
	done: ((at: Vector3, look: Vector3) -> ())?,
}
local flights: { Flight } = {}

function Shots.fire(
	id: string,
	from: Vector3,
	to: Vector3,
	aim: (() -> Vector3?)?,
	done: ((at: Vector3, look: Vector3) -> ())?
)
	local kind = SupportFx.Kinds[kindOf(id)]
	if not SupportFx.ById[id] or not kind or (to - from).Magnitude < 0.5 then
		return
	end
	local m = takeModel(id, true)
	m.carrier.CFrame = CFrame.lookAt(from, to)
	if m.trail then
		m.trail.Lifetime = kind.Trail / kind.Speed
		m.trail:Clear()
		m.trail.Enabled = true
	end
	table.insert(flights, {
		m = m,
		pos = from,
		aim = aim or function()
			return nil
		end,
		last = to,
		speed = kind.Speed,
		t0 = os.clock(),
		done = done,
	})
end

-- A shot steered from outside (missiles): move it with Shots.carry every frame, end it with Shots.drop.
function Shots.hold(id: string, at: CFrame, speed: number): Model?
	local kind = SupportFx.Kinds[kindOf(id)]
	if not SupportFx.ById[id] or not kind then
		return nil
	end
	local m = takeModel(id, true)
	m.carrier.CFrame = at
	if m.trail then
		m.trail.Lifetime = kind.Trail / math.max(speed, 1)
		m.trail:Clear()
		m.trail.Enabled = true
	end
	return m
end

function Shots.carry(m: Model, cf: CFrame, t: number)
	resize(m, far(cf.Position))
	place(m, cf, turned(SupportFx.ById[m.id], cf, t))
end

Shots.drop = giveBack

-- Beams ----------------------------------------------------------------------------------------
-- A beam is a few strands, each a chain of bars. A style says where every joint sits (x, y across the
-- beam, at u = 0 muzzle .. 1 target) and how thick the strand is there.
type Strand = {
	color: number,
	joints: number,
	clear: number,
	at: (u: number, t: number, len: number) -> (number, number, number),
}
local TAU = math.pi * 2

local function ends(u: number): number -- strands meet at both ends
	return math.min(1, u * 6, (1 - u) * 6)
end

local function jag(seed: number, u: number, t: number): number
	return math.noise(u * 9, math.floor(t * 24) * 1.7, seed * 13.1) * 2
end

local function core(color: number, width: number, clear: number): Strand
	return {
		color = color,
		joints = 1,
		clear = clear,
		at = function(_u, t)
			return 0, 0, width * (1 + 0.12 * math.sin(t * 40))
		end,
	}
end

local Styles: { [string]: (w: number) -> { Strand } } = {
	Cone = function(w) -- lamplight: widens and flickers
		return {
			core(1, w * 0.3, 0.25),
			{
				color = 2,
				joints = 18,
				clear = 0.8,
				at = function(u, t)
					return 0, 0, w * (0.8 + u * 5) * (1 - 0.15 * math.abs(math.noise(t * 14, 3)))
				end,
			},
		}
	end,
	Pulse = function(w) -- beats of blood pumped down the line
		return {
			core(1, w * 0.4, 0),
			{
				color = 2,
				joints = 14,
				clear = 0.25,
				at = function(u, t)
					return 0, 0, w * (0.55 + 1.5 * math.max(0, math.sin((u * 4 - t * 2.5) * TAU)) ^ 3)
				end,
			},
		}
	end,
	Lance = function(w)
		return { core(1, w * 0.55, 0), core(2, w * 1.3, 0.45), core(3, w * 2.1, 0.75) }
	end,
	Crystal = function(w) -- three cold threads around a fourth
		local out = { core(1, w * 0.35, 0) }
		for i = 1, 3 do
			table.insert(out, {
				color = 1 + i % 3,
				joints = 3,
				clear = 0.15,
				at = function(u, t)
					local a = i / 3 * TAU + t * 1.2
					local r = w * 1.4 * ends(u)
					return math.cos(a) * r, math.sin(a) * r, w * 0.3
				end,
			})
		end
		return out
	end,
	Fire = function(w)
		return {
			core(1, w * 0.5, 0),
			{
				color = 2,
				joints = 10,
				clear = 0.3,
				at = function(u, t)
					return jag(1, u, t) * w * 0.3,
						jag(2, u, t) * w * 0.3,
						w * (0.9 + u * 0.8 + 0.5 * math.noise(u * 7 - t * 9, 5))
				end,
			},
			{
				color = 3,
				joints = 10,
				clear = 0.62,
				at = function(u, t)
					return jag(3, u, t) * w * 0.6,
						jag(4, u, t) * w * 0.6,
						w * (1.5 + u * 1.6 + 0.8 * math.noise(u * 6 - t * 7, 9))
				end,
			},
		}
	end,
	Lightning = function(w)
		local out = {}
		for i = 1, 3 do
			table.insert(out, {
				color = i,
				joints = 11,
				clear = if i == 1 then 0 else 0.2,
				at = function(u, t)
					local r = (if i == 1 then 2.2 else 4.5) * w * ends(u)
					return jag(i, u, t) * r, jag(i + 7, u, t) * r, w * (if i == 1 then 0.9 else 0.5)
				end,
			})
		end
		return out
	end,
	Dragon = function(w) -- a jade breath with a body coiling round it
		return {
			core(1, w * 0.5, 0),
			{
				color = 2,
				joints = 9,
				clear = 0.4,
				at = function(u, t)
					return 0, 0, w * (1 + u + 0.6 * math.noise(u * 6 - t * 8, 2))
				end,
			},
			{
				color = 3,
				joints = 20,
				clear = 0,
				at = function(u, t)
					local a = u * 4 * TAU - t * 9
					local r = w * (1.1 + u) * ends(u)
					return math.cos(a) * r, math.sin(a) * r, w * (0.55 - 0.35 * u)
				end,
			},
		}
	end,
	Rainbow = function(w)
		local out = {}
		for i = 1, 6 do
			table.insert(out, {
				color = i + 1,
				joints = 6,
				clear = 0.05,
				at = function(u, t)
					local spread = math.sin(u * math.pi) ^ 0.6
					return (i - 3.5) * w * 1.15 * spread, math.sin(u * TAU - t * 7 + i * 0.5) * w * 0.9 * spread, w
				end,
			})
		end
		return out
	end,
	Gravity = function(w) -- light falling inward to a dark thread
		local out: { Strand } = { core(3, w * 0.7, 0.1) }
		for i = 1, 3 do
			table.insert(out, {
				color = i,
				joints = 14,
				clear = 0.15,
				at = function(u, t)
					local a = i / 3 * TAU + u * 2.5 * TAU + t * 5
					local r = w * 3.4 * (1 - u) ^ 1.5 * math.min(1, u * 8)
					return math.cos(a) * r, math.sin(a) * r, w * (0.2 + 0.25 * u)
				end,
			})
		end
		return out
	end,
	Halo = function(w)
		return { core(1, w * 0.6, 0), core(2, w * 1.5, 0.55), core(3, w * 2.6, 0.82) }
	end,
	Dotted = function(w) -- a string of moonlit beads
		return {
			core(2, w * 0.18, 0.2),
			{
				color = 1,
				joints = 40,
				clear = 0,
				at = function(u, t)
					return 0, 0, w * math.max(0.02, 0.35 + 0.9 * math.sin((u * 6 - t * 1.6) * TAU))
				end,
			},
		}
	end,
	Ghost = function(w)
		local out = {}
		for i = 1, 3 do
			table.insert(out, {
				color = i,
				joints = 12,
				clear = 0.2 + i * 0.12,
				at = function(u, t)
					local r = w * 2.6 * ends(u)
					return math.sin(u * 2 * TAU - t * 3 + i * 2.1) * r,
						math.cos(u * 1.5 * TAU - t * 2.2 + i * 2.1) * r,
						w * (1.1 - i * 0.2)
				end,
			})
		end
		return out
	end,
	Helix = function(w) -- two threads winding forever
		local out = { core(1, w * 0.45, 0) }
		for i = 1, 2 do
			table.insert(out, {
				color = i + 1,
				joints = 24,
				clear = 0,
				at = function(u, t)
					local a = i * math.pi + u * 5 * TAU - t * 8
					local r = w * 1.7 * ends(u)
					return math.cos(a) * r, math.sin(a) * r, w * 0.38
				end,
			})
		end
		return out
	end,
}

export type Beam = {
	id: string,
	strands: { Strand },
	bars: { { BasePart } },
	riders: { Model },
	glowA: BasePart,
	glowB: BasePart,
	nextHit: number,
}

function Shots.beam(id: string): Beam?
	local fx = SupportFx.ById[id]
	local spec = fx and fx.Beam
	local style = spec and Styles[spec.Style]
	if not fx or not spec or not style then
		return nil
	end
	local strands = style(spec.Width)
	local bars = {}
	for _, s in strands do
		local list = {}
		for _ = 1, s.joints do
			local p = takePart("Bar")
			p.Color = fx.Colors[(s.color - 1) % #fx.Colors + 1]
			p.Material = Enum.Material.Neon
			p.Transparency = s.clear
			table.insert(list, p)
		end
		table.insert(bars, list)
	end
	local function glow(clear: number): BasePart
		local p = takePart("Ball")
		p.Color = fx.Colors[1]
		p.Material = Enum.Material.Neon
		p.Transparency = clear
		return p
	end
	local riders = {}
	for _ = 1, spec.Riders do
		table.insert(riders, takeModel(id, false))
	end
	return {
		id = id,
		strands = strands,
		bars = bars,
		riders = riders,
		glowA = glow(0.1),
		glowB = glow(0.1),
		nextHit = 0,
	}
end

function Shots.burn(b: Beam, from: Vector3, to: Vector3, t: number)
	local fx = SupportFx.ById[b.id]
	local spec = fx.Beam :: SupportFx.Beam
	local len = (to - from).Magnitude
	if len < 0.5 then
		return
	end
	local axis = CFrame.lookAt(from, to)
	local size0 = grown(b.id)
	local farA, farB = far(from), far(to)
	for i, s in b.strands do
		local x, y, w = s.at(0, t, len)
		local grow = size0 * farA
		local last = Vector3.new(x * grow, y * grow, 0)
		for j, p in b.bars[i] do
			local u = j / s.joints
			local x2, y2, w2 = s.at(u, t, len)
			local before = grow
			grow = size0 * (farA + (farB - farA) * u)
			local point = Vector3.new(x2 * grow, y2 * grow, -u * len)
			local size = math.max(0.03, (w + w2) / 4 * (before + grow))
			p.Size = Vector3.new(size, size, (point - last).Magnitude + size * 0.3)
			table.insert(movedParts, p)
			table.insert(movedTo, axis * CFrame.lookAt((last + point) / 2, point, Vector3.xAxis))
			last, w = point, w2
		end
	end
	local beat = 1 + 0.25 * math.sin(t * 34)
	b.glowA.Size = bases.Ball * spec.Width * 2.6 * size0 * farA * beat
	b.glowB.Size = bases.Ball * spec.Width * 3.6 * size0 * farB * (2 - beat)
	table.insert(movedParts, b.glowA)
	table.insert(movedTo, axis)
	table.insert(movedParts, b.glowB)
	table.insert(movedTo, CFrame.new(to))
	-- Charms ride from the muzzle to the target, evenly spaced.
	for i, m in b.riders do
		local u = (t * spec.RiderSpeed / len + i / #b.riders) % 1
		local cf = axis * CFrame.new(0, 0, -u * len)
		resize(m, far(cf.Position))
		place(m, cf, cf * CFrame.Angles(0, 0, t * fx.Turn * TAU + i))
	end
	if t >= b.nextHit then
		b.nextHit = t + 0.22
		Shots.hit(b.id, to, (from - to).Unit)
	end
end

local function restPart(shape: string, p: BasePart)
	table.insert(movedParts, p)
	table.insert(movedTo, FAR)
	local waiting = rest[shape]
	if not waiting then
		waiting = {}
		rest[shape] = waiting
	end
	table.insert(waiting, p)
end

function Shots.douse(b: Beam)
	for _, list in b.bars do
		for _, p in list do
			restPart("Bar", p)
		end
	end
	restPart("Ball", b.glowA)
	restPart("Ball", b.glowB)
	for _, m in b.riders do
		giveBack(m)
	end
end

-- Moves everything. Call once a frame, after the frame's fire, carry and burn calls.
function Shots.step(dt: number)
	local now = os.clock()
	for i = #flights, 1, -1 do
		local f = flights[i]
		f.last = f.aim() or f.last
		local to = f.last - f.pos
		local move = f.speed * dt
		if to.Magnitude <= move or now - f.t0 > 2 then
			giveBack(f.m)
			flights[i] = flights[#flights]
			flights[#flights] = nil
			if f.done then
				f.done(f.last, -to.Unit)
			end
		else
			f.pos += to.Unit * move
			local cf = CFrame.lookAt(f.pos, f.last)
			resize(f.m, far(f.pos))
			place(f.m, cf, turned(SupportFx.ById[f.m.id], cf, now - f.t0))
		end
	end
	for i = #pieces, 1, -1 do
		local p = pieces[i]
		p.age += dt
		if p.age < 0 then
			p.pos += p.vel * dt
			continue
		end
		local u = p.age / p.life
		if u >= 1 then
			restPart(p.shape, p.part)
			pieces[i] = pieces[#pieces]
			pieces[#pieces] = nil
			continue
		end
		if p.swirl then
			p.vel = CFrame.fromAxisAngle(p.swirl.Unit, p.swirl.Magnitude * dt):VectorToWorldSpace(p.vel)
		end
		p.vel = p.vel * math.max(0, 1 - p.drag * dt) - Vector3.yAxis * p.gravity * dt
		p.pos += p.vel * dt
		local eased = 1 - (1 - u) * (1 - u)
		if p.from ~= p.to then
			p.part.Size = p.base * math.max(0.01, p.from + (p.to - p.from) * eased)
		end
		p.part.Transparency = p.clear + (1 - p.clear) * math.max(0, (u - p.fade) / (1 - p.fade))
		table.insert(movedParts, p.part)
		table.insert(
			movedTo,
			CFrame.new(p.pos) * CFrame.Angles(p.spin.X * p.age, p.spin.Y * p.age, p.spin.Z * p.age) * p.rot
		)
	end
	if #movedParts > 0 then
		Workspace:BulkMoveTo(movedParts, movedTo, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(movedParts)
		table.clear(movedTo)
	end
end

-- Loads a weapon's shot and effect shapes before it first fires; meshes are invisible until they load.
local prepared: { [string]: boolean } = {}
function Shots.prepare(id: string)
	local kits = ReplicatedStorage:FindFirstChild("SupportShots")
	if not kits or prepared[id] then
		return
	end
	prepared[id] = true
	local wanted: { Instance } = {}
	for _, kit in kits:GetChildren() do
		if kit.Name == "Shot" .. id or string.sub(kit.Name, 1, 3) == "Fx_" and not prepared.Shapes then
			table.insert(wanted, kit)
		end
	end
	prepared.Shapes = true
	task.spawn(function()
		ContentProvider:PreloadAsync(wanted)
	end)
end

-- Pieces and shots alive now (for tests).
function Shots.count(): (number, number)
	return #pieces, #flights
end

function Shots.clear()
	for _, f in flights do
		giveBack(f.m)
	end
	table.clear(flights)
end

function Shots.start(parent: Instance)
	folder = parent
	bases.Ball = Vector3.one
	restPart("Ball", takePart("Ball"))
end

return Shots
