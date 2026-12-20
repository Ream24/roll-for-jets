--!strict
-- The roll show in the world (tasks 31 and 42, timings in Config/RollShow). UI/Roll/Reveal drives
-- your own roll: pull() when the result arrives, charge() during the tease, land() when the reel
-- stops, cinematic() for Mythic and up, stop() when the show ends or is skipped. start() runs the
-- reel on every pad for everyone: shadows of parts while it spins (the server hides the real part
-- under the pad until RevealAt), then the part rises with a label. Your land() can end yours early.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Parts = require(Config:WaitForChild("Parts")) :: any
local Slots = require(Config:WaitForChild("Slots"))
local Game = require(Config:WaitForChild("Game"))
local Show = require(Config:WaitForChild("RollShow"))
local H = require(Config:WaitForChild("Hangars"))
local Fx3d = require(script.Parent.Parent:WaitForChild("VFX"):WaitForChild("Fx3d"))

local player = Players.LocalPlayer
local RollShow = {}

local landedAt = -math.huge -- server time of your latest land (a skip lands early)
local temp: { Instance } = {} -- parts and tweens of the current show, cleared by stop()
local cameraHeld = false

local function station(): Model?
	local root = workspace:FindFirstChild("Hangars")
	if not root then
		return nil
	end
	for _, h in root:GetDescendants() do
		if h:IsA("Model") and h:GetAttribute("OwnerUserId") == player.UserId then
			return h:FindFirstChild("RollStation", true) :: Model?
		end
	end
	return nil
end

local function padTop(): Vector3?
	local s = station()
	local pad = s and s:FindFirstChild("Pad") :: BasePart?
	return pad and pad.Position + Vector3.new(0, 0.6, 0)
end

-- The origin of Astra's 3D pad effects: the top centre of the pad (assets/vfx/3d/README.md).
local function padOrigin(): Vector3?
	local s = station()
	local pad = s and s:FindFirstChild("Pad") :: BasePart?
	return pad and pad.Position + Vector3.new(0, pad.Size.Y / 2, 0)
end

local function effectPart(name: string, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Parent = workspace
	table.insert(temp, p)
	return p
end

local function tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

-- True if you have a hangar with a roll pad (else your rolls only show as a toast).
function RollShow.hasPad(): boolean
	return padTop() ~= nil
end

-- Lever pull: a small camera dip. No coins or bursts (Ream).
function RollShow.pull(_kind: string?)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and not GuiService.ReducedMotionEnabled then
		local kick = Vector3.new(0, -Show.Lever.CameraKick, 0)
		TweenService:Create(humanoid, TweenInfo.new(0.08), { CameraOffset = kick }):Play()
		task.delay(0.08, function()
			TweenService:Create(
				humanoid,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ CameraOffset = Vector3.zero }
			):Play()
		end)
	end
end

