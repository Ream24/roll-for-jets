--!strict
-- Surface looks for Astra's per-material meshes, read straight from assets/models/materials.json
-- (Rojo maps it to ReplicatedStorage.Shared.Art.Materials), so the file stays the one source.
-- Each MeshPart is named <Slot or Enemy>_<Material>; its suffix picks the look here. Numbered
-- pieces (LoopInfinite07) use their own key if the JSON has one, else the key without the digits.
-- In rolled parts, Paint and Glow take the rarity color instead (see src/server/Plane).

export type Look = { Color: Color3, Material: Enum.Material, Transparency: number }

local Art = script.Parent.Parent:WaitForChild("Art")
local raw = require(Art:WaitForChild("Materials")) :: any

local looks: { [string]: Look } = {}
for key, entry in raw do
	local c = entry.color
	looks[key] = {
		Color = Color3.fromRGB(c[1], c[2], c[3]),
		Material = (Enum.Material :: any)[entry.material] or Enum.Material.SmoothPlastic,
		Transparency = entry.transparency or 0,
	}
end

-- The look for a mesh suffix, or nil if the palette has no entry for it.
local function lookFor(material: string): Look?
	return rawget(looks, material) or rawget(looks, (string.gsub(material, "%d%d$", "")))
end

return setmetatable(looks, {
	__index = function(_, key: string)
		return lookFor(key)
	end,
}) :: { [string]: Look }
