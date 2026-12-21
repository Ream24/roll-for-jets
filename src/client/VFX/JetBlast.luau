--!strict
-- The Flight FBX supplies the closed fire, smoke and tracer volumes. Keep their
-- launch frame after the server removes the aircraft. Gravity stays world-down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local sockets = require(Shared:WaitForChild("Art"):WaitForChild("Muzzles")) :: any
local enemies = require(Shared:WaitForChild("Art"):WaitForChild("EnemyBlast")) :: any
local JetBlast = {}
local rng = Random.new()
local up = Vector3.yAxis
local goldAngle = math.pi * (3 - math.sqrt(5))

type Plume = {
	part: BasePart,
	spec: any,
	start: Vector3,
	velocity: Vector3,
	rotation: CFrame,
	size: Vector3,
	spin: number,
	delay: number,
	streak: boolean,
}
type Fragment = {
	body: BasePart,
	hot: BasePart,
	tail: BasePart,
	offset: CFrame,
	start: CFrame,
	velocity: Vector3,
	spin: Vector3,
}
type Blast = {
	born: number,
	life: number,
	scale: number,
	plumes: { Plume },
	fragments: { Fragment },
	light: PointLight,
}
local active: { Blast } = {}

local function prepare(p: BasePart, parent: Folder)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Parent = parent
end

-- Keep a solid fallback while the flight bank streams in. Never show a sprite.
local function solid(bank: Model?, key: string, parent: Folder): BasePart
	local template = bank and bank:FindFirstChild(key)
	local part: BasePart
	if template and template:IsA("MeshPart") then
		part = template:Clone()
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * 2
		part = ball
	end
	part.Name = key
	part.Material = Enum.Material.Neon
	prepare(part, parent)
	return part
end

local function position(row: { number }): Vector3
	return Vector3.new(row[1], row[2], row[3])
end

-- Wing skins and a severed turbine. Each has a hot fracture face and one
-- tapered exhaust tongue that follows the ballistic arc, not the spinning skin.
local function wreckage(blast: Blast, cf: CFrame, side: number, localPoint: Vector3, bank: Model?, parent: Folder)
	local engine = side == 0
	local k = blast.scale
	local body: BasePart
	local cap = Instance.new("Part")
	local offset: CFrame
	if engine then
		local can = Instance.new("Part")
		can.Shape = Enum.PartType.Cylinder
		can.Size = Vector3.new(1.65, 0.94, 0.94) * k
		body = can
		cap.Shape = Enum.PartType.Cylinder
		cap.Size = Vector3.new(0.18, 0.77, 0.77) * k
		offset = CFrame.new(0.85 * k, 0, 0)
	else
		body = Instance.new("WedgePart")
		body.Size = Vector3.new(0.19, 2.45, 1.4) * k
		cap.Size = Vector3.new(0.21, 2.45, 0.16) * k
		offset = CFrame.new(0, 0, 0.65 * k)
	end
	body.Name = if engine then "Turbine" else "WingPanel"
	body.Material = Enum.Material.Metal
	body.Color = if engine then Color3.fromRGB(55, 64, 92) else Color3.fromRGB(151, 173, 198)
	cap.Name = "HotEdge"
	cap.Material = Enum.Material.Neon
	cap.Color = if engine then Color3.fromRGB(80, 214, 255) else Color3.fromRGB(255, 131, 18)
	prepare(body, parent)
	prepare(cap, parent)
	local tail = solid(bank, "Fx_Ice52", parent)
	local right = cf.RightVector
	local v = if engine
		then cf.LookVector * -8 + right * 9 + up * 18
		else right * side * rng:NextNumber(24, 28) + cf.LookVector * rng:NextNumber(-6, 7) + up * rng:NextNumber(
			6,
			13
		)
	table.insert(blast.fragments, {
		body = body,
		hot = cap,
		tail = tail,
		offset = offset,
		start = cf * CFrame.new(localPoint) * (if engine
			then CFrame.Angles(0, -math.pi / 2, 0)
			else CFrame.Angles(0, 0, side * math.pi / 2)),
		velocity = v * k,
		spin = Vector3.new(rng:NextNumber(4, 8), side * 5, 7 + side * 3),
	})
end

