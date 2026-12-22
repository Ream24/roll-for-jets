--!strict
-- Supports, server side (task 69): the loadout a run flies with, and the support models.
-- Rolling is in server Roll (the supports lever), fitting in Hangars (RequestMount -> Data.mount),
-- combat in Supports/Combat (driven by Enemies).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Models = require(Config:WaitForChild("Models")) :: any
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

-- The weapon packs (Config/Models SupportPacks), painted with the colors and materials in
-- assets/models/uniqueSupports.json and kept as templates for shared/SupportModels: mounted supports in
-- ServerStorage.SupportMeshes.<SupportId>, drones in ReplicatedStorage.FreeDrones.<RarityId>, because
-- clients build those themselves. Yields until every pack is in (or has failed: those supports use
-- the base models built by code).
local function loadPack(pack: string, assetId: number, folder: Folder)
	local loaded, problem = Assets.load(assetId)
	if not loaded then
		warn("[Supports] Pack", pack, "not loaded:", problem)
		return
	end
	local kits: { [string]: Model } = {}
	for _, d in loaded:GetDescendants() do
		if not d:IsA("MeshPart") then
			continue
		end
		local key, rarityId = string.match(d.Name, "^(%a+_(%a+))_")
		local look = key and Looks[key] and Looks[key].pieces[d.Name]
		if not key or not rarityId or not look then
			warn("[Supports] Pack", pack, "has an unknown piece:", d.Name)
			continue
		end
		local kit = kits[key]
		if not kit then
			kit = Instance.new("Model")
			kit.Name = if pack == "FreeDrone" then rarityId else key
			kits[key] = kit
		end
		local piece = d:Clone()
		piece:ClearAllChildren()
		piece.Color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
		piece.Material = (Enum.Material :: any)[look.material]
		piece.Anchored = true
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.Massless = true
		piece.Parent = kit
	end
	loaded:Destroy()
	for _, kit in kits do
		kit.Parent = folder
	end
end

function ServerSupports.start()
	local mounted = Instance.new("Folder")
	mounted.Name = "SupportMeshes"
	local drones = Instance.new("Folder")
	drones.Name = "FreeDrones"
	local shots = Instance.new("Folder")
	shots.Name = "SupportShots"
	local waiting = 0
	for pack, assetId in Models.SupportPacks do
		waiting += 1
		task.spawn(function()
			local ok, err = pcall(
				loadPack,
				pack,
				assetId,
				if pack == "FreeDrone" then drones elseif pack == "Shots" then shots else mounted
			)
			if not ok then
				warn("[Supports] Pack", pack, "failed:", err)
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	mounted.Parent = ServerStorage
	drones.Parent = ReplicatedStorage
	shots.Parent = ReplicatedStorage
end

return ServerSupports
