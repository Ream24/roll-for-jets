--!strict
-- Loads Astra's plane meshes once and hands out scaled copies per slot.
-- Every mesh shares one origin (the hull's center), so each part's position in the loaded
-- model, scaled down, is exactly where it sits on the plane.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Models"))

export type Template = { part: MeshPart, offset: CFrame }

local Meshes = {}

local templates: { [string]: { [string]: Template } } = {} -- "Wooden" / "Jet" -> slot id -> template
local ready = false

local function load(assetId: number): { [string]: Template }
	local found: { [string]: Template } = {}
	local ok, result = pcall(InsertService.LoadAsset, InsertService, assetId)
	if not ok then
		warn("[Plane] Could not load model", assetId, result)
		return found
	end
	local container = result :: Model
	local scale = Models.ImportScale
	for _, d in container:GetDescendants() do
		if d:IsA("MeshPart") then
			local part = d:Clone()
			part.Size *= scale
			local cf = d.CFrame
			found[d.Name] = { part = part, offset = cf - cf.Position + cf.Position * scale }
		end
	end
	container:Destroy()
	return found
end

function Meshes.start()
	templates.Wooden = load(Models.Wooden)
	templates.Jet = {}
	for slotId, assetId in Models.Jet do
		local one = load(assetId)
		if one[slotId] then
			templates.Jet[slotId] = one[slotId]
		end
	end
	ready = true
end

-- A fresh copy of the mesh for this slot, or nil if the meshes aren't loaded (the builder then
-- falls back to placeholder blocks).
function Meshes.get(kind: "Wooden" | "Jet", slotId: string): (MeshPart?, CFrame?)
	local t = ready and templates[kind] and templates[kind][slotId]
	if not t then
		return nil, nil
	end
	return t.part:Clone(), t.offset
end

return Meshes
