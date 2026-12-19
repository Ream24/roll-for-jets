--!strict
-- Effects in game (tasks 13 and 32), from Astra's flipbook sheets (tasks 12 and 30, ids in Config/Vfx).
-- - Roll reveal: UI/Roll/Reveal calls VFX.reveal when the result lands. The rarity's aura loops
--   behind the card; Rare and up also get the burst.
-- - Flight: every plane gets an exhaust at its tail, tinted by its engine's rarity, and planes with a
--   Rare or better part glow with that rarity's aura. Speed lines fade in on your screen as you go fast.
-- - Bursts: one-shot effects in the world (VFX.burst): hits, muzzle flashes, explosions, bounty coins,
--   crash smoke and steam when hangar doors open. Client only: each client draws what it sees.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Vfx = require(Config:WaitForChild("Vfx"))
local PlaneMotion = require(Shared:WaitForChild("PlaneMotion"))
local Flipbook = require(script:WaitForChild("Flipbook"))

local VFX = {}

local function tierOf(partId: any): any?
	local part = if type(partId) == "string" then Parts.ById[partId] else nil
	return if part and part.RarityId then Rarities.ById[part.RarityId] else nil
end

-- A tier's aura sheet. Tiers without their own sheet yet (above Mythic) borrow the rarest one there is.
local function auraSheet(tier: any): string
	local own = "Aura" .. tier.Id
	if Vfx.Sheets[own] then
		return own
	end
	local best, bestOrder = "AuraCommon", -1
	for _, r in Rarities.List do
		if Vfx.Sheets["Aura" .. r.Id] and r.Order > bestOrder then
			best, bestOrder = "Aura" .. r.Id, r.Order
		end
	end
	return best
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
	Flipbook.label(stage, auraSheet(tier), tier.Color, width * Vfx.Reveal.AuraScale, behind, still)
	if tier.Order >= Vfx.Reveal.BurstMinRarity then
		Flipbook.label(stage, "RollBurst", tier.Color, width * Vfx.Reveal.BurstScale, behind, still)
	end
end

local function emitter(parent: Attachment, sheetId: string, color: Color3): ParticleEmitter
	local sheet = Vfx.Sheets[sheetId]
	local e = Instance.new("ParticleEmitter")
	e.Name = sheetId
	e.Texture = sheet.Image
	e.Color = ColorSequence.new(color)
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
	e.FlipbookFramerate = NumberRange.new(sheet.Fps)
	e.Orientation = Enum.ParticleOrientation.FacingCamera
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Parent = parent
	return e
end

local function decorate(model: Model)
	local deadline = os.clock() + 10
	while not model.PrimaryPart and model.Parent and os.clock() < deadline do
		task.wait(0.1) -- with streaming, the hull may arrive after the model
	end
	local hull = model.PrimaryPart
	if not hull or not model.Parent then
		return
	end
	local settings = Vfx.Flight

	-- Each slot's part id is an attribute somewhere in the model (see Plane.build).
	local engine, best = nil, nil
	for _, item in model:GetDescendants() do
		local partId = item:GetAttribute("PartId")
		local part = if type(partId) == "string" then Parts.ById[partId] else nil
		if part then
			local tier = tierOf(partId)
			if part.SlotId == "Engine" then
				engine = tier
			end
			if tier and (best == nil or tier.Order > best.Order) then
				best = tier
			end
		end
	end

	-- The plane faces -Z, so its tail is the back of the bounding box in the hull's space.
	local box, size = model:GetBoundingBox()
	local center = hull.CFrame:PointToObjectSpace(box.Position)
	local tail = Instance.new("Attachment")
	tail.Name = "VfxTail"
	tail.Position = Vector3.new(0, 0, center.Z + size.Z / 2)
	tail.Parent = hull
	local exhaust = emitter(tail, "EngineTrail", if engine then engine.Color else settings.TrailColorWooden)
	exhaust.Rate = settings.TrailRate
	exhaust.Lifetime = NumberRange.new(settings.TrailLifetime)
	exhaust.Speed = NumberRange.new(4)
	exhaust.EmissionDirection = Enum.NormalId.Back
	exhaust.Size = NumberSequence.new(settings.TrailSize, settings.TrailSize / 3)
	exhaust.Transparency = NumberSequence.new(0.25, 1)
	exhaust.LightEmission = settings.TrailGlow
	exhaust.FlipbookStartRandom = true

	if best and best.Order >= settings.AuraMinRarity then
		local middle = Instance.new("Attachment")
		middle.Name = "VfxAura"
		middle.Position = center
		middle.Parent = hull
		local aura = emitter(middle, auraSheet(best), best.Color)
		aura.Rate = 2.5
		aura.Lifetime = NumberRange.new(1.2)
		aura.Speed = NumberRange.new(0)
		aura.LockedToPart = true
		aura.ZOffset = -2
		aura.Size = NumberSequence.new(settings.AuraSize)
		aura.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, settings.AuraTransparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		aura.Rotation = NumberRange.new(0, 360)
		aura.FlipbookStartRandom = true
		aura.LightEmission = settings.AuraGlow
	end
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

