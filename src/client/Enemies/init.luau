--!strict
-- Enemy planes (task 14), client side: draws this player's enemies, their bullets and bombs, your
-- hit flashes and explosions (your supports' shots: client/Supports, task 69). Nothing here decides anything: the server sends what
-- happens (EnemyEvent) and positions come from the shared path math (src/shared/EnemyPath).
-- Explosions, hit sparks, muzzle flashes and bounty coins are Astra's flipbooks (VFX.burst, task 32).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local EnemiesConfig = require(Config:WaitForChild("Enemies"))
local GameSounds = require(Config:WaitForChild("GameSounds"))
local EnemyPath = require(Shared:WaitForChild("EnemyPath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local VFX = require(script.Parent:WaitForChild("VFX"))
local Supports = require(script.Parent:WaitForChild("Supports"))
local Sounds = require(script.Parent.Supports:WaitForChild("Sounds"))
local Targeting = require(script.Parent:WaitForChild("Targeting"))

type Drawn = {
	spawn: EnemyPath.Spawn,
	model: Model,
	highlight: Highlight,
	offset: Vector3?, -- from your camera, last frame
	passed: boolean?, -- its fly-by was heard
}
type Shot = { id: number?, part: BasePart, kind: "Bullet" | "Bomb", from: Vector3, vec: Vector3, t0: number }

local ClientEnemies = {}

local enemies: { [number]: Drawn } = {}
local shots: { Shot } = {}
local folder: Folder

local function now(): number
	return workspace:GetServerTimeNow()
end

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

local function explode(at: Vector3, size: number, sheet: string?)
	VFX.burst(sheet or "Explosion", at, size / VFX.size(sheet or "Explosion"))
	-- A quick bright flash under the sprite, so the blast also lights up at a distance.
	local ball = effectPart(Vector3.one * 2, Color3.fromRGB(255, 200, 120), Enum.PartType.Ball)
	ball.Position = at
	TweenService:Create(ball, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * size * 0.5,
		Transparency = 1,
	}):Play()
	Debris:AddItem(ball, 0.25)
end

-- Where enemies were when they went. The server sends a kill before the shot that made it, so your
-- supports still need the place for a moment to draw that shot.
local gone: { [number]: { at: Vector3, t: number } } = {}

local function remove(id: number, boom: boolean, coins: boolean?)
	local e = enemies[id]
	if not e then
		return
	end
	enemies[id] = nil
	Targeting.unlock(id)
	gone[id] = { at = e.model:GetPivot().Position, t = os.clock() }
	task.delay(1, function()
		gone[id] = nil
	end)
	if boom then
		Supports.boom(gone[id].at)
	end
	if boom then
		local kind = EnemiesConfig.Kinds[e.spawn.Kind]
		local at = e.model:GetPivot().Position
		explode(at, (if kind then kind.Radius else 8) * 3)
		if coins then
			task.delay(0.15, VFX.burst, "CoinBurst", at)
		end
	end
	e.model:Destroy()
end

local function clearAll()
	for id in enemies do
		remove(id, false)
	end
	for _, s in shots do
		s.part:Destroy()
	end
	table.clear(shots)
end

local function onSpawn(spawn: EnemyPath.Spawn)
	local models = ReplicatedStorage:FindFirstChild("EnemyModels")
	local template = models and models:FindFirstChild(spawn.Kind)
	local model: Model
	if template then
		model = (template :: Model):Clone()
	else
		-- Models still loading: a plain stand-in so the enemy is still visible.
		model = Instance.new("Model")
		local kind = EnemiesConfig.Kinds[spawn.Kind]
		local r = if kind then kind.Radius else 8
		local p = effectPart(Vector3.new(r * 1.6, r * 0.4, r * 1.4), Color3.fromRGB(200, 40, 40))
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		model.PrimaryPart = p
	end
	model.Name = "Enemy_" .. spawn.Id
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.new(1, 1, 1)
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 1
	highlight.Parent = model
	model:PivotTo(EnemyPath.cframe(spawn, now()))
	model.Parent = folder
	enemies[spawn.Id] = { spawn = spawn, model = model, highlight = highlight }
end

-- The sound of an enemy tearing past you: started a moment before it is closest, so the recording's
-- loudest part falls on the pass.
local function flyBy(e: Drawn, at: Vector3, dt: number)
	local ears = Sounds.ears()
	if e.passed or not ears then
		return
	end
	local offset = at - ears
	local last = e.offset
	e.offset = offset
	if not last or dt <= 0 then
		return
	end
	local v = (offset - last) / dt
	local speed2 = v:Dot(v)
	local eta = if speed2 > 1 then -offset:Dot(v) / speed2 else -1
	if eta <= 0 or eta > GameSounds.FlyByLead then
		return
	end
	e.passed = true
	if (offset + v * eta).Magnitude < GameSounds.FlyByWithin then
		local heavy = e.spawn.Kind == "Bomber" or e.spawn.Kind == "Gunship"
		Sounds.cue(if heavy then "HeavyFlyBy" else "FlyBy", at, 1, function()
			return if e.model.Parent then e.model:GetPivot().Position else nil
		end)
	end
end

local function onHit(id: number)
	local e = enemies[id]
	if not e then
		return
	end
	e.highlight.FillTransparency = 0.2
	-- The hit itself is drawn by the weapon that made it (client/Supports, task 75).
	task.delay(0.08, function()
		e.highlight.FillTransparency = 1
	end)
end

local function addShot(kind: "Bullet" | "Bomb", from: Vector3, vec: Vector3, t0: number, id: number?)
	local part = if kind == "Bullet"
		then effectPart(Vector3.new(0.6, 0.6, 4), Color3.fromRGB(255, 70, 50))
		else effectPart(Vector3.one * 3, Color3.fromRGB(40, 40, 46), Enum.PartType.Ball)
	if kind == "Bomb" then
		part.Material = Enum.Material.SmoothPlastic
	end
	Sounds.cue(if kind == "Bullet" then "EnemyGun" else "BombDrop", from)
	table.insert(shots, { id = id, part = part, kind = kind, from = from, vec = vec, t0 = t0 })
end

-- Point defense shot one of the enemy's bullets or bombs down (task 69).
local function dropShot(id: unknown)
	for i, s in shots do
		if s.id == id then
			s.part:Destroy()
			table.remove(shots, i)
			return
		end
	end
end

function ClientEnemies.start()
	folder = Instance.new("Folder")
	folder.Name = "ClientEnemies"
	folder.Parent = workspace
	-- Your supports' effects (task 69) aim at the enemies as drawn here.
	Supports.start(function(id: number): Vector3?
		local e = enemies[id]
		if e and e.model.Parent then
			return e.model:GetPivot().Position
		end
		local g = gone[id]
		return if g and os.clock() - g.t < 0.5 then g.at else nil
	end, function(from: Vector3, look: Vector3, range: number, cone: number): number?
		-- The server's rule for guns (server Supports/Combat): the closest locked one in the cone,
		-- and only while the pilot lets them fire.
		if not Targeting.firing() then
			return nil
		end
		local best, bestDist = nil, range
		for id, e in enemies do
			local offset = e.model:GetPivot().Position - from
			local dist = offset.Magnitude
			if dist > 0 and dist < bestDist and Targeting.locked(id) then
				local wide = math.max(math.rad(cone), math.atan(EnemiesConfig.Kinds[e.spawn.Kind].Radius / dist))
				if offset.Unit:Dot(look) >= math.cos(wide) then
					best, bestDist = id, dist
				end
			end
		end
		return best
	end)

	Remotes.EnemyEvent.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then
			return
		end
		local kind = msg.Type
		if kind == "Spawn" then
			onSpawn(msg.Spawn)
		elseif kind == "Hit" then
			onHit(msg.Id)
		elseif kind == "Lock" then
			local e = enemies[msg.Id]
			if e then
				Targeting.lock(msg.Id, msg.At, e.model, EnemiesConfig.Kinds[e.spawn.Kind].Radius)
			end
		elseif kind == "Unlock" then
			Targeting.unlock(msg.Id)
		elseif kind == "Kill" then
			remove(msg.Id, true, true)
		elseif kind == "Ram" then
			remove(msg.Id, true)
		elseif kind == "Gone" then
			remove(msg.Id, false)
		elseif kind == "Bullet" then
			addShot("Bullet", msg.From, msg.Dir, msg.T0, msg.Id)
		elseif kind == "Bomb" then
			addShot("Bomb", msg.From, msg.Drift, msg.T0, msg.Id)
		elseif kind == "Intercept" then
			dropShot(msg.Shot)
			Supports.handle(msg)
		elseif kind == "Missile" or kind == "Blast" or kind == "Beam" or kind == "Flak" or kind == "Zap" then
			Supports.handle(msg)
		elseif kind == "Clear" then
			Supports.clear()
			clearAll()
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local t = now()
		for _, e in enemies do
			local at = EnemyPath.cframe(e.spawn, t)
			e.model:PivotTo(at)
			flyBy(e, at.Position, dt)
		end
		for i = #shots, 1, -1 do
			local s = shots[i]
			local age = t - s.t0
			local p = if s.kind == "Bullet"
				then EnemyPath.bullet(s.from, s.vec, s.t0, t)
				else EnemyPath.bomb(s.from, s.vec, s.t0, t)
			if age > EnemiesConfig.ShotLifetime or p.Y < 0.5 then
				if s.kind == "Bomb" then
					Sounds.cue("BombBlast", p)
					explode(Vector3.new(p.X, 1, p.Z), 22, "BombBlast")
				end
				s.part:Destroy()
				table.remove(shots, i)
			elseif s.kind == "Bullet" then
				s.part.CFrame = CFrame.lookAt(p, p + s.vec)
			else
				s.part.Position = p
			end
		end
	end)
end

return ClientEnemies
