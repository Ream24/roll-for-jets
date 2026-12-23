--!strict
-- Models of the supports (tasks 69 and 70). Every support has its own model by Astra, picked by its
-- full id: Laser_Rare and Laser_Infinite are different meshes. The server loads and paints them once
-- (server/Supports) and builds from ServerStorage.SupportMeshes.<SupportId>; clients only ever get the
-- finished models, plus the free-flying drones in ReplicatedStorage.FreeDrones.<RarityId>.
-- A support without a kit falls back to its kind's kit, then to simple shapes built by code below.
--
-- Every model: a Model whose PrimaryPart "Root" is an invisible block at the mount point; the
-- support hangs below it and points -Z. An Attachment "Muzzle" marks where shots leave
-- (Config/Supports Kinds Muzzle). Pieces are unanchored and welded to Root; callers anchor them
-- when the model stands on its own (roll pad, previews).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = script.Parent:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Rarities = require(Config:WaitForChild("Rarities"))

local SupportModels = {}

type Look = { body: Color3, bodyMaterial: Enum.Material, accent: Color3, accentMaterial: Enum.Material }

local DARK = Color3.fromRGB(42, 46, 56)
local WOOD = Color3.fromRGB(160, 110, 62)
local ALONG_Z = CFrame.Angles(0, math.pi / 2, 0) -- cylinders run along X; this turns them along Z

local function lookFor(rarityId: string?): Look
	if not rarityId then
		return {
			body = WOOD,
			bodyMaterial = Enum.Material.WoodPlanks,
			accent = Color3.fromRGB(90, 60, 34),
			accentMaterial = Enum.Material.Wood,
		}
	end
	local tier = Rarities.ById[rarityId]
	local rare = tier.Order >= 4 -- Epic and up glow, like the plane parts
	return {
		body = if rare then DARK:Lerp(tier.Color, 0.35) else tier.Color,
		bodyMaterial = if rare then Enum.Material.Metal else Enum.Material.SmoothPlastic,
		accent = if rare then tier.Color else DARK,
		accentMaterial = if rare then Enum.Material.Neon else Enum.Material.Metal,
	}
end

