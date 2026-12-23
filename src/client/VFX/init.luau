--!strict
-- Effects in game (tasks 13, 32 and 39), from Astra's effects pack 3 (task 38, Config/Vfx reads her
-- manifest assets/vfx/vfx.json). Colours are baked into the textures, so nothing here tints them.
-- - Roll reveal: UI/Roll/Reveal calls VFX.reveal when the result lands. The rarity's aura loops
--   behind the card; Rare and up also get the burst.
-- - Flight: every plane gets its best part's aura, a flame locked to its engine's outlet and a
--   continuous exhaust ribbon behind it (both by the engine's tier), and from Rare wings up a ribbon
--   off each wingtip. Speed lines fade in on your screen as you go fast.
-- - Bursts: one-shot effects in the world (VFX.burst): hits, muzzle flashes, explosions, bounty coins,
--   crash smoke and steam when hangar doors open. Client only: each client draws what it sees.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Vfx = require(Config:WaitForChild("Vfx"))
local Models = require(Config:WaitForChild("Models")) :: any
local PlaneMotion = require(Shared:WaitForChild("PlaneMotion"))
local BoostMount = require(Shared:WaitForChild("BoostMount"))
local Flipbook = require(script:WaitForChild("Flipbook"))
local Fx3d = require(script:WaitForChild("Fx3d"))

local VFX = {}

local WHITE = Color3.new(1, 1, 1)

local function tierOf(partId: any): any?
	local part = if type(partId) == "string" then Parts.ById[partId] else nil
	return if part and part.RarityId then Rarities.ById[part.RarityId] else nil
end

local function auraSheet(tier: any): string
	return Vfx.ByTier.aura and Vfx.ByTier.aura[tier.Id] or "AuraCommon"
end

-- A manifest curve ({ {time, value}, ... }) as a NumberSequence, values times `scale`.
local function curve(points: { { number } }, scale: number): NumberSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2] * scale))
	end
	return NumberSequence.new(keys)
end

-- Called once the reveal's result card has landed. The card is centered in its parent.
function VFX.reveal(card: Frame, rarityId: string)
	local tier = Rarities.ById[rarityId]
	local stage = card.Parent
	if not tier or not stage or not stage:IsA("GuiObject") then
		return
	end
	local still = GuiService.ReducedMotionEnabled
	local width = card.AbsoluteSize.X
	local behind = card.ZIndex - 1
	Flipbook.label(stage, auraSheet(tier), WHITE, width * Vfx.Reveal.AuraScale, behind, still)
	if tier.Order >= Vfx.Reveal.BurstMinRarity then
		Flipbook.label(stage, "RollBurst", tier.Color, width * Vfx.Reveal.BurstScale, behind, still)
	end
end

-- A flipbook particle emitter set up from the manifest entry.
local function emitter(parent: Attachment, sheetId: string): ParticleEmitter
	local sheet = Vfx.Sheets[sheetId]
	local e = Instance.new("ParticleEmitter")
	e.Name = sheetId
	e.Texture = sheet.Image
	e.Color = ColorSequence.new(WHITE)
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	e.FlipbookMode = if sheet.Loop then Enum.ParticleFlipbookMode.Loop else Enum.ParticleFlipbookMode.OneShot
	e.FlipbookFramerate = NumberRange.new(sheet.Fps)
	e.Orientation = Enum.ParticleOrientation.FacingCamera
	e.Size = curve(sheet.SizeOverLife, sheet.Studs)
	e.Speed = NumberRange.new(sheet.Speed)
	e.SpreadAngle = Vector2.new(sheet.Spread[1], sheet.Spread[2])
	e.RotSpeed = NumberRange.new(sheet.Rotation)
	e.LightEmission = sheet.Glow
	e.LightInfluence = 0
	e.Parent = parent
	return e
end

