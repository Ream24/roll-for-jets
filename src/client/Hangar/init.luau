--!strict
-- Hangar, client side (phase 2, tasks 19-21):
--   * rolled parts float and turn over your roll pad (models tagged "Levitate")
--   * only your own hangar's prompts show
--   * the fit picker at the build bay: your parts for one slot, or empty it
--   * short notices from the server ("Fit a Hull before you fly")

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local Parts = require(Config:WaitForChild("Parts")) :: any
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer
local Hangar = {}

local profile: any = nil
local gui: ScreenGui
local notice: TextLabel
local picker: Frame

local NAVY = Color3.fromRGB(14, 22, 44)
local ORANGE = Color3.fromRGB(255, 138, 28)

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function label(parent: Instance, text: string, size: UDim2, color: Color3?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or Color3.fromRGB(235, 240, 255)
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	t.Parent = parent
	return t
end

-- Notices -------------------------------------------------------------------------------
local noticeToken = 0
local function showNotice(text: string)
	noticeToken += 1
	local mine = noticeToken
	notice.Text = text
	notice.Visible = true
	task.delay(3.5, function()
		if noticeToken == mine then
			notice.Visible = false
		end
	end)
end

-- Fit picker ----------------------------------------------------------------------------
local function closePicker()
	picker.Visible = false
end

local currentSlot: string? = nil
local tabs: { [string]: TextButton } = {}

local function openPicker(slotId: string)
	currentSlot = slotId
	for id, tab in tabs do
		local has = profile ~= nil and profile.Equipped[id] ~= nil and profile.Equipped[id] ~= Build.Empty
		tab.BackgroundColor3 = if id == slotId then ORANGE else Color3.fromRGB(40, 52, 86)
		tab.Text = (if has then "✓ " else "+ ") .. (Slots.ById[id] and Slots.ById[id].Name or id)
	end
	local list = picker:FindFirstChild("List") :: ScrollingFrame
	for _, c in list:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local slot = Slots.ById[slotId]
	local title = picker:FindFirstChild("Title") :: TextLabel
	title.Text = "Fit " .. (slot and slot.Name or slotId)
	local fitted = profile and profile.Equipped[slotId]
	-- Owned parts for this slot, rarest first
	local owned = {}
	for id, count in (profile and profile.Inventory or {}) :: { [string]: number } do
		local p = Parts.ById[id]
		if p and p.SlotId == slotId and count > 0 then
			table.insert(owned, p)
		end
	end
	table.sort(owned, function(a, b)
		local ra = a.RarityId and Rarities.ById[a.RarityId].Order or 0
		local rb = b.RarityId and Rarities.ById[b.RarityId].Order or 0
		return ra > rb
	end)
	for i, p in owned do
		local b = Instance.new("TextButton")
		b.Name = p.Id
		b.Size = UDim2.new(1, -8, 0, 52)
		b.LayoutOrder = i
		b.AutoButtonColor = true
		b.BackgroundColor3 = if p.RarityId then Rarities.ById[p.RarityId].Color else Color3.fromRGB(150, 104, 62)
		b.Text = ""
		corner(b, 10)
		local name = label(b, p.Name .. (if p.Id == fitted then "  ✓" else ""), UDim2.new(0.72, 0, 0.8, 0))
		name.Position = UDim2.fromScale(0.04, 0.1)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = NAVY
		stroke.Parent = name
		local value = label(b, "+" .. tostring(p.Value), UDim2.new(0.2, 0, 0.7, 0), NAVY)
		value.Position = UDim2.fromScale(0.77, 0.15)
		b.Parent = list
		b.Activated:Connect(function()
			Remotes.RequestFit:FireServer(slotId, p.Id)
		end)
	end
	local emptyNote = picker:FindFirstChild("Empty") :: TextLabel
	emptyNote.Visible = #owned == 0
	local remove = picker:FindFirstChild("Remove") :: TextButton
	remove.Visible = fitted ~= nil and fitted ~= Build.Empty
	remove:SetAttribute("SlotId", slotId)
	picker.Visible = true
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "HangarUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = player:WaitForChild("PlayerGui")

	notice = label(gui, "", UDim2.new(0, 520, 0, 44))
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.Position = UDim2.new(0.5, 0, 0, 70)
	notice.BackgroundTransparency = 0.1
	notice.BackgroundColor3 = NAVY
	notice.TextColor3 = ORANGE
	notice.Visible = false
	corner(notice, 12)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = notice
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(520, 44)
	cap.Parent = notice

	picker = Instance.new("Frame")
	picker.Name = "FitPicker"
	picker.Size = UDim2.new(0, 440, 0, 470)
	picker.AnchorPoint = Vector2.new(1, 0.5)
	picker.Position = UDim2.new(1, -24, 0.5, 0)
	picker.BackgroundColor3 = NAVY
	picker.BackgroundTransparency = 0.05
	picker.Visible = false
	picker.Parent = gui
	corner(picker, 16)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = ORANGE
	stroke.Parent = picker
	local fit = Instance.new("UISizeConstraint")
	fit.MaxSize = Vector2.new(440, 470)
	fit.Parent = picker
	local title = label(picker, "Fit", UDim2.new(1, -70, 0, 40), ORANGE)
	title.Name = "Title"
	title.Position = UDim2.fromOffset(16, 12)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(44, 44)
	close.Position = UDim2.new(1, -54, 0, 10)
	close.BackgroundColor3 = Color3.fromRGB(40, 52, 86)
	close.Text = "X"
	close.TextScaled = true
	close.TextColor3 = Color3.fromRGB(235, 240, 255)
	close.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	close.Parent = picker
	corner(close, 10)
	close.Activated:Connect(closePicker)
	-- One tab per slot of the airframe: ✓ fitted, + still empty
	local tabRow = Instance.new("Frame")
	tabRow.Name = "Tabs"
	tabRow.Size = UDim2.new(1, -24, 0, 34)
	tabRow.Position = UDim2.fromOffset(12, 60)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = picker
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabRow
	local frameSlots = Build.Airframes[Build.DefaultAirframe].Slots
	for i, slotId in frameSlots do
		local tab = Instance.new("TextButton")
		tab.Name = slotId
		tab.LayoutOrder = i
		tab.Size = UDim2.new(1 / #frameSlots, -6, 1, 0)
		tab.BackgroundColor3 = Color3.fromRGB(40, 52, 86)
		tab.TextScaled = true
		tab.TextColor3 = Color3.fromRGB(235, 240, 255)
		tab.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		tab.Text = slotId
		tab.Parent = tabRow
		corner(tab, 8)
		local tp = Instance.new("UIPadding")
		tp.PaddingTop = UDim.new(0, 6)
		tp.PaddingBottom = UDim.new(0, 6)
		tp.Parent = tab
		tab.Activated:Connect(function()
			openPicker(slotId)
		end)
		tabs[slotId] = tab
	end
	local empty = label(picker, "No parts for this slot yet.\nPull the lever to roll one!", UDim2.new(1, -60, 0, 60))
	empty.Name = "Empty"
	empty.Position = UDim2.fromOffset(30, 150)
	empty.TextColor3 = Color3.fromRGB(160, 175, 210)
	empty.Visible = false
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Size = UDim2.new(1, -24, 1, -170)
	list.Position = UDim2.fromOffset(12, 102)
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = picker
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local remove = Instance.new("TextButton")
	remove.Name = "Remove"
	remove.Size = UDim2.new(1, -24, 0, 48)
	remove.Position = UDim2.new(0, 12, 1, -60)
	remove.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
	remove.Text = "Remove part"
	remove.TextScaled = true
	remove.TextColor3 = Color3.fromRGB(255, 255, 255)
	remove.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	remove.Parent = picker
	corner(remove, 10)
	remove.Activated:Connect(function()
		local slotId = remove:GetAttribute("SlotId")
		if type(slotId) == "string" then
			Remotes.RequestFit:FireServer(slotId, Build.Empty)
		end
	end)
end

-- Prompts: only your own hangar's show ---------------------------------------------------
local function ownerOf(prompt: ProximityPrompt): number?
	local node: Instance? = prompt
	while node and node ~= workspace do
		local owner = node:GetAttribute("OwnerUserId")
		if owner ~= nil then
			return owner :: number
		end
		node = node.Parent
	end
	return nil
end

function Hangar.start()
	buildGui()

	local profileRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
	profileRemote.OnClientEvent:Connect(function(snapshot: any)
		profile = snapshot
		if picker.Visible and currentSlot then
			openPicker(currentSlot) -- keep the panel live while you build
		end
	end)
	profileRemote:FireServer()

	task.spawn(function()
		local root = workspace:WaitForChild("Hangars")
		local function refresh()
			for _, d in root:GetDescendants() do
				if d:IsA("ProximityPrompt") then
					d.Enabled = ownerOf(d) == player.UserId
				end
			end
		end
		for _, h in root:GetChildren() do
			h:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
		end
		root.DescendantAdded:Connect(function(d)
			if d:IsA("ProximityPrompt") then
				d.Enabled = ownerOf(d) == player.UserId
			end
		end)
		refresh()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local station = prompt:GetAttribute("Station")
		if station == "Shop" then
			showNotice("The shop opens soon")
		elseif station == "Upgrades" then
			local ui = script.Parent:FindFirstChild("UI")
			local panel = ui and ui:FindFirstChild("Upgrades")
			if panel then
				(require(panel) :: any).open()
			else
				showNotice("Upgrades arrive with the next update")
			end
		end
	end)

	Remotes.HangarEvent.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" then
			return
		end
		if msg.Type == "Notice" and type(msg.Text) == "string" then
			showNotice(msg.Text)
		elseif msg.Type == "OpenFit" and type(msg.SlotId) == "string" then
			openPicker(msg.SlotId)
		end
	end)

	-- Floating parts over the roll pad
	local start = os.clock()
	RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		for _, model in CollectionService:GetTagged("Levitate") do
			if model:IsA("Model") and model:IsDescendantOf(workspace) then
				local base = model:GetAttribute("BaseCFrame")
				if typeof(base) == "CFrame" then
					model:PivotTo(base * CFrame.new(0, math.sin(t * 2) * 0.6, 0) * CFrame.Angles(0, t * 1.2, 0))
				end
			end
		end
	end)
end

return Hangar
