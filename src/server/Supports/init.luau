--!strict
-- Supports, server side (task 69): the loadout a run flies with, and Astra's support models.
-- Rolling is in server Roll (the supports lever), fitting in Hangars (RequestMount -> Data.mount),
-- combat in Supports/Combat (driven by Enemies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Models = require(Config:WaitForChild("Models")) :: any
local Rarities = require(Config:WaitForChild("Rarities"))
local Supports = require(Shared:WaitForChild("Supports"))
local SupportMount = require(Shared:WaitForChild("SupportMount"))
local Looks = require(script.Parent.Parent:WaitForChild("Art"):WaitForChild("SupportLooks")) :: any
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
-- skill tree's Firepower bonus), and where its muzzle sits on the hull, from the same seat the model
-- hangs on.
function ServerSupports.loadout(profile: any, equipped: { [string]: string }, firepower: number): Combat.Loadout
	local out: Combat.Loadout = {}
	local fitted = ServerSupports.fitted(profile)
	for _, mount in SupportsConfig.Mounts do
		local id = fitted[mount.Id]
		local st = id and Supports.stats(id)
		if st then
			st.Damage *= firepower
			local kind = SupportsConfig.Kinds[Supports.ById[id :: string].KindId]
			local seat = SupportMount.offset(equipped, mount) or mount.Offset
			table.insert(out, { mountId = mount.Id, offset = seat * CFrame.new(kind.Muzzle), stats = st })
		end
	end
	return out
end

-- Astra's kits (Config/Models Supports and FreeDrones), painted with her colors and materials
-- (assets/models/supports/variants.json) and kept as templates for shared/SupportModels: mounted
-- supports in ServerStorage.SupportMeshes.<SupportId>, drones in ReplicatedStorage.FreeDrones.<RarityId>,
-- because clients build those themselves. Yields until every kit is in (or has failed: those
-- supports use the base models built by code).
local function loadKit(key: string, name: string, assetId: number, folder: Folder)
	local loaded, problem = Assets.load(assetId)
	if not loaded then
		warn("[Supports] Kit", key, "not loaded:", problem)
		return
	end
	local pieces = Looks[key] and Looks[key].pieces or {}
	local tier = Rarities.ById[string.match(key, "_([^_]+)$") or ""]
	local kit = Instance.new("Model")
	kit.Name = name
	for _, d in loaded:GetDescendants() do
		if d:IsA("MeshPart") then
			local piece = d:Clone()
			piece:ClearAllChildren()
			local suffix = string.match(piece.Name, "_([^_]+)$")
			local look = pieces[piece.Name]
			if look then
				piece.Color = Color3.fromRGB(
					math.clamp(look.color[1], 0, 255),
					math.clamp(look.color[2], 0, 255),
					math.clamp(look.color[3], 0, 255)
				)
				piece.Material = (Enum.Material :: any)[look.material]
			else
				warn("[Supports] No look for piece", piece.Name)
			end
			if tier and (suffix == "Paint" or suffix == "Glow") then
				piece.Color = tier.Color
			elseif not tier and suffix == "Glow" then
				piece.Material = Enum.Material.SmoothPlastic -- the wooden starter doesn't light up
			end
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.Parent = kit
		end
	end
	loaded:Destroy()
	kit.Parent = folder
end

function ServerSupports.start()
	local mounted = Instance.new("Folder")
	mounted.Name = "SupportMeshes"
	local drones = Instance.new("Folder")
	drones.Name = "FreeDrones"
	local waiting = 0
	local function load(key: string, name: string, assetId: number, folder: Folder)
		waiting += 1
		task.spawn(function()
			local ok, err = pcall(loadKit, key, name, assetId, folder)
			if not ok then
				warn("[Supports] Kit", key, "failed:", err)
			end
			waiting -= 1
		end)
	end
	for supportId, assetId in Models.Supports do
		load(supportId, supportId, assetId, mounted)
	end
	for rarityId, assetId in Models.FreeDrones do
		load("FreeDrone_" .. rarityId, rarityId, assetId, drones)
	end
	while waiting > 0 do
		task.wait()
	end
	mounted.Parent = ServerStorage
	drones.Parent = ReplicatedStorage
end

return ServerSupports
