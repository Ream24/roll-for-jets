--!strict
-- The Settings window (task 77): a button at the top left, under Admin. One setting so far: whether
-- your weapons fire by themselves or only while you hold the trigger. The server saves it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local player = Players.LocalPlayer
local Settings = {}

local navy = Color3.fromHex("#09162B")
local slate = Color3.fromHex("#1B3150")
local muted = Color3.fromHex("#B2C4DE")
local white = Color3.fromHex("#F5FAFF")
local cyan = Color3.fromHex("#46E1FA")

local MODES = {
	{ Manual = false, Name = "AUTO", Text = "Weapons shoot by themselves as soon as an enemy is locked." },
	{
		Manual = true,
		Name = "MANUAL",
		Text = "Hold F, left click, R2 or the FIRE button to shoot. Weapons still only fire at locked enemies.",
	},
}

local function round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function border(parent: Instance): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = cyan
	s.Thickness = 1.5
	s.Parent = parent
	return s
end

local function button(parent: Instance, name: string, text: string, size: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = slate
	b.TextColor3 = white
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 15
	round(b, 8)
	b.Parent = parent
	return b
end

local function label(parent: Instance, text: string, size: number, color: Color3, y: number, height: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(16, y)
	t.Size = UDim2.new(1, -32, 0, height)
	t.Font = Enum.Font.GothamBold
	t.TextSize = size
	t.TextColor3 = color
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Text = text
	t.Parent = parent
	return t
end

function Settings.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SettingsUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9 -- under the admin panel
	local open = button(gui, "Open", "SETTINGS", UDim2.fromOffset(84, 32), UDim2.fromOffset(12, 52))
	open.BackgroundColor3 = navy
	border(open)

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.Position = UDim2.fromOffset(12, 92)
	window.Size = UDim2.fromOffset(300, 172)
	window.BackgroundColor3 = navy
	window.Active = true
	window.Visible = false
	round(window, 12)
	border(window)
	window.Parent = gui
	label(window, "SETTINGS", 18, cyan, 14, 20)
	label(window, "Weapon fire", 14, white, 44, 18)
	local detail = label(window, "", 12, muted, 112, 50)
	local close = button(window, "Close", "X", UDim2.fromOffset(28, 28), UDim2.new(1, -38, 0, 10))
	close.BackgroundColor3 = Color3.fromRGB(170, 50, 60)

	local choices: { TextButton } = {}
	local function refresh()
		local manual = player:GetAttribute("ManualFire") == true
		for i, mode in MODES do
			local on = mode.Manual == manual
			choices[i].BackgroundColor3 = if on then cyan else slate
			choices[i].TextColor3 = if on then navy else white
			if on then
				detail.Text = mode.Text
			end
		end
	end
	for i, mode in MODES do
		local b = button(
			window,
			mode.Name,
			mode.Name,
			UDim2.new(0.5, -20, 0, 36),
			UDim2.new((i - 1) * 0.5, if i == 1 then 16 else 4, 0, 68)
		)
		choices[i] = b
		b.Activated:Connect(function()
			Remotes.SetManualFire:FireServer(mode.Manual)
		end)
	end
	player:GetAttributeChangedSignal("ManualFire"):Connect(refresh)
	refresh()
	open.Activated:Connect(function()
		window.Visible = not window.Visible
	end)
	close.Activated:Connect(function()
		window.Visible = false
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Settings
