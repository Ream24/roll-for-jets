--!strict
-- The controls stay at native pixel sizes. Only the reveal scales down on small screens.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PHONE = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PhoneLayout"))
local View = {}

local ink = Color3.fromHex("#09162B")
local white = Color3.fromHex("#F5FAFF")
local muted = Color3.fromHex("#B2C4DE")
local cyan = Color3.fromHex("#46E1FA")
local gold = Color3.fromHex("#FFD260")

function View.frame(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Size = size
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = position
	f.BackgroundColor3 = color or white
	f.BackgroundTransparency = if color then 0 else 1
	f.Parent = parent
	return f
end

function View.round(obj: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = obj
end

function View.stroke(obj: GuiObject, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = thickness
	s.Color = color
	s.Parent = obj
	return s
end

function View.label(parent: Instance, name: string, value: string, y: number, size: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, 0, 0.5, y)
	t.Size = UDim2.new(1, -12, 0, size + 8)
	t.Font = Enum.Font.GothamBold
	t.Text = value
	t.TextColor3 = color
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = t
	t.Parent = parent
	return t
end

-- The dock's Roll button, only for players without a hangar (Config/Hangars DockRollButtons).
local function control(parent: Frame)
	local b = Instance.new("TextButton")
	b.Name = "Roll"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Text = ""
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = parent
	View.round(b, 16)
	View.stroke(b, ink, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(white, Color3.fromHex("#BFC8EA"))
	gradient.Rotation = 90
	gradient.Parent = b

	local track = View.frame(b, "Track", UDim2.new(1, -30, 0, 4), UDim2.new(0.5, 0, 1, -9), ink)
	track.BackgroundTransparency = 0.68
	View.round(track, 2)
	local fill = View.frame(track, "Cooldown", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0.5), white)
	fill.AnchorPoint = Vector2.new(0, 0.5)
	View.round(fill, 2)

	local title = View.label(b, "Title", "ROLL", -4, 33, ink)
	title.Font = Enum.Font.FredokaOne
	for _, side in { -1, 1 } do
		for i = 0, 1 do
			local stripe = View.frame(
				b,
				"Wing",
				UDim2.fromOffset(5, 16 - i * 5),
				UDim2.new(0.5, side * (49 + i * 9), 0.5, -4),
				ink
			)
			stripe.Rotation = side * 24
			stripe.BackgroundTransparency = 0.24
			View.round(stripe, 2)
		end
	end
	local function refresh(available: boolean, ready: boolean)
		b.BackgroundColor3 = if available then cyan else Color3.fromHex("#465574")
		title.TextColor3 = if available then ink else muted
		fill.BackgroundColor3 = if available then white else muted
		b.Interactable = available and ready
		b.Selectable = b.Interactable
	end
	local function cooldown(seconds: number)
		fill.Size = UDim2.fromScale(0, 1)
		TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
			:Play()
	end
	return { button = b, refresh = refresh, cooldown = cooldown }
end

-- The Play button (bottom middle, Ream): launches your run. It takes the dock's middle slot, where
-- the Roll button sits for players without a hangar.
local green = Color3.fromHex("#5BE37A")
local function playControl(parent: Frame)
	local b = Instance.new("TextButton")
	b.Name = "Play"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Text = ""
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.BackgroundColor3 = green
	b.Parent = parent
	View.round(b, 16)
	View.stroke(b, ink, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(white, Color3.fromHex("#BFEAC8"))
	gradient.Rotation = 90
	gradient.Parent = b
	local title = View.label(b, "Title", "PLAY", 0, 36, ink)
	title.Font = Enum.Font.FredokaOne
	return b
end

-- An on/off dock button: AUTO ROLL (the hangar lever rolls by itself, server Hangars/Stations) and
-- FAST SPIN (the roll show plays faster, task 57).
local function toggleControl(parent: Frame, name: string, label: string)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Text = ""
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Parent = parent
	View.round(b, 14)
	local stroke = View.stroke(b, cyan, 2)
	local title = View.label(b, "Title", "", -8, 20, white)
	title.Font = Enum.Font.FredokaOne
	local sub = View.label(b, "State", "", 13, 14, muted)
	local function set(on: boolean)
		b.BackgroundColor3 = if on then gold else ink
		stroke.Color = if on then white else cyan
		title.Text = label
		title.TextColor3 = if on then ink else white
		sub.Text = if on then "ON" else "OFF"
		sub.TextColor3 = if on then ink else muted
	end
	set(false)
	return { button = b, set = set }
end
function View.create(parent: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "RollUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local dock = View.frame(gui, "Dock", UDim2.fromOffset(1, 1), UDim2.fromScale(0.5, 1), nil)
	local roll = control(dock)
	local play = playControl(dock)
	local auto = toggleControl(dock, "AutoRoll", "AUTO ROLL")
	local fast = toggleControl(dock, "FastSpin", "FAST SPIN")
	local wallet = View.frame(dock, "Wallet", UDim2.fromOffset(124, 29), UDim2.fromOffset(0, -62), ink)
	View.round(wallet, 14)
	local coin = View.frame(wallet, "Coin", UDim2.fromOffset(16, 16), UDim2.new(0, 18, 0.5, 0), gold)
	View.round(coin, 8)
	View.stroke(coin, Color3.fromHex("#CF7D28"), 1.5)
	local stamp =
		View.frame(coin, "Stamp", UDim2.fromOffset(6, 6), UDim2.fromScale(0.5, 0.5), Color3.fromHex("#C57A14"))
	stamp.Rotation = 45
	local balance = View.label(wallet, "Balance", "— coins", 0, 15, gold)
	balance.Size = UDim2.new(1, -38, 0, 22)
	balance.Position = UDim2.new(0.5, 10, 0.5, 0)
	local function layout()
		local width = gui.AbsoluteSize.X
		local compact = width < 960
		local narrow = width < 510
		local a = if compact then 140 else 194
		-- Lift above the movement controls when a portrait viewport leaves no center lane.
		local lift = if narrow then 188 else 20
		dock.Position = UDim2.new(0.5, 0, 1, -lift - 37)
		roll.button.Size = UDim2.fromOffset(a, 74)
		roll.button.Position = UDim2.fromOffset(0, 0)
		play.Size = UDim2.fromOffset(a, 74)
		-- Play sits in the middle; when the Roll button shows (no hangar) Play moves right of it.
		play.Position = UDim2.fromOffset(if roll.button.Visible then a + 14 else 0, 0)
		-- Phones: Fast Spin and Auto Roll beside Play on the left (Index and Inventory mirror them on
		-- the right, UI/Inventory), the wallet alone above Play. Portrait has no room beside Play, so
		-- both columns stack above it and the wallet goes on top. Desktop is unchanged.
		local small = UDim2.fromOffset(PHONE.Width, PHONE.Height)
		auto.button.Size = if compact then small else UDim2.fromOffset(136, 64)
		fast.button.Size = if compact then small else UDim2.fromOffset(136, 46)
		if narrow then
			auto.button.Position = UDim2.fromOffset(-PHONE.StackX, PHONE.StackLowY)
			fast.button.Position = UDim2.fromOffset(-PHONE.StackX, PHONE.StackHighY)
			wallet.Position = UDim2.fromOffset(0, PHONE.StackWalletY)
		elseif compact then
			auto.button.Position = UDim2.fromOffset(-PHONE.SideX, PHONE.SideLowY)
			fast.button.Position = UDim2.fromOffset(-PHONE.SideX, PHONE.SideHighY)
			wallet.Position = UDim2.fromOffset(0, -60)
		else
			auto.button.Position = UDim2.fromOffset(180, 0)
			fast.button.Position = UDim2.fromOffset(180, -62)
			wallet.Position = UDim2.fromOffset(0, -60)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	gui.Parent = parent
	layout()
	roll.button:GetPropertyChangedSignal("Visible"):Connect(layout)
	return { gui = gui, roll = roll, play = play, auto = auto, fast = fast, balance = balance, dock = dock }
end

return View
