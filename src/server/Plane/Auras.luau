--!strict
-- Loads Astra's 3D effect kits once and shares them with every client (only the server can load
-- assets). Each kit is a Model of MeshParts posed on its origin (a piece's CFrame is its offset):
--   ReplicatedStorage.AuraKits.<Tier>   flight auras (task 46, #68), around the hull's center;
--                                       animated from assets/vfx/auras.json
--   ReplicatedStorage.FlameKits.<Tier>  engine flame, boost burn, ignition and trail segments
--                                       (task 47, #69); played from assets/vfx/flames.json
--   ReplicatedStorage.FxBanks.<Name>    one-shot effects (task 47, #70); played from
--                                       assets/vfx/effects3d.json
-- Clients clone what they need (client VFX/Fx3d).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(script.Parent.Parent:WaitForChild("Assets"))
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Models = require(Config:WaitForChild("Models")) :: any
local Materials = require(Config:WaitForChild("Materials")) :: any

local Auras = {}

-- "Aura_NightEdge", "Fx_PolarFlash01" or "Fx_Ray52" -> the palette key ("NightEdge", "PolarFlash", "Ray").
local function materialOf(name: string): string
	local key = string.gsub(string.gsub(name, "^%a+_", ""), "%d%d$", "")
	return key
end

local function loadKits(folderName: string, ids: { [string]: number }, prefix: string)
	local folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = ReplicatedStorage -- clients wait for the kits they need inside it
	for name, assetId in ids do
		local result, err = Assets.load(assetId)
		if not result then
			warn("[Plane] Could not load", folderName, name, assetId, err)
			continue
		end
		local kit = Instance.new("Model")
		kit.Name = name
		for _, d in (result :: Instance):GetDescendants() do
			if d:IsA("MeshPart") and string.sub(d.Name, 1, #prefix) == prefix then
				local piece = d:Clone()
				piece.Anchored = true -- clients unanchor and weld their copies
				piece.CanCollide = false
				piece.CanQuery = false
				piece.CanTouch = false
				piece.CastShadow = false
				piece.Massless = true
				local look = Materials[materialOf(d.Name)]
				if look then
					piece.Color = look.Color
					piece.Material = look.Material
					piece.Transparency = look.Transparency
				end
				piece.Parent = kit
			end
		end
		result:Destroy()
		kit.Parent = folder
	end
end

function Auras.start()
	task.spawn(loadKits, "AuraKits", Models.Auras, "Aura_")
	task.spawn(loadKits, "FlameKits", Models.Flames or {}, "Fx_")
	task.spawn(loadKits, "FxBanks", Models.Effects or {}, "Fx_")
end

return Auras
