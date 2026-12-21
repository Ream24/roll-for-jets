--!strict
-- One hangar's building, inside and out (phase 2, task 19). Pure geometry: no players, no state.
-- The hangar faces -Z (toward the track); `center` is the middle of its floor at ground level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local H = require(Config:WaitForChild("Hangars"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Art = require(Config:WaitForChild("HangarArt"))
local Kits = require(script.Parent:WaitForChild("Kits"))

local C = H.Colors
local Building = {}

export type Built = {
	Model: Model,
	Doors: { Part }, -- the two sliding door panels, left then right
	DoorClosedX: { number },
	NameLabel: TextLabel,
	NameLight: SurfaceLight,
	DoorPanel: MeshPart?, -- Astra's roll-up shutter, when the art loaded (the stand-in doors are then invisible)
}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- Purely visual parts: never block anything or show up in queries.
local function decor(props: { [string]: any }, parent: Instance): Part
	local p = part(props, parent)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

function Building.text(
	target: BasePart,
	face: Enum.NormalId,
	text: string,
	color: Color3,
	pixelsPerStud: number?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or 40
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(10, 14, 30)
	stroke.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = label
	label.Parent = gui
	gui.Parent = target
	return label
end

-- Parts placed around an arch of radius r (cross-section in XY), each `depth` long in Z.
local function arch(
	center: Vector3,
	r: number,
	z: number,
	depth: number,
	thickness: number,
	segments: number,
	props: { [string]: any },
	parent: Instance,
	from: number?,
	to: number?
)
	local a0, a1 = from or 0, to or math.pi
	local step = (a1 - a0) / segments
	local chord = 2 * r * math.sin(step / 2) + 0.6
	for k = 0, segments - 1 do
		local th = a0 + (k + 0.5) * step
		local pos = Vector3.new(center.X + r * math.cos(th), center.Y + r * math.sin(th), z)
		local p = part(props, parent)
		p.Size = Vector3.new(chord, thickness, depth)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, th + math.pi / 2)
	end
end

local function shell(center: Vector3, model: Model)
	local W, D, R, BASE = H.Width, H.Depth, H.Radius, H.WallBase
	local front, back = center.Z - D / 2, center.Z + D / 2
	local axis = center + Vector3.new(0, BASE, 0)

	-- Floor: concrete slab, a tiled work floor inside the walls, and the yellow walkway lines
	part({
		Name = "Slab",
		Size = Vector3.new(W + 8, 1, D + 6),
		Position = center + Vector3.new(0, -0.15, 0),
		Color = C.Concrete,
		Material = Enum.Material.Concrete,
	}, model)
	local tiles = Instance.new("Model")
	tiles.Name = "Floor"
	tiles.Parent = model
	for x = -W / 2 + 6, W / 2 - 6, 12 do
		for z = -D / 2 + 6, D / 2 - 6, 12 do
			local tile = decor({
				Name = "Tile",
				Size = Vector3.new(11.8, 0.1, 11.8),
				Position = center + Vector3.new(x, 0.4, z),
				Color = C.FloorTile,
				Material = Enum.Material.Slate,
			}, tiles)
			tile.Reflectance = 0.04
		end
	end
	for _, s in { -1, 1 } do
		decor({
			Name = "Walkway",
			Size = Vector3.new(1, 0.12, D - 4),
			Position = center + Vector3.new(s * (W / 2 - 14), 0.42, 0),
			Color = C.Line,
		}, model)
	end

	-- Side walls and the arched roof, with a skylight strip along the top
	for _, s in { -1, 1 } do
		part({
			Name = "Base",
			Size = Vector3.new(2, BASE, D),
			Position = center + Vector3.new(s * R, BASE / 2, 0),
			Color = C.Paint,
			Material = Enum.Material.Metal,
		}, model)
	end
	local roofProps = { Name = "Roof", Color = C.Steel, Material = Enum.Material.Metal }
	arch(axis, R, center.Z, D, 1.2, 9, roofProps, model, 0, math.pi * 0.46)
	arch(axis, R, center.Z, D, 1.2, 9, roofProps, model, math.pi * 0.54, math.pi)
	arch(axis, R, center.Z, D, 0.8, 2, {
		Name = "Skylight",
		Color = Color3.fromRGB(170, 210, 240),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
	}, model, math.pi * 0.46, math.pi * 0.54)
	-- Ribs outside and in
	for z = front + 4, back - 3, 18 do
		arch(axis, R + 0.9, z, 1.6, 1, 14, { Name = "Rib", Color = C.SteelDark, Material = Enum.Material.Metal }, model)
		arch(
			axis,
			R - 1.2,
			z,
			1.2,
			1.2,
			14,
			{ Name = "InnerRib", Color = C.SteelDark, Material = Enum.Material.DiamondPlate, CanQuery = false },
			model
		)
	end
	-- Rims at both ends hide where the walls meet the roof
	for _, z in { front - 0.4, back + 0.4 } do
		arch(axis, R - 0.3, z, 3, 4, 30, { Name = "Rim", Color = C.PaintDark, Material = Enum.Material.Metal }, model)
	end

	-- End walls: strips under the arch; the front leaves the door opening
	local strip = 2.5
	for _, endZ in { front, back } do
		for sx = -R + strip / 2, R - strip / 2, strip do
			local edge = math.abs(sx) + strip / 2
			local top = BASE + math.sqrt(math.max(0, R * R - edge * edge)) + 0.6
			local bottom = if endZ == front and math.abs(sx) < H.DoorWidth / 2 then H.DoorHeight else 0
			if top > bottom + 0.5 then
				part({
					Name = "Wall",
					Size = Vector3.new(strip + 0.05, top - bottom, 1.5),
					Position = Vector3.new(center.X + sx, (top + bottom) / 2, endZ),
					Color = if endZ == front then C.Paint else C.Steel,
					Material = Enum.Material.Metal,
				}, model)
			end
		end
	end
end

local function frontDetails(center: Vector3, index: number, model: Model): (TextLabel, SurfaceLight)
	local front = center.Z - H.Depth / 2
	local DW, DH = H.DoorWidth, H.DoorHeight
	part({
		Name = "Lintel",
		Size = Vector3.new(DW + 4, 2, 2.2),
		Position = Vector3.new(center.X, DH + 1, front - 0.5),
		Color = C.Trim,
		Material = Enum.Material.Metal,
	}, model)
	for _, s in { -1, 1 } do
		local x = center.X + s * (DW / 2 + 1)
		part({
			Name = "Post",
			Size = Vector3.new(2, DH, 2.2),
			Position = Vector3.new(x, DH / 2, front - 0.5),
			Color = C.Trim,
			Material = Enum.Material.Metal,
		}, model)
		for y = 1.5, 13.5, 4 do
			decor({
				Name = "Hazard",
				Size = Vector3.new(2.3, 2, 2.4),
				Position = Vector3.new(x, y, front - 0.5),
				Color = Color3.fromRGB(24, 24, 28),
			}, model)
		end
		-- Floodlights on the front corners
		local px = center.X + s * (H.Width / 2 + 3)
		part({
			Name = "LightPole",
			Size = Vector3.new(1, 22, 1),
			Position = Vector3.new(px, 11, front - 3),
			Color = C.SteelDark,
			Material = Enum.Material.Metal,
		}, model)
		local lamp = decor({
			Name = "Floodlight",
			Size = Vector3.new(3, 1.6, 2),
			CFrame = CFrame.new(px, 22, front - 4) * CFrame.Angles(math.rad(-35), 0, 0),
			Color = C.Light,
			Material = Enum.Material.Neon,
		}, model)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = 70
		spot.Range = 45
		spot.Brightness = 1.2
		spot.Color = C.Light
		spot.Parent = lamp
	end
	-- Name sign over the door
	local plate = part({
		Name = "NameSign",
		Size = Vector3.new(42, 7, 1),
		Position = Vector3.new(center.X, DH + 8.5, front - 1.3),
		Color = Color3.fromRGB(12, 18, 36),
	}, model)
	local label = Building.text(plate, Enum.NormalId.Front, ("HANGAR %d  ·  FREE"):format(index), C.SignFree)
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Front
	glow.Color = C.SignFree
	glow.Brightness = 2
	glow.Range = 14
	glow.Parent = plate
	-- The hangar number, big on the roof's front face
	local roofNumber = decor({
		Name = "RoofNumber",
		Size = Vector3.new(14, 10, 0.2),
		CFrame = CFrame.new(center.X, H.WallBase + H.Radius - 4, front - 2) * CFrame.Angles(math.rad(-50), 0, 0),
		Transparency = 1,
	}, model)
	Building.text(roofNumber, Enum.NormalId.Front, tostring(index), Color3.fromRGB(245, 245, 250), 20)
	return label, glow
end

local function office(center: Vector3, model: Model)
	-- A small office annex on the hangar's right side, with windows and an AC unit
	local x = center.X + H.Width / 2 + 5
	local z = center.Z - H.Depth / 2 + 18
	part({
		Name = "Office",
		Size = Vector3.new(10, 11, 24),
		Position = Vector3.new(x, 5.5, z),
		Color = Color3.fromRGB(232, 234, 238),
		Material = Enum.Material.Concrete,
	}, model)
	part({
		Name = "OfficeRoof",
		Size = Vector3.new(11, 0.8, 25),
		Position = Vector3.new(x, 11.4, z),
		Color = C.PaintDark,
		Material = Enum.Material.Metal,
	}, model)
	for dz = -7, 7, 7 do
		decor({
			Name = "Window",
			Size = Vector3.new(0.2, 3.4, 4.6),
			Position = Vector3.new(x + 5.05, 6.5, z + dz),
			Color = Color3.fromRGB(120, 180, 220),
			Material = Enum.Material.Glass,
			Transparency = 0.2,
		}, model)
		decor({
			Name = "WindowFrame",
			Size = Vector3.new(0.3, 3.8, 5),
			Position = Vector3.new(x + 5, 6.5, z + dz),
			Color = C.Paint,
		}, model)
	end
	decor({
		Name = "OfficeDoor",
		Size = Vector3.new(4, 7, 0.3),
		Position = Vector3.new(x, 3.5, z - 12.1),
		Color = C.Trim,
		Material = Enum.Material.Metal,
	}, model)
	part({
		Name = "ACUnit",
		Size = Vector3.new(4, 2.4, 3),
		Position = Vector3.new(x, 13, z + 6),
		Color = Color3.fromRGB(200, 204, 210),
		Material = Enum.Material.DiamondPlate,
	}, model)
end

local function clutter(center: Vector3, model: Model)
	-- Barrels and crates outside the left wall
	local x = center.X - H.Width / 2 - 4
	local z = center.Z - H.Depth / 2 + 10
	for i = 0, 2 do
		local barrel = part({
			Name = "Barrel",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3.4, 2.4, 2.4),
			CFrame = CFrame.new(x, 1.7, z + i * 2.8) * CFrame.Angles(0, 0, math.pi / 2),
			Color = if i == 1 then C.Trim else C.Paint,
			Material = Enum.Material.Metal,
		}, model)
		barrel.Name = "Barrel"
	end
	part({
		Name = "Crate",
		Size = Vector3.new(4, 4, 4),
		Position = Vector3.new(x - 1, 2, z + 11),
		Color = Color3.fromRGB(168, 120, 70),
		Material = Enum.Material.WoodPlanks,
	}, model)
	part({
		Name = "Crate",
		Size = Vector3.new(3, 3, 3),
		Position = Vector3.new(x - 1, 5.5, z + 11),
		Color = Color3.fromRGB(150, 104, 60),
		Material = Enum.Material.WoodPlanks,
	}, model)
end

local function interior(center: Vector3, model: Model)
	local R, BASE = H.Radius, H.WallBase
	-- Hanging lamps on chains, two rows
	for _, lz in { -34, -10, 14, 38 } do
		for _, lx in { -16, 16 } do
			local ceiling = BASE + math.sqrt(R * R - lx * lx)
			local y = ceiling - 9
			decor({
				Name = "Chain",
				Size = Vector3.new(0.2, 8, 0.2),
				Position = center + Vector3.new(lx, y + 4.5, lz),
				Color = C.SteelDark,
				Material = Enum.Material.Metal,
			}, model)
			decor({
				Name = "LampShade",
				Size = Vector3.new(4, 1, 4),
				Position = center + Vector3.new(lx, y + 0.6, lz),
				Color = C.PaintDark,
				Material = Enum.Material.Metal,
			}, model)
			local bulb = decor({
				Name = "Lamp",
				Size = Vector3.new(3, 0.3, 3),
				Position = center + Vector3.new(lx, y, lz),
				Color = C.Light,
				Material = Enum.Material.Neon,
			}, model)
			local light = Instance.new("SpotLight")
			light.Face = Enum.NormalId.Bottom
			light.Angle = 100
			light.Range = 44
			light.Brightness = 2.2
			light.Color = C.Light
			light.Shadows = lx < 0
			light.Parent = bulb
		end
	end
	-- Rarity banners hanging from the inner ribs, one per rarity
	local rarities = if H.Banners then Rarities.List else {}
	for i, rarity in rarities do
		local side = if i % 2 == 0 then 1 else -1
		local z = center.Z - H.Depth / 2 + 14 + math.floor((i - 1) / 2) * 22
		local x = center.X + side * (R - 9)
		local y = BASE + math.sqrt(R * R - (R - 9) ^ 2) - 8
		local banner = decor({
			Name = "Banner",
			Size = Vector3.new(0.2, 9, 5),
			Position = Vector3.new(x, y, z),
			Color = rarity.Color,
			Material = Enum.Material.Fabric,
		}, model)
		Building.text(
			banner,
			if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right,
			rarity.Name,
			Color3.fromRGB(255, 255, 255),
			30
		)
	end
	-- Work clutter: a tool cart, oil drums, a cable reel, a toolbox wall
	local back = center.Z + H.Depth / 2
	part({
		Name = "ToolCart",
		Size = Vector3.new(5, 3.5, 2.6),
		Position = Vector3.new(center.X + 20, 1.75, back - 8),
		Color = Color3.fromRGB(214, 40, 40),
		Material = Enum.Material.Metal,
	}, model)
	for i = 0, 1 do
		part({
			Name = "Drum",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3.4, 2.4, 2.4),
			CFrame = CFrame.new(center.X - 36, 1.7, back - 6 - i * 2.8) * CFrame.Angles(0, 0, math.pi / 2),
			Color = C.Trim,
			Material = Enum.Material.Metal,
		}, model)
	end
	part({
		Name = "CableReel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 4, 4),
		CFrame = CFrame.new(center.X + 36, 2, back - 20),
		Color = Color3.fromRGB(140, 96, 56),
		Material = Enum.Material.Wood,
	}, model)
	local board = decor({
		Name = "ToolWall",
		Size = Vector3.new(16, 7, 0.3),
		Position = Vector3.new(center.X + 22, 6, back - 0.9),
		Color = Color3.fromRGB(230, 226, 214),
		Material = Enum.Material.Plaster,
	}, model)
	for k = 0, 5 do
		decor({
			Name = "Tool",
			Size = Vector3.new(0.5, 3, 0.2),
			CFrame = CFrame.new(board.Position + Vector3.new(-6 + k * 2.4, 0, -0.3))
				* CFrame.Angles(0, 0, math.rad(k * 12 - 30)),
			Color = C.SteelDark,
			Material = Enum.Material.Metal,
		}, model)
	end
	-- Back wall logo
	local logo = decor({
		Name = "Logo",
		Size = Vector3.new(44, 7, 0.2),
		Position = Vector3.new(center.X, 33, back - 0.9),
		Transparency = 1,
	}, model)
	Building.text(logo, Enum.NormalId.Front, "ROLL FOR JETS", C.Trim, 20)