function JetBlast.play(
	program: any,
	bank: Model?,
	cf: CFrame,
	scale: number,
	bomb: boolean,
	wings: string?,
	hull: string?,
	parent: Folder
)
	local light = Instance.new("PointLight")
	light.Range = math.min(60, scale * 15)
	light.Shadows = false
	light.Brightness = 0
	local blast: Blast =
		{ born = os.clock(), life = program.lifetime, scale = scale, plumes = {}, fragments = {}, light = light }
	local enemy = enemies[hull or ""]
	local wing = sockets[wings or ""] or sockets.Common
	local fuselage = enemy or sockets[hull or ""] or sockets.Common
	local left = if enemy then position(enemy.Ref_WingLeft) else position(wing.Ref_WingtipLeft) * 0.63
	local right = if enemy then position(enemy.Ref_WingRight) else position(wing.Ref_WingtipRight) * 0.63
	local engine = position(fuselage.Ref_EngineNozzle)
	local tank = position(fuselage.Ref_FuelTank)
	local points = { tank, left, right, engine }
	if not bomb then
		wreckage(blast, cf, -1, left, bank, parent)
		wreckage(blast, cf, 1, right, bank, parent)
		wreckage(blast, cf, 0, engine, bank, parent)
	end
	for _, spec in program.pieces do
		local key = spec.mesh
		local smoke = key == "Fx_Slate52" and spec.spawn.shape == "cone"
		local streak = key == "Fx_Ice52"
		local phase = rng:NextNumber(0, math.pi * 2)
		for index = 1, spec.count do
			local p = solid(bank, key, parent)
			local size = p.Size
			if smoke or key == "Fx_Steel52" then
				p.Material = Enum.Material.SmoothPlastic
			elseif key == "Fx_VeilLegendary52" then
				p.Material = Enum.Material.ForceField
			elseif streak then
				size = Vector3.new(0.29, 0.29, 6.2)
			elseif key == "Fx_Ray52" then
				size = Vector3.new(0.32, 1.45, 0.32)
			elseif key == "Fx_Ember52" then
				size *= Vector3.new(0.84, 1.32, 0.9)
			end
			if key == "Fx_FloatLight52" then
				light.Parent = p
			end
			-- Even angular coverage with a new phase per layer. Scatter in the
			-- aircraft frame before adding world lift to the hot gas.
			local angle = phase + index * goldAngle
			local z = 2 * ((index - 0.5) / spec.count) - 1
			local r = math.sqrt(1 - z * z)
			local dir = cf:VectorToWorldSpace(Vector3.new(math.cos(angle) * r, math.sin(angle) * r, z))
			if smoke or bomb then
				dir = Vector3.new(dir.X, math.abs(dir.Y) + 0.23, dir.Z).Unit
			end
			local single = spec.spawn.shape == "point"
			local start = if bomb
				then cf.Position
				else cf:PointToWorldSpace(points[if single then 1 else (index - 1) % 4 + 1])
			local delay = if single then 0 else rng:NextNumber(0, if streak then 0.06 else 0.15)
			local speed = rng:NextNumber(spec.speed[1], spec.speed[2])
			local rotation = if single then CFrame.identity else CFrame.Angles(phase, angle, 0)
			if key == "Fx_Ember52" then
				rotation = CFrame.lookAlong(Vector3.zero, dir) * CFrame.Angles(-math.pi / 2, 0, 0)
			end
			table.insert(blast.plumes, {
				part = p,
				spec = spec,
				start = start + dir * spec.spawn.radius * scale,
				velocity = dir * speed * scale,
				rotation = rotation,
				size = size * scale,
				spin = math.rad(rng:NextNumber(spec.spin[1], spec.spin[2])),
				delay = delay,
				streak = streak,
			})
		end
	end
	table.insert(active, blast)
end

local function tumble(f: Fragment, t: number, k: number)
	local travel = (1 - math.exp(-0.88 * t)) / 0.88
	local center = f.start.Position + f.velocity * travel - up * 14 * k * t * t
	local v = f.velocity * math.exp(-0.88 * t) - up * 28 * k * t
	local angle = f.spin * t
	local pose = CFrame.new(center) * f.start.Rotation * CFrame.Angles(angle.X, angle.Y, angle.Z)
	f.body.CFrame = pose
	f.hot.CFrame = pose * f.offset
	local fade = math.clamp((t - 0.78) / 0.48, 0, 1)
	f.body.Transparency = fade
	f.hot.Transparency = fade
	local length = k * (4.1 + 0.65 * math.sin(42 * t)) * (1 - fade) + 0.2
	f.tail.Size = Vector3.new(0.35 * k, 0.35 * k, length)
	f.tail.CFrame = CFrame.lookAlong(center, v) * CFrame.new(0, 0, length / 2)
	f.tail.Color = f.hot.Color:Lerp(Color3.fromRGB(238, 42, 6), math.min(t, 1))
	f.tail.Transparency = 0.16 + fade * 0.84
end

function JetBlast.step(now: number, curve: ({ any }, number) -> number, colorCurve: ({ any }, number) -> Color3)
	for i = #active, 1, -1 do
		local b = active[i]
		local t = now - b.born
		if t >= b.life then
			for _, l in b.plumes do
				l.part:Destroy()
			end
			for _, f in b.fragments do
				f.body:Destroy()
				f.hot:Destroy()
				f.tail:Destroy()
			end
			table.remove(active, i)
			continue
		end
		b.light.Brightness = 7 * math.max(0, 1 - t / 0.55) ^ 2
		b.light.Color = Color3.fromRGB(255, 218, 122):Lerp(Color3.fromRGB(255, 70, 10), math.min(1, t * 3))
		for _, f in b.fragments do
			tumble(f, t, b.scale)
		end
		for _, l in b.plumes do
			local age = t - l.delay
			if age < 0 then
				continue
			end
			local u = age / (b.life - l.delay)
			local spec = l.spec
			local p = l.part
			p.Transparency = curve(spec.transparency, u)
			if p.Transparency >= 1 then
				continue
			end
			local drag = spec.drag
			local speed = math.exp(-drag * age)
			local travel = if drag > 0 then (1 - speed) / drag else age
			local gravity = up * spec.gravity * b.scale
			local at = l.start + l.velocity * travel - gravity * (0.5 * age * age)
			p.CFrame = if l.streak
				then CFrame.lookAlong(at, l.velocity * speed - gravity * age)
				else CFrame.new(at) * l.rotation * CFrame.Angles(age * l.spin, 0, age * l.spin * 0.5)
			p.Size = l.size * curve(spec.scale, u)
			p.Color = colorCurve(spec.color, u)
		end
	end
end

return JetBlast
