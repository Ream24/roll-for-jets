--!strict
-- The skill tree screen (task 52): a dark full-screen canvas of glowing nodes joined by lines,
-- currency counts top left, close top right, zoom buttons bottom right. Only builds instances;
-- UI/Upgrades decides states, panning and buying.
local View = {}

local ink = Color3.fromHex("#05070D")
local white = Color3.fromHex("#F5FAFF")
local muted = Color3.fromHex("#9FB3CF")

View.Colors = {
	normal = Color3.fromHex("#5CD6FF"), -- gem nodes
	special = Color3.fromHex("#9B6BFF"), -- sapphire nodes
	maxed = Color3.fromHex("#FFD84D"),
	locked = Color3.fromHex("#33405A"),
	gem = Color3.fromHex("#6FE3FF"),
	sapphire = Color3.fromHex("#5A4BFF"),
}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number, border: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

local function text(parent: Instance, name: string, value: string, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Text = value
	t.BackgroundTransparency = 1
	t.TextColor3 = white
	t.Font = Enum.Font.FredokaOne
	t.TextSize = size
	stroke(t, ink, 1.5)
	t.Parent = parent
	return t
end

-- A faceted diamond (gems light blue, sapphires deep blue), `size` px across.
function View.gemIcon(parent: Instance, kind: string, size: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = kind .. "Icon"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.fromScale(0.5, 0.5)
	d.Size = UDim2.fromScale(0.68, 0.68)
	d.Rotation = 45
	d.BackgroundColor3 = white
	d.BorderSizePixel = 0
	local g = Instance.new("UIGradient")
	g.Color = if kind == "Sapphires"
		then ColorSequence.new(Color3.fromHex("#8F86FF"), Color3.fromHex("#1E148F"))
		else ColorSequence.new(Color3.fromHex("#D8F8FF"), Color3.fromHex("#2F8BFF"))
	g.Rotation = 45
	g.Parent = d
	stroke(d, if kind == "Sapphires" then Color3.fromHex("#C9B8FF") else Color3.fromHex("#E8FBFF"), 1.2, true)
	d.Parent = holder
	holder.Parent = parent
	return holder
end

function View.create(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "SkillTreeUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 7
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundColor3 = Color3.new(1, 1, 1)
	screen.BorderSizePixel = 0
	screen.Active = true
	screen.Visible = false
	screen.ClipsDescendants = true
	local bg = Instance.new("UIGradient")
	bg.Rotation = 90
	bg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#03050A")),
		ColorSequenceKeypoint.new(0.55, Color3.fromHex("#050B18")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#2A0E0A")),
	})
	bg.Parent = screen
	screen.Parent = gui

	-- Pan target: the root node sits at the canvas origin. UIScale zooms everything inside.
	local canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	canvas.Size = UDim2.fromOffset(0, 0)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Parent = screen
	local zoom = Instance.new("UIScale")
	zoom.Parent = canvas
	local lines = Instance.new("Folder")
	lines.Name = "Lines"
	lines.Parent = canvas
	local nodes = Instance.new("Folder")
	nodes.Name = "Nodes"
	nodes.Parent = canvas

	-- Currencies, top left.
	local wallet = Instance.new("Frame")
	wallet.Name = "Wallet"
	wallet.BackgroundTransparency = 1
	wallet.Position = UDim2.fromOffset(16, 116) -- below the admin button
	wallet.Size = UDim2.fromOffset(220, 72)
	wallet.Parent = screen
	local counts: { [string]: TextLabel } = {}
	for i, kind in { "Gems", "Sapphires" } do
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromOffset(0, (i - 1) * 34)
		row.Size = UDim2.fromOffset(220, 32)
		row.Parent = wallet
		View.gemIcon(row, kind, 30)
		local count = text(row, "Count", "0", 24)
		count.Position = UDim2.fromOffset(38, 0)
		count.Size = UDim2.new(1, -38, 1, 0)
		count.TextXAlignment = Enum.TextXAlignment.Left
		counts[kind] = count
	end

	local title = text(screen, "Title", "SKILL TREE", 30)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.new(0.5, 0, 0, 14)
	title.Size = UDim2.fromOffset(300, 36)
	title.TextTransparency = 0.25

	local function squareButton(name: string, label: string, pos: UDim2, anchor: Vector2): TextButton
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.AnchorPoint = anchor
		b.Position = pos
		b.Size = UDim2.fromOffset(52, 52)
		b.BackgroundColor3 = Color3.fromHex("#0B1222")
		b.BackgroundTransparency = 0.1
		b.BorderSizePixel = 0
		corner(b, 6)
		stroke(b, Color3.fromHex("#3A4A66"), 2, true)
		local t = text(b, "Label", label, 26)
		t.Size = UDim2.fromScale(1, 1)
		b.Parent = screen
		return b
	end
	local close = squareButton("Close", "X", UDim2.new(1, -16, 0, 14), Vector2.new(1, 0))
	close.BackgroundColor3 = Color3.fromHex("#B32630")
	local zoomIn = squareButton("ZoomIn", "+", UDim2.new(1, -16, 1, -76), Vector2.new(1, 1))
	local zoomOut = squareButton("ZoomOut", "-", UDim2.new(1, -16, 1, -16), Vector2.new(1, 1))
	local center = squareButton("Center", "o", UDim2.new(0, 16, 1, -16), Vector2.new(0, 1))

	local hint = text(screen, "Hint", "Drag to move  ·  scroll to zoom  ·  click a node to upgrade", 16)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -18)
	hint.Size = UDim2.fromOffset(520, 20)
	hint.TextColor3 = muted

	-- Tooltip, like the reference: name and level on top, effect, before -> after, price.
	local tip = Instance.new("Frame")
	tip.Name = "Tooltip"
	tip.AutomaticSize = Enum.AutomaticSize.Y
	tip.Size = UDim2.fromOffset(290, 0)
	tip.BackgroundColor3 = Color3.fromHex("#07090F")
	tip.BackgroundTransparency = 0.05
	tip.BorderSizePixel = 0
	tip.Visible = false
	tip.ZIndex = 20
	corner(tip, 4)
	local tipEdge = stroke(tip, white, 1.5, true)
	tip.Parent = screen
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = tip
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 3)
	list.Parent = tip
	local head = Instance.new("Frame")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 24)
	head.LayoutOrder = 1
	head.ZIndex = 20
	head.Parent = tip
	local tipName = text(head, "Name", "", 20)
	tipName.Size = UDim2.new(0.78, 0, 1, 0)
	tipName.TextXAlignment = Enum.TextXAlignment.Left
	tipName.ZIndex = 21
	local tipLevel = text(head, "Level", "", 18)
	tipLevel.AnchorPoint = Vector2.new(1, 0)
	tipLevel.Position = UDim2.fromScale(1, 0)
	tipLevel.Size = UDim2.new(0.22, 0, 1, 0)
	tipLevel.TextXAlignment = Enum.TextXAlignment.Right
	tipLevel.ZIndex = 21
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.LayoutOrder = 2
	rule.Size = UDim2.new(1, 0, 0, 2)
	rule.BackgroundColor3 = white
	rule.BorderSizePixel = 0
	rule.ZIndex = 20
	rule.Parent = tip
	local function tipLine(name: string, order: number, size: number): TextLabel
		local t = text(tip, name, "", size)
		t.LayoutOrder = order
		t.Size = UDim2.new(1, 0, 0, 0)
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.TextWrapped = true
		t.RichText = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.ZIndex = 21
		return t
	end
	local tipEffect = tipLine("Effect", 3, 16)
	local tipChange = tipLine("Change", 4, 15)
	tipChange.TextColor3 = muted
	local priceRow = Instance.new("Frame")
	priceRow.Name = "Price"
	priceRow.LayoutOrder = 5
	priceRow.BackgroundTransparency = 1
	priceRow.Size = UDim2.new(1, 0, 0, 30)
	priceRow.ZIndex = 20
	priceRow.Parent = tip
	local priceText = text(priceRow, "Amount", "", 20)
	priceText.AnchorPoint = Vector2.new(1, 0.5)
	priceText.Position = UDim2.new(0.5, 6, 0.5, 0)
	priceText.Size = UDim2.fromOffset(120, 26)
	priceText.TextXAlignment = Enum.TextXAlignment.Right
	priceText.ZIndex = 21
	local priceIcons: { [string]: Frame } = {}
	for _, kind in { "Gems", "Sapphires" } do
		local icon = View.gemIcon(priceRow, kind, 24)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0.5, 10, 0.5, 0)
		for _, d in icon:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 21
			end
		end
		priceIcons[kind] = icon
	end
	local tipNote = tipLine("Note", 6, 15)
	tipNote.TextXAlignment = Enum.TextXAlignment.Center

	-- Small toast when a sapphire node is bought, or a buy is refused.
	gui.Parent = parent
	return {
		gui = gui,
		screen = screen,
		canvas = canvas,
		zoom = zoom,
		lines = lines,
		nodes = nodes,
		counts = counts,
		close = close,
		zoomIn = zoomIn,
		zoomOut = zoomOut,
		center = center,
		hint = hint,
		tip = {
			frame = tip,
			edge = tipEdge,
			name = tipName,
			level = tipLevel,
			rule = rule,
			effect = tipEffect,
			change = tipChange,
			priceRow = priceRow,
			price = priceText,
			icons = priceIcons,
			note = tipNote,
		},
	}
