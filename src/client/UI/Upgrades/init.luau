--!strict
-- The skill tree (task 52), opened from the hangar's upgrade bench (or the corner button when you
-- have no hangar). Nodes come from Config/SkillTree; states, prices and unlock rules from
-- shared/Skills, the same rules the server charges by. Drag to pan, scroll or pinch to zoom,
-- hover for details, click to buy (on touch: tap to look, tap again to buy).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tree = require(Shared:WaitForChild("Config"):WaitForChild("SkillTree"))
local Skills = require(Shared:WaitForChild("Skills"))
local Game = require(Shared:WaitForChild("Config"):WaitForChild("Game"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)

type Snapshot = { Gems: number?, Sapphires: number?, Upgrades: { [string]: number } }

local Upgrades = {}
local opener: ((boolean) -> ())? = nil

local ZOOM_MIN, ZOOM_MAX = 0.45, 2.2
local GOOD, BAD, GOLD = "#7DFF8A", "#FF8A8A", "#FFD84D"

local function percent(x: number): string
	local p = x * 100
	return (if p % 1 == 0 then ("%d"):format(p) else ("%.1f"):format(p)) .. "%"
end

-- Admin "Infinite resources" (task 55): the server sets this attribute; buying is free.
local function infinite(): boolean
	return Players.LocalPlayer:GetAttribute("InfiniteResources") == true
end

local function compact(n: number): string
	if n >= 1e6 then
		return (string.gsub(("%.1fM"):format(n / 1e6), "%.0M", "M"))
	elseif n >= 1e4 then
		return (string.gsub(("%.1fK"):format(n / 1e3), "%.0K", "K"))
	end
	return tostring(n)
end

function Upgrades.start()
	local player = Players.LocalPlayer
	local parent = player:WaitForChild("PlayerGui")
	local roll = parent:WaitForChild("RollUI") :: ScreenGui
	local ui = View.create(parent)

	local levels: { [string]: number } = {}
	local wallet = { Gems = 0, Sapphires = 0 }
	local loaded = false
	local nodes: { [string]: View.Node } = {}
	local lines: { [string]: View.Line } = {}
	local states: { [string]: Skills.State } = {}
	local hovered: string? = nil
	local selected: string? = nil -- touch: the node shown by the first tap

	-- Build every node and line once; render() only shows, hides and colors them.
	for _, node in Tree.Nodes do
		local at = Tree.Positions[node.Id]
		if node.Parent then
			lines[node.Id] = View.line(ui.lines, Tree.Positions[node.Parent], at)
		end
		local iconText = if string.sub(node.Icon, 1, 5) == "part:" then nil else node.Icon
		nodes[node.Id] = View.node(ui.nodes, node.Id, at, iconText)
	end

	-- 3D part icons arrive from the server (PartPreviews, task 51).
	local function addIcons(folder: Instance)
		for _, node in Tree.Nodes do
			local view = nodes[node.Id]
			local partId = string.match(node.Icon, "^part:(.+)$")
			if partId and not view.icon then
				local m = folder:FindFirstChild(partId)
				if m and m:IsA("Model") then
					View.nodeIcon(view, m)
				end
			end
		end
	end
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("PartPreviews", math.huge)
		addIcons(folder)
		folder.ChildAdded:Connect(function()
			addIcons(folder)
		end)
	end)

	-- Tooltip ------------------------------------------------------------------------------
	local tip = ui.tip
	local function fillTip(id: string)
		local node = Tree.ById[id]
		local state = states[id] or "hidden"
		local level = Skills.level(levels, id)
		local color = if node.Sapphire then View.Colors.special else View.Colors.normal
		tip.edge.Color = if state == "maxed" then View.Colors.maxed else color
		tip.rule.BackgroundColor3 = tip.edge.Color
		tip.name.Text = if state == "locked" then "???" else node.Name
		tip.level.Text = ("%d/%d"):format(level, node.MaxLevel)
		local effect = Tree.Effects[node.Effect].Text
		tip.effect.Text = if node.MaxLevel > 1
			then ("+%s %s per level"):format(percent(node.PerLevel), effect)
			else ("+%s %s"):format(percent(node.PerLevel), effect)
		local now, nextLevel = node.PerLevel * level, node.PerLevel * math.min(level + 1, node.MaxLevel)
		tip.change.Text = if state == "maxed"
			then ("(+%s)"):format(percent(now))
			else ("(+%s → +%s)"):format(percent(now), percent(nextLevel))
		-- Unlock nodes (roll modes, task 56) describe themselves instead of a percentage.
		local unlocks = nil
		for _, s in Game.Roll.Special do
			if s.Unlock == id then
				unlocks = ("Unlocks the %s: every %dth roll, x%d luck"):format(s.Name, s.Every, s.Luck)
			end
		end
		if unlocks or node.Text then
			tip.effect.Text = unlocks or node.Text :: string
			tip.change.Text = if level > 0 then "(unlocked)" else "(locked)"
		end
		local price, currency = Skills.cost(levels, id)
		tip.priceRow.Visible = price ~= nil and state ~= "locked"
		if price then
			tip.price.Text = compact(price)
			tip.price.TextColor3 = if infinite() or (wallet :: any)[currency] >= price
				then Color3.new(1, 1, 1)
				else Color3.fromHex(BAD)
			for kind, icon in tip.icons do
				icon.Visible = kind == currency
			end
		end
		if state == "maxed" then
			tip.note.Text = ('<font color="%s">MAXED</font>'):format(GOLD)
		elseif state == "locked" then
			local parentNode = node.Parent and Tree.ById[node.Parent]
			tip.note.Text = ('<font color="%s">Buy %s first</font>'):format(BAD, parentNode and parentNode.Name or "")
		elseif price and not infinite() and (wallet :: any)[currency] < price then
			local short = price - (wallet :: any)[currency]
			local word = if currency == "Sapphires"
				then (if short == 1 then "sapphire" else "sapphires")
				else (if short == 1 then "gem" else "gems")
			tip.note.Text = ('<font color="%s">Need %s more %s</font>'):format(BAD, compact(short), word)
		else
			local touch = UserInputService:GetLastInputType() == Enum.UserInputType.Touch
			tip.note.Text = ('<font color="%s">%s</font>'):format(
				GOOD,
				if touch then "Tap again to upgrade" else "Click to upgrade"
			)
		end
	end
	local function placeTip(id: string)
		local b = nodes[id].button
		local screen = ui.screen.AbsoluteSize
		local size = tip.frame.AbsoluteSize
		local p, s = b.AbsolutePosition, b.AbsoluteSize
		local x = if p.X + s.X + 14 + size.X > screen.X then p.X - 14 - size.X else p.X + s.X + 14
		local y = math.clamp(p.Y + s.Y / 2 - size.Y / 2, 8, math.max(8, screen.Y - size.Y - 8))
		tip.frame.Position = UDim2.fromOffset(x, y)
	end
	local function showTip(id: string?)
		hovered = id
		tip.frame.Visible = id ~= nil and states[id] ~= "hidden"
		if id and tip.frame.Visible then
			fillTip(id)
			placeTip(id)
		end
	end

	-- Render -------------------------------------------------------------------------------
	local function paint(id: string)
		local node = Tree.ById[id]
		local view = nodes[id]
		local state = Skills.state(levels, id)
		local before = states[id]
		states[id] = state
		local color = if node.Sapphire then View.Colors.special else View.Colors.normal
		local visible = state ~= "hidden"
		view.button.Visible = visible
		local line = lines[id]
		if line then
			line.core.Visible = visible
			line.glow.Visible = visible
		end
		if not visible then
			return
		end
		local lit = state == "owned" or state == "maxed"
		local edge = if state == "maxed"
			then View.Colors.maxed
			elseif state == "locked" then View.Colors.locked
			else color
		view.glow.Color = edge
		view.fill.Color = if state == "locked"
			then ColorSequence.new(Color3.fromHex("#141B2A"), Color3.fromHex("#0B101A"))
			elseif lit then ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.55), color)
			else ColorSequence.new(color:Lerp(Color3.new(0, 0, 0), 0.45), color:Lerp(Color3.new(0, 0, 0), 0.75))
		view.lock.Visible = state == "locked"
		view.label.Visible = state ~= "locked" and view.icon == nil
		if view.icon then
			view.icon.Visible = state ~= "locked"
			view.icon.ImageTransparency = if lit then 0 else 0.35
		end
		view.level.Visible = state ~= "locked"
		view.level.Text = if state == "maxed" then "MAX" else ("%d/%d"):format(Skills.level(levels, id), node.MaxLevel)
		view.level.TextColor3 = if state == "maxed" then View.Colors.maxed else Color3.new(1, 1, 1)
		if line then
			line.core.BackgroundColor3 = if lit then color else edge
			line.core.BackgroundTransparency = if lit then 0 elseif state == "available" then 0.35 else 0.55
			line.glow.BackgroundColor3 = color
			line.glow.BackgroundTransparency = if lit then 0.72 else 0.92
		end
		-- A pop when this node just gained a level.
		if before and (before == "available" or before == "owned") and (state == "owned" or state == "maxed") then
			view.button.Size = UDim2.fromOffset(62, 62)
			TweenService
				:Create(view.button, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(46, 46) })
				:Play()
		end
	end

	local lastLevels: { [string]: number } = {}
	local function render()
		for kind, label in ui.counts do
			label.Text = if infinite() then "∞" elseif loaded then compact((wallet :: any)[kind]) else "…"
		end
		for _, node in Tree.Nodes do
			-- Only replay the pop for a real level change, not on the first snapshot.
			if not loaded or lastLevels[node.Id] == nil then
				states[node.Id] = nil
			end
			paint(node.Id)
			if loaded then
				lastLevels[node.Id] = Skills.level(levels, node.Id)
			end
		end
		if hovered then
			showTip(hovered)
		end
	end

	-- Nodes: hover, click / tap -------------------------------------------------------------
	for id, view in nodes do
		view.button.MouseEnter:Connect(function()
			showTip(id)
		end)
		view.button.MouseLeave:Connect(function()
			if hovered == id and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
				showTip(nil)
			end
		end)
		view.button.Activated:Connect(function(input: InputObject?)
			local touch = (input and input.UserInputType == Enum.UserInputType.Touch)
				or UserInputService:GetLastInputType() == Enum.UserInputType.Touch
			if touch and selected ~= id then
				selected = id
				showTip(id)
				return
			end
			if states[id] == "available" or states[id] == "owned" then
				Remotes.RequestUpgrade:FireServer(id)
			end
		end)
	end

	-- Pan and zoom -------------------------------------------------------------------------
	local pan = Vector2.zero
	local HOME_ZOOM = 1.35
	local zoom = HOME_ZOOM
	local function apply()
		ui.canvas.Position = UDim2.new(0.5, pan.X, 0.5, pan.Y)
		ui.zoom.Scale = zoom
		if hovered then
			placeTip(hovered)
		end
	end
	-- Zoom about a screen point, keeping what is under it in place.
	local function zoomAt(factor: number, at: Vector2?)
		local new = math.clamp(zoom * factor, ZOOM_MIN, ZOOM_MAX)
		local center = ui.screen.AbsoluteSize / 2
		local focus = (at or center) - center
		pan = focus - (focus - pan) * (new / zoom)
		zoom = new
		apply()
	end
	local dragging: InputObject? = nil
	local dragFrom = Vector2.zero
	local panFrom = Vector2.zero
	ui.screen.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = input
			dragFrom = Vector2.new(input.Position.X, input.Position.Y)
			panFrom = pan
			selected = nil
			if t == Enum.UserInputType.Touch then
				showTip(nil)
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not ui.screen.Visible then
			return
		end
		local t = input.UserInputType
		if
			dragging
			and (
				(dragging.UserInputType == Enum.UserInputType.MouseButton1 and t == Enum.UserInputType.MouseMovement)
				or input == dragging
			)
		then
			pan = panFrom + Vector2.new(input.Position.X, input.Position.Y) - dragFrom
			apply()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil
		end
	end)
	ui.screen.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoomAt(if input.Position.Z > 0 then 1.12 else 1 / 1.12, Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	local pinchFrom = 1
	UserInputService.TouchPinch:Connect(function(_touches, scale, _velocity, state)
		if not ui.screen.Visible then
			return
		end
		if state == Enum.UserInputState.Begin then
			pinchFrom = zoom
			dragging = nil
		end
		zoom = math.clamp(pinchFrom * scale, ZOOM_MIN, ZOOM_MAX)
		apply()
	end)
	ui.zoomIn.Activated:Connect(function()
		zoomAt(1.25)
	end)
	ui.zoomOut.Activated:Connect(function()
		zoomAt(1 / 1.25)
	end)
	ui.center.Activated:Connect(function()
		pan, zoom = Vector2.zero, HOME_ZOOM
		apply()
	end)

	-- Open, close, glow -------------------------------------------------------------------
	local function show(visible: boolean)
		ui.screen.Visible = visible
		if not visible then
			showTip(nil)
			dragging = nil
		else
			render()
		end
	end
	opener = show
	ui.close.Activated:Connect(function()
		show(false)
	end)

	-- Buyable nodes breathe so the next step is easy to spot.
	RunService.RenderStepped:Connect(function()
		if not ui.screen.Visible then
			return
		end
		local wave = 0.5 + 0.5 * math.sin(os.clock() * 3)
		for id, view in nodes do
			local state = states[id]
			if state == "available" then
				view.glow.Thickness = 2 + 2 * wave
				view.glow.Transparency = 0.35 * (1 - wave)
			elseif state == "owned" or state == "maxed" then
				view.glow.Thickness = 3
				view.glow.Transparency = 0
			else
				view.glow.Thickness = 2
				view.glow.Transparency = 0.2
			end
		end
	end)

	-- Corner button for players without a hangar (the bench opens it otherwise).
	local launcher = Instance.new("TextButton")
	launcher.Name = "OpenSkillTree"
	launcher.Text = "Upgrades"
	launcher.Font = Enum.Font.FredokaOne
	launcher.TextSize = 20
	launcher.TextColor3 = Color3.new(1, 1, 1)
	launcher.AnchorPoint = Vector2.new(0, 1)
	launcher.Position = UDim2.new(0, 16, 1, -16)
	launcher.Size = UDim2.fromOffset(130, 48)
	launcher.BackgroundColor3 = Color3.fromHex("#1B3150")
	launcher.BorderSizePixel = 0
	local lc = Instance.new("UICorner")
	lc.CornerRadius = UDim.new(0, 12)
	lc.Parent = launcher
	launcher.Parent = ui.gui
	launcher.Activated:Connect(function()
		show(true)
	end)
	local function launcherVisible()
		local hangar = player:GetAttribute("Hangar")
		launcher.Visible = not (type(hangar) == "number" and hangar > 0) and not ui.screen.Visible
	end
	player:GetAttributeChangedSignal("Hangar"):Connect(launcherVisible)
	ui.screen:GetPropertyChangedSignal("Visible"):Connect(launcherVisible)
	launcherVisible()

	-- Hidden during runs.
	local function followFlight()
		ui.gui.Enabled = roll.Enabled
		if not roll.Enabled then
			show(false)
		end
	end
	roll:GetPropertyChangedSignal("Enabled"):Connect(followFlight)
	followFlight()

	render()
	player:GetAttributeChangedSignal("InfiniteResources"):Connect(render)
	updated.OnClientEvent:Connect(function(snapshot: Snapshot)
		levels = snapshot.Upgrades or {}
		wallet.Gems = snapshot.Gems or 0
		wallet.Sapphires = snapshot.Sapphires or 0
		loaded = true
		render()
	end)
	apply()
end

-- Opens the skill tree (the hangar's upgrade bench calls this).
function Upgrades.open()
	if opener then
		opener(true)
	end
end

return Upgrades
