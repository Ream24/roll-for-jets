--!strict
-- The Index (task 51): every collectable, one tab per category (Config/Index). Found items show
-- in color with their odds; the rest are black silhouettes named "???", so players see what is
-- still out there. Hovering (or tapping) any card, found or not, shows its name, rarity and
-- stats. A part counts as found once it is in your inventory (parts are never removed).
--
-- The Planes tab shows every tier's whole plane, how many of its parts you own, and a reward for
-- completing it (shared/PlaneSets; the server checks and pays the claim).
--
-- To add a new kind of collectable: give it a Kind in Config/Index and an entry in Sources below
-- that returns its items. The window, tabs, counts, cards and tooltip need no change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local IndexConfig = require(Config:WaitForChild("Index"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local Odds = require(Shared:WaitForChild("Odds"))
local PlaneSets = require(Shared:WaitForChild("PlaneSets"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)

type Snapshot = { Inventory: { [string]: number }, Planes: { [string]: boolean }?, Supports: { [string]: number }? }

-- One card. Chance nil = not rolled; Tag (top right) then says what it is instead.
export type Item = {
	Id: string,
	Name: string,
	RarityName: string,
	Color: Color3,
	Rainbow: boolean,
	Chance: number?,
	Tag: string?,
	Found: boolean, -- drawn in color (else a black "???" silhouette)
	Count: number,
	Preview: string, -- a model name in ReplicatedStorage.PartPreviews
	Details: { string }, -- tooltip lines (RichText)
	Done: boolean?, -- counts toward the tab's found total (defaults to Found)
	Progress: { got: number, total: number }?, -- Planes: parts owned of the set
	Claim: string?, -- Planes: "ready" or "claimed"
	RarityId: string?,
	Section: string?, -- title of the block it sits in within its tab (nil = the tab has no blocks)
}

local WOOD = Color3.fromHex("#BE8955")
local GOOD = "#7DFF8A"
local BAD = "#FF8A8A"

local function commas(n: number): string
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

local function rewardText(rarityId: string): string
	local r = PlaneSets.reward(rarityId)
	local text = commas(r.Coins) .. " coins"
	if r.Luck > 0 then
		text ..= (" + %d%% luck"):format(math.round(r.Luck * 100))
	end
	return text
end

-- Item sources by Kind. Each returns the category's items in display order.
local Sources: { [string]: (IndexConfig.Category, Snapshot) -> { Item } } = {}

Sources.Part = function(category, profile)
	local items: { Item } = {}
	local slot = Slots.ById[category.SlotId :: string]
	if not slot then
		return items
	end
	local function add(part: Parts.Part, tier: Rarities.Rarity?)
		local count = profile.Inventory[part.Id] or 0
		local chance = if tier then Odds.part(tier.Id) else nil
		local details = {
			('%s <font color="#FFFFFF">%d</font>'):format(slot.Stat, part.Value),
			("Slot: %s"):format(slot.Name),
		}
		if chance then
			table.insert(details, ("Odds: %s"):format(Odds.label(chance)))
		end
		table.insert(
			details,
			if count > 0
				then ('<font color="%s">Owned ×%d</font>'):format(GOOD, count)
				else ('<font color="%s">Not found yet</font>'):format(BAD)
		)
		table.insert(items, {
			Id = part.Id,
			Name = part.Name,
			RarityName = if tier then tier.Name else "Starter",
			Color = if tier then tier.Color else WOOD,
			Rainbow = tier ~= nil and tier.Rainbow == true,
			Chance = chance,
			Tag = if tier then nil else "Starter",
			Found = count > 0 or tier == nil,
			Count = count,
			Preview = part.Id,
			Details = details,
			RarityId = if tier then tier.Id else nil,
		})
	end
	if IndexConfig.ShowStarters and not slot.NoStarter then
		add(Parts.ById[Parts.WoodenId(slot.Id)], nil)
	end
	for _, tier in Rarities.List do
		local part = Parts.BySlotAndRarity[slot.Id][tier.Id]
		if part then
			add(part, tier)
		end
	end
	return items
end

-- Supports (task 69): every kind, each from the starter (if it has one) up the tiers.
Sources.Support = function(_category, profile)
	local items: { Item } = {}
	local owned = profile.Supports or {}
	for _, kindId in SupportsConfig.Order do
		local kind = SupportsConfig.Kinds[kindId]
		local list = {}
		if IndexConfig.ShowStarters and Supports.ById[kindId .. "_Wooden"] then
			table.insert(list, Supports.ById[kindId .. "_Wooden"])
		end
		for _, tier in Rarities.List do
			table.insert(list, Supports.ByKindAndRarity[kindId][tier.Id])
		end
		for _, s in list do
			local tier = s.RarityId and Rarities.ById[s.RarityId]
			local st = Supports.stats(s.Id)
			local count = owned[s.Id] or 0
			local chance = if tier then Odds.support(tier.Id, kindId) else nil
			local details = { ("Kind: %s"):format(kind.Name) }
			if st and st.Fire == "Defense" then
				table.insert(details, ('Shoots down <font color="#FFFFFF">%.1f</font> shots/s'):format(st.Rate))
				table.insert(details, ("Range %d"):format(math.round(st.Range)))
			elseif st then
				table.insert(details, ('Damage <font color="#FFFFFF">%.1f</font>  ×%.1f/s'):format(st.Damage, st.Rate))
				table.insert(
					details,
					("DPS %d  •  Range %d"):format(math.round(Supports.dps(s.Id)), math.round(st.Range))
				)
			end
			if chance then
				table.insert(details, ("Odds: %s"):format(Odds.label(chance)))
			end
			table.insert(
				details,
				if count > 0
					then ('<font color="%s">Owned ×%d</font>'):format(GOOD, count)
					else ('<font color="%s">Not found yet</font>'):format(BAD)
			)
			table.insert(items, {
				Id = s.Id,
				Name = s.Name,
				RarityName = if tier then tier.Name else "Starter",
				Color = if tier then tier.Color else WOOD,
				Rainbow = tier ~= nil and tier.Rainbow == true,
				Chance = chance,
				Tag = if tier then nil else "Starter",
				Found = count > 0 or tier == nil,
				Count = count,
				Preview = s.Id,
				Section = IndexConfig.KindHeadings[kindId] or kind.Name,
				Details = details,
				RarityId = if tier then tier.Id else nil,
			})
		end
	end
	return items
end

Sources.Plane = function(_category, profile)
	local items: { Item } = {}
	local claimed = profile.Planes or {}
	for _, tier in Rarities.List do
		local got, total = PlaneSets.progress(profile.Inventory, tier.Id)
		local details = {}
		for _, slot in Slots.List do
			local part = Parts.BySlotAndRarity[slot.Id][tier.Id]
			local have = (profile.Inventory[part.Id] or 0) > 0
			table.insert(
				details,
				-- Owned in green, missing in red (the font has no check-mark glyphs).
				('<font color="%s">%s: %s%s</font>'):format(
					if have then GOOD else BAD,
					slot.Name,
					part.Name,
					if have then "" else "  (missing)"
				)
			)
		end
		local done = claimed[tier.Id] == true
		table.insert(
			details,
			('<font color="#FFD84D">Reward: %s</font>%s'):format(
				rewardText(tier.Id),
				if done then '  <font color="' .. GOOD .. '">(claimed)</font>' else ""
			)
		)
		table.insert(items, {
			Id = "Plane_" .. tier.Id,
			Name = tier.Name .. " Plane",
			RarityName = tier.Name,
			Color = tier.Color,
			Rainbow = tier.Rainbow == true,
			Chance = nil,
			Tag = ("%d/%d"):format(got, total),
			Found = got > 0,
			Count = 0,
			Preview = "Plane_" .. tier.Id,
			Details = details,
			Done = got == total,
			Progress = { got = got, total = total },
			Claim = if done then "claimed" elseif got == total then "ready" else nil,
			RarityId = tier.Id,
		})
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
	local tip = View.tooltip(parent)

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
	local sections: { [string]: View.Section } = {} -- by tab id and block title
	local itemOf: { [string]: Item } = {} -- card id -> what it shows now (for the tooltip)
	local shown: { [string]: boolean } = {}
	local spinning: { Model } = {}
	local hovered: string? = nil
	local tipUntil = 0 -- touch: hide the tooltip after this time
	local render: () -> ()

	for order, category in IndexConfig.Categories do
		local tab = View.tab(ui.tabs, category.Id, order, category.Name)
		tabs[category.Id] = tab
		tab.button.Activated:Connect(function()
			selected = category
			hovered = nil
			ui.grid.CanvasPosition = Vector2.zero
			render()
		end)
	end

	-- Tooltip ------------------------------------------------------------------------------
	local function fillTip(item: Item)
		tip.title.Text = item.Name
		tip.title.TextColor3 = Color3.new(1, 1, 1)
		tip.rarity.Text = item.RarityName
		tip.rarity.TextColor3 = item.Color
		tip.edge.Color = item.Color
		tip.details.Text = table.concat(item.Details, "\n")
	end
	local function placeTip()
		local m = UserInputService:GetMouseLocation()
		local screen = tip.gui.AbsoluteSize
		local size = tip.box.AbsoluteSize
		local x = if m.X + 18 + size.X > screen.X then m.X - 18 - size.X else m.X + 18
		local y = math.clamp(m.Y + 14, 4, math.max(4, screen.Y - size.Y - 4))
		tip.box.Position = UDim2.fromOffset(x, y)
	end
	local function hover(id: string?)
		hovered = id
		local item = id and itemOf[id]
		tip.box.Visible = item ~= nil and ui.shade.Visible
		if item then
			fillTip(item)
			placeTip()
		end
	end

	local function hookCard(card: View.Card, id: string)
		card.frame.MouseEnter:Connect(function()
			hover(id)
		end)
		card.frame.MouseLeave:Connect(function()
			if hovered == id then
				hover(nil)
			end
		end)
		card.frame.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				hover(id)
				tipUntil = os.clock() + 3
			end
		end)
		card.claim.Activated:Connect(function()
			local item = itemOf[id]
			if item and item.Claim == "ready" and item.RarityId then
				Remotes.ClaimPlane:FireServer(item.RarityId)
			end
		end)
	end

	-- Cards --------------------------------------------------------------------------------
	local function paintCard(card: View.Card, item: Item, order: number)
		itemOf[item.Id] = item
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
		card.count.Text = if item.Found and item.Count > 1 then "×" .. item.Count else ""
		-- Not found: the same model, drawn as a black silhouette.
		card.viewport.ImageColor3 = if item.Found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		card.viewport.ImageTransparency = if item.Found then 0 else 0.15

		local p = item.Progress
		card.bar.Visible = p ~= nil
		if p then
			card.barFill.Size = UDim2.fromScale(p.got / math.max(p.total, 1), 1)
			card.barFill.BackgroundColor3 = if p.got == p.total then Color3.fromHex(GOOD) else item.Color
		end
		card.claim.Visible = item.Claim == "ready"
		card.name.Visible = item.Claim ~= "ready"
		card.name.Text = if item.Claim == "claimed" then "CLAIMED" elseif item.Found then item.Name else "???"
		card.name.TextColor3 = if item.Claim == "claimed" then Color3.fromHex(GOOD) else Color3.new(1, 1, 1)

		if not shown[item.Id] then
			local model = preview(item.Preview)
			if model then
				table.insert(spinning, View.show(card.viewport, model))
				shown[item.Id] = true
			end
		end
		if hovered == item.Id then
			fillTip(item)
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
				local done = if item.Done ~= nil then item.Done else item.Found
				if done then
					got += 1
				end
			end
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
			if category.Kind == "Part" then -- "in all" counts collectables, not plane sets
				totalFound += got
				total += #items
			end
			if category == selected then
				selectedItems, selectedFound = items, got
			end
		end
		if not ui.shade.Visible then
			return
		end
		ui.heading.Text = selected.Name
		local word = if selected.Kind == "Plane" then "complete" else "found"
		ui.found.Text = ("%d / %d %s  ·  %d / %d parts in all"):format(
			selectedFound,
			#selectedItems,
			word,
			totalFound,
			total
		)
		local keep: { [string]: boolean } = {}
		local used: { [string]: { got: number, total: number } } = {}
		for order, item in selectedItems do
			local title = item.Section or ""
			local key = selected.Id .. "/" .. title
			local section = sections[key]
			if not section then
				section = ui.section(key)
				section.title.Text = title
				section.header.Visible = title ~= ""
				sections[key] = section
			end
			local tally = used[key]
			if not tally then
				tally = { got = 0, total = 0 }
				used[key] = tally
				section.frame.LayoutOrder = order
			end
			tally.total += 1
			if item.Found then
				tally.got += 1
			end
			local card = cards[item.Id]
			if not card then
				card = View.card(section.cards, item.Id)
				cards[item.Id] = card
				hookCard(card, item.Id)
			end
			paintCard(card, item, order)
			keep[item.Id] = true
		end
		for id, card in cards do
			if not keep[id] then
				card.frame.Visible = false
			end
		end
		for key, section in sections do
			local tally = used[key]
			section.frame.Visible = tally ~= nil
			if tally then
				section.count.Text = ("%d/%d"):format(tally.got, tally.total)
				section.count.TextColor3 = if tally.got == tally.total
					then Color3.fromHex(GOOD)
					else Color3.new(1, 1, 1)
			end
		end
	end

	local function show(visible: boolean)
		ui.open.Visible = not visible
		ui.shade.Visible = visible
		if not visible then
			hover(nil)
		end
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
	ui.grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if UserInputService.MouseEnabled then
			return -- MouseEnter/Leave keep up with scrolling
		end
		hover(nil)
	end)

	-- A short banner when a plane reward is paid.
	local toast = Instance.new("TextLabel")
	toast.Name = "Reward"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, -46) -- just above the window
	toast.Size = UDim2.new(0.8, 0, 0, 34)
	toast.BackgroundTransparency = 1
	toast.Font = Enum.Font.FredokaOne
	toast.TextScaled = true
	toast.TextColor3 = Color3.fromHex("#FFD84D")
	toast.Visible = false
	toast.ZIndex = 10
	local toastEdge = Instance.new("UIStroke")
	toastEdge.Thickness = 2.5
	toastEdge.Color = Color3.fromHex("#0B1630")
	toastEdge.Parent = toast
	toast.Parent = ui.holder
	local toastToken = 0
	Remotes.ClaimPlane.OnClientEvent:Connect(function(rarityId: string, _reward: any)
		local tier = Rarities.ById[rarityId]
		toast.Text = ("%s Plane complete! +%s"):format(if tier then tier.Name else rarityId, rewardText(rarityId))
		toast.Visible = true
		toastToken += 1
		local mine = toastToken
		task.delay(3.5, function()
			if toastToken == mine then
				toast.Visible = false
			end
		end)
	end)

	-- Slow turn on the visible previews, rainbow edges drift, the tooltip follows the mouse.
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
				m:PivotTo(turn * m:GetPivot())
			end
		end
		local t = os.clock()
		for _, card in cards do
			if card.edgeGradient.Enabled then
				card.edgeGradient.Rotation = (t * 90) % 360
			end
		end
		if tip.box.Visible then
			if tipUntil > 0 and t > tipUntil then
				tipUntil = 0
				hover(nil)
			elseif UserInputService.MouseEnabled then
				placeTip()
			end
		end
	end)

	-- Hidden during runs, like the Inventory.
	local function followFlight()
		ui.gui.Enabled = roll.Enabled
		tip.gui.Enabled = roll.Enabled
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
