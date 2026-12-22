--!strict
-- Supports in flight, client side (task 69): draws what your plane's supports do. Nothing here
-- decides a hit; the server (server Supports/Combat) does, and sends these events through
-- EnemyEvent (forwarded by client Enemies):
--   Missile { Id, Mount, Target, T0, Speed, Turn }  a homing missile leaves the mount
--   Blast   { Id, At, Splash }                      a missile burst
--   Beam    { Mount, Target }                       a laser locks on (Target 0: off)
--   Flak    { Mount, At, Splash }                   a flak shell bursts at At
--   Zap     { Mount, Target }                       a drone shot
--   Intercept { Mount, Shot, At }                   point defense shot an enemy bullet or bomb
-- Guns need no event: their tracers are drawn here at their fire rate, and Enemies shows the hits.
-- Drones orbit every plane in the air; the docked copy on the mount hides meanwhile.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local SupportModels = require(Shared:WaitForChild("SupportModels"))
local VFX = require(script.Parent:WaitForChild("VFX"))

local player = Players.LocalPlayer
local ClientSupports = {}

local folder: Folder
local enemyPos: (id: number) -> Vector3? = function(_id: number): Vector3?
	return nil
end

type Mounted = {
	model: Model,
	muzzle: Attachment?,
	supportId: string,
	kind: SupportsConfig.Kind,
	stats: Supports.Stats,
	nextTracer: number,
	beamTarget: number?,
	beam: BasePart?,
}
local mounted: { [string]: Mounted } = {}
local plane: Model? = nil

type Missile = { part: BasePart, vel: Vector3, target: number?, turn: number, t0: number }
local missiles: { [number]: Missile } = {}

