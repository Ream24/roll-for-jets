--!strict
-- Effects in game (task 13), from Astra's flipbook sheets (task 12, ids in Config/Vfx).
-- - Roll reveal: UI/Roll/Reveal calls VFX.reveal when the result lands. The rarity's aura loops
--   behind the card; Rare and up also get the burst.
-- - Flight: every plane in the world gets an exhaust at its tail, tinted by its engine's rarity,
--   and planes with a Rare or better part glow with that rarity's aura. Client only: the server's
--   plane model is untouched, and each client decorates the planes it sees.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Vfx = require(Config:WaitForChild("Vfx"))
local Flipbook = require(script:WaitForChild("Flipbook"))

local VFX = {}

local function tierOf(partId: any): any?
	local part = if type(partId) == "string" then Parts.ById[partId] else nil
	return if part and part.RarityId then Rarities.ById[part.RarityId] else nil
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
	Flipbook.label(stage, "Aura" .. tier.Id, tier.Color, width * Vfx.Reveal.AuraScale, behind, still)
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
	exhaust.Transparency = NumberSequence.new(0, 1)
	exhaust.LightEmission = settings.TrailGlow
	exhaust.FlipbookStartRandom = true

	if best and best.Order >= settings.AuraMinRarity then
		local middle = Instance.new("Attachment")
		middle.Name = "VfxAura"
		middle.Position = center
		middle.Parent = hull
		local aura = emitter(middle, "Aura" .. best.Id, best.Color)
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

local function watch(child: Instance)
	if child:IsA("Model") and child:GetAttribute("Pilot") ~= nil then
		task.spawn(decorate, child)
	end
end

function VFX.start()
	workspace.ChildAdded:Connect(watch)
	for _, child in workspace:GetChildren() do
		watch(child)
	end
end

return VFX
