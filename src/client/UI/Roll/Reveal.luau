--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local View = require(script.Parent.View)
local Effects = require((script:FindFirstAncestor("Client") :: Instance):WaitForChild("VFX"))

local white = Color3.fromHex("#F7FAFF")
local muted = Color3.fromHex("#B7C9E1")
local panel = Color3.fromHex("#09162B")
local center = UDim2.fromScale(0.5, 0.5)
local names: { string } = {}
for _, part in Parts.List do
	if part.Rollable then
		table.insert(names, part.Name)
	end
end

-- Config lists tier checks, not per-slot odds. Common gets the remainder.
local function baseOdds(oneIn: number?): string
	if oneIn then
		return ("1 in %d"):format(oneIn)
	end
	local chance = 1
	for _, tier in Rarities.List do
		if tier.OneIn then
			chance *= 1 - 1 / tier.OneIn
		end
	end
	return if chance > 0 then ("≈1 in %.2f"):format(1 / chance) else "—"
end

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, props: { [string]: any }): Tween
	local anim = TweenService:Create(obj, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), props)
	anim:Play()
	return anim
end

local function impact(root: Frame, card: Frame, color: Color3, mythic: boolean)
	-- A single low-opacity pulse. Shake the UI only, leaving the flight camera alone.
	local pulse = View.frame(root, "Pulse", UDim2.fromScale(1, 1), center, color)
	pulse.ZIndex = 0
	pulse.BackgroundTransparency = if mythic then 0.72 else 0.84
	tween(pulse, 0.32, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	if mythic then
		for i = 1, 12 do
			local angle = math.rad(i * 30)
			local ray = View.frame(card.Parent :: Frame, "Ray", UDim2.fromOffset(6, 54), center, color)
			ray.ZIndex = 0
			ray.Rotation = i * 30 + 90
			View.round(ray, 3)
			tween(ray, 0.54, Enum.EasingStyle.Quart, {
				Position = UDim2.new(
					0.5,
					math.cos(angle) * card.AbsoluteSize.X * 0.82,
					0.5,
					math.sin(angle) * card.AbsoluteSize.Y
				),
				BackgroundTransparency = 1,
			})
		end
	end
	task.spawn(function()
		for _, offset in { 1, -0.72, 0.47, -0.28, 0 } do
			if not card.Parent then
				return
			end
			local dx = offset * (if mythic then 10 else 6)
			tween(card, 0.04, Enum.EasingStyle.Linear, { Position = UDim2.new(0.5, dx, 0.5, -dx / 2) }).Completed:Wait()
		end
	end)
end

local Reveal = {}

-- A new presentation owns its tweens. Removing it also cancels a late landing on respawn.
function Reveal.play(gui: ScreenGui, dock: Frame, partId: string, equipped: boolean, lucky: boolean): Frame
	local part = Parts.ById[partId]
	local tier = Rarities.ById[part.RarityId :: string]
	local slot = Slots.ById[part.SlotId]
	local epic = tier.Order >= Rarities.ById.Epic.Order
	local mythic = tier.Order >= Rarities.ById.Mythic.Order -- Mythic and every tier above it
	local still = GuiService.ReducedMotionEnabled
	local root = View.frame(gui, "Reveal", UDim2.fromScale(1, 1), center, nil)
	root.ZIndex = 0
	local stage = View.frame(root, "Stage", UDim2.new(1, 0, 1, dock.Position.Y.Offset - 80), UDim2.fromScale(0, 0), nil)
	stage.AnchorPoint = Vector2.zero
	local card = View.frame(stage, "Result", UDim2.fromOffset(386, 184), center, panel)
	View.round(card, 22)
	local edge = View.stroke(card, muted, 3)
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function fit()
		stage.Size = UDim2.new(1, 0, 1, dock.Position.Y.Offset - 80)
		scale.Scale = math.clamp(math.min(stage.AbsoluteSize.X / 424, stage.AbsoluteSize.Y / 212), 0.55, 1)
	end
	stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local rarity = View.label(card, "Rarity", if lucky then "LUCKY ROLL" else "ROLL", -63, 18, muted)
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			local stripe = View.frame(
				card,
				"Wing",
				UDim2.fromOffset(7, 15 - i * 3),
				UDim2.new(0.5, side * (93 + i * 12), 0.5, -63),
				muted
			)
			stripe.Rotation = side * 24
		end
	end
	local window = View.frame(card, "Window", UDim2.new(1, -20, 0, 53), UDim2.new(0.5, 0, 0.5, -19), nil)
	window.ClipsDescendants = true
	local reel = View.frame(window, "Names", UDim2.fromScale(1, 1), center, nil)
	local steps = if still then 0 else 3 + tier.Order + (if epic then 3 else 0) + (if mythic then 4 else 0)
	local start = math.random(1, #names)
	for i = 0, steps - 1 do
		View.label(reel, "Preview", names[(start + i * 7 - 1) % #names + 1], 53 * i, 30, muted)
	end
	local title = View.label(reel, "Part", part.Name, 53 * steps, 38, tier.Color)
	title.Font = Enum.Font.FredokaOne
	local line = View.frame(card, "Divider", UDim2.new(1, -54, 0, 2), UDim2.new(0.5, 0, 0.5, 15), muted)
	line.BackgroundTransparency = 0.8
	local info = View.label(card, "Stats", "", 37, 17, white)
	local footer = View.label(card, "Status", "", 65, 15, muted)
	task.spawn(function()
		if not still then
			local duration = 0.22 + 0.085 * tier.Order + (if epic then 0.27 else 0) + (if mythic then 0.42 else 0)
			tween(reel, duration, Enum.EasingStyle.Quad, { Position = UDim2.new(0.5, 0, 0.5, -53 * steps) }).Completed:Wait()
		end
		if not root.Parent then
			return
		end
		edge.Color = tier.Color
		Effects.reveal(card, tier.Id)
		for _, child in card:GetChildren() do
			if child:IsA("Frame") and child.Name == "Wing" then
				child.BackgroundColor3 = tier.Color
			end
		end
		rarity.Text = string.upper(tier.Name)
		rarity.TextColor3 = tier.Color:Lerp(white, 0.4)
		info.Text = ("%s   •   %s +%s"):format(slot.Name, slot.Stat, tostring(part.Value))
		footer.Text = ("Base odds  %s%s"):format(baseOdds(tier.OneIn), if equipped then "     Equipped!" else "")
		if not still then
			title.Rotation = -3
			tween(title, 0.24, Enum.EasingStyle.Back, { Rotation = 0 })
			if epic then
				impact(root, card, tier.Color, mythic)
			end
		end
		task.wait(if epic then 3 else 2)
		if root.Parent then
			if not still then
				tween(scale, 0.16, Enum.EasingStyle.Quad, { Scale = 0 }).Completed:Wait()
			end
			root:Destroy()
		end
	end)
	return root
end

return Reveal