local function effectPart(size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.Shape = shape or Enum.PartType.Block
	p.Parent = folder
	return p
end

local function muzzleOf(m: Mounted): Vector3
	if m.muzzle and m.muzzle.Parent then
		return m.muzzle.WorldPosition
	end
	return m.model:GetPivot().Position
end

-- A straight bolt from `a` to `b` that fades out.
local function bolt(a: Vector3, b: Vector3, color: Color3, width: number, seconds: number)
	local len = (b - a).Magnitude
	if len < 0.1 then
		return
	end
	local p = effectPart(Vector3.new(width, width, len), color)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	TweenService
		:Create(p, TweenInfo.new(seconds), { Transparency = 1, Size = Vector3.new(width * 0.3, width * 0.3, len) })
		:Play()
	Debris:AddItem(p, seconds + 0.05)
end

-- Drones: every client flies the drone of every plane in the air, not just its own, so other
-- pilots' drones are out too. The drone leaves from where it was docked and the docked one hides;
-- when the plane is no longer flying it goes back and the docked one shows again.
type Flying = {
	drone: Model,
	docked: Model, -- the mounted support
	hull: BasePart,
	phase: number,
	out: number, -- 0 docked .. 1 in orbit
	streamed: RBXScriptConnection,
}
local flying: { [Model]: Flying } = {}

local function land(f: Flying)
	f.streamed:Disconnect()
	f.drone:Destroy()
	SupportModels.setDocked(f.docked, true)
	flying[f.docked] = nil
end

local function inFlight(docked: Model): BasePart?
	local p = docked.Parent
	if not p or not p:IsA("Model") or p.Parent ~= workspace then
		return nil -- a build bay or a preview
	end
	if p:GetAttribute("Pilot") == nil or p:HasTag("Taxiing") then
		return nil
	end
	return p.PrimaryPart
end

local function droneAt(f: Flying, t: number): CFrame
	local d = SupportsConfig.Drone
	local a = t * d.OrbitSpeed + f.phase
	local offset =
		Vector3.new(math.cos(a) * d.OrbitRadius, d.OrbitHeight + math.sin(a * 2) * 0.8, math.sin(a) * d.OrbitRadius)
	local orbit = f.hull.CFrame * CFrame.new(offset)
	if f.out >= 1 then
		return orbit
	end
	local dock = f.docked:GetPivot() * CFrame.new(SupportsConfig.Kinds.Drone.Muzzle)
	return dock:Lerp(orbit, TweenService:GetValue(f.out, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
end

local function stepDrones(t: number, dt: number)
	for _, docked in CollectionService:GetTagged("DroneSupport") do
		if flying[docked] or not docked:IsA("Model") then
			continue
		end
		local hull = inFlight(docked)
		local s = hull and Supports.ById[docked:GetAttribute("SupportId") or ""]
		if not hull or not s or not docked.PrimaryPart then
			continue
		end
		local mount = 1
		for i, m in SupportsConfig.Mounts do
			if m.Id == docked:GetAttribute("MountId") then
				mount = i
			end
		end
		local drone = SupportModels.drone(s.RarityId)
		drone.Parent = folder
		SupportModels.setDocked(docked, false)
		flying[docked] = {
			drone = drone,
			docked = docked,
			hull = hull,
			phase = mount * math.pi * 0.75,
			out = 0,
			-- Another pilot's pieces can stream in after the plane itself, and arrive visible.
			streamed = docked.DescendantAdded:Connect(function()
				SupportModels.setDocked(docked, false)
			end),
		}
	end
	local step = dt / SupportsConfig.Drone.DockSeconds
	for docked, f in flying do
		if not docked:IsDescendantOf(workspace) or not f.hull.Parent then
			land(f) -- the plane is gone (or streamed out)
			continue
		end
		local out = inFlight(docked) ~= nil
		f.out = math.clamp(f.out + (if out then step else -step), 0, 1)
		if not out and f.out <= 0 then
			land(f)
			continue
		end
		f.drone:PivotTo(droneAt(f, t))
	end
end

local function clearMounted()
	for _, m in mounted do
		if m.beam then
			m.beam:Destroy()
		end
	end
	table.clear(mounted)
end

-- Picks up your plane's supports when a run starts (and drops them when it ends).
local function refreshPlane()
	local p = workspace:FindFirstChild(player.Name .. "_Plane")
	local current = if p and p:IsA("Model") and not p:HasTag("Taxiing") then p else nil
	if current == plane then
		return
	end
	clearMounted()
	plane = current
	if not current then
		return
	end
	for _, child in current:GetChildren() do
		local id = child:GetAttribute("SupportId")
		local mountId = child:GetAttribute("MountId")
		local s = type(id) == "string" and Supports.ById[id]
		local stats = s and Supports.stats(id :: string)
		if not child:IsA("Model") or not s or not stats or type(mountId) ~= "string" then
			continue
		end
		local root = child.PrimaryPart
		mounted[mountId] = {
			model = child,
			muzzle = root and root:FindFirstChild("Muzzle") :: Attachment?,
			supportId = s.Id,
			kind = SupportsConfig.Kinds[s.KindId],
			stats = stats,
			nextTracer = 0,
			beamTarget = nil,
			beam = nil,
		}
	end
end

local function blastAt(at: Vector3, splash: number, color: Color3?)
	VFX.burst("Explosion", at, splash * 1.4 / VFX.size("Explosion"))
	local ball = effectPart(Vector3.one * 2, color or Color3.fromRGB(255, 190, 110), Enum.PartType.Ball)
	ball.Position = at
	TweenService:Create(ball, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * splash * 1.6,
		Transparency = 1,
	}):Play()
	Debris:AddItem(ball, 0.3)
end

function ClientSupports.handle(msg: any)
	local m = type(msg.Mount) == "string" and mounted[msg.Mount] or nil
	local kind = msg.Type
	if kind == "Missile" and m then
		local p = effectPart(Vector3.new(0.5, 0.5, 2.2), Color3.fromRGB(240, 240, 245))
		p.Material = Enum.Material.SmoothPlastic
		local from = muzzleOf(m)
		local hull = plane and plane.PrimaryPart
		local look = if hull then hull.CFrame.LookVector else Vector3.new(0, 0, -1)
		p.CFrame = CFrame.lookAt(from, from + look)
		-- A glowing tail so the missile reads at speed.
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 1.1)
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 1.1)
		a1.Parent = p
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(m.kind.Color, Color3.fromRGB(120, 120, 120))
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Lifetime = 0.35
		trail.LightEmission = 1
		trail.Parent = p
		missiles[msg.Id] = {
			part = p,
			vel = look * (msg.Speed or 280),
			target = if msg.Target ~= 0 then msg.Target else nil,
			turn = msg.Turn or 3.5,
			t0 = os.clock(),
		}
		VFX.burst("MuzzleFlash", from)
	elseif kind == "Blast" then
		local ms = missiles[msg.Id]
		if ms then
			ms.part:Destroy()
			missiles[msg.Id] = nil
		end
		if typeof(msg.At) == "Vector3" then
			blastAt(msg.At, msg.Splash or 20, SupportsConfig.Kinds.Missiles.Color)
		end
	elseif kind == "Beam" and m then
		m.beamTarget = if msg.Target ~= 0 then msg.Target else nil
	elseif kind == "Flak" and m and typeof(msg.At) == "Vector3" then
		local from = muzzleOf(m)
		local at = msg.At :: Vector3
		local shell = effectPart(Vector3.new(0.6, 0.6, 3), m.kind.Color)
		shell.CFrame = CFrame.lookAt(from, at)
		local travel = math.clamp((at - from).Magnitude / 900, 0.05, 0.4)
		TweenService
			:Create(
				shell,
				TweenInfo.new(travel, Enum.EasingStyle.Linear),
				{ CFrame = CFrame.lookAt(at, at + (at - from)) }
			)
			:Play()
		Debris:AddItem(shell, travel)
		VFX.burst("MuzzleFlash", from)
		task.delay(travel, blastAt, at, (msg.Splash or 25) * 0.8, m.kind.Color)
	elseif kind == "Zap" and m then
		local target = enemyPos(msg.Target)
		local f = flying[m.model]
		local from = if f then f.drone:GetPivot().Position else muzzleOf(m)
		if target then
			bolt(from, target, m.kind.Color, 0.35, 0.18)
		end
	elseif kind == "Intercept" and m and typeof(msg.At) == "Vector3" then
		bolt(muzzleOf(m), msg.At, m.kind.Color, 0.25, 0.15)
		VFX.burst("HitSpark", msg.At)
	end
