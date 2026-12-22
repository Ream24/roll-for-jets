--!strict
-- Enemy planes (task 14), server side. Each run gets its own enemies, simulated here:
-- spawning ahead of the plane, moving on fixed paths (src/shared/EnemyPath), firing bullets and
-- dropping bombs, taking hits from the plane's supports (server Supports/Combat, task 69), ramming the plane.
-- The server decides every hit; clients only draw (src/client/Enemies), told through EnemyEvent.
--
-- Run (src/server/Run) owns each run: it calls Enemies.begin when a run starts, :step every frame
-- with the plane's position, and :stop when the run ends. :step returns the damage the plane took
-- and the bounty earned this frame.

local Assets = require(script.Parent:WaitForChild("Assets"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local EnemiesConfig = require(Config:WaitForChild("Enemies"))
local Materials = require(Config:WaitForChild("Materials"))
local Models = require(Config:WaitForChild("Models"))
local Track = require(Config:WaitForChild("Track"))
local EnemyPath = require(Shared:WaitForChild("EnemyPath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local FireControl = require(script.Parent:WaitForChild("FireControl"))
local Combat = require(script.Parent:WaitForChild("Supports"):WaitForChild("Combat"))

type Enemy = {
	spawn: EnemyPath.Spawn,
	kind: EnemiesConfig.Kind,
	health: number,
	maxHealth: number,
	damageScale: number,
	bounty: number,
	nextShot: number,
	shotsLeft: number,
}

type Shot = { id: number, kind: "Bullet" | "Bomb", from: Vector3, vec: Vector3, t0: number, damage: number }

export type Handle = {
	step: (self: Handle, hull: CFrame, velocity: Vector3, meters: number) -> (number, number, number),
	stop: (self: Handle) -> (),
}

local Enemies = {}

local nextId = 0

local function send(player: Player, msg: { [string]: any })
	if player.Parent then
		Remotes.EnemyEvent:FireClient(player, msg)
	end
end

local function pickKind(rng: Random, meters: number): EnemiesConfig.Kind
	local weights = EnemiesConfig.Spawns[Track.biomeAt(meters).Id] or EnemiesConfig.Spawns.Meadow
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = rng:NextNumber(0, total)
	for id, w in weights do
		roll -= w
		if roll <= 0 then
			return EnemiesConfig.Kinds[id]
		end
	end
	return EnemiesConfig.Kinds.Scout
end

-- `loadout`: the run's fitted supports (server Supports.loadout).
function Enemies.begin(player: Player, loadout: Combat.Loadout): Handle
	local rng = Random.new()
	local alive: { [number]: Enemy } = {}
	local shots: { Shot } = {}
	local t0 = workspace:GetServerTimeNow()
	local nextSpawn = t0 + EnemiesConfig.FirstSpawnSeconds
	local combat = Combat.new(loadout, function(msg)
		send(player, msg)
	end, function()
		return FireControl.mayFire(player)
	end)
	local nextShotId = 0
	local stopped = false

	local function spawnOne(hull: CFrame, planeVelocity: Vector3, meters: number, now: number)
		local kind = pickKind(rng, meters)
		local pos = hull.Position
		local origin = Vector3.new(
			if kind.OverYou
				then pos.X + rng:NextNumber(-15, 15)
				else rng:NextNumber(-EnemiesConfig.SpawnSideRange, EnemiesConfig.SpawnSideRange),
			math.clamp(pos.Y + rng:NextNumber(-20, 20) + (kind.Height or 0), 25, 320),
			pos.Z - EnemiesConfig.SpawnAhead
		)
		local velocity = Vector3.new(0, 0, kind.Speed)
		if kind.AimsAtYou then
			-- Aim where the plane will be when they meet (head-on, so closing speed is roughly both speeds).
			local meet = EnemiesConfig.SpawnAhead / math.max(1, kind.Speed + planeVelocity.Magnitude)
			velocity = (pos + planeVelocity * meet - origin).Unit * kind.Speed
		end
		nextId += 1
		local spawn: EnemyPath.Spawn = {
			Id = nextId,
			Kind = kind.Id,
			T0 = now,
			Origin = origin,
			Velocity = velocity,
			Phase = rng:NextNumber(0, math.pi * 2),
		}
		local healthScale = 1 + meters / EnemiesConfig.HealthPer
		local health = math.round(kind.Health * healthScale)
		alive[spawn.Id] = {
			spawn = spawn,
			kind = kind,
			health = health,
			maxHealth = health,
			damageScale = 1 + meters / EnemiesConfig.DamagePer,
			bounty = math.round(kind.Bounty * (1 + meters / EnemiesConfig.BountyPer)),
			nextShot = now + 1,
			shotsLeft = 0,
		}
		send(player, { Type = "Spawn", Spawn = spawn, Health = health })
	end

	local handle = {} :: Handle

	function handle.step(_self: Handle, hull: CFrame, planeVelocity: Vector3, meters: number): (number, number, number)
		if stopped then
			return 0, 0, 0
		end
		local now = workspace:GetServerTimeNow()
		local planePos = hull.Position
		local damage, bounty, kills = 0, 0, 0

		-- Spawning.
		local count = 0
		for _ in alive do
			count += 1
		end
		if now >= nextSpawn then
			if count < EnemiesConfig.MaxAlive then
				spawnOne(hull, planeVelocity, meters, now)
			end
			nextSpawn = now
				+ math.max(
					EnemiesConfig.SpawnEveryMin,
					EnemiesConfig.SpawnEvery - meters * EnemiesConfig.SpawnFasterPerMeter
				)
		end

		-- Enemies: move, ram, shoot, leave.
		for id, e in alive do
			local pos = EnemyPath.position(e.spawn, now)
			local kind = e.kind
			if (pos - planePos).Magnitude < kind.Radius + EnemiesConfig.PlaneRadius then
				damage += kind.RamDamage * e.damageScale
				alive[id] = nil
				send(player, { Type = "Ram", Id = id })
				continue
			end
			if pos.Z > planePos.Z + 200 or now - e.spawn.T0 > 25 then
				alive[id] = nil
				send(player, { Type = "Gone", Id = id })
				continue
			end
			local ahead = planePos.Z - pos.Z -- > 0 while the enemy is in front of the plane
			if kind.BurstShots and kind.BurstEvery and kind.BulletDamage and ahead > 40 and ahead < 450 then
				if e.shotsLeft == 0 and now >= e.nextShot then
					e.shotsLeft = kind.BurstShots
				end
				if e.shotsLeft > 0 and now >= e.nextShot then
					-- Lead the target: aim where the plane will be when the bullet arrives, with a little spread.
					local travel = (planePos - pos).Magnitude / EnemiesConfig.BulletSpeed
					local spread = EnemiesConfig.BulletSpread
					local aim = planePos
						+ planeVelocity * travel
						+ Vector3.new(rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread), 0)
					local dir = (aim - pos).Unit
					nextShotId += 1
					table.insert(shots, {
						id = nextShotId,
						kind = "Bullet",
						from = pos,
						vec = dir,
						t0 = now,
						damage = kind.BulletDamage * e.damageScale,
					})
					send(player, { Type = "Bullet", Id = nextShotId, From = pos, Dir = dir, T0 = now })
					e.shotsLeft -= 1
					e.nextShot = if e.shotsLeft > 0 then now + 0.15 else now + kind.BurstEvery
				end
			end
			if kind.BombEvery and kind.BombDamage and ahead > 0 and ahead < 500 and now >= e.nextShot then
				local drift = e.spawn.Velocity
				nextShotId += 1
				table.insert(shots, {
					id = nextShotId,
					kind = "Bomb",
					from = pos,
					vec = drift,
					t0 = now,
					damage = kind.BombDamage * e.damageScale,
				})
				send(player, { Type = "Bomb", Id = nextShotId, From = pos, Drift = drift, T0 = now })
				e.nextShot = now + kind.BombEvery
			end
		end

		-- Enemy bullets and bombs.
		for i = #shots, 1, -1 do
			local s = shots[i]
			local p, radius
			if s.kind == "Bullet" then
				p, radius = EnemyPath.bullet(s.from, s.vec, s.t0, now), EnemiesConfig.BulletHitRadius
			else
				p, radius = EnemyPath.bomb(s.from, s.vec, s.t0, now), EnemiesConfig.BombHitRadius
			end
			if (p - planePos).Magnitude < radius + EnemiesConfig.PlaneRadius then
				damage += s.damage
				table.remove(shots, i)
			elseif now - s.t0 > EnemiesConfig.ShotLifetime or p.Y < 0 then
				table.remove(shots, i)
			end
		end

		-- The plane's supports (task 69): Combat picks what each one hits; damage lands here.
		local targets: { [number]: Combat.Target } = {}
		for id, e in alive do
			targets[id] = { pos = EnemyPath.position(e.spawn, now), radius = e.kind.Radius }
		end
		local inAir: { Combat.EnemyShot } = {}
		for _, s in shots do
			local p = if s.kind == "Bullet"
				then EnemyPath.bullet(s.from, s.vec, s.t0, now)
				else EnemyPath.bomb(s.from, s.vec, s.t0, now)
			table.insert(inAir, { id = s.id, pos = p })
		end
		local function hurt(id: number, amount: number)
			local e = alive[id]
			if not e or amount <= 0 then
				return
			end
			e.health -= amount
			if e.health <= 0 then
				alive[id] = nil
				targets[id] = nil
				bounty += e.bounty
				kills += 1
				send(player, { Type = "Kill", Id = id, Bounty = e.bounty })
			else
				send(player, { Type = "Hit", Id = id, Health = e.health, MaxHealth = e.maxHealth })
			end
		end
		local function removeShot(id: number)
			for i, s in shots do
				if s.id == id then
					table.remove(shots, i)
					return
				end
			end
		end
		combat:step(now, hull, targets, inAir, hurt, removeShot)

		return damage, bounty, kills
	end

	function handle.stop(_self: Handle)
		stopped = true
		combat:stop()
		table.clear(alive)
		table.clear(shots)
		send(player, { Type = "Clear" })
	end

	return handle
end

-- Loads the enemy models once into ReplicatedStorage.EnemyModels so clients can draw them.
-- Each is a Model with an invisible "Root" PrimaryPart at its center and painted, anchored pieces.
function Enemies.start()
	local folder = Instance.new("Folder")
	folder.Name = "EnemyModels"
	for kindId, assetId in Models.Enemies do
		local result, err = Assets.load(assetId)
		if not result then
			warn("[Enemies] Could not load model", kindId, err)
			continue
		end
		local container = result :: Model
		local model = Instance.new("Model")
		model.Name = kindId
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.new(1, 1, 1)
		root.Transparency = 1
		root.Anchored = true
		root.CanCollide = false
		root.CanQuery = false
		root.CanTouch = false
		root.CFrame = CFrame.new()
		root.Parent = model
		model.PrimaryPart = root
		for _, d in container:GetDescendants() do
			if d:IsA("MeshPart") then
				local material = string.match(d.Name, "^[^_]+_(.+)$")
				local piece = d:Clone()
				piece.Size *= Models.ImportScale
				local cf = d.CFrame
				piece.CFrame = cf - cf.Position + cf.Position * Models.ImportScale
				piece.Anchored = true
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				local look = material and Materials[material]
				if look then
					piece.Color = look.Color
					piece.Material = look.Material
					piece.Transparency = look.Transparency
				end
				piece.Parent = model
			end
		end
		container:Destroy()
		model.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

return Enemies
