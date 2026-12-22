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
-- Guns need no event: they are drawn here at their fire rate, at the enemy the server's own rule picks.
-- Each weapon's shot, blasts, beam and sounds are its own (tasks 75, 76): Config/SupportFx and
-- Config/SupportSounds say which, Shots draws them and Sounds plays them. Sounds also has the plane explosions.
-- Drones orbit every plane in the air; the docked copy on the mount hides meanwhile.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local SupportFx = require(Config:WaitForChild("SupportFx"))
local SupportSounds = require(Config:WaitForChild("SupportSounds"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Supports = require(Shared:WaitForChild("Supports"))
local SupportModels = require(Shared:WaitForChild("SupportModels"))
local Shots = require(script:WaitForChild("Shots"))
local Sounds = require(script:WaitForChild("Sounds"))

local player = Players.LocalPlayer
local ClientSupports = {}

local folder: Folder
local enemyPos: (id: number) -> Vector3? = function(_id: number): Vector3?
	return nil
end
local enemyAhead: (from: Vector3, look: Vector3, range: number, cone: number) -> number? = function(
	_from,
	_look,
	_range,
	_cone
)
	return nil
end

type Mounted = {
	model: Model,
	root: BasePart?,
	tip: Vector3, -- where shots leave the model, relative to its root
	supportId: string,
	stats: Supports.Stats,
	nextShot: number,
	side: number, -- which barrel fires next (1 or -1)
	beamTarget: number?,
	lastBeam: number, -- when the beam last had a target
	lastAt: Vector3?, -- and where that was
	beam: Shots.Beam?,
	hum: Sounds.Loop?,
}
local mounted: { [string]: Mounted } = {}
local plane: Model? = nil

type Missile = { shot: Shots.Model?, id: string, pos: Vector3, vel: Vector3, target: number?, turn: number, t0: number }
local missiles: { [number]: Missile } = {}

local planeVel = Vector3.zero -- measured from frame to frame
local lastHull: Vector3? = nil

local function tipOf(m: Mounted): Vector3
	if m.root and m.root.Parent then
		local x = (SupportFx.ById[m.supportId].Barrels or 0) * m.side
		return m.root.CFrame:PointToWorldSpace(m.tip + Vector3.new(x, 0, 0))
	end
	return m.model:GetPivot().Position
end

-- The front of the model, on the line its kind fires along.
local function findTip(model: Model, root: BasePart, kind: SupportsConfig.Kind): Vector3
	local front = math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			local cf = root.CFrame:ToObjectSpace(p.CFrame)
			local reach = math.abs(cf.RightVector.Z) * p.Size.X
				+ math.abs(cf.UpVector.Z) * p.Size.Y
				+ math.abs(cf.LookVector.Z) * p.Size.Z
			front = math.min(front, cf.Z - reach / 2)
		end
	end
	return Vector3.new(kind.Muzzle.X, kind.Muzzle.Y, if front < math.huge then front - 0.15 else kind.Muzzle.Z)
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

local function stopBeam(m: Mounted)
	if m.beam then
		Shots.douse(m.beam)
		m.beam = nil
	end
	if m.hum then
		Sounds.quiet(m.hum)
		m.hum = nil
	end
end

local function clearMounted()
	for _, m in mounted do
		stopBeam(m)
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
	lastHull = nil
	if not current then
		return
	end
	local count = 0
	for _, child in current:GetChildren() do
		local id = child:GetAttribute("SupportId")
		local mountId = child:GetAttribute("MountId")
		local s = type(id) == "string" and Supports.ById[id]
		local stats = s and Supports.stats(id :: string)
		if not child:IsA("Model") or not s or not stats or type(mountId) ~= "string" then
			continue
		end
		local root = child.PrimaryPart
		count += 1
		mounted[mountId] = {
			model = child,
			root = root,
			tip = if root then findTip(child, root, SupportsConfig.Kinds[s.KindId]) else Vector3.zero,
			supportId = s.Id,
			stats = stats,
			nextShot = os.clock() + count / 3 / math.max(stats.Rate, 0.1), -- guns take turns
			side = 1,
			beamTarget = nil,
			lastBeam = 0,
			lastAt = nil,
			beam = nil,
			hum = nil,
		}
		Sounds.prepare(s.Id)
		Shots.prepare(s.Id)
	end
end

-- The blast and sound at the barrel; both stay with the plane.
local function shoot(m: Mounted, at: Vector3, look: Vector3, volume: number?)
	Shots.muzzle(m.supportId, at, look, planeVel)
	Sounds.play(m.supportId, "Fire", at, volume, function()
		return if m.root and m.root.Parent then m.root.Position else nil
	end)
end

local function landing(id: string, splash: number?): (Vector3, Vector3) -> ()
	return function(at, look)
		Shots.hit(id, at, look, splash)
		Sounds.play(id, "Hit", at)
	end
end

function ClientSupports.handle(msg: any)
	local m = type(msg.Mount) == "string" and mounted[msg.Mount] or nil
	local kind = msg.Type
	if kind == "Missile" and m then
		local from = tipOf(m)
		local hull = plane and plane.PrimaryPart
		local look = if hull then hull.CFrame.LookVector else Vector3.new(0, 0, -1)
		local speed = msg.Speed or 280
		missiles[msg.Id] = {
			shot = Shots.hold(m.supportId, CFrame.lookAt(from, from + look), speed),
			id = m.supportId,
			pos = from,
			vel = look * speed,
			target = if msg.Target ~= 0 then msg.Target else nil,
			turn = msg.Turn or 3.5,
			t0 = os.clock(),
		}
		shoot(m, from, look)
	elseif kind == "Blast" then
		local ms = missiles[msg.Id]
		if ms then
			if ms.shot then
				Shots.drop(ms.shot)
			end
			missiles[msg.Id] = nil
			if typeof(msg.At) == "Vector3" then
				landing(ms.id, msg.Splash or 20)(msg.At, ms.vel.Unit)
			end
		end
	elseif kind == "Beam" and m then
		m.beamTarget = if msg.Target ~= 0 then msg.Target else nil
	elseif kind == "Flak" and m and typeof(msg.At) == "Vector3" then
		local from = tipOf(m)
		local at = msg.At :: Vector3
		if (at - from).Magnitude > 0.5 then
			shoot(m, from, (at - from).Unit)
			Shots.fire(m.supportId, from, at, nil, landing(m.supportId, msg.Splash or 25))
		end
	elseif kind == "Zap" and m then
		local target = enemyPos(msg.Target)
		local f = flying[m.model]
		local from = if f then f.drone:GetPivot().Position else tipOf(m)
		if target and (target - from).Magnitude > 0.5 then
			local id = msg.Target
			shoot(m, from + (target - from).Unit * 1.6, (target - from).Unit)
			Shots.fire(m.supportId, from, target, function()
				return enemyPos(id)
			end, landing(m.supportId))
		end
	elseif kind == "Intercept" and m and typeof(msg.At) == "Vector3" then
		local from = tipOf(m)
		local at = msg.At :: Vector3
		if (at - from).Magnitude > 0.5 then
			shoot(m, from, (at - from).Unit)
			Shots.fire(m.supportId, from, at, nil, landing(m.supportId))
		end
	end
end

-- Guns: one shot each time their fire rate comes round, at the enemy ahead or straight on.
local function stepGun(m: Mounted, hull: BasePart, t: number)
	if t < m.nextShot then
		return
	end
	m.nextShot = math.max(m.nextShot + 1 / m.stats.Rate, t)
	local from = tipOf(m)
	m.side = -m.side
	local look = hull.CFrame.LookVector
	local target = enemyAhead(from, look, m.stats.Range, m.stats.Cone)
	local at = target and enemyPos(target)
	if target and at and (at - from).Magnitude > 0.5 then
		shoot(m, from, (at - from).Unit)
		Shots.fire(m.supportId, from, at, function()
			return enemyPos(target)
		end, landing(m.supportId))
	else
		shoot(m, from, look, SupportSounds.IdleGunVolume)
		Shots.fire(m.supportId, from, from + look * m.stats.Range)
	end
end

-- Lasers: burn while there is a target, and a moment longer so a retarget doesn't stutter.
local function stepBeam(m: Mounted, t: number)
	local target = m.beamTarget and enemyPos(m.beamTarget)
	if target then
		m.lastBeam, m.lastAt = t, target
	end
	local at = m.lastAt
	if not at or t - m.lastBeam > SupportFx.BeamLinger then
		if m.beam then
			stopBeam(m)
			Sounds.play(m.supportId, "Stop", tipOf(m))
		end
		return
	end
	local from = tipOf(m)
	local function follow(): Vector3?
		return if m.root and m.root.Parent then m.root.Position else nil
	end
	if not m.beam then
		m.beam = Shots.beam(m.supportId)
		m.hum = Sounds.loop(m.supportId, follow)
		Shots.muzzle(m.supportId, from, (at - from).Unit, planeVel)
		Sounds.play(m.supportId, "Start", from, 1, follow)
	end
	if m.beam then
		Shots.burn(m.beam, from, at, t)
	end
end

local function step(frameDt: number)
	refreshPlane()
	local hull = plane and plane.PrimaryPart
	local t = os.clock()
	stepDrones(t, frameDt)
	local dt = math.min(frameDt, 0.1)
	if hull then
		local here = hull.Position
		if lastHull and frameDt > 0 then
			local v = (here - lastHull) / frameDt
			planeVel = if v.Magnitude < 1500 then v else Vector3.zero -- a teleport is not speed
		end
		lastHull = here
		for _, m in mounted do
			if m.stats.Fire == "Gun" then
				stepGun(m, hull, t)
			elseif m.stats.Fire == "Beam" then
				stepBeam(m, t)
			end
		end
	end
	-- Missiles: the same homing as the server, toward where this client draws the enemy.
	for id, ms in missiles do
		if t - ms.t0 > SupportsConfig.MissileLifetime + 0.5 then
			if ms.shot then
				Shots.drop(ms.shot)
			end
			missiles[id] = nil
			continue
		end
		local target = ms.target and enemyPos(ms.target)
		if target and (target - ms.pos).Magnitude > 0.1 then
			local want = (target - ms.pos).Unit
			local have = ms.vel.Unit
			local angle = math.acos(math.clamp(have:Dot(want), -1, 1))
			local maxTurn = ms.turn * dt
			local dir = if angle <= maxTurn or angle < 1e-4 then want else (have:Lerp(want, maxTurn / angle)).Unit
			ms.vel = dir * ms.vel.Magnitude
		end
		ms.pos += ms.vel * dt
		if ms.shot then
			Shots.carry(ms.shot, CFrame.lookAt(ms.pos, ms.pos + ms.vel), t - ms.t0)
		end
	end
	Shots.step(dt)
	Sounds.step(dt)
end

-- `getEnemy`: where client Enemies draws enemy `id` right now. `getAhead`: the nearest enemy within
-- `range` studs and `cone` degrees of `look`.
function ClientSupports.start(
	getEnemy: (id: number) -> Vector3?,
	getAhead: (from: Vector3, look: Vector3, range: number, cone: number) -> number?
)
	enemyPos = getEnemy
	enemyAhead = getAhead
	folder = Instance.new("Folder")
	folder.Name = "ClientSupports"
	folder.Parent = workspace
	Shots.start(folder)
	Sounds.start(folder)
	Remotes.RunEnded.OnClientEvent:Connect(function(info: any)
		local reason = type(info) == "table" and info.Reason
		local ears = Sounds.ears()
		if ears and (reason == "Crashed" or reason == "Shot down") then
			Sounds.explode("Player", ears, Sounds.ears)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

-- An enemy plane blew up.
function ClientSupports.boom(at: Vector3)
	Sounds.explode("Enemy", at)
end

-- The run ended: shots, missiles and beams go.
function ClientSupports.clear()
	for _, ms in missiles do
		if ms.shot then
			Shots.drop(ms.shot)
		end
	end
	table.clear(missiles)
	Shots.clear()
	for _, m in mounted do
		m.beamTarget = nil
		m.lastAt = nil
	end
end

return ClientSupports