end

-- Astra's art (tasks 24 and 25) over the stand-in building. The stand-in parts stay as invisible
-- collision; pure decoration that the art replaces is removed. Returns the shutter's panel.
local BUILDING_KITS = { "Shell", "Frame", "Door", "Office", "HangingLamp", "Banner" }
-- Stand-in decoration with no job once the art is up.
local REMOVE = {
	Floor = true,
	Walkway = true,
	Hazard = true,
	Chain = true,
	LampShade = true,
	Banner = true,
	Tool = true,
	ToolWall = true,
	Window = true,
	WindowFrame = true,
	OfficeDoor = true,
	DoorBand = true,
}
-- Kept visible: text carriers that are already see-through.
local KEEP = { RoofNumber = true, Logo = true }

local function dress(center: Vector3, model: Model, label: TextLabel, glow: SurfaceLight): MeshPart?
	if not Kits.ready(BUILDING_KITS) then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent then
			if REMOVE[d.Name] then
				d:Destroy()
			elseif not KEEP[d.Name] then
				Kits.hide(d)
			end
		elseif d:IsA("Model") and REMOVE[d.Name] then
			d:Destroy()
		end
	end

	local art = Instance.new("Model")
	art.Name = "Art"
	art.Parent = model
	for _, entry in Art.Building do
		Kits.put(entry, center, art)
	end
	-- Pieces left out of the hangar (Config/HangarArt HiddenPieces).
	for _, d in art:GetDescendants() do
		if d:IsA("BasePart") and Art.HiddenPieces[d.Name] then
			d:Destroy()
		end
	end
	for _, x in Art.LampX do
		for _, z in Art.LampZ do
			Kits.place("HangingLamp", CFrame.new(center + Vector3.new(x, Art.LampY, z)), art)
		end
	end
	-- Banners face inward, one per rarity: left wall gets 1, 3, 5; right wall 2, 4, 6.
	for i, rarity in if H.Banners then Rarities.List else {} do
		local side = if i % 2 == 1 then -1 else 1
		local z = Art.BannerZ[math.floor((i - 1) / 2) + 1]
		if not z then
			break
		end
		local at = center + Vector3.new(side * Art.BannerX, Art.BannerY, z)
		local banner = Kits.place("Banner", CFrame.new(at) * CFrame.Angles(0, side * math.pi / 2, 0), art)
		local fabric = banner and banner:FindFirstChild("Banner_Fabric") :: BasePart?
		if fabric then
			fabric.Color = rarity.Color
			Building.text(fabric, Enum.NormalId.Front, rarity.Name, Color3.fromRGB(255, 255, 255), 30)
		end
	end

	-- The name goes on Astra's sign, and the shutter replaces the two stand-in door panels.
	local frame = art:FindFirstChild("Frame")
	local sign = frame and frame:FindFirstChild("NameSign") :: BasePart?
	if sign then
		local gui = label.Parent :: SurfaceGui
		gui.Parent = sign
		gui.Face = Enum.NormalId.Front
		glow.Parent = sign
	end
	local door = Kits.place("Door", CFrame.new(center + Art.DoorAt), art)
	return door and door:FindFirstChild("Door_Panel") :: MeshPart?