-- Plays a burst from Config/Vfx.Bursts at `at`. `scale` multiplies its size, `color` overrides it.
function VFX.burst(name: string, at: Vector3, scale: number?, color: Color3?)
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
	local e = emitter(a, sheetId :: string, color or spec.Color)
	e.Enabled = false
	e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	e.FlipbookStartRandom = false
	e.Lifetime = NumberRange.new(lifetime)
	e.Speed = NumberRange.new(0)
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new(spec.Size * (scale or 1))
	e.LightEmission = spec.Glow
	e:Emit(1)
	Debris:AddItem(a, lifetime + 0.2)
end

-- Speed lines: a full-screen overlay that fades in with your plane's speed.
local function speedLines()
	local sheet = Vfx.Sheets.SpeedLines
	local cfg = Vfx.SpeedLines
	local gui = Instance.new("ScreenGui")
	gui.Name = "SpeedLines"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- under the HUD
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local frame = sheet.Size / 4
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Image = sheet.Image
	label.ImageColor3 = cfg.Color
	label.ImageRectSize = Vector2.new(frame, frame)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.SizeConstraint = Enum.SizeConstraint.RelativeXX -- square, as wide as the screen
	label.Size = UDim2.fromScale(1.15, 1.15)
	label.ImageTransparency = 1
	label.Parent = gui

	local started = os.clock()
	RunService.RenderStepped:Connect(function()
		local plane = workspace:FindFirstChild(Players.LocalPlayer.Name .. "_Plane")
		local hull = plane and (plane :: Model).PrimaryPart
		local speed = if hull then hull.AssemblyLinearVelocity.Magnitude else 0
		local k = math.clamp((speed - cfg.From) / (cfg.Full - cfg.From), 0, 1)
		if GuiService.ReducedMotionEnabled then
			k = 0
		end
		label.ImageTransparency = 1 - k * (1 - cfg.Transparency)
		if k > 0 then
			local index = math.floor((os.clock() - started) * sheet.Fps) % 16
			label.ImageRectOffset = Vector2.new(index % 4, index // 4) * frame
		end
	end)
end

-- Your plane's last position, for the crash smoke when a run ends.
local lastPlanePos: Vector3? = nil
local function trackPlane()
	RunService.Heartbeat:Connect(function()
		local plane = workspace:FindFirstChild(Players.LocalPlayer.Name .. "_Plane")
		local hull = plane and (plane :: Model).PrimaryPart
		if hull then
			lastPlanePos = hull.Position
		end
	end)
	Remotes.RunEnded.OnClientEvent:Connect(function(info: any)
		local reason = type(info) == "table" and info.Reason
		local at = lastPlanePos
		if not at or (reason ~= "Crashed" and reason ~= "Shot down") then
			return
		end
		VFX.burst("Explosion", at)
		local ground = Vector3.new(at.X, math.max(at.Y - 4, 1), at.Z)
		task.delay(0.25, VFX.burst, "CrashSmoke", ground)
		lastPlanePos = nil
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

type Bound = { mesh: MeshPart, weld: Weld?, rest: CFrame, size: Vector3, entries: { PlaneMotion.Entry } }

local function animatePieces()
	local CollectionService = game:GetService("CollectionService")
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
		for _, d in slotModel:GetChildren() do
			local key = d:GetAttribute("AnimKey")
			if typeof(key) == "string" then
				names[key] = true
			end
			tier = tier or d:GetAttribute("AnimTier") :: string?
		end
		if not tier then
			return
		end
		local motion = PlaneMotion.bind(tier, names)
		for _, d in slotModel:GetChildren() do
			local entries = d:IsA("MeshPart") and motion[d:GetAttribute("AnimKey") :: string]
			if entries then
				local mesh = d :: MeshPart
				local old = bound[mesh]
				local w = mesh:FindFirstChild("AnimWeld") :: Weld?
				bound[mesh] = {
					mesh = mesh,
					weld = w,
					rest = if old then old.rest elseif w then w.C0 else CFrame.identity,
					size = if old then old.size else mesh.Size,
					entries = entries,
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
				if not still then
					if b.weld then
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
	workspace.ChildAdded:Connect(watch)
	task.spawn(speedLines)
	trackPlane()
	task.spawn(doorSteam)
	animatePieces()
	for _, child in workspace:GetChildren() do
		watch(child)
	end
end

return VFX
