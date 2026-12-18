--!strict
-- Plane builder (task 5): turns a player's equipped parts into a plane Model with combined stats.
--
-- Until Astra's Blender models arrive (task 11), each slot is built from simple blocks so flying
-- (task 6) can start. The model layout is already the final one: a "Hull" PrimaryPart with an
-- Attachment "Attach_<Slot>" for every slot, and each slot's part welded on there, so a mesh can
-- replace a placeholder later without changing anything else.
--
-- The plane faces -Z (Roblox's forward). Stats are set as attributes on the model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local PlaneStats = require(Shared:WaitForChild("PlaneStats"))

local Plane = {}

local WOOD_COLOR = Color3.fromRGB(160, 110, 62)

-- Where each slot sits on the hull, relative to the hull's center.
local ATTACH: { [string]: CFrame } = {
	Engine = CFrame.new(0, 0, -5.6),
	Wings = CFrame.new(0, -0.3, -0.5),
	FuelTank = CFrame.new(0, -1.4, 0.5),
	Weapon = CFrame.new(0, -0.6, -3.5),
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
	Weapon = function(look)
		local barrel = accent(look)
		return {
			[block("BarrelL", Vector3.new(0.35, 0.35, 3), barrel)] = CFrame.new(-1.4, 0, 0),
			[block("BarrelR", Vector3.new(0.35, 0.35, 3), barrel)] = CFrame.new(1.4, 0, 0),
		}
	end,
}

local function weld(part: BasePart, to: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = part
	w.Parent = part
end

-- Builds a plane for the given equipped parts (slot id -> part id). Missing or invalid slots
-- get their wooden starter. The model is unanchored; the caller parents and positions it.
function Plane.build(equipped: { [string]: string }): Model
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

		local builder = BUILD[slot.Id]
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
		else
			hull:SetAttribute("PartId", part.Id) -- the hull is its own slot
		end
	end

	for stat, value in PlaneStats.compute(equipped) :: any do
		model:SetAttribute(stat, value)
	end
	return model
end

return Plane
