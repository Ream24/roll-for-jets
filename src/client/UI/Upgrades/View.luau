--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades"))
local View = {}

local navy = Color3.fromHex("#09162B")
local slate = Color3.fromHex("#1B3150")
local muted = Color3.fromHex("#B2C4DE")
local white = Color3.fromHex("#F5FAFF")
local cyan = Color3.fromHex("#46E1FA")
local green = Color3.fromHex("#73EAB0")
local gold = Color3.fromHex("#FFD260")
local disabled = Color3.fromHex("#465574")
local rowHeight = 112

local function round(obj: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = obj
end

local function button(parent: Instance, name: string, size: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = slate
	b.BorderSizePixel = 0
	round(b, 12)
	b.Parent = parent
	return b
end

local function label(parent: Instance, name: string, text: string, size: number, color: Color3, y: number)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Text = text
	t.Size = UDim2.new(1, -8, 0, size + 5)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, 0, 0.5, y)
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

local function launcher(gui: ScreenGui, dock: Frame)
	local open = button(gui, "Upgrades", UDim2.fromOffset(136, 64), UDim2.new())
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = cyan
	edge.Thickness = 2
	edge.Parent = open
	label(open, "Title", "Upgrades", 21, white, 0).Font = Enum.Font.FredokaOne
	local function layout()
		-- Inventory sits left of Roll on desktop and above Lucky Roll on phones.
		local width = gui.AbsoluteSize.X
		if width >= 960 then
			open.Size = UDim2.fromOffset(136, 64)
			open.Position = dock.Position + UDim2.fromOffset(-332, 0)
		elseif width >= 700 then
			open.Size = UDim2.fromOffset(120, 60)
			open.Position = dock.Position + UDim2.fromOffset(210, -72)
		else
			-- Stack above Inventory when the jump button needs the side lane.
			open.Size = UDim2.fromOffset(122, 60)
			open.Position = dock.Position + UDim2.fromOffset(77, -122)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	dock:GetPropertyChangedSignal("Position"):Connect(layout)
	layout()
	return open
end

local function row(list: ScrollingFrame, index: number, upgrade: Config.Upgrade, request: (string) -> ())
	local card = Instance.new("Frame")
	card.Name = upgrade.Id
	card.BackgroundColor3 = slate
	card.BorderSizePixel = 0
	card.Position = UDim2.fromOffset(0, (index - 1) * rowHeight)
	card.Size = UDim2.new(1, -8, 0, rowHeight - 8)
	round(card, 12)
	card.Parent = list

	local details = Instance.new("Frame")
	details.Name = "Details"
	details.BackgroundTransparency = 1
	details.Size = UDim2.new(1, -146, 1, 0)
	details.Position = UDim2.fromOffset(10, 0)
	details.Parent = card
	local title = label(details, "Title", upgrade.Name, 19, white, -31)
	local description = label(details, "Description", upgrade.Description, 14, muted, -8)
	local current = label(details, "Current", "", 15, green, 14)
	for _, text in { title, description, current } do
		text.TextXAlignment = Enum.TextXAlignment.Left
	end
	local bars = {}
	for i = 1, upgrade.MaxLevel do
		local bar = Instance.new("Frame")
		bar.Name = "Step" .. i
		bar.BorderSizePixel = 0
		bar.Size = UDim2.new(1 / upgrade.MaxLevel, -4, 0, 5)
		bar.Position = UDim2.new((i - 1) / upgrade.MaxLevel, 4, 1, -16)
		round(bar, 3)
		bar.Parent = details
		bars[i] = bar
	end

	local buy = button(card, "Buy", UDim2.fromOffset(112, 68), UDim2.new(1, -124, 0.5, -34))
	local action = label(buy, "Action", "", 20, navy, -11)
	action.Font = Enum.Font.FredokaOne
	local cost = label(buy, "Price", "", 14, navy, 12)
	buy.Activated:Connect(function()
		if buy.Interactable then
			request(upgrade.Id)
		end
	end)

	return function(level: number, coins: number)
		local price = Config.price(upgrade.Id, level)
		local effect = math.round((Config.multiplier(upgrade.Id, level) - 1) * 100)
		current.Text = ("Level %d/%d   •   +%d%% %s"):format(level, upgrade.MaxLevel, effect, upgrade.Effect)
		for i, bar in bars do
			bar.BackgroundColor3 = if i <= level then cyan else navy
		end
		local available = price ~= nil and coins >= price
		buy.Interactable = available
		buy.Selectable = available
		buy.BackgroundColor3 = if available then cyan else disabled
		action.Text = if price then ("Buy +%d%%"):format(math.round(upgrade.PerLevel * 100)) else "Max"
		action.Position = UDim2.new(0.5, 0, 0.5, if price then -11 else 0)
		action.TextColor3 = if available then navy elseif price then muted else green
		cost.Text = if price then ("%d coins"):format(price) else ""
		cost.TextColor3 = if available then navy else muted
	end
end

function View.create(parent: Instance, dock: Frame, request: (string) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "UpgradesUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = parent
	local open = launcher(gui, dock)

	local shade = Instance.new("Frame")
	shade.Name = "Backdrop"
	shade.Size = UDim2.fromScale(1, 1)
	shade.Active = true
	shade.BackgroundColor3 = navy
	shade.BackgroundTransparency = 0.2
	shade.BorderSizePixel = 0
	shade.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Shop"
	panel.Size = UDim2.new(1, -16, 1, -12)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = navy
	panel.BorderSizePixel = 0
	round(panel, 18)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(700, 84 + #Config.List * rowHeight)
	limit.Parent = panel
	panel.Parent = shade

	local heading = label(panel, "Title", "Upgrades", 25, white, 0)
	heading.Font = Enum.Font.FredokaOne
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Position = UDim2.fromOffset(16, 37)
	heading.AnchorPoint = Vector2.new(0, 0.5)
	heading.Size = UDim2.new(0.45, -18, 0, 34)
	local balance = label(panel, "Balance", "Loading…", 17, gold, 0)
	balance.TextXAlignment = Enum.TextXAlignment.Right
	balance.AnchorPoint = Vector2.new(1, 0.5)
	balance.Position = UDim2.new(1, -84, 0, 37)
	balance.Size = UDim2.new(0.55, -86, 0, 24)
	local close = button(panel, "Close", UDim2.fromOffset(60, 60), UDim2.new(1, -68, 0, 7))
	label(close, "X", "X", 22, white, 0)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Upgrades"
	list.Position = UDim2.fromOffset(12, 76)
	list.Size = UDim2.new(1, -16, 1, -84)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = cyan
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.fromOffset(0, #Config.List * rowHeight)
	list.Parent = panel
	local rows = {}
	for index, upgrade in Config.List do
		rows[upgrade.Id] = row(list, index, upgrade, request)
	end

	local function show(visible: boolean)
		-- Keep the launcher below Inventory and reveals, but the open shop above both.
		gui.DisplayOrder = if visible then 6 else 2
		open.Visible = not visible
		shade.Visible = visible
	end
	open.Activated:Connect(function()
		show(true)
	end)
	close.Activated:Connect(function()
		show(false)
	end)
	show(false)
	return { gui = gui, show = show, balance = balance, rows = rows }
end

return View
