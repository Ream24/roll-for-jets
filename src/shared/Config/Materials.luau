--!strict
-- Surface looks for Astra's per-material meshes, copied from assets/models/materials.json.
-- Each MeshPart is named <Slot or Enemy>_<Material>; its suffix picks the look here.
-- In rolled parts, Paint and Glow take the rarity color instead (see src/server/Plane).
-- Regenerate after materials.json changes (the jq one-liner is in the task 11b PR).

export type Look = { Color: Color3, Material: Enum.Material, Transparency: number }

return {
	Paint = { Color = Color3.fromRGB(36, 140, 212), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Glow = { Color = Color3.fromRGB(81, 237, 255), Material = Enum.Material.Neon, Transparency = 0 },
	Ice = { Color = Color3.fromRGB(162, 239, 255), Material = Enum.Material.Neon, Transparency = 0 },
	Glass = { Color = Color3.fromRGB(18, 101, 137), Material = Enum.Material.Glass, Transparency = 0.3 },
	Sky = { Color = Color3.fromRGB(40, 175, 209), Material = Enum.Material.Glass, Transparency = 0.3 },
	Cloud = { Color = Color3.fromRGB(240, 247, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Pearl = { Color = Color3.fromRGB(208, 227, 242), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Trim = { Color = Color3.fromRGB(96, 121, 151), Material = Enum.Material.Metal, Transparency = 0 },
	Steel = { Color = Color3.fromRGB(55, 68, 89), Material = Enum.Material.Metal, Transparency = 0 },
	Rubber = { Color = Color3.fromRGB(26, 34, 51), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Intake = { Color = Color3.fromRGB(11, 19, 37), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Cedar = { Color = Color3.fromRGB(168, 84, 39), Material = Enum.Material.Wood, Transparency = 0 },
	Honey = { Color = Color3.fromRGB(237, 155, 66), Material = Enum.Material.Wood, Transparency = 0 },
	Ash = { Color = Color3.fromRGB(255, 197, 112), Material = Enum.Material.Wood, Transparency = 0 },
	Oak = { Color = Color3.fromRGB(197, 116, 49), Material = Enum.Material.Wood, Transparency = 0 },
	Walnut = { Color = Color3.fromRGB(105, 53, 34), Material = Enum.Material.Wood, Transparency = 0 },
	Brass = { Color = Color3.fromRGB(255, 180, 44), Material = Enum.Material.Metal, Transparency = 0 },
	Ivory = { Color = Color3.fromRGB(255, 243, 204), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Cherry = { Color = Color3.fromRGB(224, 56, 37), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Coral = { Color = Color3.fromRGB(255, 96, 65), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Plum = { Color = Color3.fromRGB(64, 36, 84), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Violet = { Color = Color3.fromRGB(132, 78, 217), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Lilac = { Color = Color3.fromRGB(190, 133, 255), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Scarlet = { Color = Color3.fromRGB(220, 38, 63), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Signal = { Color = Color3.fromRGB(255, 132, 30), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Lemon = { Color = Color3.fromRGB(255, 221, 82), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Ember = { Color = Color3.fromRGB(255, 55, 53), Material = Enum.Material.Neon, Transparency = 0 },
	Moss = { Color = Color3.fromRGB(60, 113, 105), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Mint = { Color = Color3.fromRGB(124, 193, 164), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Wine = { Color = Color3.fromRGB(132, 38, 66), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
	Slate = { Color = Color3.fromRGB(67, 80, 107), Material = Enum.Material.SmoothPlastic, Transparency = 0 },
} :: { [string]: Look }
