--!strict
-- Admin panel (client side). Shown only when the server says you're an admin (AdminState).
-- An "Admin" button at the top left opens the panel:
--   switches (infinite fuel, no damage),
--   "Whole plane": equip every slot at one tier (Wooden, Common ... Mythic),
--   "Parts": pick any single part per slot,
--   "Give all parts": one of every part into your inventory.
-- The server checks every action, so this panel grants nothing by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ProfileUpdated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent

local player = Players.LocalPlayer

local AdminPanel = {}

-- Switches shown in the panel: { flag name, label }.
local SWITCHES = {
	{ "InfiniteFuel", "Infinite fuel" },
	{ "NoDamage", "No damage" },
}

-- Tiers in order, with their button color and letter.
type Tier = { Id: string, Letter: string, Color: Color3 }
local TIERS: { Tier } = { { Id = "Wooden", Letter = "W", Color = Color3.fromRGB(150, 105, 60) } }
for _, r in Rarities.List do
	table.insert(TIERS, { Id = r.Id, Letter = string.sub(r.Name, 1, 1), Color = r.Color })
end

local WIDTH = 380
local DARK = Color3.fromRGB(40, 44, 58)

local state: { [string]: boolean } = {}
local buttons: { [string]: TextButton } = {}
local partButtons: { [string]: TextButton } = {} -- by part id
local equipped: { [string]: string } = {} -- slot id -> part id
local hint: TextLabel? = nil

local function style(b: TextButton, on: boolean?)
	b.BackgroundColor3 = if on then Color3.fromRGB(46, 160, 67) else DARK
end

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
end

local function button(parent: Instance, text: string, size: UDim2, color: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.6
	b.Text = text
	b.BackgroundColor3 = color or DARK
	b.AutoButtonColor = true
	corner(b, 6)
	b.Parent = parent
	return b
end

local function label(parent: Instance, text: string, height: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, height)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 14
	l.TextColor3 = Color3.fromRGB(200, 205, 220)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text
	l.Parent = parent
	return l
end

local function row(parent: Instance, height: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, height)
	f.BackgroundTransparency = 1
	f.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 4)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = f
	return f
end

local function partText(part: Parts.Part): string
	local slot = Slots.ById[part.SlotId]
	return ("%s · %s %s · %s +%d"):format(
		part.RarityId or "Wooden",
		slot.Name,
		part.Name,
		slot.Stat,
		math.round(part.Value)
	)
end

local function showHint(text: string)
	if hint then
		hint.Text = text
	end
end

-- Outlines the equipped part in each slot row.
local function refreshEquipped()
	for id, b in partButtons do
		local part = Parts.ById[id]
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke and part then
			stroke.Enabled = equipped[part.SlotId] == id
		end
	end
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10

	local toggle = button(gui, "Admin", UDim2.fromOffset(84, 34))
	toggle.Name = "Open"
	toggle.Position = UDim2.fromOffset(12, 12)
	toggle.TextSize = 16

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = UDim2.fromOffset(12, 52)
	panel.Size = UDim2.fromOffset(WIDTH, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	corner(panel)
	panel.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = panel

	local order = 0
	local function nextOrder(g: GuiObject)
		order += 1
		g.LayoutOrder = order
	end

	-- Switches.
	for _, s in SWITCHES do
		local name, text = s[1], s[2]
		local b = button(panel, text .. ": off", UDim2.new(1, 0, 0, 36))
		b.Name = name
		b.Font = Enum.Font.GothamMedium
		style(b, false)
		nextOrder(b)
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer(name, not state[name])
		end)
		buttons[name] = b
	end

	-- Whole plane: one tier in every slot.
	nextOrder(label(panel, "Whole plane", 18))
	local sets = row(panel, 34)
	nextOrder(sets)
	local setWidth = math.floor((WIDTH - 16 - 4 * (#TIERS - 1)) / #TIERS)
	for i, tier in TIERS do
		local b = button(sets, tier.Letter, UDim2.fromOffset(setWidth, 34), tier.Color)
		b.Name = "Set_" .. tier.Id
		b.LayoutOrder = i
		b.MouseEnter:Connect(function()
			showHint(tier.Id .. " plane: every slot " .. tier.Id)
		end)
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("EquipSet", tier.Id)
		end)
	end

	-- Parts: one row per slot, one button per tier.
	nextOrder(label(panel, "Parts", 18))
	local nameWidth = 74
	local partWidth = math.floor((WIDTH - 16 - nameWidth - 4 * #TIERS) / #TIERS)
	for _, slot in Slots.List do
		local r = row(panel, 30)
		r.Name = "Row_" .. slot.Id
		nextOrder(r)
		local name = label(r, slot.Name, 30)
		name.Size = UDim2.fromOffset(nameWidth, 30)
		name.LayoutOrder = 0
		for i, tier in TIERS do
			local id = slot.Id .. "_" .. tier.Id
			local part = Parts.ById[id]
			if not part then
				continue
			end
			local b = button(r, tier.Letter, UDim2.fromOffset(partWidth, 30), tier.Color)
			b.Name = id
			b.LayoutOrder = i
			b.TextSize = 13
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Color = Color3.new(1, 1, 1)
			stroke.Thickness = 3
			stroke.Enabled = false
			stroke.Parent = b
			b.MouseEnter:Connect(function()
				showHint(partText(part))
			end)
			b.Activated:Connect(function()
				Remotes.AdminAction:FireServer("EquipPart", id)
			end)
			partButtons[id] = b
		end
	end

	local giveAll = button(panel, "Give all parts", UDim2.new(1, 0, 0, 34))
	giveAll.Name = "GiveAll"
	nextOrder(giveAll)
	giveAll.Activated:Connect(function()
		Remotes.AdminAction:FireServer("GiveAll", "all")
		showHint("Gave one of every part")
	end)

	local h = label(panel, "Hover a part to see it. Changes show on your next flight.", 32)
	h.Name = "Hint"
	h.Font = Enum.Font.Gotham
	h.TextSize = 13
	h.TextWrapped = true
	nextOrder(h)
	hint = h

	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	refreshEquipped()
end

function AdminPanel.start()
	-- Track what's equipped (snapshots arrive on join and after every change).
	ProfileUpdated.OnClientEvent:Connect(function(profile: any)
		if type(profile) == "table" and type(profile.Equipped) == "table" then
			equipped = profile.Equipped
			refreshEquipped()
		end
	end)
	Remotes.AdminState.OnClientEvent:Connect(function(newState: any)
		if next(buttons) == nil then
			build()
		end
		state = if type(newState) == "table" then newState else {}
		for _, s in SWITCHES do
			local name, text = s[1], s[2]
			local on = state[name] == true
			buttons[name].Text = text .. (if on then ": on" else ": off")
			style(buttons[name], on)
		end
	end)
	Remotes.AdminAction:FireServer("Refresh", true) -- the server answers only if we are an admin
end

return AdminPanel