local function piece(
	model: Model,
	root: BasePart,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = root.CFrame * cf
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

type Builder = (model: Model, root: BasePart, look: Look) -> ()

local B, C, S = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball

local function pylon(model: Model, root: BasePart)
	piece(model, root, "Pylon", B, Vector3.new(0.35, 0.45, 1.3), CFrame.new(0, -0.22, 0.1), DARK, Enum.Material.Metal)
end

local BUILD: { [string]: Builder } = {
	Autocannon = function(model, root, look)
		pylon(model, root)
		piece(
			model,
			root,
			"Body",
			C,
			Vector3.new(2.4, 0.9, 0.9),
			CFrame.new(0, -0.55, -0.1) * ALONG_Z,
			look.body,
			look.bodyMaterial
		)
		for _, x in { -0.22, 0.22 } do
			piece(
				model,
				root,
				"Barrel",
				C,
				Vector3.new(1.7, 0.2, 0.2),
				CFrame.new(x, -0.55, -1.75) * ALONG_Z,
				DARK,
				Enum.Material.Metal
			)
		end
		piece(
			model,
			root,
			"MuzzleRing",
			C,
			Vector3.new(0.2, 0.75, 0.75),
			CFrame.new(0, -0.55, -2.25) * ALONG_Z,
			look.accent,
			look.accentMaterial
		)
		piece(
			model,
			root,
			"Drum",
			C,
			Vector3.new(0.5, 0.75, 0.75),
			CFrame.new(0, -0.75, 0.75),
			look.accent,
			look.accentMaterial
		)
	end,
	Missiles = function(model, root, look)
		pylon(model, root)
		piece(model, root, "Pod", B, Vector3.new(1.3, 1.0, 2.4), CFrame.new(0, -0.8, 0), look.body, look.bodyMaterial)
		for _, x in { -0.3, 0.3 } do
			for _, y in { -0.58, -1.02 } do
				piece(
					model,
					root,
					"Missile",
					C,
					Vector3.new(0.7, 0.32, 0.32),
					CFrame.new(x, y, -1.4) * ALONG_Z,
					Color3.fromRGB(235, 235, 240),
					Enum.Material.SmoothPlastic
				)
				-- Red warheads on plain pods; glowing ones from Epic up.
				local plain = look.accentMaterial == Enum.Material.Metal
				local tip = if plain then Color3.fromRGB(220, 50, 40) else look.accent
				local tipMaterial = if plain then Enum.Material.SmoothPlastic else look.accentMaterial
				piece(model, root, "Tip", S, Vector3.new(0.32, 0.32, 0.32), CFrame.new(x, y, -1.78), tip, tipMaterial)
			end
		end
		piece(
			model,
			root,
			"Stripe",
			B,
			Vector3.new(1.34, 0.14, 0.5),
			CFrame.new(0, -0.8, 0.6),
			look.accent,
			look.accentMaterial
		)
	end,
	Laser = function(model, root, look)
		pylon(model, root)
		piece(
			model,
			root,
			"Emitter",
			C,
			Vector3.new(3.4, 0.55, 0.55),
			CFrame.new(0, -0.5, -0.6) * ALONG_Z,
			look.body,
			look.bodyMaterial
		)
		piece(
			model,
			root,
			"Coil",
			C,
			Vector3.new(0.9, 0.75, 0.75),
			CFrame.new(0, -0.5, 0.3) * ALONG_Z,
			look.accent,
			look.accentMaterial
		)
		piece(
			model,
			root,
			"Lens",
			S,
			Vector3.new(0.55, 0.55, 0.55),
			CFrame.new(0, -0.5, -2.35),
			Color3.fromRGB(120, 235, 255),
			Enum.Material.Neon
		)
		for _, a in { -1, 1 } do
			piece(
				model,
				root,
				"Fin",
				B,
				Vector3.new(0.08, 0.5, 0.9),
				CFrame.new(a * 0.32, -0.5, 0.6) * CFrame.Angles(0, 0, a * 0.5),
				DARK,
				Enum.Material.Metal
			)
		end
	end,
	Flak = function(model, root, look)
		pylon(model, root)
		piece(
			model,
			root,
			"Turret",
			B,
			Vector3.new(1.3, 1.0, 1.6),
			CFrame.new(0, -0.8, 0.1),
			look.body,
			look.bodyMaterial
		)
		piece(
			model,
			root,
			"Barrel",
			C,
			Vector3.new(1.6, 0.55, 0.55),
			CFrame.new(0, -0.75, -1.3) * ALONG_Z,
			DARK,
			Enum.Material.Metal
		)
		piece(
			model,
			root,
			"Brake",
			B,
			Vector3.new(0.8, 0.45, 0.4),
			CFrame.new(0, -0.75, -2.1),
			look.accent,
			look.accentMaterial
		)
		piece(
			model,
			root,
			"Hatch",
			C,
			Vector3.new(0.15, 0.8, 0.8),
			CFrame.new(0, -0.28, 0.2) * CFrame.Angles(0, 0, math.pi / 2),
			look.accent,
			look.accentMaterial
		)
	end,
	Drone = function(model, root, look)
		pylon(model, root)
		piece(model, root, "Cradle", B, Vector3.new(1.4, 0.2, 1.4), CFrame.new(0, -0.5, 0), DARK, Enum.Material.Metal)
		SupportModels.droneInto(model, root, CFrame.new(0, -0.95, 0), look)
	end,
	PointDefense = function(model, root, look)
		pylon(model, root)
		piece(model, root, "Dome", S, Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, -0.6, 0), look.body, look.bodyMaterial)
		piece(
			model,
			root,
			"Barrel",
			C,
			Vector3.new(0.9, 0.22, 0.22),
			CFrame.new(0, -0.75, -0.75) * ALONG_Z,
			DARK,
			Enum.Material.Metal
		)
		piece(
			model,
			root,
			"Dish",
			C,
			Vector3.new(0.12, 0.9, 0.9),
			CFrame.new(0, -1.15, 0.35) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, 0, 0.6),
			look.accent,
			look.accentMaterial
		)
	end,
}

