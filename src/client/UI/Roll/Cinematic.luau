--!strict
-- The 2D half of a Mythic-and-up landing (task 31): the screen darkens, the tier's own layer plays,
-- Astra's aura for the tier turns behind it, and the rarity name slams in. Each tier from Mythic up
-- has its own look (Ream's list on #47). Astra's roll art (#58) can replace these layers later.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Show = require(Config:WaitForChild("RollShow"))
local Vfx = require(Config:WaitForChild("Vfx"))
local View = require(script.Parent.View)
local Flipbook = require((script:FindFirstAncestor("Client") :: Instance):WaitForChild("VFX"):WaitForChild("Flipbook"))

local WHITE = Color3.new(1, 1, 1)
local center = UDim2.fromScale(0.5, 0.5)

local function tween(
	obj: Instance,
	seconds: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function every(root: Frame, fn: (t: number) -> ())
	local t0 = os.clock()
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function()
		if not root.Parent then
			c:Disconnect()
			return
		end
		fn(os.clock() - t0)
	end)
end

-- Rays fanning out from the middle, turning slowly.
local function rays(root: Frame, color: Color3, count: number, speed: number, length: number)
	local hub = View.frame(root, "Rays", UDim2.fromScale(1, 1), center, nil)
	hub.ZIndex = 2
	for i = 1, count do
		local ray = View.frame(hub, "Ray", UDim2.new(0, 10, length, 0), center, color)
		ray.AnchorPoint = Vector2.new(0.5, 1)
		ray.Rotation = i * 360 / count
		ray.BackgroundTransparency = 0.55
		ray.ZIndex = 2
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new(1, 0)
		g.Parent = ray
	end
	every(root, function(t)
		hub.Rotation = t * speed
	end)
end

-- Small dots that twinkle (Astral's starfield, sparkles).
local function stars(root: Frame, color: Color3, count: number)
	local rng = Random.new()
	for _ = 1, count do
		local s = rng:NextInteger(2, 5)
		local dot =
			View.frame(root, "Star", UDim2.fromOffset(s, s), UDim2.fromScale(rng:NextNumber(), rng:NextNumber()), color)
		dot.ZIndex = 2
		View.round(dot, s)
		local phase, rate = rng:NextNumber() * 6, rng:NextNumber(1.5, 4)
		local drift = Vector2.new(rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.02, 0.02))
		local start = dot.Position
		every(root, function(t)
			dot.BackgroundTransparency = 0.15 + 0.85 * (0.5 + 0.5 * math.sin(t * rate + phase)) ^ 3
			dot.Position = start + UDim2.fromScale(drift.X * t, drift.Y * t)
		end)
	end
end

-- Jagged purple lightning that flashes now and then.
local function lightning(root: Frame, color: Color3)
	local rng = Random.new()
	task.spawn(function()
		while root.Parent do
			local x, y = rng:NextNumber(0.1, 0.9), rng:NextNumber(0, 0.3)
			local bolt = View.frame(root, "Bolt", UDim2.fromScale(1, 1), center, nil)
			bolt.ZIndex = 3
			for _ = 1, 7 do
				local len, angle = rng:NextInteger(40, 90), rng:NextNumber(60, 120)
				local seg = View.frame(bolt, "Seg", UDim2.fromOffset(4, len), UDim2.fromScale(x, y), color)
				seg.AnchorPoint = Vector2.new(0.5, 0)
				seg.Rotation = angle - 90
				seg.ZIndex = 3
				local rad = math.rad(angle)
				x += math.cos(rad) * len / root.AbsoluteSize.X
				y += math.sin(rad) * len / root.AbsoluteSize.Y
			end
			task.delay(0.12, function()
				bolt:Destroy()
			end)
			task.wait(rng:NextNumber(0.15, 0.5))
		end
	end)
end

-- A bright band sweeping across the screen (Ethereal's glass shimmer).
local function shimmer(root: Frame, color: Color3)
	local band = View.frame(root, "Shimmer", UDim2.fromScale(2, 2), center, color)
	band.ZIndex = 2
	band.Rotation = 25
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.55, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = band
	every(root, function(t)
		g.Offset = Vector2.new(((t * 0.6) % 1.6) - 0.8, 0)
	end)
end

-- Infinite: everything goes white, then the infinity sign draws itself.
local function infinity(root: Frame, color: Color3, seconds: number)
	local white = View.frame(root, "Whiteout", UDim2.fromScale(1, 1), center, WHITE)
	white.ZIndex = 6
	white.BackgroundTransparency = 1
	tween(white, 0.35, { BackgroundTransparency = 0 }).Completed:Wait()
	tween(white, 0.8, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	local side = math.min(root.AbsoluteSize.X, root.AbsoluteSize.Y) * 0.72 -- matches the Infinite aura behind it
	local sign = View.frame(root, "Infinity", UDim2.fromOffset(side, side * 0.5), UDim2.fromScale(0.5, 0.42), nil)
	sign.ZIndex = 4
	local dots = 90
	local draw = math.min(1.6, seconds * 0.4)
	task.spawn(function()
		for i = 0, dots - 1 do
			if not root.Parent then
				return
			end
			local a = i / dots * math.pi * 2
			local d = 1 + math.sin(a) ^ 2
			local x, y = math.cos(a) / d, math.sin(a) * math.cos(a) / d -- the lemniscate of Bernoulli
			local dot =
				View.frame(sign, "Dot", UDim2.fromOffset(12, 12), UDim2.fromScale(0.5 + x * 0.5, 0.5 + y), color)
			dot.ZIndex = 4
			View.round(dot, 6)
			local stroke = View.stroke(dot, WHITE, 2)
			stroke.Transparency = 0.3
			task.wait(draw / dots)
		end
		every(root, function(t)
			for i, dot in sign:GetChildren() do
				if dot:IsA("Frame") then
					dot.BackgroundColor3 = color:Lerp(WHITE, 0.5 + 0.5 * math.sin(t * 6 - i * 0.25))
				end
			end
		end)
	end)
end

local Cinematic = {}

-- Plays over `gui` for `seconds`. Returns the root frame; destroying it ends the cinematic.
function Cinematic.play(gui: ScreenGui, rarityId: string, partName: string, slotName: string, seconds: number): Frame
	local tier = Rarities.ById[rarityId]
	local color = tier.Color
	local root = View.frame(gui, "Cinematic", UDim2.fromScale(1, 1), center, nil)
	root.ZIndex = 20
	local dark = View.frame(root, "Dark", UDim2.new(1, 0, 1, 160), center, Color3.new(0, 0, 0)) -- tall enough to cover the top bar
	dark.BackgroundTransparency = 1
	dark.ZIndex = 1
	local darkness = if rarityId == "DarkMatter" then 0.85 else Show.Cinematic.Darken
	tween(dark, 0.4, { BackgroundTransparency = 1 - darkness })
	local still = GuiService.ReducedMotionEnabled

	-- Astra's aura for this tier, big behind the title.
	local auraId = Vfx.ByTier.aura and Vfx.ByTier.aura[rarityId]
	if auraId then
		local holder = View.frame(root, "Aura", UDim2.fromScale(1, 1), center, nil)
		holder.ZIndex = 2
		local size = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) * 0.9
		local aura = Flipbook.label(holder, auraId, WHITE, size, 2, still)
		if aura then
			aura.Position = UDim2.fromScale(0.5, 0.42)
			aura.ImageTransparency = 1
			tween(aura, 0.6, { ImageTransparency = 0.1 })
		end
	end

	if not still then
		if rarityId == "Mythic" then
			rays(root, color, 12, 20, 0.6)
		elseif rarityId == "Exotic" then
			rays(root, color, 16, -30, 0.6)
			stars(root, Color3.fromHex("#ff5fd2"), 40)
		elseif rarityId == "Chromatic" then
			rays(root, WHITE, 20, 40, 0.7)
		elseif rarityId == "DarkMatter" then
			lightning(root, Color3.fromHex("#b45cff"))
		elseif rarityId == "Godly" then
			rays(root, Color3.fromHex("#ffd34d"), 28, 12, 0.9)
		elseif rarityId == "Astral" then
			stars(root, WHITE, 120)
		elseif rarityId == "Ethereal" then
			shimmer(root, Color3.fromHex("#b9fbff"))
			stars(root, Color3.fromHex("#8ff4ff"), 40)
		elseif rarityId == "Infinite" then
			task.spawn(infinity, root, Color3.fromHex("#9fc7ff"), seconds)
		else
			rays(root, color, 16, 25, 0.7)
		end
	end

	-- The name slams in: big, then settles; Chromatic's cycles through the rainbow.
	local delay = if rarityId == "Infinite" then 1.2 else 0.5
	local title = View.label(root, "Tier", string.upper(tier.Name), 0, 120, color:Lerp(WHITE, 0.25))
	title.Font = Enum.Font.FredokaOne
	title.Position = UDim2.fromScale(0.5, 0.72)
	title.Size = UDim2.new(0.9, 0, 0, 128)
	title.ZIndex = 7
	title.TextTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 4
	stroke.Transparency = 1
	stroke.Parent = title
	local scale = Instance.new("UIScale")
	scale.Scale = if still then 1 else 2.6
	scale.Parent = title
	local sub = View.label(root, "Part", ("%s  •  %s"):format(partName, slotName), 0, 34, WHITE)
	sub.Position = UDim2.fromScale(0.5, 0.84)
	sub.ZIndex = 7
	sub.TextTransparency = 1
	if rarityId == "Chromatic" then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.7, 1)),
			ColorSequenceKeypoint.new(0.25, Color3.fromHSV(0.25, 0.7, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.7, 1)),
			ColorSequenceKeypoint.new(0.75, Color3.fromHSV(0.75, 0.7, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 0.7, 1)),
		})
		g.Parent = title
		title.TextColor3 = WHITE
		every(root, function(t)
			g.Offset = Vector2.new(math.sin(t * 2) * 0.5, 0)
		end)
	end
	task.delay(delay, function()
		if not root.Parent then
			return
		end
		tween(title, 0.35, { TextTransparency = 0 })
		tween(stroke, 0.35, { Transparency = 0.2 })
		tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(0.3)
		tween(sub, 0.4, { TextTransparency = 0 })
	end)

	task.delay(seconds - 0.35, function()
		if root.Parent then
			for _, d in root:GetDescendants() do
				if d:IsA("Frame") and d.BackgroundTransparency < 1 then
					tween(d, 0.35, { BackgroundTransparency = 1 })
				elseif d:IsA("TextLabel") then
					tween(d, 0.35, { TextTransparency = 1 })
				elseif d:IsA("ImageLabel") then
					tween(d, 0.35, { ImageTransparency = 1 })
				end
			end
		end
	end)
	return root
end

return Cinematic