-- A continuous ribbon (a Trail) between two attachments `width` apart, centered on `at`.
local function ribbon(parent: BasePart, at: Vector3, sheetId: string): Trail
	local sheet = Vfx.Sheets[sheetId]
	local half = Vector3.new(0, sheet.Studs / 2, 0)
	local a0 = Instance.new("Attachment")
	a0.Name = sheetId .. "Top"
	a0.Position = at + half
	a0.Parent = parent
	local a1 = Instance.new("Attachment")
	a1.Name = sheetId .. "Bottom"
	a1.Position = at - half
	a1.Parent = parent
	local t = Instance.new("Trail")
	t.Name = sheetId
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Texture = sheet.Image
	t.TextureMode = Enum.TextureMode.Wrap
	t.TextureLength = sheet.TextureLength or 14
	t.FaceCamera = true
	t.Color = ColorSequence.new(WHITE)
	t.LightEmission = sheet.Glow
	t.LightInfluence = 0
	t.WidthScale = curve(sheet.SizeOverLife, 1)
	t.Transparency = curve(sheet.Transparency or { { 0, 0 }, { 1, 1 } }, 1)
	t.MaxLength = sheet.Length or 52
	t.MinLength = 0.1
	t.Lifetime = 0.25
	t.Parent = parent
	return t
end

-- Ribbons on flying planes: their lifetime follows the plane's speed so they keep their length, and
-- a teleport (the launch) clears them instead of drawing a streak across the map.
type Ribbons = { hull: BasePart, trails: { Trail }, last: Vector3 }
local flying: { Ribbons } = {}

local function updateRibbons()
	for i = #flying, 1, -1 do
		local r = flying[i]
		if not r.hull.Parent then
			table.remove(flying, i)
			continue
		end
		local pos = r.hull.Position
		local jumped = (pos - r.last).Magnitude > 80
		r.last = pos
		local speed = math.max(r.hull.AssemblyLinearVelocity.Magnitude, Vfx.Flight.RibbonMinSpeed)
		for _, t in r.trails do
			if jumped then
				t:Clear()
			end
			t.Lifetime = (t.MaxLength > 0 and t.MaxLength or 52) / speed
		end
	end
end

-- The rear outlet in the hull's space: the back of the hull meshes' box, on its middle line. (Engine
-- meshes sit near the nose, so the exhaust comes out of the hull's tail; assets/vfx/README.md.)
local function outlet(hull: BasePart, body: Instance?): Vector3?
	if not body then
		return nil
	end
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") then
			local cf = hull.CFrame:ToObjectSpace(p.CFrame)
			local s = p.Size / 2
			for _, c in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1) } do
				for _, sign in { 1, -1 } do
					local corner = cf:PointToWorldSpace(s * c * sign)
					lo, hi = lo:Min(corner), hi:Max(corner)
				end
			end
		end
	end
	if lo.X == math.huge then
		return nil
	end
	return Vector3.new((lo.X + hi.X) / 2, (lo.Y + hi.Y) / 2, hi.Z)
end

-- Waits until the plane's pieces stop arriving (with streaming they come in a few at a time).
local function settled(model: Model): boolean
	local deadline = os.clock() + 10
	while not model.PrimaryPart and model.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	local count, still = -1, 0
	while model.Parent and os.clock() < deadline and still < 3 do
		local n = #model:GetDescendants()
		still = if n == count then still + 1 else 0
		count = n
		task.wait(0.1)
	end
	return model.PrimaryPart ~= nil and model.Parent ~= nil
end

-- Astra's 3D aura for a tier (task 40): the kit's meshes welded around the hull (the server shares
-- the kits in ReplicatedStorage.AuraKits), animated by animatePieces from assets/vfx/auras.json,
-- plus the kit's small particle accents. Returns false if the tier has neither (the caller then
-- uses the flat sprite aura).
local AuraArt = require(Shared:WaitForChild("Art"):WaitForChild("Auras")) :: any
local function aura3d(model: Model, hull: BasePart, tierId: string): boolean
	local art = AuraArt[tierId]
	local kits = if Models.Auras[tierId] then ReplicatedStorage:WaitForChild("AuraKits", 10) else nil
	local kit = kits and kits:WaitForChild(tierId, 10)
	if not art and not kit then
		return false
	end
	if kit then
		local holder = Instance.new("Model")
		holder.Name = "Aura"
		for _, source in kit:GetChildren() do
			if source:IsA("MeshPart") then
				local piece = source:Clone()
				piece.Anchored = false
				piece.CFrame = hull.CFrame * source.CFrame
				piece:SetAttribute("AnimKey", source.Name)
				piece:SetAttribute("AnimTier", tierId)
				piece:SetAttribute("AnimSet", "Aura")
				local w = Instance.new("Weld")
				w.Name = "AnimWeld"
				w.Part0 = hull
				w.Part1 = piece
				w.C0 = source.CFrame
				w.Parent = piece
				piece.Parent = holder
				CollectionService:AddTag(piece, "AnimPiece")
			end
		end
		holder.Parent = model
	end
	for i, e in (art and art.emitters) or {} do
		if Vfx.Sheets[e.texture] then
			local at = Instance.new("Attachment")
			at.Name = "VfxAura" .. i
			at.Position = Vector3.new(e.at[1], e.at[2], e.at[3])
			at.Parent = hull
			local p = emitter(at, e.texture)
			p.LockedToPart = true
			p.Rate = e.rate
			p.Size = NumberSequence.new(e.size)
			p.Lifetime = NumberRange.new(e.lifetime)
			p.Speed = NumberRange.new(0.5)
		end
	end
	return true