-- The tease: rings of the rarity's colour rise off the pad, faster and faster, for `seconds`.
function RollShow.charge(rarityId: string, seconds: number)
	local at = padTop()
	if not at then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local r = H.RollPad.Radius
	local origin = padOrigin()
	task.spawn(function()
		local t0 = os.clock()
		local gap = 0.35
		while os.clock() - t0 < seconds do
			-- Astra's 3D charge rings (task 49) when loaded; the neon rings below are the fallback.
			if origin and Fx3d.play("PadCharge", origin) then
				task.wait(gap)
				gap = math.max(0.12, gap * 0.8)
				continue
			end
			local ring = effectPart("PadCharge", color)
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.15, r * 2, r * 2)
			ring.Transparency = 0.2
			ring.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
			tween(ring, 0.7, {
				CFrame = CFrame.new(at + Vector3.new(0, H.RollPad.FloatHeight, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				Size = Vector3.new(0.05, r * 0.8, r * 0.8),
				Transparency = 1,
			})
			task.delay(0.75, function()
				ring:Destroy()
			end)
			task.wait(gap)
			gap = math.max(0.08, gap * 0.8)
		end
	end)
end

-- The reel stopped: bring your part up now (also when you skipped).
function RollShow.land(_rarityId: string)
	landedAt = workspace:GetServerTimeNow()
end

-- Mythic and up: the camera pulls in on the pad and a beam of the rarity's colour comes down.
function RollShow.cinematic(rarityId: string, seconds: number)
	local at = padTop()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not at or not root then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local c = Show.Cinematic
	-- Astra's 3D beam and the tier's 3-second cinematic around the pad (task 49). Only the neon beam
	-- below is skipped when they play; the camera move stays.
	local origin = padOrigin()
	local played3d = origin ~= nil
		and Fx3d.play("RollBeam", origin)
		and (Fx3d.play("Cinematic" .. rarityId, origin) or true)
	if not played3d then
		local beam = effectPart("RollBeam", color)
		beam.Shape = Enum.PartType.Cylinder
		beam.Transparency = 0.25
		beam.Size = Vector3.new(60, 0.2, 0.2)
		beam.CFrame = CFrame.new(at + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		tween(beam, 0.5, { Size = Vector3.new(60, 5, 5) }, Enum.EasingStyle.Back)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 30
		light.Brightness = 4
		light.Parent = beam
		task.delay(seconds - 0.4, function()
			if beam.Parent then
				tween(beam, 0.4, { Size = Vector3.new(60, 0.2, 0.2), Transparency = 1 })
			end
		end)
	end

	local camera = workspace.CurrentCamera
	if GuiService.ReducedMotionEnabled or (root.Position - at).Magnitude > c.MaxCameraRange then
		return
	end
	local focus = at + Vector3.new(0, H.RollPad.FloatHeight, 0)
	local side = (root.Position - at) * Vector3.new(1, 0, 1)
	side = if side.Magnitude > 0.1 then side.Unit else Vector3.new(0, 0, 1)
	local eye = at + side * c.CameraDistance + Vector3.new(0, c.CameraHeight, 0)
	cameraHeld = true
	camera.CameraType = Enum.CameraType.Scriptable
	tween(camera, 0.9, { CFrame = CFrame.lookAt(eye, focus) }, Enum.EasingStyle.Sine)
	-- A slow orbit while the part rises.
	task.spawn(function()
		local t0 = os.clock()
		while cameraHeld and os.clock() - t0 < seconds do
			if os.clock() - t0 > 0.9 then
				local a = (os.clock() - t0 - 0.9) * 0.25
				local spun = CFrame.Angles(0, a, 0):VectorToWorldSpace(side)
				camera.CFrame = CFrame.lookAt(at + spun * c.CameraDistance + Vector3.new(0, c.CameraHeight, 0), focus)
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- End of the show or a skip: give the camera back and clear the show's parts.
function RollShow.stop()
	if cameraHeld then
		cameraHeld = false
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	for _, item in temp do
		item:Destroy()
	end
	table.clear(temp)
end

-- The reel on every pad (task 42): while a roll spins (until RevealAt) black silhouettes of parts
-- flash over the pad, slowing down; rarer shapes are bigger and turn up more than real rolls do.
-- The last one is the real part's own shape. Then the shadow goes, the real part rises out of the
-- pad and a label names it for everyone nearby.
type Reel = { shadow: Model?, nextAt: number, last: boolean, label: Instance? }
local reels: { [Model]: Reel } = {}
local rng = Random.new()

local pool: { Model } = {}
local weights: { number } = {}
local function loadPool(): boolean
	if #pool > 0 then
		return true
	end
	local folder = ReplicatedStorage:FindFirstChild("RollShadows")
	if not folder then
		return false
	end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			table.insert(pool, m)
			-- Real odds fall off much faster; the bias keeps the big shapes coming.
			local o = (m:GetAttribute("Order") :: number?) or 1
			table.insert(weights, 1 / o ^ (2 * (1 - Show.Shadow.RareBias)))
		end
	end
	return #pool > 0
end

local function pickShadow(): Model
	local total = 0
	for _, w in weights do
		total += w
	end
	local roll = rng:NextNumber() * total
	for i, w in weights do
		roll -= w
		if roll <= 0 then
			return pool[i]
		end
	end
	return pool[#pool]
end

-- Rainbow text for the Rainbow roll (task 56).
local function rainbow(label: TextLabel)
	local g = Instance.new("UIGradient")
	local keys = {}
	for i = 0, 6 do
		table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.75, 1)))
	end
	g.Color = ColorSequence.new(keys)
	g.Parent = label
end

local function specialOf(kind: any): any
	for _, s in Game.Roll.Special do
		if s.Id == kind then
			return s
		end
	end
	return nil
end

local function makeLabel(model: Model, base: CFrame): Instance
	local partId = model:GetAttribute("PartId")
	local part = type(partId) == "string" and Parts.ById[partId] or nil
	local tier = part and part.RarityId and Rarities.ById[part.RarityId]
	local special = specialOf(model:GetAttribute("Kind"))
	local anchor = Instance.new("Attachment")
	anchor.Name = "RollLabel"
	anchor.WorldPosition = base.Position + Vector3.new(0, Show.Label.Height, 0)
	anchor.Parent = workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(320, 110)
	gui.MaxDistance = Show.Label.MaxDistance
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Adornee = anchor
	gui.Parent = anchor
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui
	local function line(text: string, size: number, color: Color3, order: number)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, size)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		t.LayoutOrder = order
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Parent = t
		t.Parent = gui
		return t
	end
	if special then
		local name = line(special.Name, 22, special.Color, 1)
		if special.Rainbow then
			name.TextColor3 = Color3.new(1, 1, 1)
			rainbow(name)
		end
	end
	if tier and part then
		local title = line(string.upper(tier.Name), 40, tier.Color:Lerp(Color3.new(1, 1, 1), 0.2), 2)
		line(("%s  •  %s"):format(part.Name, Slots.ById[part.SlotId].Name), 24, Color3.new(1, 1, 1), 3)
		local scale = Instance.new("UIScale")
		scale.Scale = 0.2
		scale.Parent = title
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	return anchor
end

