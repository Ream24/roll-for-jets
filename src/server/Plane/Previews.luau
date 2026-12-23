--!strict
-- Painted previews of every part for the Index (task 51), shared with every client as
-- ReplicatedStorage.PartPreviews.<PartId>. Pivot at the part's center; clients put copies in
-- ViewportFrames (client UI/Index) and black out the ones the player hasn't found yet.
-- Parts added later (new tiers or slots in Config) get a preview with no change here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts")) :: any
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Supports = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Supports")) :: any

local Previews = {}

function Previews.start(Plane: any)
	local folder = Instance.new("Folder")
	folder.Name = "PartPreviews"
	folder.Parent = ReplicatedStorage -- clients pick up previews as they arrive
	for i, part in Parts.List do
		local model = Plane.partModel(part.Id)
		if model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CastShadow = false
				end
			end
			model.Parent = folder
		end
		if i % 6 == 0 then
			task.wait() -- spread the work over frames
		end
	end
	-- Supports (task 69), named by their ids like parts.
	for i, s in Supports.List do
		local model = Plane.partModel(s.Id)
		if model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CastShadow = false
				end
			end
			model.Parent = folder
		end
		if i % 6 == 0 then
			task.wait()
		end
	end
	-- Whole planes for the Planes tab: "Plane_<Tier>", every slot fitted with that tier's part.
	for _, tier in Rarities.List do
		local equipped = {}
		for _, slot in Slots.List do
			equipped[slot.Id] = slot.Id .. "_" .. tier.Id
		end
		local ok, model = pcall(Plane.build, equipped)
		if ok and model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CastShadow = false
				elseif d:IsA("LuaSourceContainer") or d:IsA("Seat") or d:IsA("VehicleSeat") then
					d:Destroy()
				end
			end
			model.Name = "Plane_" .. tier.Id
			model.Parent = folder
		end
		task.wait()
	end
end

return Previews