end

local function step(frameDt: number)
	refreshPlane()
	local hull = plane and plane.PrimaryPart
	local t = os.clock()
	stepDrones(t, frameDt)
	if hull then
		for _, m in mounted do
			local st = m.stats
			if st.Fire == "Gun" and t >= m.nextTracer then
				m.nextTracer = t + 1 / st.Rate
				local from = muzzleOf(m)
				local look = hull.CFrame.LookVector
				local tracer = effectPart(Vector3.new(0.3, 0.3, 5), m.kind.Color)
				tracer.CFrame = CFrame.lookAt(from, from + look)
				local travel = st.Range
				TweenService:Create(tracer, TweenInfo.new(travel / 900, Enum.EasingStyle.Linear), {
					CFrame = CFrame.lookAt(from + look * travel, from + look * (travel + 1)),
				}):Play()
				Debris:AddItem(tracer, travel / 900)
			elseif st.Fire == "Beam" then
				local target = m.beamTarget and enemyPos(m.beamTarget)
				if target then
					local from = muzzleOf(m)
					local beam = m.beam or effectPart(Vector3.new(0.4, 0.4, 1), m.kind.Color)
					m.beam = beam
					local len = (target - from).Magnitude
					local w = 0.35 + math.sin(t * 40) * 0.08
					beam.Size = Vector3.new(w, w, len)
					beam.CFrame = CFrame.lookAt((from + target) / 2, target)
					beam.Transparency = 0.15
				elseif m.beam then
					m.beam.Transparency = 1
				end
			end
		end
	end
	-- Missiles: the same homing as the server, toward where this client draws the enemy.
	local dt = math.min(frameDt, 0.1)
	for id, ms in missiles do
		if not ms.part.Parent or t - ms.t0 > SupportsConfig.MissileLifetime + 0.5 then
			ms.part:Destroy()
			missiles[id] = nil
			continue
		end
		local target = ms.target and enemyPos(ms.target)
		local pos = ms.part.Position
		local speed = ms.vel.Magnitude
		if target then
			local want = (target - pos).Unit
			local have = ms.vel.Unit
			local angle = math.acos(math.clamp(have:Dot(want), -1, 1))
			local maxTurn = ms.turn * dt
			local dir = if angle <= maxTurn or angle < 1e-4 then want else (have:Lerp(want, maxTurn / angle)).Unit
			ms.vel = dir * speed
		end
		local nextPos = pos + ms.vel * dt
		ms.part.CFrame = CFrame.lookAt(nextPos, nextPos + ms.vel)
	end
end

-- `getEnemy`: where client Enemies draws enemy `id` right now.
function ClientSupports.start(getEnemy: (id: number) -> Vector3?)
	enemyPos = getEnemy
	folder = Instance.new("Folder")
	folder.Name = "ClientSupports"
	folder.Parent = workspace
	RunService.RenderStepped:Connect(step)
end

-- The run ended: missiles and beams go.
function ClientSupports.clear()
	for _, ms in missiles do
		ms.part:Destroy()
	end
	table.clear(missiles)
	for _, m in mounted do
		m.beamTarget = nil
	end
end

return ClientSupports
