--!strict
-- Loads Astra's plane meshes once and hands out copies per slot.
-- Each model holds one MeshPart per slot and material, named <Slot>_<Material>. Every mesh shares
-- one origin (the hull's center), so each piece's position in the loaded model, scaled, is exactly
-- where it sits on the plane.
-- Rolled parts use the plane of their own rarity (task 33: a different shape per tier), so mixing
-- parts from different rarities mixes their shapes. A tier without its own plane yet (the seven
-- above Mythic, task 34) borrows the rarest plane below it; the old shared jet is the last fallback.

local Assets = require(script.Parent.Parent:WaitForChild("Assets"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Models = require(Config:WaitForChild("Models"))
local Rarities = require(Config:WaitForChild("Rarities")) :: any

export type Piece = { part: MeshPart, offset: CFrame, material: string }
type Slots = { [string]: { Piece } }

local Meshes = {}

local wooden: Slots = {}
local jet: Slots = {}
local byRarity: { [string]: Slots } = {}
local ready = false

-- All pieces in a model, grouped by the name before the first "_".
local function load(assetId: number, scale: number): Slots
	local found: Slots = {}
	local result, err = Assets.load(assetId)
	if not result then
		warn("[Plane] Could not load model", assetId, err)
		return found
	end
	local container = result :: Model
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
	wooden = load(Models.Wooden, Models.ImportScale)
	for slotId, assetId in Models.Jet do
		jet[slotId] = load(assetId, Models.ImportScale)[slotId]
	end
	-- The rarity planes were rescaled to studs before upload.
	for rarityId, assetId in Models.Planes do
		byRarity[rarityId] = load(assetId, 1)
	end
	-- Boost pods (task 48): their own kit per tier, filed under the tier's plane as slot "Boost".
	for rarityId, assetId in Models.Boosts or {} do
		local pods = load(Models.FlushBoosts[rarityId] or assetId, 1).Boost
		if pods then
			byRarity[rarityId] = byRarity[rarityId] or {}
			byRarity[rarityId].Boost = pods
		end
	end
	ready = true
end

-- The pieces for this rarity's slot: its own plane, else the rarest plane below it, else the jet.
local function source(rarityId: string, slotId: string): { Piece }?
	local rarity = Rarities.ById[rarityId]
	local order = if rarity then rarity.Order else 0
	for i = #Rarities.List, 1, -1 do
		local r = Rarities.List[i]
		if r.Order <= order then
			local planes = byRarity[r.Id]
			if planes and planes[slotId] then
				return planes[slotId]
			end
		end
	end
	return jet[slotId]
end

-- Fresh copies of every piece for this slot (nil rarity = the wooden starter), or nil if the meshes
-- aren't loaded (the builder then falls back to placeholder blocks).
function Meshes.get(rarityId: string?, slotId: string): { Piece }?
	if not ready then
		return nil
	end
	local list = if rarityId then source(rarityId, slotId) else wooden[slotId]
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
