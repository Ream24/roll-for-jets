--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Slots = require(Config:WaitForChild("Slots"))
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local PlaneStats = require(Shared:WaitForChild("PlaneStats"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))
local View = require(script.View)

type Snapshot = {
	Inventory: { [string]: number },
	Equipped: { [string]: string },
	Supports: { [string]: number }?,
	Mounts: { [string]: string }?,
}
local Inventory = {}

local function order(part: Parts.Part): number
	return if part.RarityId then Rarities.ById[part.RarityId].Order else 0
end

function Inventory.start()
	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- RollUI already tracks PilotSeat across character changes.
	local roll = parent:WaitForChild("RollUI") :: ScreenGui
	local ui = View.create(parent, roll:WaitForChild("Dock") :: Frame)
	local selected: Slots.Slot? = Slots.List[1] -- nil: the Supports tab
	local profile: Snapshot? = nil
	local parts = table.clone(Parts.List)
	table.sort(parts, function(a, b)
		return order(a) > order(b)
	end)

	local cards: { [string]: View.Card } = {}
	local supportCards: { [string]: View.SupportCard } = {}
	local supports = table.clone(Supports.List)
	table.sort(supports, function(a, b)
		local oa, ob = Supports.order(a.Id), Supports.order(b.Id)
		return if oa ~= ob then oa > ob else a.Id < b.Id
	end)

	-- The Supports tab: every support you own, rarest first, and which mount it is on.
	local function renderSupports(data: Snapshot)
		local owned, mounts = data.Supports or {}, data.Mounts or {}
		local where: { [string]: string } = {}
		for _, mount in SupportsConfig.Mounts do
			local id = mounts[mount.Id]
			if id and id ~= "" then
				where[id] = if where[id] then where[id] .. " + " .. mount.Name else mount.Name
			end
		end
		local index = 0
		for _, s in supports do
			local count = owned[s.Id] or 0
			local card = supportCards[s.Id]
			if count > 0 then
				if not card then
					local tier = if s.RarityId then Rarities.ById[s.RarityId] else nil
					card = View.supportCard(
						ui.list,
						s.Id,
						s.Name,
						if tier then tier.Name else "Wooden",
						SupportsConfig.Kinds[s.KindId].Name,
						if tier then tier.Color else Color3.fromHex("#BE8955")
					)
					supportCards[s.Id] = card
				end
				index += 1
				local st = Supports.stats(s.Id) :: Supports.Stats
				local value = if st.Fire == "Defense"
					then ("%.1f blocks/s"):format(st.Rate)
					else ("%d DPS"):format(math.round(Supports.dps(s.Id)))
				card.update(index, count, value, where[s.Id])
			elseif card then
				card.button.Visible = false
			end
		end
		ui.list.CanvasSize = UDim2.fromOffset(0, index * View.RowHeight)
	end

	local function render()
		local data = profile
		if not ui.shade.Visible or not data then
			return
		end
		ui.hint.Text = if selected then "Tap a part to equip" else "Fit supports at the build bay"
		local stats = PlaneStats.compute(data.Equipped)
		for _, slot in Slots.List do
			local value = (stats :: any)[slot.Stat]
			View.tab(ui.tabs[slot.Id], selected == slot, ("%s %d"):format(slot.Stat, value))
		end

		local held = 0
		for _, mount in SupportsConfig.Mounts do
			local id = (data.Mounts or {})[mount.Id]
			if id and id ~= "" then
				held += 1
			end
		end
		View.tab(ui.tabs[View.SUPPORTS], selected == nil, ("Fitted %d"):format(held))
		for _, card in if selected then supportCards :: any else cards :: any do
			card.button.Visible = false
		end
		if not selected then
			renderSupports(data)
			return
		end

		-- nil when the slot is empty (building from scratch): nothing is marked equipped.
		local current = PlaneStats.fitted(data.Equipped, selected.Id)
		local index = 0
		for _, part in parts do
			local count = data.Inventory[part.Id] or 0
			local card = cards[part.Id]
			if part.SlotId == selected.Id and count > 0 then
				if not card then
					local tier = if part.RarityId then Rarities.ById[part.RarityId] else nil
					card = View.card(
						ui.list,
						part.Id,
						part.Name,
						if tier then tier.Name else "Wooden",
						if tier then tier.Color else Color3.fromHex("#BE8955")
					)
					cards[part.Id] = card
					card.button.Activated:Connect(function()
						if ui.gui.Enabled and ui.shade.Visible then
							Remotes.RequestEquip:FireServer(part.Id)
						end
					end)
				end
				index += 1
				card.update(
					index,
					count,
					("%s %d"):format(selected.Stat, part.Value),
					part.Value - (if current then current.Value else 0),
					current ~= nil and part.Id == current.Id
				)
			elseif card then
				card.button.Visible = false
			end
		end
		ui.list.CanvasSize = UDim2.fromOffset(0, index * View.RowHeight)
	end

	local function show(visible: boolean)
		ui.open.Visible = not visible
		ui.shade.Visible = visible
		if visible then
			render()
		end
	end
	ui.open.Activated:Connect(function()
		show(true)
	end)
	ui.close.Activated:Connect(function()
		show(false)
	end)
	for _, slot in Slots.List do
		ui.tabs[slot.Id].button.Activated:Connect(function()
			selected = slot
			ui.list.CanvasPosition = Vector2.zero
			render()
		end)
	end
	ui.tabs[View.SUPPORTS].button.Activated:Connect(function()
		selected = nil
		ui.list.CanvasPosition = Vector2.zero
		render()
	end)
	local function followFlight()
		ui.gui.Enabled = roll.Enabled
		if not roll.Enabled then
			show(false)
		end
	end
	roll:GetPropertyChangedSignal("Enabled"):Connect(followFlight)
	followFlight()

	ui.hint.Text = "Loading parts…"
	updated.OnClientEvent:Connect(function(snapshot: Snapshot)
		profile = snapshot
		render()
	end)
	updated:FireServer()
end

return Inventory