end

export type Node = {
	button: TextButton,
	glow: UIStroke,
	fill: UIGradient,
	icon: ViewportFrame?,
	label: TextLabel,
	level: TextLabel,
	lock: TextLabel,
}

local NODE = 46

function View.node(folder: Instance, id: string, at: Vector2, iconText: string?): Node
	local b = Instance.new("TextButton")
	b.Name = id
	b.Text = ""
	b.AutoButtonColor = false
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(at.X, at.Y)
	b.Size = UDim2.fromOffset(NODE, NODE)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.ZIndex = 5
	corner(b, 7)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 90
	fill.Parent = b
	local glow = stroke(b, white, 3, true)

	local label = text(b, "Icon", iconText or "", 16)
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 6
	local level = text(b, "Level", "", 14)
	level.AnchorPoint = Vector2.new(0.5, 0)
	level.Position = UDim2.new(0.5, 0, 1, 3)
	level.Size = UDim2.fromOffset(60, 16)
	level.ZIndex = 6
	local lock = text(b, "Lock", "?", 22)
	lock.Size = UDim2.fromScale(1, 1)
	lock.TextColor3 = muted
	lock.ZIndex = 7
	lock.Visible = false
	b.Parent = folder
	return { button = b, glow = glow, fill = fill, icon = nil, label = label, level = level, lock = lock }
