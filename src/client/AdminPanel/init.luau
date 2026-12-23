--!strict
-- Admin panel (client side, task 55). Shown only when the server says you're an admin
-- (AdminState). The "Admin" button at the top left opens a window with tabs:
--   Player:  walk speed
--   Flight:  infinite fuel, no damage
--   Economy: infinite resources, give coins / gems / sapphires, max or reset the skill tree
--   Planes:  equip a whole plane of one tier, any single part, or get one of every part
--   Rolls:   force every roll to one rarity
--   Music:   the background music for everyone in the server
-- The server checks every action (src/server/Admin), so this panel grants nothing by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Admins = require(Config:WaitForChild("Admins"))
local Music = require(Config:WaitForChild("Music"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local ProfileUpdated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent

local player = Players.LocalPlayer

local AdminPanel = {}

local BG = Color3.fromRGB(16, 20, 32)
local CARD = Color3.fromRGB(28, 34, 52)
local CARD_HOVER = Color3.fromRGB(38, 46, 70)
local ACCENT = Color3.fromRGB(255, 170, 40)
local ON = Color3.fromRGB(56, 200, 96)
local TEXT = Color3.fromRGB(235, 240, 250)
local MUTED = Color3.fromRGB(150, 160, 185)

local WIDTH, HEIGHT = 560, 520

type Tier = { Id: string, Name: string, Color: Color3 }
local TIERS: { Tier } = { { Id = "Wooden", Name = "Wooden", Color = Color3.fromRGB(150, 105, 60) } }
for _, r in Rarities.List do
	table.insert(TIERS, { Id = r.Id, Name = r.Name, Color = r.Color })
end

-- Live UI pieces the state updates.
local state: { [string]: any } = {}
local switches: { [string]: (boolean) -> () } = {}
local speedButtons: { [number]: TextButton } = {}
local rarityButtons: { [string]: TextButton } = {}
local partButtons: { [string]: TextButton } = {} -- by part id
local equipped: { [string]: string } = {} -- slot id -> part id
local status: TextLabel? = nil
local built = false

-- 100000 -> "100,000"
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = thickness
	s.Parent = parent
	return s
end

local function text(parent: Instance, value: string, size: number, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font or Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = TEXT
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = value
	l.Parent = parent
	return l
end

local function say(message: string)
	if status then
		status.Text = message
		status.TextTransparency = 0
	end
end

local function button(parent: Instance, label: string, size: UDim2, color: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = TEXT
	b.Text = label
	b.AutoButtonColor = false
	b.BackgroundColor3 = color or CARD
	corner(b, 6)
	b.Parent = parent
	-- Hover lightens; leaving restores, unless the state changed the color meanwhile.
	local base, lit = b.BackgroundColor3, b.BackgroundColor3
	b.MouseEnter:Connect(function()
		base = b.BackgroundColor3
		lit = base:Lerp(Color3.new(1, 1, 1), 0.12)
		b.BackgroundColor3 = lit
	end)
	b.MouseLeave:Connect(function()
		if b.BackgroundColor3 == lit then
			b.BackgroundColor3 = base
		end
	end)
	return b
end

local function list(parent: Instance, padding: number, horizontal: boolean?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	if horizontal then
		l.FillDirection = Enum.FillDirection.Horizontal
		l.VerticalAlignment = Enum.VerticalAlignment.Center
	end
	l.Parent = parent
	return l
end

-- A titled card that stacks its children.
local function section(page: Instance, title: string, subtitle: string?): Frame
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -8, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = CARD
	corner(card, 10)
	card.Parent = page
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = card
	list(card, 8)
	local head = text(card, title, 16, Enum.Font.FredokaOne)
	head.Size = UDim2.new(1, 0, 0, 20)
	head.TextColor3 = ACCENT
	head.LayoutOrder = -2
	if subtitle then
		local sub = text(card, subtitle, 12, Enum.Font.Gotham)
		sub.Size = UDim2.new(1, 0, 0, 0)
		sub.AutomaticSize = Enum.AutomaticSize.Y
		sub.TextWrapped = true
		sub.TextColor3 = MUTED
		sub.LayoutOrder = -1
	end
	return card
end

-- A row of buttons that wraps.
local function flow(parent: Instance, cell: Vector2): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.BackgroundTransparency = 1
	f.Parent = parent
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	g.CellPadding = UDim2.fromOffset(6, 6)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	return f
end

-- An on/off switch with a sliding knob; the server's state decides what it shows.
local function switch(parent: Instance, flag: string, label: string, detail: string)
	local row = Instance.new("TextButton")
	row.Text = ""
	row.AutoButtonColor = false
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = BG
	corner(row, 8)
	row.Parent = parent
	local name = text(row, label, 15)
	name.Position = UDim2.fromOffset(12, 5)
	name.Size = UDim2.new(1, -90, 0, 18)
	local sub = text(row, detail, 11, Enum.Font.Gotham)
	sub.TextColor3 = MUTED
	sub.Position = UDim2.fromOffset(12, 24)
	sub.Size = UDim2.new(1, -90, 0, 14)
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -12, 0.5, 0)
	track.Size = UDim2.fromOffset(52, 26)
	track.BackgroundColor3 = Color3.fromRGB(70, 76, 96)
	corner(track, 13)
	track.Parent = row
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(20, 20)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(knob, 10)
	knob.Parent = track
	switches[flag] = function(on: boolean)
		local info = TweenInfo.new(0.15)
		TweenService:Create(track, info, { BackgroundColor3 = if on then ON else Color3.fromRGB(70, 76, 96) }):Play()
		TweenService
			:Create(knob, info, { Position = if on then UDim2.new(1, -23, 0.5, 0) else UDim2.new(0, 3, 0.5, 0) })
			:Play()
	end
	row.Activated:Connect(function()
		local on = state[flag] ~= true
		Remotes.AdminAction:FireServer(flag, on)
		say(label .. (if on then " on" else " off"))
	end)
end

local function partText(part: Parts.Part): string
	local slot = Slots.ById[part.SlotId]
	return ("%s %s · %s · %s +%d"):format(
		part.RarityId or "Wooden",
		slot.Name,
		part.Name,
		slot.Stat,
		math.round(part.Value)
	)
end

local function refreshEquipped()
	for id, b in partButtons do
		local part = Parts.ById[id]
		local s = b:FindFirstChildOfClass("UIStroke")
		if s and part then
			s.Enabled = equipped[part.SlotId] == id
		end
	end
end

local function refresh()
	for flag, set in switches do
		set(state[flag] == true)
	end
	for speed, b in speedButtons do
		local on = state.WalkSpeed == speed
		b.BackgroundColor3 = if on then ACCENT else BG
		b.TextColor3 = if on then BG else TEXT
	end
	for id, b in rarityButtons do
		local s = b:FindFirstChildOfClass("UIStroke")
		if s then
			s.Enabled = state.ForceRarity == id
		end
	end
end

-- Pages ------------------------------------------------------------------------------------

local function playerPage(page: Frame)
	local walk = section(
		page,
		"Walk speed",
		("How fast you walk around the hangars. %d is normal."):format(Admins.NormalWalkSpeed)
	)
	local row = flow(walk, Vector2.new(88, 34))
	for i, speed in Admins.WalkSpeeds do
		local b = button(
			row,
			if speed == Admins.NormalWalkSpeed then speed .. " normal" else tostring(speed),
			UDim2.new(),
			BG
		)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("WalkSpeed", speed)
			say("Walk speed " .. speed)
		end)
		speedButtons[speed] = b
	end
end

local function flightPage(page: Frame)
	local card = section(page, "Flight")
	switch(card, "InfiniteFuel", "Infinite fuel", "Fuel never runs out. These runs never set a best distance.")
	switch(card, "NoDamage", "No damage", "Enemies can't hurt you. Crashing into scenery still ends the run.")
end

local function economyPage(page: Frame)
	local card = section(page, "Resources")
	switch(
		card,
		"InfiniteResources",
		"Infinite resources",
		"Buying costs nothing: skill tree nodes and anything bought with coins."
	)
	local give = section(page, "Give", "Added to your saved balance.")
	local row = flow(give, Vector2.new(160, 36))
	local labels = {
		{ "Coins", ("+%s coins"):format(commas(Admins.Give.Coins)) },
		{ "Gems", ("+%s gems"):format(commas(Admins.Give.Gems)) },
		{ "Sapphires", ("+%s sapphires"):format(commas(Admins.Give.Sapphires)) },
	}
	for i, entry in labels do
		local b = button(row, entry[2], UDim2.new(), BG)
		b.LayoutOrder = i
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("Give", entry[1])
			say("Gave " .. string.sub(entry[2], 2))
		end)
	end
	local tree = section(page, "Skill tree")
	local trow = flow(tree, Vector2.new(160, 36))
	local max = button(trow, "Max every node", UDim2.new(), ON)
	max.LayoutOrder = 1
	max.Activated:Connect(function()
		Remotes.AdminAction:FireServer("Skills", "Max")
		say("Skill tree maxed")
	end)
	local reset = button(trow, "Reset tree", UDim2.new(), Color3.fromRGB(170, 50, 60))
	reset.LayoutOrder = 2
	reset.Activated:Connect(function()
		Remotes.AdminAction:FireServer("Skills", "Reset")
		say("Skill tree reset (no refund)")
	end)
end

local function planesPage(page: Frame)
	local whole = section(page, "Whole plane", "Equips every slot at one tier. Shows on your next flight.")
	local row = flow(whole, Vector2.new(98, 30))
	for i, tier in TIERS do
		local b = button(row, tier.Name, UDim2.new(), tier.Color)
		b.LayoutOrder = i
		b.TextSize = 12
		b.TextStrokeTransparency = 0.4
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("EquipSet", tier.Id)
			say(tier.Name .. " plane equipped")
		end)
	end

	local single =
		section(page, "Single parts", "Hover to see the part, click to equip. The outline marks what's fitted.")
	for _, slot in Slots.List do
		local r = Instance.new("Frame")
		r.Name = "Row_" .. slot.Id
		r.Size = UDim2.new(1, 0, 0, 26)
		r.BackgroundTransparency = 1
		r.Parent = single
		list(r, 3, true)
		local name = text(r, slot.Name, 12)
		name.Size = UDim2.fromOffset(70, 26)
		name.LayoutOrder = 0
		for i, tier in TIERS do
			local id = slot.Id .. "_" .. tier.Id
			local part = Parts.ById[id]
			if not part then
				continue
			end
			local b = button(r, string.sub(tier.Name, 1, 1), UDim2.fromOffset(29, 26), tier.Color)
			b.Name = id
			b.LayoutOrder = i
			b.TextSize = 12
			b.TextStrokeTransparency = 0.4
			local s = stroke(b, Color3.new(1, 1, 1), 2)
			s.Enabled = false
			b.MouseEnter:Connect(function()
				say(partText(part))
			end)
			b.Activated:Connect(function()
				Remotes.AdminAction:FireServer("EquipPart", id)
				say("Equipped " .. part.Name)
			end)
			partButtons[id] = b
		end
	end

	local all = section(page, "Collection")
	local giveAll = button(all, "Give one of every part", UDim2.new(1, 0, 0, 36), BG)
	giveAll.Activated:Connect(function()
		Remotes.AdminAction:FireServer("GiveAll", "all")
		say("Gave one of every part")
	end)
end

local function rollsPage(page: Frame)
	local card =
		section(page, "Force rarity", "Every roll lands on this tier until you pick Off. Useful to see each roll show.")
	local row = flow(card, Vector2.new(98, 30))
	local off = button(row, "Off", UDim2.new(), BG)
	off.LayoutOrder = 0
	local offStroke = stroke(off, ACCENT, 2)
	offStroke.Enabled = false
	rarityButtons.None = off
	off.Activated:Connect(function()
		Remotes.AdminAction:FireServer("ForceRarity", "None")
		say("Rolls are random again")
	end)
	for i, r in Rarities.List do
		local b = button(row, r.Name, UDim2.new(), r.Color)
		b.LayoutOrder = i
		b.TextSize = 12
		b.TextStrokeTransparency = 0.4
		local s = stroke(b, Color3.new(1, 1, 1), 3)
		s.Enabled = false
		rarityButtons[r.Id] = b
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("ForceRarity", r.Id)
			say("Every roll is " .. r.Name)
		end)
	end
