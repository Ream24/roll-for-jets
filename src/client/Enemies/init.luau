--!strict
-- Enemy planes (task 14), client side: draws this player's enemies, their bullets and bombs, your
-- own tracers, hit flashes and explosions. Nothing here decides anything: the server sends what
-- happens (EnemyEvent) and positions come from the shared path math (src/shared/EnemyPath).
-- Explosions, hit sparks, muzzle flashes and bounty coins are Astra's flipbooks (VFX.burst, task 32).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local EnemiesConfig = require(Config:WaitForChild("Enemies"))
local EnemyPath = require(Shared:WaitForChild("EnemyPath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local VFX = require(script.Parent:WaitForChild("VFX"))

local player = Players.LocalPlayer

type Drawn = { spawn: EnemyPath.Spawn, model: Model, highlight: Highlight }
type Shot = { part: BasePart, kind: "Bullet" | "Bomb", from: Vector3, vec: Vector3, t0: number }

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

local function remove(id: number, boom: boolean, coins: boolean?)
	local e = enemies[id]
	if not e then
		return
	end
	enemies[id] = nil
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

local function onHit(id: number)
	local e = enemies[id]
	if not e then
		return
	end
	e.highlight.FillTransparency = 0.2
	VFX.burst("HitSpark", e.model:GetPivot().Position)
	task.delay(0.08, function()
		e.highlight.FillTransparency = 1
	end)
end

local function addShot(kind: "Bullet" | "Bomb", from: Vector3, vec: Vector3, t0: number)
	local part = if kind == "Bullet"
		then effectPart(Vector3.new(0.6, 0.6, 4), Color3.fromRGB(255, 70, 50))
		else effectPart(Vector3.one * 3, Color3.fromRGB(40, 40, 46), Enum.PartType.Ball)
	if kind == "Bomb" then
		part.Material = Enum.Material.SmoothPlastic
	end
	table.insert(shots, { part = part, kind = kind, from = from, vec = vec, t0 = t0 })
end

-- Your weapon's tracers: cosmetic, fired at the weapon's rate while you fly.
local nextTracer = 0
local function tracers(t: number)
	local plane = workspace:FindFirstChild(player.Name .. "_Plane")
	local hull = plane and (plane :: Model).PrimaryPart
	if not hull or t < nextTracer then
		return
	end
	nextTracer = t + 1 / EnemiesConfig.FireRate
	local start = hull.CFrame * CFrame.new(0, -0.6, -5)
	-- Astra's 3D muzzle flash for your weapon's tier, at both muzzles (task 49); flipbook fallback.
	local weapon = (plane :: Model):FindFirstChild("Weapon", true)
	local partId = weapon and weapon:GetAttribute("PartId")
	local tier = if type(partId) == "string" then string.match(partId, "^Weapon_(.+)$") else nil
	if not (tier and VFX.muzzle(hull, tier)) then
		VFX.burst("MuzzleFlash", start.Position)
	end
	local bolt = effectPart(Vector3.new(0.35, 0.35, 6), Color3.fromRGB(255, 230, 90))
	bolt.CFrame = start
	local travel = EnemiesConfig.FireRange
	TweenService:Create(bolt, TweenInfo.new(travel / 900, Enum.EasingStyle.Linear), {
		CFrame = start * CFrame.new(0, 0, -travel),
	}):Play()
	Debris:AddItem(bolt, travel / 900)
end

function ClientEnemies.start()
	folder = Instance.new("Folder")
	folder.Name = "ClientEnemies"
	folder.Parent = workspace

	Remotes.EnemyEvent.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then
			return
		end
		local kind = msg.Type
		if kind == "Spawn" then
			onSpawn(msg.Spawn)
		elseif kind == "Hit" then
			onHit(msg.Id)
		elseif kind == "Kill" then
			remove(msg.Id, true, true)
		elseif kind == "Ram" then
			remove(msg.Id, true)
		elseif kind == "Gone" then
			remove(msg.Id, false)
		elseif kind == "Bullet" then
			addShot("Bullet", msg.From, msg.Dir, msg.T0)
		elseif kind == "Bomb" then
			addShot("Bomb", msg.From, msg.Drift, msg.T0)
		elseif kind == "Clear" then
			clearAll()
		end
	end)

	RunService.RenderStepped:Connect(function()
		local t = now()
		for _, e in enemies do
			e.model:PivotTo(EnemyPath.cframe(e.spawn, t))
		end
		for i = #shots, 1, -1 do
			local s = shots[i]
			local age = t - s.t0
			local p = if s.kind == "Bullet"
				then EnemyPath.bullet(s.from, s.vec, s.t0, t)
				else EnemyPath.bomb(s.from, s.vec, s.t0, t)
			if age > EnemiesConfig.ShotLifetime or p.Y < 0.5 then
				if s.kind == "Bomb" then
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
		tracers(t)
	end)
end

return ClientEnemies