end

-- A 3D part icon inside a node (from ReplicatedStorage.PartPreviews).
function View.nodeIcon(node: Node, model: Model)
	local v = Instance.new("ViewportFrame")
	v.Name = "Part"
	v.BackgroundTransparency = 1
	v.Size = UDim2.fromScale(0.9, 0.9)
	v.AnchorPoint = Vector2.new(0.5, 0.5)
	v.Position = UDim2.fromScale(0.5, 0.5)
	v.Ambient = Color3.fromRGB(200, 205, 220)
	v.LightColor = Color3.new(1, 1, 1)
	v.LightDirection = Vector3.new(-1, -2, -1.5)
	v.ZIndex = 6
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = v
	v.CurrentCamera = cam
	local copy = model:Clone()
	local center = copy:GetBoundingBox()
	copy:PivotTo(center:ToObjectSpace(copy:GetPivot()))
	copy.Parent = v
	local _, size = copy:GetBoundingBox()
	local dist = size.Magnitude / 2 / math.sin(math.rad(15)) * 0.9
	cam.CFrame = CFrame.lookAt(Vector3.new(-0.75, 1.05, -1).Unit * dist, Vector3.zero)
	v.Parent = node.button
	node.icon = v
	node.label.Visible = false
end

export type Line = { core: Frame, glow: Frame }

-- A glowing line from a to b (canvas units).
function View.line(folder: Instance, a: Vector2, b: Vector2): Line
	local mid = (a + b) / 2
	local delta = b - a
	local angle = math.deg(math.atan2(delta.Y, delta.X))
	local function bar(name: string, thickness: number, transparency: number, z: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(mid.X, mid.Y)
		f.Size = UDim2.fromOffset(delta.Magnitude, thickness)
		f.Rotation = angle
		f.BorderSizePixel = 0
		f.BackgroundColor3 = white
		f.BackgroundTransparency = transparency
		f.ZIndex = z
		corner(f, thickness // 2)
		f.Parent = folder
		return f
	end
	return { glow = bar("Glow", 10, 0.8, 2), core = bar("Core", 3, 0, 3) }
end

return View
