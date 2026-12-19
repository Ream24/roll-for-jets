--!strict
-- Silhouettes for the roll reel on the pad (task 42): one black copy of a part per tier and slot,
-- shared with every client as ReplicatedStorage.RollShadows.<Tier>_<Slot>. While a roll spins,
-- clients flash these over the pad, slowing down, before the real part rises (client
-- Hangar/RollShow). Rarer tiers are drawn bigger, so players keep seeing the shapes of the big
-- parts they could get. Fitted to Size studs across at Order 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts")) :: any
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Show = require(Config:WaitForChild("RollShow")) :: any

local Shadows = {}

function Shadows.start(Plane: any)
	local folder = Instance.new("Folder")
	folder.Name = "RollShadows"
	for _, tier in Rarities.List do
		for _, slot in Slots.List do
			local part = Parts.BySlotAndRarity[slot.Id] and Parts.BySlotAndRarity[slot.Id][tier.Id]
			local model = part and Plane.partModel(part.Id)
			if model then
				model.Name = tier.Id .. "_" .. slot.Id
				local _, size = model:GetBoundingBox()
				local across = Show.Shadow.Size * (1 + Show.Shadow.GrowPerOrder * (tier.Order - 1))
				model:ScaleTo(model:GetScale() * across / math.max(size.X, size.Y, size.Z, 0.1))
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Color = Show.Shadow.Color
						d.Material = Enum.Material.SmoothPlastic
						d.Transparency = 0
						d.Reflectance = 0
						d.CastShadow = true
					end
				end
				model:SetAttribute("Order", tier.Order)
				model.Parent = folder
			end
		end
		task.wait() -- spread the work over frames
	end
	folder.Parent = ReplicatedStorage
end

return Shadows
