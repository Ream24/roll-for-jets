--!strict
-- The Index window (task 51): a cyan header with INDEX and a red X, category tabs down the left,
-- and a grid of cards (3D preview, "1 in N" in the tier's color, name). Only builds instances;
-- UI/Index decides what goes in them.
local ItemPreview = require(script.Parent.Parent:WaitForChild("ItemPreview"))
local View = {}

local ink = Color3.fromHex("#0B1630")
local navy = Color3.fromHex("#09162B")
local white = Color3.fromHex("#F5FAFF")
local muted = Color3.fromHex("#B2C4DE")
local cyanTop = Color3.fromHex("#3FE0FF")
local cyanBottom = Color3.fromHex("#0A8BE0")
local red = Color3.fromHex("#E2363B")
local darkRed = Color3.fromHex("#9C1C22")

export type Tab = {
	button: TextButton,
	viewport: ViewportFrame,
	name: TextLabel,
	count: TextLabel,
	fill: UIGradient,
}

export type Card = {
	frame: Frame,
	viewport: ViewportFrame,
	odds: TextLabel,
	name: TextLabel,
	count: TextLabel,
	edge: UIStroke,
	edgeGradient: UIGradient,
	back: UIGradient,
	bar: Frame,
	barFill: Frame,
	claim: TextButton,
}

-- A block of cards in the grid with its own title and found count ("" hides the title row).
export type Section = {
	frame: Frame,
	header: Frame,
	title: TextLabel,
	count: TextLabel,
	cards: Frame,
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
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

local function gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

-- Chunky outlined text, like the rest of the game's headings.
local function text(parent: Instance, name: string, value: string, maxSize: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Text = value
	t.BackgroundTransparency = 1
	t.TextColor3 = white
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = t
	stroke(t, ink, 2)
	t.Parent = parent
	return t
end

local viewport = ItemPreview.viewport

function View.create(parent: Instance, anchor: GuiObject)
	local gui = Instance.new("ScreenGui")
	gui.Name = "IndexUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	-- The open button sits left of the Inventory button and follows it.
	local open = Instance.new("TextButton")
	open.Name = "Index"
	open.Text = ""
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	open.BackgroundColor3 = white
	open.BorderSizePixel = 0
	corner(open, 12)
	gradient(open, cyanTop, cyanBottom)
	stroke(open, ink, 2, true)
	local openLabel = text(open, "Title", "Index", 22)
	openLabel.Size = UDim2.fromScale(0.9, 0.7)
	openLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	openLabel.Position = UDim2.fromScale(0.5, 0.5)
	open.Parent = gui
	local function follow()
		open.Size = anchor.Size
		local compact = anchor.AbsoluteSize.Y < 50
		open.Position = anchor.Position
			+ (
				if compact
					then UDim2.new(0, 0, 0, -anchor.AbsoluteSize.Y - 8)
					else UDim2.new(0, -anchor.AbsoluteSize.X - 10, 0, 0)
			)
	end
	anchor:GetPropertyChangedSignal("Position"):Connect(follow)
	anchor:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
	task.defer(follow)

	local shade = Instance.new("Frame")
	shade.Name = "Backdrop"
	shade.Size = UDim2.fromScale(1, 1)
	shade.Active = true
	shade.Visible = false
	shade.BackgroundColor3 = navy
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.Parent = gui

	-- Tabs column + window, centered together.
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.new(1, -16, 1, -16)
	holder.BackgroundTransparency = 1
	holder.Parent = shade
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(980, 600)
	limit.Parent = holder

	local tabs = Instance.new("ScrollingFrame")
	tabs.Name = "Tabs"
	tabs.BackgroundTransparency = 1
	tabs.BorderSizePixel = 0
	tabs.ScrollBarThickness = 0
	tabs.ScrollingDirection = Enum.ScrollingDirection.Y
	tabs.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tabs.CanvasSize = UDim2.new()
	tabs.Parent = holder
	local tabList = Instance.new("UIListLayout")
	tabList.Padding = UDim.new(0, 10)
	tabList.SortOrder = Enum.SortOrder.LayoutOrder
	tabList.Parent = tabs
	local tabPad = Instance.new("UIPadding")
	tabPad.PaddingTop = UDim.new(0, 4)
	tabPad.PaddingLeft = UDim.new(0, 4)
	tabPad.PaddingRight = UDim.new(0, 4)
	tabPad.PaddingBottom = UDim.new(0, 4)
	tabPad.Parent = tabs

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.BackgroundColor3 = Color3.fromHex("#16233B")
	window.BackgroundTransparency = 0.08
	window.BorderSizePixel = 0
	window.Parent = holder
	corner(window, 10)
	stroke(window, ink, 4, true)

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 70)
	header.BackgroundColor3 = white
	header.BorderSizePixel = 0
	header.Parent = window
	corner(header, 10)
	gradient(header, cyanTop, cyanBottom)
	local title = text(header, "Title", "INDEX", 46)
	title.Size = UDim2.new(1, -160, 0.75, 0)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.5)
	local titleEdge = title:FindFirstChildOfClass("UIStroke") :: UIStroke
	titleEdge.Thickness = 3.5

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Text = ""
	close.Size = UDim2.fromOffset(62, 58)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -6, 0.5, 0)
	close.BackgroundColor3 = white
	close.BorderSizePixel = 0
	corner(close, 8)
	gradient(close, red, darkRed)
	stroke(close, ink, 3, true)
	local x = text(close, "X", "X", 40)
	x.Size = UDim2.fromScale(0.8, 0.8)
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.fromScale(0.5, 0.5)
	close.Parent = header

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(0, 70)
	body.Size = UDim2.new(1, 0, 1, -70)
	body.BackgroundTransparency = 1
	body.Parent = window

	local heading = text(body, "Heading", "", 36)
	heading.AnchorPoint = Vector2.new(0.5, 0)
	heading.Position = UDim2.new(0.5, 0, 0, 10)
	heading.Size = UDim2.new(0.45, 0, 0, 40)
	for side = -1, 1, 2 do
		local line = Instance.new("Frame")
		line.Name = if side < 0 then "LineLeft" else "LineRight"
		line.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
		line.Position = UDim2.new(0.5 + side * 0.235, 0, 0, 30)
		line.Size = UDim2.new(0.22, 0, 0, 3)
		line.BackgroundColor3 = white
		line.BorderSizePixel = 0
		line.Parent = body
		local fade = Instance.new("UIGradient")
		fade.Transparency = if side < 0 then NumberSequence.new(1, 0.2) else NumberSequence.new(0.2, 1)
		fade.Parent = line
	end
	local found = text(body, "Found", "", 18)
	found.AnchorPoint = Vector2.new(0.5, 0)
	found.Position = UDim2.new(0.5, 0, 0, 50)
	found.Size = UDim2.new(0.5, 0, 0, 22)
	found.TextColor3 = muted

	local grid = Instance.new("ScrollingFrame")
	grid.Name = "Grid"
	grid.Position = UDim2.fromOffset(12, 80)
	grid.Size = UDim2.new(1, -24, 1, -90)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.ScrollBarImageColor3 = white
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = body
	local sections = Instance.new("UIListLayout")
	sections.SortOrder = Enum.SortOrder.LayoutOrder
	sections.Padding = UDim.new(0, 14)
	sections.Parent = grid
	local gridPad = Instance.new("UIPadding")
	gridPad.PaddingTop = UDim.new(0, 2)
	gridPad.PaddingBottom = UDim.new(0, 8)
	gridPad.PaddingRight = UDim.new(0, 8)
	gridPad.Parent = grid

	local layouts: { UIGridLayout } = {}
	local cellSize = UDim2.fromOffset(140, 128)
	local function section(id: string): Section
		local f = Instance.new("Frame")
		f.Name = "Section_" .. id
		f.Size = UDim2.fromScale(1, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.BackgroundTransparency = 1
		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = f

		local head = Instance.new("Frame")
		head.Name = "Header"
		head.LayoutOrder = 1
		head.Size = UDim2.new(1, 0, 0, 36)
		head.BackgroundColor3 = white
		head.BorderSizePixel = 0
		corner(head, 8)
		gradient(head, Color3.fromHex("#2A4A7A"), Color3.fromHex("#1C3355"))
		local name = text(head, "Title", "", 24)
		name.Position = UDim2.new(0, 12, 0.1, 0)
		name.Size = UDim2.new(0.65, -12, 0.8, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local got = text(head, "Count", "", 20)
		got.AnchorPoint = Vector2.new(1, 0)
		got.Position = UDim2.new(1, -12, 0.15, 0)
		got.Size = UDim2.new(0.35, -12, 0.7, 0)
		got.TextXAlignment = Enum.TextXAlignment.Right
		head.Parent = f

		local cards = Instance.new("Frame")
		cards.Name = "Cards"
		cards.LayoutOrder = 2
		cards.Size = UDim2.fromScale(1, 0)
		cards.AutomaticSize = Enum.AutomaticSize.Y
		cards.BackgroundTransparency = 1
		local layout = Instance.new("UIGridLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.CellPadding = UDim2.fromOffset(16, 18)
		layout.CellSize = cellSize
		layout.Parent = cards
		table.insert(layouts, layout)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 14) -- room for the odds tags above the first row
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = cards
		cards.Parent = f

		f.Parent = grid
		return { frame = f, header = head, title = name, count = got, cards = cards }
	end

	-- Wide screens: tabs hang off the window's left, like the reference. Narrow: a slim column.
	local function arrange(columns: number)
		local w = holder.AbsoluteSize.X
		local tabWidth = if w < 700 then 92 else 170
		tabs.Size = UDim2.new(0, tabWidth, 1, -76)
		tabs.Position = UDim2.fromOffset(0, 76)
		window.Position = UDim2.fromOffset(tabWidth + 6, 0)
		window.Size = UDim2.new(1, -(tabWidth + 6), 1, 0)
		-- Shrink tabs so they all fit; past a minimum the column scrolls (many categories later).
		local count = 0
		for _, t in tabs:GetChildren() do
			if t:IsA("TextButton") then
				count += 1
			end
		end
		local room = (tabs.AbsoluteSize.Y - 8 - (count - 1) * 10) / math.max(count, 1)
		local height = math.clamp(math.floor(room), 64, if w < 700 then 82 else 104)
		for _, t in tabs:GetChildren() do
			if t:IsA("TextButton") then
				t.Size = UDim2.new(1, 0, 0, height)
			end
		end
		local inner = grid.AbsoluteSize.X - 8
		local cols = math.max(2, math.min(columns, math.floor((inner + 16) / 140)))
		local cell = math.floor((inner - (cols - 1) * 16) / cols)
		cellSize = UDim2.fromOffset(cell, math.floor(cell * 0.92))
		for _, layout in layouts do
			layout.CellSize = cellSize
		end
	end

	gui.Parent = parent
	return {
		gui = gui,
		open = open,
		shade = shade,
		close = close,
		tabs = tabs,
		grid = grid,
		heading = heading,
		found = found,
		holder = holder,
		arrange = arrange,
		section = section,
	}
end

function View.tab(list: ScrollingFrame, id: string, order: number, name: string): Tab
	local b = Instance.new("TextButton")
	b.Name = id
	b.Text = ""
	b.LayoutOrder = order
	b.BackgroundColor3 = white
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	corner(b, 8)
	local fill = gradient(b, cyanTop, cyanBottom)
	stroke(b, ink, 3, true)
	local v = viewport(b, "Icon")
	v.AnchorPoint = Vector2.new(0.5, 0)
	v.Position = UDim2.new(0.5, 0, 0, 2)
	v.Size = UDim2.new(0.7, 0, 0.66, 0)
	local label = text(b, "Name", name, 24)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -4)
	label.Size = UDim2.new(0.94, 0, 0.3, 0)
	local count = text(b, "Count", "", 15)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -4, 0, 3)
	count.Size = UDim2.new(0.42, 0, 0.2, 0)
	count.TextXAlignment = Enum.TextXAlignment.Right
	b.Parent = list
	return { button = b, viewport = v, name = label, count = count, fill = fill }
