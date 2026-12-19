--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Show = require(Config:WaitForChild("RollShow"))
local View = require(script.Parent.View)
local Reel = require(script.Parent.Reel)
local Cinematic = require(script.Parent.Cinematic)
local Client = script:FindFirstAncestor("Client") :: Instance
local Effects = require(Client:WaitForChild("VFX"))
local RollShow = require(Client:WaitForChild("Hangar"):WaitForChild("RollShow"))

local white = Color3.fromHex("#F7FAFF")
local muted = Color3.fromHex("#B7C9E1")
local panel = Color3.fromHex("#09162B")
local center = UDim2.fromScale(0.5, 0.5)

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

-- The roll show (task 31, timings in Config/RollShow): the lever pull, the reel, the tease, the
-- land (card fills in, the part rises out of the pad), a cinematic from Mythic up, then the card
-- holds and goes. A tap or click (after SkipAfter) skips the current step: the reel lands at
-- once, a cinematic ends, a holding card closes. Removing the returned frame stops everything.
function Reveal.play(gui: ScreenGui, dock: Frame, partId: string, equipped: boolean, lucky: boolean): Frame
	local part = Parts.ById[partId]
	local tier = Rarities.ById[part.RarityId :: string]
	local slot = Slots.ById[part.SlotId]
	local flash = Show.is(tier.Id, Show.FlashFrom)
	local cinematic = Show.is(tier.Id, Show.CinematicFrom)
	local mythic = cinematic
	local still = GuiService.ReducedMotionEnabled
	local root = View.frame(gui, "Reveal", UDim2.fromScale(1, 1), center, nil)
	root.ZIndex = 0
	local stage = View.frame(root, "Stage", UDim2.new(1, 0, 1, dock.Position.Y.Offset - 80), UDim2.fromScale(0, 0), nil)
	stage.AnchorPoint = Vector2.zero
	local card = View.frame(stage, "Result", UDim2.fromOffset(440, 236), center, panel)
	View.round(card, 22)
	local edge = View.stroke(card, muted, 3)
	local pop = Instance.new("UIScale")
	pop.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = stage
	local function fit()
		stage.Size = UDim2.new(1, 0, 1, dock.Position.Y.Offset - 80)
		scale.Scale = math.clamp(math.min(stage.AbsoluteSize.X / 470, stage.AbsoluteSize.Y / 260), 0.5, 1)
	end
	stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local rarity = View.label(card, "Rarity", if lucky then "LUCKY ROLL" else "ROLL", -96, 18, muted)
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			local stripe = View.frame(
				card,
				"Wing",
				UDim2.fromOffset(7, 15 - i * 3),
				UDim2.new(0.5, side * (93 + i * 12), 0.5, -96),
				muted
			)
			stripe.Rotation = side * 24
		end
	end
	local window = View.frame(card, "Window", UDim2.new(1, -24, 0, 86), UDim2.new(0.5, 0, 0.5, -36), nil)
	window.ClipsDescendants = true
	local reel = Reel.new(window, part.Id)
	local line = View.frame(card, "Divider", UDim2.new(1, -54, 0, 2), UDim2.new(0.5, 0, 0.5, 16), muted)
	line.BackgroundTransparency = 0.8
	local title = View.label(card, "Part", "", 40, 30, tier.Color)
	title.Font = Enum.Font.FredokaOne
	local info = View.label(card, "Stats", "", 70, 16, white)
	local footer = View.label(card, "Status", "", 96, 14, muted)

	-- Taps skip the current step.
	local started = os.clock()
	local skip = false
	local cine: Frame? = nil
	local input = UserInputService.InputBegan:Connect(function(io: InputObject, processed: boolean)
		local tap = io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		if processed or not tap or os.clock() - started < Show.SkipAfter then
			return
		end
		skip = true
		reel.finish(reel)
		if cine then
			cine:Destroy()
			cine = nil
		end
	end)
	root.Destroying:Connect(function()
		input:Disconnect()
		if cine then
			cine:Destroy()
		end
		RollShow.stop()
	end)
	-- Waits up to `seconds`, ending early on a skip (and using it up).
	local function hold(seconds: number)
		local t0 = os.clock()
		while root.Parent and not skip and os.clock() - t0 < seconds do
			task.wait()
		end
		skip = false
	end

	RollShow.pull(lucky)
	task.spawn(function()
		-- Lever: the card pops in while the arm swings.
		if not still then
			pop.Scale = 0.6
			tween(pop, Show.Lever.Seconds, Enum.EasingStyle.Back, { Scale = 1 })
			hold(Show.Lever.Seconds)
		end
		-- Reel.
		local tease = if Show.is(tier.Id, Show.TeaseFrom) then Show.Reel.Tease else 0
		if still or skip then
			reel.finish(reel)
		else
			reel.spin(reel, Show.reelSeconds(tier.Id), tease, function()
				RollShow.charge(tier.Id, tease)
			end)
		end
		skip = false
		if not root.Parent then
			return
		end
		-- Land.
		edge.Color = tier.Color
		Effects.reveal(card, tier.Id)
		RollShow.land(tier.Id)
		for _, child in card:GetChildren() do
			if child:IsA("Frame") and child.Name == "Wing" then
				child.BackgroundColor3 = tier.Color
			end
		end
		rarity.Text = string.upper(tier.Name)
		rarity.TextColor3 = tier.Color:Lerp(white, 0.4)
		title.Text = part.Name
		info.Text = ("%s   •   %s +%s"):format(slot.Name, slot.Stat, tostring(part.Value))
		footer.Text = ("Base odds  %s%s"):format(baseOdds(tier.OneIn), if equipped then "     Equipped!" else "")
		if not still then
			title.Rotation = -3
			tween(title, 0.24, Enum.EasingStyle.Back, { Rotation = 0 })
			if flash then
				impact(root, card, tier.Color, mythic)
			end
		end
		-- Cinematic (Mythic and up).
		if cinematic and not still then
			local seconds = Show.cinematicSeconds(tier.Id)
			stage.Visible = false -- the cinematic owns the screen; the card comes back after
			cine = Cinematic.play(gui, tier.Id, part.Name, slot.Name, seconds)
			RollShow.cinematic(tier.Id, seconds)
			hold(seconds)
			if cine then
				cine:Destroy()
				cine = nil
			end
			RollShow.stop()
			stage.Visible = true
		end
		-- Hold, then go.
		hold(if cinematic then Show.Hold.Cinematic elseif flash then Show.Hold.Flash else Show.Hold.Normal)
		if root.Parent then
			if not still then
				tween(pop, 0.16, Enum.EasingStyle.Quad, { Scale = 0 }).Completed:Wait()
			end
			root:Destroy()
		end
	end)
	return root
end

return Reveal
