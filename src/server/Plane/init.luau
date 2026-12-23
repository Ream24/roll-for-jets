--!strict
-- Plane builder (task 5): turns a player's equipped parts into a plane Model with combined stats.
--
-- Each slot is built from Astra's Blender meshes: the wooden starter, or the plane of the part's own rarity
-- (task 33) with Paint and Glow in its rarity color. If the meshes fail to load, each slot falls back to simple blocks. Either way
-- the layout is the same: a "Hull" PrimaryPart with an Attachment "Attach_<Slot>" per slot, and
-- each slot's pieces in a child Model named after the slot, welded to the hull.
--
-- The plane faces -Z (Roblox's forward). Stats are set as attributes on the model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local PlaneStats = require(Shared:WaitForChild("PlaneStats"))
local Meshes = require(script:WaitForChild("Meshes"))
local Materials = require(Config:WaitForChild("Materials"))
local PlaneMotion = require(Shared:WaitForChild("PlaneMotion"))
local BoostMount = require(Shared:WaitForChild("BoostMount"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local SupportModels = require(Shared:WaitForChild("SupportModels"))
local SupportMount = require(Shared:WaitForChild("SupportMount"))
local CollectionService = game:GetService("CollectionService")

local Plane = {}

local WOOD_COLOR = Color3.fromRGB(160, 110, 62)

-- Where each slot sits on the hull, relative to the hull's center.
local ATTACH: { [string]: CFrame } = {
	Engine = CFrame.new(0, 0, -5.6),
	Wings = CFrame.new(0, -0.3, -0.5),
	FuelTank = CFrame.new(0, -1.4, 0.5),
}

type Look = { color: Color3, material: Enum.Material, glow: boolean }

local function lookFor(rarityId: string?): Look
	if not rarityId then
		return { color = WOOD_COLOR, material = Enum.Material.WoodPlanks, glow = false }
	end
	local rarity = Rarities.ById[rarityId]
	return {
		color = rarity.Color,
		material = if rarity.Order >= 4 then Enum.Material.Glass else Enum.Material.SmoothPlastic,
		glow = rarity.Order >= 4, -- Epic and rarer get neon accents
	}
end

local function block(name: string, size: Vector3, look: Look, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Shape = shape or Enum.PartType.Block
	p.Color = look.color
	p.Material = look.material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function accent(look: Look): Look
	if look.glow then
		return { color = look.color, material = Enum.Material.Neon, glow = true }
	end
	return { color = Color3.fromRGB(45, 45, 50), material = Enum.Material.Metal, glow = false }
end

-- Placeholder geometry per slot. Each returns the part's pieces, positioned relative to its attach point.
local BUILD: { [string]: (Look) -> { [Part]: CFrame } } = {
	Engine = function(look)
		local cyl = CFrame.Angles(0, math.rad(90), 0)
		return {
			[block("Cowling", Vector3.new(1.6, 2.6, 2.6), look, Enum.PartType.Cylinder)] = cyl,
			[block("Spinner", Vector3.new(1.2, 1.2, 1.2), accent(look), Enum.PartType.Ball)] = CFrame.new(0, 0, -1),
			[block("Blade", Vector3.new(0.3, 5, 0.2), accent(look))] = CFrame.new(0, 0, -1.2),
		}
	end,
	Wings = function(look)
		return {
			[block("Wing", Vector3.new(16, 0.35, 3), look)] = CFrame.new(),
			[block("Stabilizer", Vector3.new(6, 0.3, 1.6), look)] = CFrame.new(0, 0.6, 5.4),
			[block("Fin", Vector3.new(0.3, 2.2, 1.6), look)] = CFrame.new(0, 1.6, 5.4),
		}
	end,
	FuelTank = function(look)
		return {
			[block("Tank", Vector3.new(4, 1.3, 1.3), look, Enum.PartType.Cylinder)] = CFrame.Angles(0, math.rad(90), 0),
		}
	end,
}

local function weld(part: BasePart, to: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = part
	w.Parent = part
end

-- Joins a mesh piece to the root. Pieces Astra animates (Shared/PlaneMotion, animations.json) are
-- tagged "AnimPiece" with their tier and name; the moving ones get a Weld whose C0 each client
-- drives. Chromatic paint without its own color track is tagged for the rainbow cycle.
local function attachPiece(
	mesh: MeshPart,
	root: BasePart,
	offset: CFrame,
	key: string,
	rarityId: string?,
	entries: { PlaneMotion.Entry }?
)
	mesh:SetAttribute("AnimKey", key)
	if rarityId and entries then
		mesh:SetAttribute("AnimTier", rarityId)
		CollectionService:AddTag(mesh, "AnimPiece")
		if PlaneMotion.moves(entries) then
			local w = Instance.new("Weld")
			w.Name = "AnimWeld"
			w.Part0 = root
			w.Part1 = mesh
			w.C0 = offset
			w.Parent = mesh
			return
		end
	else
		local material = string.match(key, "^[^_]+_(.+)$") or ""
		local rarity = rarityId and Rarities.ById[rarityId]
		if rarity and (rarity :: any).Rainbow and (material == "Paint" or material == "Glow") then
			CollectionService:AddTag(mesh, "RainbowPiece")
		end
	end
	weld(mesh, root)
end

-- Mesh look per material (Config/Materials, from Astra's materials.json). In a rolled part, Paint
-- takes the rarity color and Glow the rarity color in Neon; everything else keeps its own look.
local function paintMesh(mesh: MeshPart, material: string, rarityId: string?)
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.CanTouch = false
	mesh.Massless = true
	mesh.Anchored = false
	local look = Materials[material]
	if look then
		mesh.Color = look.Color
		mesh.Material = look.Material
		mesh.Transparency = look.Transparency
	end
	if rarityId and (material == "Paint" or material == "Glow") then
		mesh.Color = Rarities.ById[rarityId].Color
	end
end

-- Builds the plane from Astra's meshes. Returns nil if they aren't loaded yet.
local function buildFromMeshes(equipped: { [string]: string }): Model?
	if not Meshes.isReady() then
		return nil
	end
	local hullPart = PlaneStats.partIn(equipped, "Hull")

	local model = Instance.new("Model")
	model.Name = "Plane"
	-- An invisible root carries the attachments, seat and flight rig (see Run); the meshes weld to it.
	local root = block("Hull", Vector3.new(2.6, 2.4, 10), lookFor(nil))
	root.Transparency = 1
	root.CanQuery = true
	root.Massless = false
	root:SetAttribute("PartId", hullPart.Id)
	root.Parent = model
	model.PrimaryPart = root

	-- Boost pods sit on the tail, placed for this hull and wings (Shared/BoostMount). The mount goes
	-- on the model too, so clients can move the pods' animations and flames the same way.
	local function tierIn(slotId: string): string
		local p = PlaneStats.fitted(equipped, slotId)
		return if p and p.RarityId then p.RarityId else "Wooden"
	end
	local boostPart = PlaneStats.fitted(equipped, "Boost")
	local mount = if boostPart and boostPart.RarityId
		then BoostMount.find(tierIn("Hull"), tierIn("Wings"), boostPart.RarityId)
		else nil
	if mount then
		model:SetAttribute("BoostTier", mount.tier)
		model:SetAttribute("BoostKind", mount.kind)
		model:SetAttribute("BoostAt", mount.at)
		model:SetAttribute("BoostScale", mount.scale)
	end

	for _, slot in Slots.List do
		local fitted = PlaneStats.fitted(equipped, slot.Id) -- nil: an empty slot (building from scratch)
		local part = fitted or PlaneStats.partIn(equipped, slot.Id)
		local attach = Instance.new("Attachment")
		attach.Name = "Attach_" .. slot.Id
		attach.CFrame = ATTACH[slot.Id] or CFrame.new()
		attach.Parent = root

		local pieces = if fitted then Meshes.get(part.RarityId, slot.Id) else nil
		if pieces and slot.Id == "Boost" then
			if not mount then
				pieces = nil
			else
				for _, piece in pieces do
					local side = BoostMount.side(piece.offset.Position.X)
					piece.part:SetAttribute("BoostSide", side)
					piece.part:SetAttribute("BoostRest", piece.offset) -- Astra's layout, for animations
					piece.part.Size *= mount.scale
					piece.offset = BoostMount.apply(mount, piece.offset, side)
				end
			end
		end
		if pieces then
			local holder = Instance.new("Model")
			holder.Name = slot.Id
			holder:SetAttribute("PartId", part.Id)
			local names: { [string]: boolean } = {}
			for _, piece in pieces do
				names[slot.Id .. "_" .. piece.material] = true
			end
			local motion = if part.RarityId then PlaneMotion.bind(part.RarityId, names) else {}
			for _, piece in pieces do
				paintMesh(piece.part, piece.material, part.RarityId)
				piece.part.CFrame = root.CFrame * piece.offset
				piece.part.Parent = holder
				local key = slot.Id .. "_" .. piece.material
				attachPiece(piece.part, root, piece.offset, key, part.RarityId, motion[key])
			end
			holder.Parent = model
		end
	end
	return model
end

-- Hangs the fitted supports (task 69) under the plane: one model per filled mount, named
-- "Support_<MountId>" with the support's id, kind and fire type as attributes, welded to the
-- root on the seat for this build (shared/SupportMount). Clients find muzzles and drones through
-- these (client/Supports). A mount with nothing to hang from yet (no wings or hull) shows nothing.
local function addSupports(model: Model, root: BasePart, equipped: { [string]: string }, mounts: { [string]: string }?)
	if not mounts then
		return
	end
	for _, mount in SupportsConfig.Mounts do
		local id = mounts[mount.Id]
		local s = id and Supports.ById[id]
		local seat = SupportMount.offset(equipped, mount)
		if not s or not seat then
			continue
		end
		local m = SupportModels.build(s.KindId, s.RarityId)
		m.Name = "Support_" .. mount.Id
		m:SetAttribute("SupportId", s.Id)
		m:SetAttribute("MountId", mount.Id)
		m:SetAttribute("Fire", SupportsConfig.Kinds[s.KindId].Fire)
		if s.KindId == "Drone" then
			m:AddTag("DroneSupport") -- every client flies its drone (client/Supports)
		end
		m:PivotTo(root.CFrame * seat)
		local r = m.PrimaryPart :: BasePart
		weld(r, root)
		m.Parent = model
	end
end

-- Builds a plane for the given equipped parts (slot id -> part id) and, if given, the supports on
-- its mounts (mount id -> support id). Missing or invalid slots get their wooden starter. The
-- model is unanchored; the caller parents and positions it.
function Plane.build(equipped: { [string]: string }, mounts: { [string]: string }?): Model
	local fromMeshes = buildFromMeshes(equipped)
	if fromMeshes then
		for stat, value in PlaneStats.compute(equipped) :: any do
			fromMeshes:SetAttribute(stat, value)
		end
		addSupports(fromMeshes, fromMeshes.PrimaryPart :: BasePart, equipped, mounts)
		return fromMeshes
	end

	local model = Instance.new("Model")
	model.Name = "Plane"

	local hullPart = PlaneStats.partIn(equipped, "Hull")
	local hull = block("Hull", Vector3.new(2.6, 2.4, 10), lookFor(hullPart.RarityId))
	hull.CanQuery = true
	hull.Massless = false
	hull.Parent = model
	model.PrimaryPart = hull
	local cockpit = block("Cockpit", Vector3.new(1.8, 1, 2.6), {
		color = Color3.fromRGB(150, 210, 255),
		material = Enum.Material.Glass,
		glow = false,
	})
	cockpit.Transparency = 0.3
	cockpit.CFrame = hull.CFrame * CFrame.new(0, 1.4, -1.2)
	cockpit.Parent = model
	weld(cockpit, hull)

	for _, slot in Slots.List do
		local part = PlaneStats.partIn(equipped, slot.Id)
		local attach = Instance.new("Attachment")
		attach.Name = "Attach_" .. slot.Id
		attach.CFrame = ATTACH[slot.Id] or CFrame.new()
		attach.Parent = hull

		-- An empty slot (building from scratch) gets no part; the hull is always drawn as the frame.
		local builder = if slot.Id == "Hull" or PlaneStats.fitted(equipped, slot.Id) then BUILD[slot.Id] else nil
		if builder then
			local folder = Instance.new("Model")
			folder.Name = slot.Id
			folder:SetAttribute("PartId", part.Id)
			for piece, offset in builder(lookFor(part.RarityId)) do
				piece.CFrame = hull.CFrame * attach.CFrame * offset
				piece.Parent = folder
				weld(piece, hull)
			end
			folder.Parent = model
		elseif slot.Id == "Hull" then
			hull:SetAttribute("PartId", part.Id) -- the hull is its own slot
		end
	end

	addSupports(model, hull, equipped, mounts)
	for stat, value in PlaneStats.compute(equipped) :: any do
		model:SetAttribute(stat, value)
	end
	return model
end

-- One part (or support, task 69) on its own, painted like on a plane: for the roll pad, where a
-- rolled item floats, and the previews. Parts return nil until the meshes are loaded. Pivot at
-- the item's center.
function Plane.partModel(partId: string): Model?
	local support = Supports.ById[partId]
	if support then
		local model = SupportModels.build(support.KindId, support.RarityId)
		SupportModels.anchor(model)
		model.Name = support.Id
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanQuery = false
			end
		end
		local cf = model:GetBoundingBox()
		model.WorldPivot = cf
		return model
	end
	local Parts = require(Config:WaitForChild("Parts")) :: any
	local part = Parts.ById[partId]
	if not part or not Meshes.isReady() then
		return nil
	end
	local pieces = Meshes.get(part.RarityId, part.SlotId)
	if not pieces then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = part.Id
	for _, piece in pieces do
		paintMesh(piece.part, piece.material, part.RarityId)
		piece.part.CFrame = piece.offset
		piece.part.Anchored = true
		piece.part.CanCollide = false
		piece.part.CanQuery = false
		piece.part.CanTouch = false
		piece.part.Parent = model
	end
	local cf = model:GetBoundingBox()
	model.WorldPivot = cf
	return model
end

-- Loads the meshes (yields). Call once from the server entry script.
function Plane.start()
	Meshes.start()
	task.spawn(require(script:WaitForChild("Shadows")).start, Plane)
	task.spawn(require(script:WaitForChild("Previews")).start, Plane)
	task.spawn(require(script:WaitForChild("Auras")).start)
end

return Plane