end

local pilotWings: string? = nil
local pilotHull: string? = nil

local function decorate(model: Model)
	if not settled(model) then
		return
	end
	local hull = model.PrimaryPart :: BasePart
	local settings = Vfx.Flight
	local byTier = Vfx.ByTier

	-- Each slot holder carries its part id (see Plane.build).
	local engineTier, wingsTier, best = nil, nil, nil
	local hullHolder, wingsHolder = nil, nil
	for _, item in model:GetDescendants() do
		local partId = item:GetAttribute("PartId")
		local part = if type(partId) == "string" then Parts.ById[partId] else nil
		if part then
			local tier = tierOf(partId)
			if part.SlotId == "Engine" then
				engineTier = tier
			elseif part.SlotId == "Hull" and item:IsA("Model") then
				hullHolder = item
			elseif part.SlotId == "Wings" then
				wingsTier, wingsHolder = tier, item
			end
			if tier and (best == nil or tier.Order > best.Order) then
				best = tier
			end
		end
	end
	local trails: { Trail } = {}

	-- Aura: the best part's tier, around the middle of the plane, locked to it.
	local box, size = model:GetBoundingBox()
	local center = hull.CFrame:PointToObjectSpace(box.Position)
	if best and not aura3d(model, hull, best.Id) then
		local middle = Instance.new("Attachment")
		middle.Name = "VfxAura"
		middle.Position = center
		middle.Parent = hull
		local sheetId = auraSheet(best)
		local sheet = Vfx.Sheets[sheetId]
		local aura = emitter(middle, sheetId)
		aura.LockedToPart = true
		aura.Lifetime = NumberRange.new(settings.AuraLifetime)
		aura.Rate = (sheet.MaxLive or 2) / settings.AuraLifetime
		-- Flat around the plane, as in Astra's top-down previews: a sprite facing straight up.
		aura.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		aura.EmissionDirection = Enum.NormalId.Top
		aura.Speed = NumberRange.new(0.01)

		aura.FlipbookStartRandom = true
		aura.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, settings.AuraTransparency),
			NumberSequenceKeypoint.new(0.75, settings.AuraTransparency),
			NumberSequenceKeypoint.new(1, 1),
		})
	end

	-- Exhaust: Astra's 3D flames (task 47/49) when their kits are loaded: the engine flame at the hull's
	-- nozzle, the boost burn at the boost pods on the tail (Shared/BoostMount), and trail segments.
	local tierId = if engineTier then engineTier.Id else "Wooden"
	local hullPartId = hullHolder and hullHolder:GetAttribute("PartId")
	local hullTier = if type(hullPartId) == "string" then tierOf(hullPartId) else nil
	if model.Name == Players.LocalPlayer.Name .. "_Plane" then
		pilotWings = if wingsTier then wingsTier.Id else nil
		pilotHull = if hullTier then hullTier.Id else nil
	end
	local boostTier = model:GetAttribute("BoostTier")
	local mount: BoostMount.Mount? = if type(boostTier) == "string"
		then {
			kind = (model:GetAttribute("BoostKind") :: number?) or 0,
			at = (model:GetAttribute("BoostAt") :: Vector3?) or Vector3.zero,
			scale = (model:GetAttribute("BoostScale") :: number?) or 1,
			tier = boostTier,
		}
		else nil
	local has3d = Fx3d.flames(model, hull, tierId, if hullTier then hullTier.Id else "Wooden", mount)
	-- Fallback (kits not loaded yet): the flipbook flame locked to the outlet, and a ribbon streaming
	-- from it. A plane with no engine hull mesh (the wooden starter) uses the back of its box.
	if not has3d then
		local flameId = byTier.nozzle and byTier.nozzle[tierId] or "EngineTrail"
		local streamId = byTier.engineRibbon and byTier.engineRibbon[tierId] or "StreamProp"
		local out = outlet(hull, hullHolder) or Vector3.new(0, center.Y, center.Z + size.Z / 2)
		local flameSheet = Vfx.Sheets[flameId]
		local tail = Instance.new("Attachment")
		tail.Name = "VfxNozzle"
		-- The flame's root is the left edge of its sprite: put the sprite's middle half a flame aft.
		tail.Position = out + Vector3.new(0, 0, flameSheet.Studs / 2)
		tail.Parent = hull
		local flame = emitter(tail, flameId)
		flame.LockedToPart = true
		flame.Orientation = Enum.ParticleOrientation.VelocityParallel
		flame.EmissionDirection = Enum.NormalId.Back
		flame.Speed = NumberRange.new(0.01)
		flame.Rotation = NumberRange.new(0) -- with VelocityParallel the sprite already lies along the plane
		flame.RotSpeed = NumberRange.new(0)
		flame.Lifetime = NumberRange.new(settings.FlameLifetime)
		flame.Rate = 2 * (flameSheet.MaxLive or 1) / settings.FlameLifetime
		flame.FlipbookStartRandom = true
		flame.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		table.insert(trails, ribbon(hull, out, streamId))
	end

	-- Wingtips: Rare wings and up. On wings that move, the ribbon rides the moving piece: the one of
	-- the anchor's Right/Left pair nearest the tip (in game the import mirrors X, so the names swap
	-- sides; picking by distance works either way).
	local tip = wingsTier and Vfx.WingTips[wingsTier.Id]
	local tipId = wingsTier and byTier.wingRibbon and byTier.wingRibbon[wingsTier.Id]
	if tip and tipId and wingsTier.Order >= settings.WingRibbonMinRarity then
		local anchors: { [string]: boolean } = {}
		if tip.Anchor then
			anchors[tip.Anchor] = true
			anchors[(string.gsub(tip.Anchor, "Right", "Left"))] = true
		end
		for _, side in { 1, -1 } do
			local at = tip.Tip * Vector3.new(side, 1, 1)
			local parent: BasePart, here = hull, at
			local nearest = math.huge
			if wingsHolder then
				for _, mesh in wingsHolder:GetChildren() do
					local weld = mesh:FindFirstChild("AnimWeld")
					local key = mesh:GetAttribute("AnimKey")
					if
						mesh:IsA("BasePart")
						and type(key) == "string"
						and anchors[key]
						and weld
						and weld:IsA("Weld")
					then
						local d = (weld.C0.Position - at).Magnitude
						if d < nearest then
							nearest, parent, here = d, mesh, weld.C0:PointToObjectSpace(at)
						end
					end
				end
			end
			table.insert(trails, ribbon(parent, here, tipId))
		end
	end

	table.insert(flying, { hull = hull, trails = trails, last = hull.Position })