end

function Building.build(index: number, center: Vector3, parent: Instance): Built
	local model = Instance.new("Model")
	model.Name = "Hangar" .. index
	shell(center, model)
	local label, glow = frontDetails(center, index, model)
	office(center, model)
	clutter(center, model)
	interior(center, model)

	-- Sliding doors, closed; Hangars opens them for an owner
	local front = center.Z - H.Depth / 2
	local doors, closedX = {}, {}
	for i, s in { -1, 1 } do
		local x = center.X + s * H.DoorWidth / 4
		local door = part({
			Name = "Door",
			Size = Vector3.new(H.DoorWidth / 2, H.DoorHeight, 1.2),
			Position = Vector3.new(x, H.DoorHeight / 2, front - 2.4),
			Color = Color3.fromRGB(208, 214, 224),
			Material = Enum.Material.DiamondPlate,
		}, model)
		for y = 6, H.DoorHeight - 4, 8 do
			local band = decor({
				Name = "DoorBand",
				Size = Vector3.new(H.DoorWidth / 2, 0.8, 1.4),
				Position = Vector3.new(x, y, front - 2.4),
				Color = C.Paint,
				Material = Enum.Material.Metal,
			}, door)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = door, band
			weld.Parent = band
			band.Anchored = false
		end
		doors[i] = door
		closedX[i] = x
	end
	local panel = dress(center, model, label, glow)
	model.Parent = parent
	return {
		Model = model,
		Doors = doors,
		DoorClosedX = closedX,
		NameLabel = label,
		NameLight = glow,
		DoorPanel = panel,
	}
end

return Building