local function clear(model: Model)
	local r = reels[model]
	if r then
		if r.shadow then
			r.shadow:Destroy()
		end
		if r.label then
			r.label:Destroy()
		end
		reels[model] = nil
	end
end

-- One step of a pad's reel: swap the shadow when its time is up, and turn it.
local function stepReel(model: Model, r: Reel, base: CFrame, now: number, from: number, to: number, t: number)
	if now >= r.nextAt and not r.last and loadPool() then
		local u = math.clamp((now - from) / math.max(to - from, 0.1), 0, 1)
		local gap = (Show.Shadow.FirstGap + (Show.Shadow.LastGap - Show.Shadow.FirstGap) * u * u)
			* Show.pace(model:GetAttribute("Fast") == true)
		local source: Model? = nil
		if to - now <= gap * 1.2 then
			-- The last shadow is the real part's shape.
			r.last = true
			local partId = model:GetAttribute("PartId")
			local part = type(partId) == "string" and Parts.ById[partId] or nil
			local folder = ReplicatedStorage:FindFirstChild("RollShadows")
			source = part and folder and folder:FindFirstChild(("%s_%s"):format(part.RarityId, part.SlotId)) :: Model?
		end
		source = source or pickShadow()
		if r.shadow then
			r.shadow:Destroy()
		end
		local shadow = (source :: Model):Clone()
		local rim = Instance.new("Highlight")
		rim.FillTransparency = 1
		local special = specialOf(model:GetAttribute("Kind"))
		rim.OutlineColor = if special then special.Color else Show.Shadow.Outline
		rim.OutlineTransparency = 0.1
		rim.DepthMode = Enum.HighlightDepthMode.Occluded
		rim.Parent = shadow
		shadow.Parent = workspace
		r.shadow = shadow
		r.nextAt = now + gap
	end
	if r.shadow then
		r.shadow:PivotTo(base * CFrame.Angles(0, t * 2.4, 0))
	end
end