end

---------------------------------------------------------------------------------------------
-- One-shot effects in the world (task 32): a single flipbook particle at a point, then cleaned up.

local burstHolder: Part? = nil
local function holder(): Part
	if burstHolder and burstHolder.Parent then
		return burstHolder
	end
	local p = Instance.new("Part")
	p.Name = "VfxBursts"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.identity
	p.Parent = workspace
	burstHolder = p
	return p
end

-- A burst's size in studs before any scale (for callers that want a given size).
function VFX.size(name: string): number
	local spec = Vfx.Bursts[name]
	local sheet = spec and Vfx.Sheets[spec.Sheet or name]
	return if sheet then sheet.Studs * (spec.Scale or 1) else 1
end

-- The 3D muzzle flash of a weapon tier on your plane's two muzzles. False when not loaded.
function VFX.muzzle(hull: BasePart, weaponTier: string): boolean
	return Fx3d.muzzle(hull, weaponTier)
end

-- Banks for 3D programs that live in a per-tier bank (enemies fire with the Common weapon's flash).
local BURST_BANK: { [string]: string } = { MuzzleFlash = "Weapon_Common" }

-- Capture the bank angle before the aircraft model disappears.
function VFX.jetExplosion(cf: CFrame, radius: number?, wings: string?, hull: string?)
	local size = if radius then math.clamp(radius / 7, 1, 1.55) else 1
	Fx3d.play("Explosion", cf, { scale = Vfx.BlastScale * size, wings = wings, hull = hull })
end

-- Plays a burst at `at`: Astra's 3D version (effects3d.json, task 47/49) when its bank is loaded,
-- else the flipbook from Config/Vfx.Bursts. `scale` multiplies its size.
function VFX.burst(name: string, at: Vector3, scale: number?)
	local blast = name == "Explosion" or name == "BombBlast"
	if blast then
		scale = (scale or 1) * Vfx.BlastScale
	end
	if Fx3d.play(name, at, { scale = scale }, BURST_BANK[name]) then
		return
	end
	local spec = Vfx.Bursts[name]
	local sheetId = spec and (spec.Sheet or name)
	local sheet = sheetId and Vfx.Sheets[sheetId]
	if not spec or not sheet or GuiService.ReducedMotionEnabled and name ~= "HitSpark" then
		return
	end
	local lifetime = spec.Lifetime or 16 / sheet.Fps
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = holder()
	local e = emitter(a, sheetId :: string)
	e.Enabled = false
	e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	e.FlipbookStartRandom = false
	e.Lifetime = NumberRange.new(lifetime)
	e.Rotation = NumberRange.new(0, 360)
	e.Size = curve(sheet.SizeOverLife, sheet.Studs * (spec.Scale or 1) * (scale or 1))
	e:Emit(1)
	Debris:AddItem(a, lifetime + 0.2)
end

-- A fixed pool of closed, tapered-looking streaks around the viewport perimeter.
-- Speed affects intensity only. Steering, hull rotation and bank never enter the layout.
local function speedLines()
	local cfg = Vfx.SpeedLines
	local pool: { BasePart } = {}
	local folder = Instance.new("Folder")
	folder.Name = "Slipstream"
	local phase, strength = 0, 0
	local player = Players.LocalPlayer
	local count = 32
	local bank = ReplicatedStorage:WaitForChild("FxBanks", 12)
	local flight = bank and bank:WaitForChild("Flight", 12)
	local mesh = flight and flight:FindFirstChild("Fx_Ice52")
	for i = 1, count do
		local streak: BasePart = if mesh and mesh:IsA("MeshPart") then mesh:Clone() else Instance.new("Part")
		streak.Name = "Wind"
		streak.Anchored = true
		streak.CanCollide = false
		streak.CanQuery = false
		streak.CanTouch = false
		streak.CastShadow = false
		streak.Material = Enum.Material.Neon
		streak.Color = if i % 3 == 0 then Color3.fromRGB(155, 221, 255) else WHITE
		streak.Transparency = 1
		streak.Parent = folder
		pool[i] = streak
	end
	RunService:BindToRenderStep("FlightWind", Enum.RenderPriority.Last.Value, function(dt)
		local camera = workspace.CurrentCamera
		local plane = workspace:FindFirstChild(player.Name .. "_Plane")
		local hull = plane and (plane :: Model).PrimaryPart
		local speed = if hull then hull.AssemblyLinearVelocity.Magnitude else 0
		local target = math.clamp((speed - cfg.From) / (cfg.Full - cfg.From), 0, 1)
		strength += (target - strength) * (1 - math.exp(-9 * dt))
		if not camera or not hull or GuiService.ReducedMotionEnabled or strength < 0.005 then
			folder.Parent = nil
			if not hull or GuiService.ReducedMotionEnabled then
				strength = 0
			end
			return
		end
		folder.Parent = workspace
		phase += dt * (1.15 + 1.85 * strength)
		local view = camera.ViewportSize
		local depth = 18
		if view.X < 2 or view.Y < 2 then
			return
		end
		-- ViewportPointToRay's depth runs along the ray. Intersect the corner
		-- ray with our constant-Z plane so wide and tall displays reach all edges.
		local corner = camera.CFrame:VectorToObjectSpace(camera:ViewportPointToRay(view.X, 0).Direction)
		local edge = corner * (depth / -corner.Z)
		for i, part in pool do
			local progress = (phase + i * 0.618034) % 1
			local angle = i * math.pi * 2 / count + 0.065 * math.sin(i * 15)
			local x, y = math.cos(angle), math.sin(angle)
			local distance = (0.53 + 0.61 * progress) / math.max(math.abs(x), math.abs(y))
			local axis = Vector3.new(edge.X * x, edge.Y * y, 0)
			local offset = axis * distance - Vector3.zAxis * depth
			local length = axis.Magnitude * (0.046 + 0.13 * progress) * (0.8 + (i % 4) * 0.12)
			part.Size = Vector3.new(0.15, 0.15, math.max(0.2, length))
			part.CFrame = camera.CFrame * CFrame.lookAlong(offset, -axis.Unit, Vector3.zAxis)
			part.Transparency = 1
				- strength * (1 - cfg.Transparency) * math.sin(progress * math.pi) * (0.36 + 0.12 * (i % 4))
		end
	end)
end

-- Snapshot the last flight frame before the server removes the model.
local lastPlanePose: CFrame? = nil
local function trackPlane()
	RunService.Heartbeat:Connect(function()
		local plane = workspace:FindFirstChild(Players.LocalPlayer.Name .. "_Plane")
		local hull = plane and (plane :: Model).PrimaryPart
		if hull then
			lastPlanePose = hull.CFrame
		end
	end)
	Remotes.RunEnded.OnClientEvent:Connect(function(info: any)
		local reason = type(info) == "table" and info.Reason
		local at = lastPlanePose
		lastPlanePose = nil
		if not at or (reason ~= "Crashed" and reason ~= "Shot down") then
			return
		end
		VFX.jetExplosion(at, nil, pilotWings, pilotHull)
	end)
end

-- Steam at the doorway when a hangar's doors open (the server sets DoorsOpen on the hangar).
local function doorSteam()
	local function hook(hangar: Instance)
		hangar:GetAttributeChangedSignal("DoorsOpen"):Connect(function()
			if hangar:GetAttribute("DoorsOpen") ~= true then
				return
			end
			local door = hangar:GetAttribute("DoorAt")
			if typeof(door) ~= "Vector3" then
				return
			end
			-- The 3D steam bank already spans the doorway (7 sources, 8 studs apart): play it once.
			if Fx3d.play("DoorSteam", door + Vector3.new(0, 1, 0)) then
				return
			end
			for _, dx in { -1, 0, 1 } do
				VFX.burst("DoorSteam", door + Vector3.new(dx * Vfx.DoorSteamSpread, 1, 0))
			end
		end)
	end
	local area = workspace:WaitForChild("Hangars", 30)
	if not area then
		return
	end
	area.ChildAdded:Connect(hook)
	for _, h in area:GetChildren() do
		hook(h)
	end
end
-- Astra's plane animations (task 37): every piece the server tagged "AnimPiece" moves, scales
-- and lights up as assets/models/animations.json says (Shared/PlaneMotion, a port of her Blender
-- evaluator). Pieces are bound per slot holder, so a chain only counts its own slot's pieces.
-- Runs on every client: no network. Far planes are skipped; Reduced Motion keeps colors only.
-- Also Chromatic's rainbow paint on pieces without their own color track.
local ANIM_RANGE = 400 -- studs from the camera

type Bound = {
	mesh: MeshPart,
	weld: Weld?,
	rest: CFrame,
	size: Vector3,
	entries: { PlaneMotion.Entry },
	-- Boost pods (task 48): animated in Astra's under-wing layout, then moved to the tail.
	mount: BoostMount.Mount?,
	boostRest: CFrame?,
	side: number,
}

local function animatePieces()
	local bound: { [MeshPart]: Bound } = {}

	-- Bind every tagged piece in one slot model at once (chains need all their siblings). Pieces
	-- replicate a few at a time, so each new arrival schedules a rebind of its slot shortly after;
	-- a piece keeps the rest pose it had when first seen.
	local pending: { [Instance]: boolean } = {}
	local watched: { [Instance]: boolean } = {}

	local function bindSlot(slotModel: Instance)
		pending[slotModel] = nil
		if slotModel.Parent == nil then
			return
		end
		local names: { [string]: boolean } = {}
		local tier: string? = nil
		local set: string? = nil
		for _, d in slotModel:GetChildren() do
			local key = d:GetAttribute("AnimKey")
			if typeof(key) == "string" then
				names[key] = true
			end
			tier = tier or d:GetAttribute("AnimTier") :: string?
			set = set or d:GetAttribute("AnimSet") :: string?
		end
		if not tier then
			return
		end
		local motion = PlaneMotion.bind(tier, names, set)
		for _, d in slotModel:GetChildren() do
			local entries = d:IsA("MeshPart") and motion[d:GetAttribute("AnimKey") :: string]
			if entries then
				local mesh = d :: MeshPart
				local old = bound[mesh]
				local w = mesh:FindFirstChild("AnimWeld") :: Weld?
				local boostRest = mesh:GetAttribute("BoostRest")
				local plane = slotModel.Parent
				local mount: BoostMount.Mount? = nil
				if typeof(boostRest) == "CFrame" and plane then
					mount = {
						kind = (plane:GetAttribute("BoostKind") :: number?) or 0,
						at = (plane:GetAttribute("BoostAt") :: Vector3?) or Vector3.zero,
						scale = (plane:GetAttribute("BoostScale") :: number?) or 1,
						tier = (plane:GetAttribute("BoostTier") :: string?) or tier,
					}
				end
				bound[mesh] = {
					mesh = mesh,
					weld = w,
					rest = if old then old.rest elseif w then w.C0 else CFrame.identity,
					size = if old then old.size else mesh.Size,
					entries = entries,
					mount = mount,
					boostRest = if typeof(boostRest) == "CFrame" then boostRest else nil,
					side = (mesh:GetAttribute("BoostSide") :: number?) or 1,
				}
			end
		end
		if not watched[slotModel] then
			watched[slotModel] = true
			slotModel.AncestryChanged:Connect(function(_, parent)
				if parent == nil then
					watched[slotModel] = nil
					for _, d in slotModel:GetChildren() do
						bound[d :: any] = nil
					end
				end
			end)
		end
	end

	local function onTagged(mesh: Instance)
		local slotModel = mesh.Parent
		if slotModel and not pending[slotModel] then
			pending[slotModel] = true
			task.delay(0.25, bindSlot, slotModel)
		end
	end
	CollectionService:GetInstanceAddedSignal("AnimPiece"):Connect(onTagged)
	for _, mesh in CollectionService:GetTagged("AnimPiece") do
		onTagged(mesh)
	end

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local still = GuiService.ReducedMotionEnabled
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for mesh, b in bound do
			if mesh.Parent == nil then
				bound[mesh] = nil
			elseif (mesh.Position - eye).Magnitude < ANIM_RANGE then
				local pose = PlaneMotion.evaluate(b.entries, t)
				if pose.color then
					mesh.Color = pose.color
				end
				if pose.transparency then
					mesh.Transparency = pose.transparency
				end
				if not still then
					if b.weld and b.mount and b.boostRest then
						b.weld.C0 = BoostMount.apply(b.mount, pose.cframe * b.boostRest, b.side)
					elseif b.weld then
						b.weld.C0 = pose.cframe * b.rest
					end
					if pose.scale ~= 1 then
						mesh.Size = b.size * pose.scale
					end
				end
			end
		end
		local hue = (t * Vfx.Rainbow.CyclesPerSecond) % 1
		for _, mesh in CollectionService:GetTagged("RainbowPiece") do
			if mesh:IsA("BasePart") then
				-- Spread the hue along the plane so the colors flow from nose to tail.
				local offset = (mesh.Position.X + mesh.Position.Z) * 0.01
				mesh.Color = Color3.fromHSV((hue + offset) % 1, Vfx.Rainbow.Saturation, Vfx.Rainbow.Value)
			end
		end
	end)
end

local function watch(child: Instance)
	if child:IsA("Model") and child:GetAttribute("Pilot") ~= nil then
		task.spawn(decorate, child)
	end
end

function VFX.start()
	Fx3d.start()
	workspace.ChildAdded:Connect(watch)
	RunService.Heartbeat:Connect(updateRibbons)
	task.spawn(speedLines)
	trackPlane()
	task.spawn(doorSteam)
	animatePieces()
	for _, child in workspace:GetChildren() do
		watch(child)
	end
end

return VFX