-- A small drone (body and four rotors) welded to `root` at `cf`. Also the drone that orbits in
-- flight (client/Supports).
function SupportModels.droneInto(model: Model, root: BasePart, cf: CFrame, look: Look?)
	local l = look or lookFor(nil)
	piece(model, root, "DroneBody", S, Vector3.new(0.75, 0.5, 0.75), cf, l.body, l.bodyMaterial)
	local plain = l.accentMaterial == Enum.Material.Metal
	local eye = if plain then Color3.fromRGB(140, 255, 140) else l.accent
	piece(
		model,
		root,
		"DroneEye",
		S,
		Vector3.new(0.3, 0.3, 0.3),
		cf * CFrame.new(0, -0.05, -0.35),
		eye,
		Enum.Material.Neon
	)
	for _, x in { -0.55, 0.55 } do
		for _, z in { -0.55, 0.55 } do
			piece(
				model,
				root,
				"Rotor",
				C,
				Vector3.new(0.06, 0.55, 0.55),
				cf * CFrame.new(x, 0.15, z) * CFrame.Angles(0, 0, math.pi / 2),
				DARK,
				Enum.Material.Metal
			)
		end
	end
end

local function rootPart(model: Model): Part
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Massless = true
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	return root
end

-- Welds copies of a painted kit's pieces to the root. A kind-only kit is shared by every tier, so
-- its "_Paint" and "_Glow" pieces take the rarity color here.
local function addKit(model: Model, root: BasePart, kit: Instance, rarityId: string?)
	local tier = rarityId and Rarities.ById[rarityId]
	for _, d in kit:GetChildren() do
		if d:IsA("BasePart") then
			local p = d:Clone()
			p.Anchored = false
			local suffix = string.match(p.Name, "_([^_]+)$")
			if tier and (suffix == "Paint" or suffix == "Glow") then
				p.Color = tier.Color
			end
			p.CFrame = root.CFrame * d.CFrame
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
			p.Parent = model
		end
	end
end

local function fromMeshes(model: Model, root: BasePart, kindId: string, rarityId: string?): boolean
	local folder = ServerStorage:FindFirstChild("SupportMeshes")
	local kit = folder
		and (folder:FindFirstChild(kindId .. "_" .. (rarityId or "Wooden")) or folder:FindFirstChild(kindId))
	if not kit then
		return false
	end
	addKit(model, root, kit, rarityId)
	return true
end

-- The model of one support kind at one rarity (nil rarity = the wooden starter).
function SupportModels.build(kindId: string, rarityId: string?): Model
	local model = Instance.new("Model")
	model.Name = kindId
	local root = rootPart(model)
	if not fromMeshes(model, root, kindId, rarityId) then
		local builder = BUILD[kindId] or BUILD.Autocannon
		builder(model, root, lookFor(rarityId))
	end
	local kind = SupportsConfig.Kinds[kindId]
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = if kind then kind.Muzzle else Vector3.new(0, -0.5, -2)
	muzzle.Parent = root
	model:SetAttribute("Kind", kindId)
	return model
end

-- A free drone for the flight orbit: anchored, PrimaryPart "Root" at its center.
function SupportModels.drone(rarityId: string?): Model
	local model = Instance.new("Model")
	model.Name = "Drone"
	local root = rootPart(model)
	local kits = ReplicatedStorage:FindFirstChild("FreeDrones")
	local kit = kits and rarityId and kits:FindFirstChild(rarityId)
	if kit then
		addKit(model, root, kit, rarityId)
	else
		SupportModels.droneInto(model, root, CFrame.new(), lookFor(rarityId))
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CastShadow = false
		elseif d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	return model
end

-- Shows or hides the drone sitting in a mounted Drone support; its rack always stays.
function SupportModels.setDocked(model: Model, visible: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local name = d.Name
			if
				string.find(name, "_Flyer_", 1, true)
				or name == "DroneBody"
				or name == "DroneEye"
				or name == "Rotor"
			then
				d.LocalTransparencyModifier = if visible then 0 else 1
			end
		end
	end
end

-- Anchors every piece (for a model that stands on its own).
function SupportModels.anchor(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
end

return SupportModels
