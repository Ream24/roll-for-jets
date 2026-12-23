--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local Slots = require(Config:WaitForChild("Slots"))
local PHONE = require(Config:WaitForChild("PhoneLayout"))
local ItemPreview = require(script.Parent.Parent:WaitForChild("ItemPreview"))
local View = { RowHeight = 82, SUPPORTS = "Supports" }
export type Card = {
	button: TextButton,
	update: (number, number, string, number, boolean) -> (),
}

local navy = Color3.fromHex("#09162B")
local slate = Color3.fromHex("#1B3150")
local muted = Color3.fromHex("#B2C4DE")
local white = Color3.fromHex("#F5FAFF")
local cyan = Color3.fromHex("#46E1FA")
local green = Color3.fromHex("#73EAB0")
local coral = Color3.fromHex("#FF9A99")

local function button(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = b
	b.Parent = parent
	return b
end

local function label(
	parent: Instance,
	name: string,
	text: string,
	size: number,
	color: Color3,
	y: number,
	x: number,
	width: number
)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Text = text
	t.Size = UDim2.new(width, -8, 0, size + 5)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(x, 0.5) + UDim2.fromOffset(0, y)
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = t
	t.Parent = parent
	return t
end

local function border(parent: GuiObject, color: Color3, thickness: number)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color
	edge.Thickness = thickness
	edge.Parent = parent
end

function View.create(parent: Instance, dock: Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "InventoryUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	local open = button(gui, "Inventory", UDim2.fromOffset(136, 64), UDim2.new(), slate)
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	border(open, cyan, 2)
	local title = label(open, "Title", "Inventory", 21, white, 0, 0.5, 1)
	title.Font = Enum.Font.FredokaOne
	-- Follow the dock when it lifts for portrait. On phones Inventory sits right of Play (landscape)
	-- or above it (portrait), mirroring Fast Spin and Auto Roll (Config/PhoneLayout).
	local function layout()
		local width = gui.AbsoluteSize.X
		local compact = width < 960
		local narrow = width < 510
		open.Size = if compact then UDim2.fromOffset(PHONE.Width, PHONE.Height) else UDim2.fromOffset(136, 64)
		local offset = if narrow
			then UDim2.fromOffset(PHONE.StackX, PHONE.StackLowY)
			elseif compact then UDim2.fromOffset(PHONE.SideX, PHONE.SideLowY)
			else UDim2.fromOffset(-180, 0)
		open.Position = dock.Position + offset
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	dock:GetPropertyChangedSignal("Position"):Connect(layout)

	local shade = Instance.new("Frame")
	shade.Name = "Backdrop"
	shade.Size = UDim2.fromScale(1, 1)
	shade.Active = true
	shade.Visible = false
	shade.BackgroundColor3 = navy
	shade.BackgroundTransparency = 0.2
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Hangar"
	panel.Size = UDim2.new(1, -16, 1, -12)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = navy
	panel.BorderSizePixel = 0
	panel.Parent = shade
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(700, 560)
	limit.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = panel
	border(panel, slate, 2)

	local heading = label(panel, "Title", "Inventory", 25, white, 0, 0.5, 1)
	heading.Font = Enum.Font.FredokaOne
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Position = UDim2.fromOffset(16, 29)
	heading.AnchorPoint = Vector2.new(0, 0.5)
	heading.Size = UDim2.new(0.4, -18, 0, 32)
	local hint = label(panel, "Hint", "Tap a part to equip", 15, muted, 0, 0.5, 1)
	hint.Position = UDim2.new(0.4, 0, 0, 29)
	hint.AnchorPoint = Vector2.new(0, 0.5)
	hint.Size = UDim2.new(0.6, -68, 0, 24)
	local close = button(panel, "Close", UDim2.fromOffset(46, 44), UDim2.new(1, -54, 0, 7), slate)
	label(close, "X", "X", 22, white, 0, 0.5, 1)

	-- Each tab doubles as a live stat readout, keeping all of them in view. Supports come last.
	local tabs = {}
	local entries: { { Id: string, Name: string, Stat: string } } = {}
	for _, slot in Slots.List do
		table.insert(entries, { Id = slot.Id, Name = slot.Name, Stat = slot.Stat })
	end
	table.insert(entries, { Id = View.SUPPORTS, Name = "Supports", Stat = "Fitted" })
	for index, slot in entries do
		local fraction = 1 / #entries
		local tab =
			button(panel, slot.Id, UDim2.new(fraction, -8, 0, 60), UDim2.new((index - 1) * fraction, 4, 0, 58), slate)
		local name = label(tab, "Slot", slot.Name, 17, white, -12, 0.5, 1)
		local stat = label(tab, "Stat", slot.Stat .. " —", 14, muted, 11, 0.5, 1)
		tabs[slot.Id] = { button = tab, name = name, stat = stat }
	end

	local list = Instance.new("ScrollingFrame")
	list.Name = "Parts"
	list.Position = UDim2.fromOffset(6, 126)
	list.Size = UDim2.new(1, -12, 1, -134)
	list.CanvasSize = UDim2.new()
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = cyan
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Parent = panel
	gui.Parent = parent
	layout()
	return { gui = gui, open = open, shade = shade, close = close, hint = hint, tabs = tabs, list = list }
end

function View.tab(tab: { button: TextButton, name: TextLabel, stat: TextLabel }, selected: boolean, value: string)
	tab.button.BackgroundColor3 = if selected then cyan else slate
	tab.name.TextColor3 = if selected then navy else white
	tab.stat.TextColor3 = if selected then navy else muted
	tab.stat.Text = value
end

function View.card(list: ScrollingFrame, id: string, name: string, tier: string, color: Color3): Card
	local b = button(list, id, UDim2.new(1, -16, 0, 72), UDim2.new(), navy:Lerp(color, 0.15))
	border(b, color, 2)
	local rarity = label(b, "Rarity", tier, 14, color:Lerp(white, 0.5), -13, 0.25, 0.44)
	local title = label(b, "Part", name, 19, white, 11, 0.25, 0.44)
	rarity.TextXAlignment = Enum.TextXAlignment.Left
	title.TextXAlignment = Enum.TextXAlignment.Left
	local stat = label(b, "Stat", "", 16, white, -12, 0.59, 0.25)
	local delta = label(b, "Change", "", 14, muted, 11, 0.59, 0.25)
	local action = label(b, "Action", "", 16, cyan, 0, 0.85, 0.26)
	local function update(index: number, count: number, value: string, change: number, equipped: boolean)
		b.Position = UDim2.fromOffset(5, 4 + (index - 1) * View.RowHeight)
		rarity.Text = if count > 1 then ("%s  ×%d"):format(tier, count) else tier
		stat.Text = value
		delta.Text = if equipped then "Current" else ("%+d"):format(change)
		delta.TextColor3 = if equipped then muted elseif change < 0 then coral else green
		action.Text = if equipped then "Equipped" else "Equip"
		action.TextColor3 = if equipped then green else cyan
		b.Interactable = not equipped
		b.Selectable = not equipped
		b.Visible = true
	end
	return { button = b, update = update }
end

export type SupportCard = {
	button: TextButton,
	update: (index: number, count: number, value: string, where: string?) -> (),
}

-- A support you own, with its model. Supports are fitted at the build bay, so it isn't a button.
function View.supportCard(
	list: ScrollingFrame,
	id: string,
	name: string,
	tier: string,
	kind: string,
	color: Color3
): SupportCard
	local b = button(list, id, UDim2.new(1, -16, 0, 72), UDim2.new(), navy:Lerp(color, 0.15))
	b.Interactable = false
	b.Selectable = false
	border(b, color, 2)
	local picture = ItemPreview.viewport(b, "Preview")
	picture.Size = UDim2.fromOffset(84, 64)
	picture.Position = UDim2.fromOffset(6, 4)
	ItemPreview.item(picture, id)
	local rarity = label(b, "Rarity", tier, 14, color:Lerp(white, 0.5), -13, 0.5, 0.5)
	local title = label(b, "Part", name, 19, white, 11, 0.5, 0.5)
	for _, t in { rarity, title } do
		t.AnchorPoint = Vector2.new(0, 0.5)
		t.Position = UDim2.new(0, 98, 0.5, t.Position.Y.Offset)
		t.Size = UDim2.new(0.5, -98, 0, t.Size.Y.Offset)
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local stat = label(b, "Stat", "", 16, white, -12, 0.62, 0.23)
	label(b, "Kind", kind, 14, muted, 11, 0.62, 0.23)
	local place = label(b, "Action", "", 16, muted, 0, 0.87, 0.24)
	local function update(index: number, count: number, value: string, where: string?)
		b.Position = UDim2.fromOffset(5, 4 + (index - 1) * View.RowHeight)
		rarity.Text = if count > 1 then ("%s  ×%d"):format(tier, count) else tier
		stat.Text = value
		place.Text = where or "Stored"
		place.TextColor3 = if where then green else muted
		b.Visible = true
	end
	return { button = b, update = update }
end

return View
