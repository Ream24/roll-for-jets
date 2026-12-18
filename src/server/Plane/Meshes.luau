--!strict
-- Loads Astra's plane meshes once and hands out scaled copies per slot.
-- Each model holds one MeshPart per slot and material, named <Slot>_<Material>. Every mesh shares
-- one origin (the hull's center), so each piece's position in the loaded model, scaled down, is
-- exactly where it sits on the plane.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Models"))

export type Piece = { part: MeshPart, offset: CFrame, material: string }

local Meshes = {}

local templates: { [string]: { [string]: { Piece } } } = {} -- "Wooden" / "Jet" -> slot id -> pieces
local ready = false

-- All pieces in a model, grouped by the name before the first "_".
local function load(assetId: number): { [string]: { Piece } }
	local found: { [string]: { Piece } } = {}
	local ok, result = pcall(InsertService.LoadAsset, InsertService, assetId)
	if not ok then
		warn("[Plane] Could not load model", assetId, result)
		return found
	end
	local container = result :: Model
	local scale = Models.ImportScale
	for _, d in container:GetDescendants() do
		if d:IsA("MeshPart") then
			local group, material = string.match(d.Name, "^([^_]+)_(.+)$")
			if group and material then
				local part = d:Clone()
				part.Size *= scale
				local cf = d.CFrame
				local list = found[group] or {}
				table.insert(
					list,
					{ part = part, offset = cf - cf.Position + cf.Position * scale, material = material }
				)
				found[group] = list
			end
		end
	end
	container:Destroy()
	return found
end

function Meshes.isReady(): boolean
	return ready
end

function Meshes.start()
	templates.Wooden = load(Models.Wooden)
	templates.Jet = {}
	for slotId, assetId in Models.Jet do
		templates.Jet[slotId] = load(assetId)[slotId]
	end
	ready = true
end

-- Fresh copies of every piece for this slot, or nil if the meshes aren't loaded (the builder then
-- falls back to placeholder blocks).
function Meshes.get(kind: "Wooden" | "Jet", slotId: string): { Piece }?
	local list = ready and templates[kind] and templates[kind][slotId]
	if not list then
		return nil
	end
	local copies: { Piece } = {}
	for _, piece in list do
		table.insert(copies, { part = piece.part:Clone(), offset = piece.offset, material = piece.material })
	end
	return copies
end

return Meshes
