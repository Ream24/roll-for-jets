--!strict
-- Silhouettes for the roll reel on the pad (task 42): one black copy of an item per tier and type,
-- shared with every client as ReplicatedStorage.RollShadows.<Tier>_<Type>, where Type is a slot
-- (parts lever) or a support kind (supports lever, task 69). Each carries a "Lever" attribute so a
-- pad only flashes shapes its own lever can give. While a roll spins, clients flash these over
-- the pad, slowing down, before the real item rises (client Hangar/RollShow). Rarer tiers are
-- drawn bigger, so players keep seeing the shapes of the big items they could get. Fitted to
-- Size studs across at Order 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts")) :: any
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local Show = require(Config:WaitForChild("RollShow")) :: any

local Shadows = {}

local function blacken(model: Model, tier: Rarities.Rarity, name: string, lever: string, folder: Folder)
	model.Name = name
	-- Only what you can see makes the silhouette: invisible helpers (a support's mount Root) and
	-- effects would throw off its size and center, so they go first.
	for _, d in model:GetDescendants() do
		if
			(d:IsA("BasePart") and d.Transparency >= 0.95)
			or d:IsA("ParticleEmitter")
			or d:IsA("Beam")
			or d:IsA("Trail")
			or d:IsA("Light")
			or d:IsA("Decal")
			or d:IsA("SurfaceGui")
			or d:IsA("BillboardGui")
			or d:IsA("Highlight")
		then
			d:Destroy()
		end
	end
	-- Center the pivot on what is left, then scale it to the tier's size.
	local box, size = model:GetBoundingBox()
	model.WorldPivot = box
	local across = Show.Shadow.Size * (1 + Show.Shadow.GrowPerOrder * (tier.Order - 1))
	model:ScaleTo(model:GetScale() * across / math.max(size.X, size.Y, size.Z, 0.1))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = Show.Shadow.Color
			d.Material = Enum.Material.SmoothPlastic
			d.Transparency = 0
			d.Reflectance = 0
			d.CastShadow = false -- a flicker of shadows on the pad under a fast reel reads as noise
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	model:SetAttribute("Order", tier.Order)
	model:SetAttribute("Lever", lever)
	model.Parent = folder
end

function Shadows.start(Plane: any)
	local folder = Instance.new("Folder")
	folder.Name = "RollShadows"
	for _, tier in Rarities.List do
		for _, slot in Slots.List do
			local part = Parts.BySlotAndRarity[slot.Id] and Parts.BySlotAndRarity[slot.Id][tier.Id]
			local model = part and Plane.partModel(part.Id)
			if model then
				blacken(model, tier, tier.Id .. "_" .. slot.Id, "Parts", folder)
			end
		end
		for _, kindId in SupportsConfig.Order do
			local s = Supports.ByKindAndRarity[kindId][tier.Id]
			local model = s and Plane.partModel(s.Id)
			if model then
				blacken(model, tier, tier.Id .. "_" .. kindId, "Supports", folder)
			end
		end
		task.wait() -- spread the work over frames
	end
	folder.Parent = ReplicatedStorage
end

return Shadows
