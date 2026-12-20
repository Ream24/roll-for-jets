--!strict
-- The Index (task 51): every collectable, one tab per category (Config/Index). Found items show
-- in color with their odds; the rest are black silhouettes named "???", so players see what is
-- still out there. A part counts as found once it is in your inventory (parts are never removed).
--
-- To add a new kind of collectable: give it a Kind in Config/Index and an entry in Sources below
-- that returns its items. The window, tabs, counts and cards need no change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local IndexConfig = require(Config:WaitForChild("Index"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Odds = require(Shared:WaitForChild("Odds"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)

type Snapshot = { Inventory: { [string]: number } }

-- One card. Chance nil = not rolled (a starter); Tag then says why.
export type Item = {
	Id: string,
	Name: string,
	Color: Color3,
	Rainbow: boolean,
	Chance: number?,
	Tag: string?,
	Found: boolean,
	Count: number,
	Preview: string, -- a model name in ReplicatedStorage.PartPreviews
}

local WOOD = Color3.fromHex("#BE8955")

-- Item sources by Kind. Each returns the category's items in display order.
local Sources: { [string]: (IndexConfig.Category, Snapshot) -> { Item } } = {}

Sources.Part = function(category, profile)
	local items: { Item } = {}
	local slot = Slots.ById[category.SlotId :: string]
	if not slot then
		return items
	end
	if IndexConfig.ShowStarters and not slot.NoStarter then
		local id = Parts.WoodenId(slot.Id)
		local part = Parts.ById[id]
		local count = profile.Inventory[id] or 0
		table.insert(items, {
			Id = id,
			Name = part.Name,
			Color = WOOD,
			Rainbow = false,
			Chance = nil,
			Tag = "Starter",
			Found = true,
			Count = count,
			Preview = id,
		})
	end
	for _, tier in Rarities.List do
		local part = Parts.BySlotAndRarity[slot.Id][tier.Id]
		if part then
			local count = profile.Inventory[part.Id] or 0
			table.insert(items, {
				Id = part.Id,
				Name = part.Name,
				Color = tier.Color,
				Rainbow = tier.Rainbow == true,
				Chance = Odds.part(tier.Id),
				Tag = nil,
				Found = count > 0,
				Count = count,
				Preview = part.Id,
			})
		end
	end
	return items
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4D4D")),
	ColorSequenceKeypoint.new(0.2, Color3.fromHex("#FFC24D")),
	ColorSequenceKeypoint.new(0.4, Color3.fromHex("#6BFF6B")),
	ColorSequenceKeypoint.new(0.6, Color3.fromHex("#4DD8FF")),
	ColorSequenceKeypoint.new(0.8, Color3.fromHex("#9B6BFF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#FF4DD2")),
})

local Index = {}

function Index.start()
	local player = Players.LocalPlayer
	local parent = player:WaitForChild("PlayerGui")
	local roll = parent:WaitForChild("RollUI") :: ScreenGui
	local inventory = parent:WaitForChild("InventoryUI") :: ScreenGui
	local ui = View.create(parent, inventory:WaitForChild("Inventory") :: GuiObject)

	local previews: Folder? = nil
	local function preview(name: string): Model?
		previews = previews or ReplicatedStorage:FindFirstChild("PartPreviews") :: Folder?
		local m = previews and previews:FindFirstChild(name)
		return if m and m:IsA("Model") then m else nil
	end

	local profile: Snapshot? = nil
	local selected = IndexConfig.Categories[1]
	local tabs: { [string]: View.Tab } = {}
	local tabIcons: { [string]: boolean } = {}
	local cards: { [string]: View.Card } = {}
	local shown: { [string]: string } = {} -- card id -> "found"/"hidden" preview currently in it
	local spinning: { Model } = {}
	local render: () -> ()

	for order, category in IndexConfig.Categories do
		local tab = View.tab(ui.tabs, category.Id, order, category.Name)
		tabs[category.Id] = tab
		tab.button.Activated:Connect(function()
			selected = category
			ui.grid.CanvasPosition = Vector2.zero
			render()
		end)
	end

	local function paintCard(card: View.Card, item: Item, order: number)
		card.frame.LayoutOrder = order
		card.frame.Visible = true
		-- Unfound cards keep a dimmed tier color, so you can still tell how rare they are.
		local color = if item.Found then item.Color else item.Color:Lerp(Color3.fromHex("#09162B"), 0.45)
		card.edge.Color = color
		card.edgeGradient.Enabled = item.Found and item.Rainbow
		card.edgeGradient.Color = RAINBOW
		card.back.Color = ColorSequence.new(
			Color3.fromHex("#09162B"):Lerp(color, if item.Found then 0.35 else 0.12),
			Color3.fromHex("#09162B")
		)
		card.odds.Text = if item.Chance then Odds.label(item.Chance, IndexConfig.ShortenFrom) else (item.Tag or "")
		card.odds.TextColor3 = item.Color
		card.name.Text = if item.Found then item.Name else "???"
		card.count.Text = if item.Found and item.Count > 1 then "×" .. item.Count else ""
		-- Not found: the same model, drawn as a black silhouette.
		card.viewport.ImageColor3 = if item.Found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		card.viewport.ImageTransparency = if item.Found then 0 else 0.15
		if not shown[item.Id] then
			local model = preview(item.Preview)
			if model then
				table.insert(spinning, View.show(card.viewport, model))
				shown[item.Id] = "yes"
			end
		end
	end

	render = function()
		local data = profile
		if not data then
			ui.found.Text = "Loading…"
			return
		end
		local totalFound, total = 0, 0
		local selectedItems: { Item } = {}
		local selectedFound = 0
		for _, category in IndexConfig.Categories do
			local source = Sources[category.Kind]
			local items = if source then source(category, data) else {}
			local got = 0
			for _, item in items do
				if item.Found then
					got += 1
				end
			end
			totalFound += got
			total += #items
			local tab = tabs[category.Id]
			tab.count.Text = ("%d/%d"):format(got, #items)
			View.selectTab(tab, category == selected)
			if not tabIcons[category.Id] and category.Icon then
				local m = preview(category.Icon)
				if m then
					View.show(tab.viewport, m)
					tabIcons[category.Id] = true
				end
			end
			if category == selected then
				selectedItems, selectedFound = items, got
			end
		end
		if not ui.shade.Visible then
			return
		end
		ui.heading.Text = selected.Name
		ui.found.Text = ("%d / %d found  ·  %d / %d in all"):format(selectedFound, #selectedItems, totalFound, total)
		local keep: { [string]: boolean } = {}
		for order, item in selectedItems do
			local card = cards[item.Id] or View.card(ui.grid, item.Id)
			cards[item.Id] = card
			paintCard(card, item, order)
			keep[item.Id] = true
		end
		for id, card in cards do
			if not keep[id] then
				card.frame.Visible = false
			end
		end
	end

	local function show(visible: boolean)
		ui.open.Visible = not visible
		ui.shade.Visible = visible
		if visible then
			ui.arrange(IndexConfig.Columns)
			render()
		end
	end
	ui.open.Activated:Connect(function()
		show(true)
	end)
	ui.close.Activated:Connect(function()
		show(false)
	end)
	ui.holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if ui.shade.Visible then
			ui.arrange(IndexConfig.Columns)
		end
	end)

	-- Slow turn on the visible previews; rainbow edges drift. Only while open.
	RunService.RenderStepped:Connect(function(dt)
		if not ui.shade.Visible then
			return
		end
		local turn = CFrame.Angles(0, dt * 0.6, 0)
		for i = #spinning, 1, -1 do
			local m = spinning[i]
			if m.Parent == nil then
				table.remove(spinning, i)
			elseif (m.Parent :: GuiObject).Parent and ((m.Parent :: GuiObject).Parent :: GuiObject).Visible then
				m:PivotTo(m:GetPivot() * turn)
			end
		end
		local t = os.clock()
		for _, card in cards do
			if card.edgeGradient.Enabled then
				card.edgeGradient.Rotation = (t * 90) % 360
			end
		end
	end)

	-- Hidden during runs, like the Inventory.
	local function followFlight()
		ui.gui.Enabled = roll.Enabled
		if not roll.Enabled then
			show(false)
		end
	end
	roll:GetPropertyChangedSignal("Enabled"):Connect(followFlight)
	followFlight()

	-- Previews arrive from the server a few at a time; fill in any card still waiting.
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("PartPreviews", math.huge) :: Folder
		previews = folder
		folder.ChildAdded:Connect(function()
			if ui.shade.Visible then
				render()
			end
		end)
	end)

	updated.OnClientEvent:Connect(function(snapshot: Snapshot)
		profile = snapshot
		render()
	end)
	updated:FireServer()
end

return Index