end

function View.selectTab(tab: Tab, selected: boolean)
	-- Selected: white checker-style tile like the reference; others cyan.
	tab.fill.Color = if selected
		then ColorSequence.new(Color3.fromHex("#FFFFFF"), Color3.fromHex("#C9D4E2"))
		else ColorSequence.new(cyanTop, cyanBottom)
end

function View.card(grid: GuiObject, id: string): Card
	local f = Instance.new("Frame")
	f.Name = id
	f.Active = true -- hover and tap for the tooltip
	f.BackgroundColor3 = white
	f.BorderSizePixel = 0
	corner(f, 6)
	local back = gradient(f, navy, navy)
	local edge = stroke(f, white, 3.5, true)
	local edgeGradient = Instance.new("UIGradient")
	edgeGradient.Enabled = false
	edgeGradient.Parent = edge

	local v = viewport(f, "Preview")
	v.Position = UDim2.fromScale(0.04, 0.1)
	v.Size = UDim2.fromScale(0.92, 0.68)

	local odds = text(f, "Odds", "", 26)
	odds.AnchorPoint = Vector2.new(1, 0.5)
	odds.Position = UDim2.new(1, -2, 0, 2)
	odds.Size = UDim2.new(0.8, 0, 0.2, 0)
	odds.TextXAlignment = Enum.TextXAlignment.Right
	odds.ZIndex = 3

	local name = text(f, "Name", "", 24)
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -4)
	name.Size = UDim2.new(0.96, 0, 0.2, 0)
	name.ZIndex = 3

	local count = text(f, "Count", "", 16)
	count.AnchorPoint = Vector2.new(0, 0)
	count.Position = UDim2.fromOffset(6, 6)
	count.Size = UDim2.new(0.3, 0, 0.13, 0)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.ZIndex = 3

	-- Planes tab: how many of the plane's parts you own, as a bar over the name.
	local bar = Instance.new("Frame")
	bar.Name = "Progress"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 0.78, 0)
	bar.Size = UDim2.new(0.84, 0, 0, 8)
	bar.BackgroundColor3 = ink
	bar.BorderSizePixel = 0
	bar.Visible = false
	bar.ZIndex = 3
	corner(bar, 4)
	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = white
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 4
	corner(barFill, 4)
	barFill.Parent = bar
	bar.Parent = f

	-- Planes tab: claim the reward once the plane is complete.
	local claim = Instance.new("TextButton")
	claim.Name = "Claim"
	claim.Text = ""
	claim.AnchorPoint = Vector2.new(0.5, 1)
	claim.Position = UDim2.new(0.5, 0, 1, -4)
	claim.Size = UDim2.new(0.86, 0, 0.22, 0)
	claim.BackgroundColor3 = white
	claim.BorderSizePixel = 0
	claim.Visible = false
	claim.ZIndex = 5
	corner(claim, 6)
	gradient(claim, Color3.fromHex("#7DFF8A"), Color3.fromHex("#1FAE3C"))
	stroke(claim, ink, 2.5, true)
	local claimLabel = text(claim, "Label", "CLAIM!", 22)
	claimLabel.Size = UDim2.fromScale(0.9, 0.8)
	claimLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	claimLabel.Position = UDim2.fromScale(0.5, 0.5)
	claimLabel.ZIndex = 6
	claim.Parent = f

	f.Parent = grid
	return {
		frame = f,
		viewport = v,
		odds = odds,
		name = name,
		count = count,
		edge = edge,
		edgeGradient = edgeGradient,
		back = back,
		bar = bar,
		barFill = barFill,
		claim = claim,
	}