-- Over your lever: how many rolls until each special roll (Config/Game Roll.Special), one line per
-- kind. Reads your lifetime roll count from the "Rolls" attribute the server keeps on you.
local function counter()
	local gui: BillboardGui? = nil
	local lines: { [string]: TextLabel } = {}
	-- Rainbow and Ultra only show once unlocked in the skill tree (task 56).
	local upgrades: { [string]: number } = {}
	local updated =
		game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
	updated.OnClientEvent:Connect(function(snapshot: any)
		if type(snapshot) == "table" and type(snapshot.Upgrades) == "table" then
			upgrades = snapshot.Upgrades
		end
	end)
	local function build(): BillboardGui?
		local s = station()
		local lever = s and s:FindFirstChild("RollLever")
		local knob = lever and lever:FindFirstChild("Knob", true) :: BasePart?
		if not knob then
			return nil
		end
		local g = Instance.new("BillboardGui")
		g.Name = "SpecialCounter"
		g.Size = UDim2.fromOffset(280, 30 * #Game.Roll.Special)
		-- Grows upward with each kind so the bottom line stays clear of the wall screen, and sits
		-- a few studs out from the wall (the lever faces the room) so the wall panels don't cut it.
		local facing = if lever:IsA("PVInstance") then lever:GetPivot().LookVector else Vector3.zero
		local inward = Vector3.new(facing.X, 0, facing.Z)
		inward = if inward.Magnitude > 0.5 then inward.Unit * 5 else Vector3.zero
		g.StudsOffsetWorldSpace = Vector3.new(0, 4 + 1.6 * #Game.Roll.Special, 0) + inward
		g.MaxDistance = 60
		g.LightInfluence = 0
		g.Adornee = knob
		local list = Instance.new("UIListLayout")
		list.VerticalAlignment = Enum.VerticalAlignment.Bottom
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = g
		for i, sp in Game.Roll.Special do
			local t = Instance.new("TextLabel")
			t.LayoutOrder = i
			if sp.Rainbow then
				rainbow(t)
			end
			t.BackgroundTransparency = 1
			t.Size = UDim2.new(1, 0, 0, 28)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = if sp.Rainbow then Color3.new(1, 1, 1) else sp.Color
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 2
			stroke.Parent = t
			t.Parent = g
			lines[sp.Id] = t
		end
		g.Parent = player:WaitForChild("PlayerGui")
		return g
	end
	while true do
		local count = player:GetAttribute("Rolls")
		if type(count) == "number" then
			local adornee = gui and gui.Adornee
			if not adornee or not adornee:IsDescendantOf(workspace) then
				if gui then
					gui:Destroy()
				end
				gui = build()
			end
			for _, sp in Game.Roll.Special do
				local t = lines[sp.Id]
				if t then
					t.Visible = Show.unlocked(sp, upgrades)
					local left = Show.untilSpecial(count, sp)
					t.Text = if left == 1 then ("NEXT: %s!"):format(sp.Name) else ("%s IN %d"):format(sp.Name, left)
				end
			end
		end
		task.wait(0.5)
	end
end

-- Rolled parts over every pad: the reel until they land, then they rise and turn.
function RollShow.start()
	task.spawn(counter)
	local start = os.clock()
	RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local now = workspace:GetServerTimeNow()
		for model in reels do
			if not model:IsDescendantOf(workspace) then
				clear(model)
			end
		end
		for _, model in CollectionService:GetTagged("Levitate") do
			if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
				continue
			end
			local base = model:GetAttribute("BaseCFrame")
			if typeof(base) ~= "CFrame" then
				continue
			end
			local revealAt = model:GetAttribute("RevealAt")
			local shownAt = model:GetAttribute("ShownAt")
			local at = if type(revealAt) == "number" then revealAt else 0
			if
				model:GetAttribute("Roller") == player.UserId
				and type(shownAt) == "number"
				and landedAt >= shownAt
				and landedAt < at
			then
				at = landedAt -- you landed (or skipped) before the server's timer
			end
			local r = reels[model]
			if not r then
				r = { shadow = nil, nextAt = 0, last = false, label = nil }
				reels[model] = r
			end
			if now < at then
				model:PivotTo(base - Vector3.new(0, 40, 0))
				local from = (if type(shownAt) == "number" then shownAt else at) + Show.Lever.Seconds
				if now >= from then
					stepReel(model, r, base, now, from, at, t)
				end
				continue
			end
			if r.shadow then
				r.shadow:Destroy()
				r.shadow = nil
			end
			if not r.label then
				r.label = makeLabel(model, base)
			end
			local rarityId = model:GetAttribute("RarityId")
			local cinematic = type(rarityId) == "string" and Show.is(rarityId, Show.CinematicFrom)
			local rise = (if cinematic then Show.Rise.Cinematic else Show.Rise.Normal)
				* Show.pace(model:GetAttribute("Fast") == true)
			local k = math.clamp((now - at) / rise, 0, 1)
			local eased = 1 - (1 - k) ^ 3
			local lift = -H.RollPad.FloatHeight * (1 - eased) + math.sin(t * 2) * 0.6 * eased
			local spin = t * 1.2 + (1 - eased) * 6
			model:PivotTo(base * CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, 0))
		end
	end)
end

return RollShow
