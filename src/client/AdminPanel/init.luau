--!strict
-- Admin panel (client side). Shown only when the server says you're an admin (AdminState).
-- An "Admin" button at the top left opens a small panel of switches. The server checks every
-- change, so this panel grants nothing by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local player = Players.LocalPlayer

local AdminPanel = {}

-- Switches shown in the panel: { flag name, label }.
local SWITCHES = {
	{ "InfiniteFuel", "Infinite fuel" },
	{ "NoDamage", "No damage" },
}

local state: { [string]: boolean } = {}
local buttons: { [string]: TextButton } = {}

local function style(b: TextButton, on: boolean?)
	b.BackgroundColor3 = if on then Color3.fromRGB(46, 160, 67) else Color3.fromRGB(40, 44, 58)
end

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = parent
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10

	local toggle = Instance.new("TextButton")
	toggle.Name = "Open"
	toggle.Position = UDim2.fromOffset(12, 12)
	toggle.Size = UDim2.fromOffset(84, 34)
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 16
	toggle.TextColor3 = Color3.new(1, 1, 1)
	toggle.Text = "Admin"
	style(toggle)
	corner(toggle)
	toggle.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = UDim2.fromOffset(12, 52)
	panel.Size = UDim2.fromOffset(220, 12 + #SWITCHES * 46)
	panel.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	corner(panel)
	panel.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = panel

	for _, s in SWITCHES do
		local name, label = s[1], s[2]
		local b = Instance.new("TextButton")
		b.Name = name
		b.Size = UDim2.new(1, 0, 0, 40)
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 16
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = label .. ": off"
		style(b, false)
		corner(b)
		b.Parent = panel
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer(name, not state[name])
		end)
		buttons[name] = b
	end

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

function AdminPanel.start()
	Remotes.AdminState.OnClientEvent:Connect(function(newState: any)
		if next(buttons) == nil then
			build()
		end
		state = if type(newState) == "table" then newState else {}
		for _, s in SWITCHES do
			local name, label = s[1], s[2]
			local on = state[name] == true
			buttons[name].Text = label .. (if on then ": on" else ": off")
			style(buttons[name], on)
		end
	end)
	Remotes.AdminAction:FireServer("Refresh", true) -- the server answers only if we are an admin
end

return AdminPanel