end

-- The hover card: name, rarity and any number of detail lines. Lives in its own ScreenGui with no
-- insets, so it can sit right at the mouse.
function View.tooltip(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "IndexTooltip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 8
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.Size = UDim2.fromOffset(250, 0)
	box.BackgroundColor3 = Color3.fromHex("#0E1C33")
	box.BackgroundTransparency = 0.04
	box.BorderSizePixel = 0
	box.Visible = false
	corner(box, 8)
	local edge = stroke(box, white, 3, true)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = box
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = box
	box.Parent = gui

	local function line(name: string, order: number, size: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = name
		t.LayoutOrder = order
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, 0)
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.TextWrapped = true
		t.RichText = true
		t.Font = Enum.Font.FredokaOne
		t.TextSize = size
		t.TextColor3 = white
		t.TextXAlignment = Enum.TextXAlignment.Left
		stroke(t, ink, 1.5)
		t.Parent = box
		return t
	end
	local title = line("Title", 1, 24)
	local rarity = line("Rarity", 2, 19)
	local details = line("Details", 3, 17)
	details.TextColor3 = muted
	details.LineHeight = 1.1

	gui.Parent = parent
	return { gui = gui, box = box, edge = edge, title = title, rarity = rarity, details = details }
end

View.show = ItemPreview.show

return View