end

local function musicPage(page: Frame)
	local card = section(page, "Background music", "Everyone in this server hears your pick.")
	local buttons: { [string]: TextButton } = {}
	local function show()
		local current = workspace:GetAttribute("Music")
		for id, b in buttons do
			b.BackgroundColor3 = if id == current then ACCENT else BG
			b.TextColor3 = if id == current then BG else TEXT
		end
	end
	local function add(id: string, label: string, done: string)
		local b = button(card, label, UDim2.new(1, 0, 0, 38), BG)
		b.Name = id
		buttons[id] = b
		b.Activated:Connect(function()
			Remotes.AdminAction:FireServer("Music", id)
			say(done)
		end)
	end
	for _, track in Music.Tracks do
		add(track.Id, ("%s  ·  %s"):format(track.Name, track.Mood), "Now playing " .. track.Name)
	end
	add("Off", "Off", "Music off")
	workspace:GetAttributeChangedSignal("Music"):Connect(show)
	show()
end

local TABS = {
	{ "Player", playerPage },
	{ "Flight", flightPage },
	{ "Economy", economyPage },
	{ "Planes", planesPage },
	{ "Rolls", rollsPage },
	{ "Music", musicPage },
}

local function build()
	built = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10

	local open = button(gui, "ADMIN", UDim2.fromOffset(84, 32), BG)
	open.Name = "Open"
	open.Position = UDim2.fromOffset(12, 12)
	open.Font = Enum.Font.FredokaOne
	open.TextSize = 16
	open.TextColor3 = ACCENT
	stroke(open, ACCENT, 1.5)

	local window = Instance.new("Frame")
	window.Name = "Panel"
	window.Position = UDim2.fromOffset(12, 52)
	window.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	window.BackgroundColor3 = BG
	window.Visible = false
	window.Active = true
	corner(window, 12)
	stroke(window, Color3.fromRGB(60, 70, 100), 1.5)
	window.Parent = gui
	local fit = Instance.new("UISizeConstraint")
	fit.MaxSize = Vector2.new(WIDTH, HEIGHT)
	fit.Parent = window
	-- Smaller screens: never taller than the screen.
	local function size()
		local cam = workspace.CurrentCamera
		local h = if cam then cam.ViewportSize.Y - 80 else HEIGHT
		local w = if cam then cam.ViewportSize.X - 24 else WIDTH
		window.Size = UDim2.fromOffset(math.min(WIDTH, w), math.clamp(h, 240, HEIGHT))
	end
	size()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(size)
	end

	-- Header.
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 46)
	header.BackgroundColor3 = Color3.fromRGB(24, 30, 48)
	corner(header, 12)
	header.Parent = window
	local title = text(header, "ADMIN PANEL", 20, Enum.Font.FredokaOne)
	title.TextColor3 = ACCENT
	title.Position = UDim2.fromOffset(16, 0)
	title.Size = UDim2.new(1, -60, 1, 0)
	local close = button(header, "X", UDim2.fromOffset(32, 32), Color3.fromRGB(170, 50, 60))
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -8, 0.5, 0)
	close.Font = Enum.Font.FredokaOne
	close.TextSize = 18

	-- Tabs.
	local tabs = Instance.new("Frame")
	tabs.Position = UDim2.fromOffset(10, 54)
	tabs.Size = UDim2.new(1, -20, 0, 32)
	tabs.BackgroundTransparency = 1
	tabs.Parent = window
	list(tabs, 6, true)

	local pages: { [string]: ScrollingFrame } = {}
	local tabButtons: { [string]: TextButton } = {}
	local function select(name: string)
		for n, p in pages do
			p.Visible = n == name
			local b = tabButtons[n]
			b.BackgroundColor3 = if n == name then ACCENT else CARD
			b.TextColor3 = if n == name then BG else TEXT
		end
	end
	for i, tab in TABS do
		local name, fill = tab[1], tab[2]
		local b = button(tabs, name, UDim2.new(1 / #TABS, -6, 0, 32))
		b.LayoutOrder = i
		b.Font = Enum.Font.FredokaOne
		b.TextSize = 15
		tabButtons[name] = b
		local page = Instance.new("ScrollingFrame")
		page.Name = name
		page.Position = UDim2.fromOffset(10, 94)
		page.Size = UDim2.new(1, -20, 1, -128)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 5
		page.ScrollBarImageColor3 = ACCENT
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.CanvasSize = UDim2.new()
		page.Visible = false
		page.Parent = window
		list(page, 10)
		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = page
		fill(page)
		pages[name] = page
		b.Activated:Connect(function()
			select(name)
		end)
	end
	select("Player")

	-- Status line: hover info and confirmations.
	local s = text(window, "Pick a tab. Changes to your plane show on your next flight.", 12, Enum.Font.Gotham)
	s.Name = "Status"
	s.TextColor3 = MUTED
	s.AnchorPoint = Vector2.new(0, 1)
	s.Position = UDim2.new(0, 16, 1, -8)
	s.Size = UDim2.new(1, -32, 0, 20)
	s.TextTruncate = Enum.TextTruncate.AtEnd
	status = s

	open.Activated:Connect(function()
		window.Visible = not window.Visible
	end)
	close.Activated:Connect(function()
		window.Visible = false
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
		if not built then
			build()
		end
		state = if type(newState) == "table" then newState else {}
		refresh()
	end)
	Remotes.AdminAction:FireServer("Refresh", true) -- the server answers only if we are an admin
end

return AdminPanel
