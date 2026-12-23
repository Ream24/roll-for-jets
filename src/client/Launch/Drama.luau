--!strict
-- The show on top of the launch path (task 82, numbers in Config/Launch Drama). Times are shares
-- of the takeoff, so they stay in step whatever TakeoffSeconds is:
--   * the engines spool up against the brakes: the plane trembles and its nose dips
--   * the brakes let go: burners flare, the nose jumps up, dust and heat blow back down the runway
--   * the nose lifts and vapor streams off the wingtips
--   * on the climb the plane rolls once around, then settles level at the flight start
-- Only the look: every offset is gone again at the end of the takeoff, where the server's pose takes over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Launch")).Drama

local Drama = {}

export type Show = {
	folder: Folder,
	rear: BasePart, -- on the runway behind the plane
	dust: ParticleEmitter,
	heat: ParticleEmitter,
	glow: PointLight,
	body: BasePart, -- carries the wingtip trails
	trails: { Trail },
	tail: number,
	released: boolean,
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 0 to 1 and back to 0 between two shares of the takeoff.
local function bump(k: number, from: number, to: number): number
	if k <= from or k >= to then
		return 0
	end
	return math.sin((k - from) / (to - from) * math.pi) ^ 2
end

-- How hard everything shakes at `k` (0..1 of the takeoff): engines on the brakes, then the runway.
local function shakeAt(k: number): number
	if k < Cfg.Release then
		return 0.6 * smooth(k / Cfg.Release)
	end
	local kick = math.max(0, 1 - (k - Cfg.Release) / Cfg.KickShare)
	local ground = 1 - smooth((k - Cfg.LiftOff) / 0.08)
	return kick + 0.45 * ground
end

-- The plane's extra tilt and tremble, in its own space.
function Drama.body(k: number, still: boolean): CFrame
	if k >= 1 then
		return CFrame.identity
	end
	local dip = -Cfg.BrakeDip * smooth(k / Cfg.Release) * (1 - smooth((k - Cfg.Release) / 0.05))
	local squat = Cfg.Squat * bump(k, Cfg.Release, Cfg.Release + 0.2)
	local rotate = Cfg.ExtraLift * bump(k, Cfg.LiftOff - 0.04, Cfg.LiftOff + 0.26)
	local tilt = CFrame.Angles(math.rad(dip + squat + rotate), 0, 0)
	if still then
		return tilt
	end
	local roll = if Cfg.Roll then -2 * math.pi * smooth((k - Cfg.RollFrom) / (Cfg.RollTo - Cfg.RollFrom)) else 0
	local s = shakeAt(k) * Cfg.PlaneShake
	local t = os.clock() * 22
	return CFrame.new(math.noise(t, 1) * s, math.noise(t, 2) * s, 0) * tilt * CFrame.Angles(0, 0, roll)
end

-- Burner power on top of the path's own (1 is normal flight).
function Drama.power(k: number, power: number): number
	if k < Cfg.Release then
		return power * 0.6
	end
	return power * (1 + (Cfg.BurnerFlare - 1) * (1 - smooth((k - Cfg.Release) / 0.5)))
end

-- The launching player's camera: how far it shakes, and degrees added to its field of view.
function Drama.camera(k: number): (CFrame, number)
	local s = shakeAt(k) * Cfg.CameraShake
	local t = os.clock() * 16
	local shake = CFrame.Angles(math.noise(t, 3) * s, math.noise(t, 4) * s, math.noise(t, 5) * s * 0.6)
	local rush = smooth((k - Cfg.Release) / 0.12) * (1 - smooth((k - 0.55) / 0.35))
	return shake, Cfg.FovRush * rush
end

local function anchored(name: string, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.Parent = parent
	return p
end

function Drama.new(model: Model, parent: Instance): Show
	local pivot = model:GetPivot()
	local box, size = model:GetBoundingBox()
	local center = pivot:PointToObjectSpace(box.Position)
	local folder = Instance.new("Folder")
	folder.Name = "LaunchShow"

	local rear = anchored("Rear", Vector3.new(size.X * 0.35, 0.5, 2), folder)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(214, 206, 192))
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Size = NumberSequence.new(size.X * 0.12, size.X * 0.5)
	dust.Lifetime = NumberRange.new(0.7, 1.5)
	dust.Speed = NumberRange.new(24, 60)
	dust.SpreadAngle = Vector2.new(26, 10)
	dust.Acceleration = Vector3.new(0, 7, 0)
	dust.Drag = 1.6
	dust.Rotation = NumberRange.new(0, 360)
	dust.RotSpeed = NumberRange.new(-50, 50)
	dust.EmissionDirection = Enum.NormalId.Back
	dust.LightInfluence = 1
	dust.Rate = 0
	dust.Parent = rear
	local heat = dust:Clone() -- the burners' glow in the first of it
	heat.Color = ColorSequence.new(Color3.fromRGB(255, 196, 120), Color3.fromRGB(255, 96, 40))
	heat.LightEmission = 0.8
	heat.LightInfluence = 0
	heat.Size = NumberSequence.new(size.X * 0.1, size.X * 0.24)
	heat.Lifetime = NumberRange.new(0.2, 0.45)
	heat.Speed = NumberRange.new(60, 110)
	heat.SpreadAngle = Vector2.new(10, 5)
	heat.Parent = rear
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 170, 90)
	glow.Range = math.min(60, size.X * 1.6)
	glow.Brightness = 0
	glow.Parent = rear

	local body = anchored("Body", Vector3.one, folder)
	local trails = {}
	for _, side in { -1, 1 } do
		local tip = Vector3.new(center.X + side * size.X * 0.48, center.Y, center.Z + size.Z * 0.12)
		local a = Instance.new("Attachment")
		a.Position = tip + Vector3.new(0, 0.18, 0)
		a.Parent = body
		local b = Instance.new("Attachment")
		b.Position = tip - Vector3.new(0, 0.18, 0)
		b.Parent = body
		local trail = Instance.new("Trail")
		trail.Attachment0 = a
		trail.Attachment1 = b
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.WidthScale = NumberSequence.new(1, 2.4)
		trail.Lifetime = Cfg.VaporSeconds
		trail.LightInfluence = 0.4
		trail.FaceCamera = true
		trail.Enabled = false
		trail.Parent = body
		table.insert(trails, trail)
	end
	folder.Parent = parent
	return {
		folder = folder,
		rear = rear,
		dust = dust,
		heat = heat,
		glow = glow,
		body = body,
		trails = trails,
		tail = center.Z + size.Z / 2,
		released = false,
	}
