--!strict
-- The chalet clusters are each one kit split by paint, with three distinct
-- roof/wall pairs. Variant details use the same local centres as landmarks.py.
-- Shared since #98: the client builds the parts; the server passes no parent and reads only the
-- height stretch for crash boxes.
local Architecture = {}
local rgb = Color3.fromHex
local cream = rgb("FFF1C9")
local timber = rgb("623F37")
local glass = rgb("A3E6EB")
local light = rgb("FFE18A")
local fields = {
	Meadow_Farm = true,
	Meadow_Start_farm = true,
	Lagoon_Village = true,
	Glacier_Outpost = true,
} :: { [string]: boolean }
local towers = {
	Canyon_City = true,
	Glacier_Observatory = true,
	Lagoon_Pharos = true,
	Meadow_Vale_Depot = true,
	Celestia_Sanctuary = true,
	Caldera_Furnace = true,
	Meadow_Start_millbase = true,
} :: { [string]: boolean }
-- Walls, roof, accent. Select in placement order so consecutive villages differ.
local styles = {
	{ "F5CA85", "286267", "EF6745" },
	{ "D46348", "384D75", "E9AD38" },
	{ "EEE1B6", "9D414A", "328A87" },
	{ "87B8AC", "285470", "F1BF57" },
	{ "F9A25A", "5D4268", "F3D28C" },
	{ "9DB5CF", "993D34", "F0DEAE" },
}
local trim = {
	Canyon_City = { "355178", "207e9a", "ff6241" },
	Glacier_Observatory = { "eb5137", "31426b", "fd482f" },
	Lagoon_Pharos = { "df4033", "206077", "ffb538" },
	Meadow_Vale_Depot = { "e94836", "183457", "ff902d" },
	Celestia_Sanctuary = { "be4c6a", "273369", "942f58" },
	Caldera_Furnace = { "ad5040", "503447", "d7743a" },
	Meadow_Start_millbase = { "df4033", "784233", "ffb538" },
} :: { [string]: { string } }
local v = Vector3.new

function Architecture.details(
	kit: string,
	serial: number,
	root: CFrame,
	scale: number,
	parent: Instance?
): ({ [string]: Color3 }?, number)
	if not (fields[kit] or towers[kit]) then
		return nil, 1
	end
	local palette: { [string]: Color3 } = {}
	local function style(index: number)
		local row = styles[(index - 1) % #styles + 1]
		return rgb(row[1]), rgb(row[2]), rgb(row[3])
	end
	local wall, roof, accent = style(serial)
	if towers[kit] then
		local keys = trim[kit]
		if kit == "Celestia_Sanctuary" or kit == "Caldera_Furnace" then
			local original = rgb(keys[1])
			palette[keys[1]] = original:Lerp(accent, 0.35)
			palette[keys[2]] = rgb(keys[2]):Lerp(roof, 0.28)
			palette[keys[3]] = rgb(keys[3]):Lerp(wall, 0.28)
		else
			palette[keys[1]] = accent
			palette[keys[2]] = roof
			palette[keys[3]] = wall
		end
		-- Windmill axles must stay exactly aligned with the independent sails.
		return palette, if kit == "Meadow_Start_millbase" then 1 else 0.86 + 0.09 * ((serial * 3) % 5)
	end
	local winter = kit == "Glacier_Outpost"
	local lagoon = kit == "Lagoon_Village"
	local second, secondRoof = style(serial + 2)
	local third, thirdRoof = style(serial + 4)
	palette.df4033 = wall
	palette["344662"] = roof
	palette[if winter then "ba5246" else "f2b947"] = second
	palette["206077"] = secondRoof
	palette[if winter then "448596" else "fff4d6"] = third
	palette.bd4c33 = thirdRoof
	palette.be3644 = accent
	palette.eccba6 = if lagoon then cream else wall:Lerp(cream, 0.45)
	local function add(name: string, pos: Vector3, size: Vector3, color: Color3, tilt: number?)
		if not parent then
			return
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Color = color
		p.Material = if color == light then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Size = size * scale
		p.CFrame = root * CFrame.new(pos * scale) * CFrame.Angles(tilt or 0, 0, 0)
		p.Parent = parent
	end
	local function chalet(x: number, z: number, w: number, d: number, id: number, skin: Color3, cap: Color3)
		local front = z + d * 0.5
		local mode = (serial + id + (if lagoon then 2 else 0)) % 4
		local roofColor = if winter then Color3.fromRGB(228, 248, 255) else cap
		if mode == 0 then
			-- A deep covered terrace with an open front.
			add("Porch", v(x, 2, front + 8), v(0.96 * w, 4, 19), timber)
			add("LeanTo", v(x, w * 0.43, front + 8), v(w, 4, 23), roofColor, 0.19)
			for side = -1, 1, 2 do
				add("Post", v(x + side * w * 0.41, w * 0.20, front + 15), v(3, w * 0.4, 3), cream)
			end
		elseif mode == 1 then
			-- Lantern cupola on the ridge.
			add("Belfry", v(x, w * 1.10, z), v(w * 0.25, w * 0.39, w * 0.26), skin)
			add("Skylight", v(x, w * 1.29, z), v(w * 0.23, w * 0.13, w * 0.24), light)
			add("Cap", v(x, w * 1.38, z), v(w * 0.35, w * 0.06, w * 0.36), roofColor)
			add("Crown", v(x, w * 1.44, z), v(w * 0.2, w * 0.07, w * 0.21), roofColor)
		elseif mode == 2 then
			-- Three alternating fabric bays above the shop entrance.
			for bay = -1, 1 do
				add(
					"Awning",
					v(x + w * 0.29 * bay, w * 0.45, front + 6),
					v(0.29 * w, 3, 17),
					if bay == 0 then cream else accent,
					0.30
				)
			end
			add("Shopfront", v(x, w * 0.62, front + 2), v(w * 0.55, w * 0.115, 4), timber)
			add("Transom", v(x, w * 0.62, front + 4), v(w * 0.45, w * 0.045, 2), light)
		else
			-- Enclosed sunroom and a sloping metal roof.
			add("Sunroom", v(x, w * 0.20, front + 7), v(0.73 * w, w * 0.40, 16), skin)
			add("BayWindow", v(x, w * 0.26, front + 8), v(0.75 * w, w * 0.19, 17), glass)
			add("Canopy", v(x, w * 0.44, front + 8), v(0.83 * w, 4, 21), roofColor, 0.12)
			add("Entry", v(x, w * 0.17, front + 17), v(0.15 * w, w * 0.34, 2), timber)
		end
	end
	chalet(0, 0, 91, 103, 0, wall, roof)
	chalet(101, -39, 57, 79, 1, second, secondRoof)
	chalet(-84, -76, 52, 61, 2, third, thirdRoof)
	return palette, 1
end
return Architecture
