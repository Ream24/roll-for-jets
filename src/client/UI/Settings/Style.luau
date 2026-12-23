--!strict
-- Shared look of the Settings window (tasks 77 and 83).
local Style = {
	navy = Color3.fromHex("#09162B"),
	panel = Color3.fromHex("#10223D"),
	slate = Color3.fromHex("#1B3150"),
	muted = Color3.fromHex("#B2C4DE"),
	white = Color3.fromHex("#F5FAFF"),
	cyan = Color3.fromHex("#46E1FA"),
	red = Color3.fromRGB(170, 50, 60),
}

function Style.round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function Style.border(parent: Instance): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Style.cyan
	s.Thickness = 1.5
	s.Parent = parent
	return s
end

function Style.frame(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = color or Style.navy
	f.Parent = parent
	return f
end

function Style.button(parent: Instance, name: string, text: string, size: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = Style.slate
	b.TextColor3 = Style.white
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 15
	Style.round(b, 8)
	b.Parent = parent
	return b
end

function Style.label(
	parent: Instance,
	text: string,
	textSize: number,
	color: Color3,
	size: UDim2,
	position: UDim2
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = position
	t.Size = size
	t.Font = Enum.Font.GothamBold
	t.TextSize = textSize
	t.TextColor3 = color
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Text = text
	t.Parent = parent
	return t
end

-- A scrolling column that grows with what is put in it.
function Style.scroll(parent: Instance, name: string, size: UDim2, position: UDim2): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Name = name
	s.Size = size
	s.Position = position
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = Style.cyan
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = s
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 2)
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = s
	s.Parent = parent
	return s
end

return Style