end

-- `path`: the pivot on the launch path; `pivot`: with the extra moves; `ground`: the runway's height.
function Drama.step(show: Show, k: number, path: CFrame, pivot: CFrame, ground: number)
	show.body.CFrame = pivot
	local rear = path * Vector3.new(0, 0, show.tail + 1)
	show.rear.CFrame = CFrame.new(rear.X, ground + 0.6, rear.Z)
	local near = 1 - smooth((k - Cfg.LiftOff) / 0.12) -- the blast stops reaching the ground
	local burn = if k < Cfg.Release then 0.25 * smooth(k / Cfg.Release) else 1
	show.dust.Rate = Cfg.DustRate * burn * near
	show.heat.Rate = if k < Cfg.Release then 0 else Cfg.DustRate * near
	show.glow.Brightness = Cfg.Glow * burn * near
	if not show.released and k >= Cfg.Release then
		show.released = true
		if k < Cfg.Release + 0.1 then
			show.dust:Emit(Cfg.KickDust)
			show.heat:Emit(Cfg.KickDust)
		end
	end
	local vapor = k > Cfg.LiftOff - 0.03 and k < 0.97
	for _, trail in show.trails do
		trail.Enabled = vapor
	end
end

-- Lets the last dust and vapor fade before the parts go.
function Drama.stop(show: Show)
	show.dust.Rate = 0
	show.heat.Rate = 0
	show.glow.Brightness = 0
	for _, trail in show.trails do
		trail.Enabled = false
	end
	task.delay(2, function()
		show.folder:Destroy()
	end)
end

return Drama
