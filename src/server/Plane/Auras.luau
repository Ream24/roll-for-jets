--!strict
-- Loads Astra's 3D flight auras (task 40, #62) once and shares them with every client as
-- ReplicatedStorage.AuraKits.<Tier>: a Model of MeshParts posed on the hull origin (each piece's
-- CFrame is its offset from the hull's center). Clients clone a kit around each flying plane and
-- animate it from assets/vfx/auras.json (client VFX, Shared/PlaneMotion). Only the server can load
-- assets, so this lives here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(script.Parent.Parent:WaitForChild("Assets"))
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Models = require(Config:WaitForChild("Models")) :: any
local Materials = require(Config:WaitForChild("Materials")) :: any

local Auras = {}

-- "Aura_NightEdge" or "Aura_PolarFlash01" -> the palette key ("NightEdge", "PolarFlash").
local function materialOf(name: string): string
	local key = string.gsub(string.gsub(name, "^Aura_", ""), "%d%d$", "")
	return key
end

function Auras.start()
	local folder = Instance.new("Folder")
	folder.Name = "AuraKits"
	folder.Parent = ReplicatedStorage -- clients wait for their tier's kit inside it
	for tierId, assetId in Models.Auras do
		local result, err = Assets.load(assetId)
		if not result then
			warn("[Plane] Could not load aura", tierId, assetId, err)
			continue
		end
		local kit = Instance.new("Model")
		kit.Name = tierId
		for _, d in (result :: Instance):GetDescendants() do
			if d:IsA("MeshPart") and string.sub(d.Name, 1, 5) == "Aura_" then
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

return Auras
