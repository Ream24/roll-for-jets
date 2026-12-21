--!strict
-- Supports, server side (task 69): the loadout a run flies with, and Astra's support models.
-- Rolling is in server Roll (the supports lever), fitting in Hangars (RequestMount -> Data.mount),
-- combat in Supports/Combat (driven by Enemies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Models = require(Config:WaitForChild("Models")) :: any
local Supports = require(Shared:WaitForChild("Supports"))
local Assets = require(script.Parent:WaitForChild("Assets"))
local Combat = require(script:WaitForChild("Combat"))

local ServerSupports = {}

-- The open mounts and what they hold, for building the plane (mount id -> support id).
function ServerSupports.fitted(profile: any): { [string]: string }
	local out = {}
	for _, mount in SupportsConfig.Mounts do
		local id = profile.Mounts[mount.Id]
		if Supports.mountOpen(mount, profile.Upgrades) and type(id) == "string" and Supports.ById[id] then
			out[mount.Id] = id
		end
	end
	return out
end

-- The combat loadout of a run: each fitted support's stats, its damage times `firepower` (the
-- skill tree's Firepower bonus), and where its muzzle sits on the hull.
function ServerSupports.loadout(profile: any, firepower: number): Combat.Loadout
	local out: Combat.Loadout = {}
	local fitted = ServerSupports.fitted(profile)
	for _, mount in SupportsConfig.Mounts do
		local id = fitted[mount.Id]
		local st = id and Supports.stats(id)
		if st then
			st.Damage *= firepower
			local kind = SupportsConfig.Kinds[Supports.ById[id :: string].KindId]
			table.insert(out, { mountId = mount.Id, offset = mount.Offset * CFrame.new(kind.Muzzle), stats = st })
		end
	end
	return out
end

-- Astra's support kits (Config/Models Supports: kind id -> asset id), loaded once into
-- ReplicatedStorage.SupportMeshes.<Kind> for shared/SupportModels. Until a kind has a kit, its
-- base model (built by code) is used.
function ServerSupports.start()
	local ids = Models.Supports
	if type(ids) ~= "table" or next(ids) == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "SupportMeshes"
	for kindId, assetId in ids do
		local loaded, problem = Assets.load(assetId)
		if not loaded then
			warn("[Supports] Kit", kindId, "not loaded:", problem)
			continue
		end
		local kit = Instance.new("Model")
		kit.Name = kindId
		for _, d in loaded:GetDescendants() do
			if d:IsA("MeshPart") then
				local piece = d:Clone()
				piece:ClearAllChildren()
				piece.Anchored = true
				piece.Parent = kit
			end
		end
		loaded:Destroy()
		kit.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

return ServerSupports
