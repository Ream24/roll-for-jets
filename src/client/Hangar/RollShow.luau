--!strict
-- The roll show in the world (tasks 31 and 42, timings in Config/RollShow). UI/Roll/Reveal drives
-- your own roll: pull() when the result arrives, charge() during the tease, land() when the reel
-- stops, cinematic() for Mythic and up, stop() when the show ends or is skipped. start() runs the
-- reel on every pad for everyone: shadows of parts while it spins (the server hides the real part
-- under the pad until RevealAt), then the part rises with a label. Your land() can end yours early.
-- Each lever has its own pad (task 69): "Parts" (the RollStation) and "Supports" (the
-- SupportStation); functions that touch a pad take the lever, Parts by default.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Items = require(Shared:WaitForChild("Items"))
local Game = require(Config:WaitForChild("Game"))
local Show = require(Config:WaitForChild("RollShow"))
local GameSounds = require(Config:WaitForChild("GameSounds"))
local H = require(Config:WaitForChild("Hangars"))
local Fx3d = require(script.Parent.Parent:WaitForChild("VFX"):WaitForChild("Fx3d"))

local Sounds = require(script.Parent.Parent:WaitForChild("Supports"):WaitForChild("Sounds"))

local player = Players.LocalPlayer
local RollShow = {}

local landedAt: { [string]: number } = {} -- server time of your latest land per lever (a skip lands early)
local temp: { Instance } = {} -- parts and tweens of the current show, cleared by stop()
local cameraHeld = false

local STATIONS: { [string]: string } = { Parts = "RollStation", Supports = "SupportStation" }

-- Your hangar's station for a lever ("Parts" or "Supports").
function RollShow.station(lever: string?): Model?
	local root = workspace:FindFirstChild("Hangars")
	if not root then
		return nil
	end
	for _, h in root:GetDescendants() do
		if h:IsA("Model") and h:GetAttribute("OwnerUserId") == player.UserId then
			return h:FindFirstChild(STATIONS[lever or "Parts"] or "RollStation", true) :: Model?
		end
	end
	return nil
end
local station = RollShow.station

local function padTop(lever: string?): Vector3?
	local s = station(lever)
	local pad = s and s:FindFirstChild("Pad") :: BasePart?
	return pad and pad.Position + Vector3.new(0, 0.6, 0)
end

-- The origin of Astra's 3D pad effects: the top centre of the pad (assets/vfx/3d/README.md).
local function padOrigin(lever: string?): Vector3?
	local s = station(lever)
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
function RollShow.hasPad(lever: string?): boolean
	return padTop(lever) ~= nil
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
function RollShow.charge(rarityId: string, seconds: number, lever: string?)
	local at = padTop(lever)
	if not at then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local r = H.RollPad.Radius
	local origin = padOrigin(lever)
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
function RollShow.land(_rarityId: string, lever: string?)
	landedAt[lever or "Parts"] = workspace:GetServerTimeNow()
end

-- Mythic and up: the camera pulls in on the pad and a beam of the rarity's colour comes down.
function RollShow.cinematic(rarityId: string, seconds: number, lever: string?)
	local at = padTop(lever)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not at or not root then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local c = Show.Cinematic
	-- Astra's 3D beam and the tier's 3-second cinematic around the pad (task 49). Only the neon beam
	-- below is skipped when they play; the camera move stays.
	local origin = padOrigin(lever)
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
type Reel = { shadow: Model?, rim: Highlight?, nextAt: number, last: boolean, label: Instance?, built: boolean? }
local reels: { [Model]: Reel } = {}
local BUILD_SECONDS = GameSounds.Clips.Build[3] - GameSounds.Clips.Build[2]
local rng = Random.new()

-- One pool of shadows per lever (task 69): the parts pad flashes parts, the supports pad supports.
type Pool = { models: { Model }, weights: { number } }
local pools: { [string]: Pool } = {}
local function loadPool(lever: string): Pool?
	local p = pools[lever]
	if p and #p.models > 0 then
		return p
	end
	local folder = ReplicatedStorage:FindFirstChild("RollShadows")
	if not folder then
		return nil
	end
	p = { models = {}, weights = {} }
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and (m:GetAttribute("Lever") or "Parts") == lever then
			table.insert(p.models, m)
			-- Real odds fall off much faster; the bias keeps the big shapes coming.
			local o = (m:GetAttribute("Order") :: number?) or 1
			table.insert(p.weights, 1 / o ^ (2 * (1 - Show.Shadow.RareBias)))
		end
	end
	pools[lever] = p
	return if #p.models > 0 then p else nil
end

local function pickShadow(p: Pool): Model
	local total = 0
	for _, w in p.weights do
		total += w
	end
	local roll = rng:NextNumber() * total
	for i, w in p.weights do
		roll -= w
		if roll <= 0 then
			return p.models[i]
		end
	end
	return p.models[#p.models]
end

-- Rainbow text for the Rainbow roll (task 56).
function RollShow.rainbow(label: TextLabel)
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
	local part = Items.get(model:GetAttribute("ItemId"))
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
			RollShow.rainbow(name)
		end
	end
	if tier and part then
		local title = line(string.upper(tier.Name), 40, tier.Color:Lerp(Color3.new(1, 1, 1), 0.2), 2)
		line(("%s  •  %s"):format(part.Name, part.TypeName), 24, Color3.new(1, 1, 1), 3)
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
		if r.rim then
			r.rim:Destroy()
		end
		if r.label then
			r.label:Destroy()
		end
		reels[model] = nil
	end
end

-- One step of a pad's reel: swap the shadow when its time is up, and turn it.
local function stepReel(model: Model, r: Reel, base: CFrame, now: number, from: number, to: number, t: number)
	local pool = loadPool(tostring(model:GetAttribute("Lever") or "Parts"))
	if now >= r.nextAt and not r.last and pool then
		local u = math.clamp((now - from) / math.max(to - from, 0.1), 0, 1)
		local gap = (Show.Shadow.FirstGap + (Show.Shadow.LastGap - Show.Shadow.FirstGap) * u * u)
			* Show.pace(model:GetAttribute("Fast") == true)
		local source: Model? = nil
		if to - now <= gap * 1.2 then
			-- The last shadow is the real item's shape.
			r.last = true
			local item = Items.get(model:GetAttribute("ItemId"))
			local folder = ReplicatedStorage:FindFirstChild("RollShadows")
			source = item
				and folder
				and folder:FindFirstChild(("%s_%s"):format(tostring(item.RarityId), item.Type)) :: Model?
		end
		source = source or pickShadow(pool)
		if r.shadow then
			r.shadow:Destroy()
		end
		local shadow = (source :: Model):Clone()
		shadow.Parent = workspace
		r.shadow = shadow
		-- One rim light per pad, moved onto each new shadow: a fresh Highlight every swap blinked.
		local rim = r.rim
		if not rim or not rim.Parent then
			local made = Instance.new("Highlight")
			made.Name = "ReelRim"
			made.FillTransparency = 1
			made.OutlineTransparency = 0.1
			made.DepthMode = Enum.HighlightDepthMode.Occluded
			made.Parent = workspace
			rim = made
			r.rim = made
		end
		local special = specialOf(model:GetAttribute("Kind"))
		local h = rim :: Highlight
		h.OutlineColor = if special then special.Color else Show.Shadow.Outline
		h.Adornee = shadow
		r.nextAt = now + gap
		-- A click for every shape, a little lower as the reel slows, and a solid one for the last.
		Sounds.cue(if r.last then "LastTick" else "Tick", base.Position, 0.8 + 0.4 * u, nil, 1.15 - 0.2 * u)
	end
	if r.shadow then
		-- Tipped toward the viewer as it turns, so flat items (wings, boosters) show their shape
		-- instead of a thin edge.
		r.shadow:PivotTo(base * CFrame.Angles(0, t * 2.4, 0) * CFrame.Angles(math.rad(Show.Shadow.Tilt), 0, 0))
		-- The pad's glass light column sits in front of the shadow and hides an occluded rim, so
		-- up close (inside the hangar) the rim draws on top; from farther away it stays occluded,
		-- so it never shows through walls.
		if r.rim then
			local camera = workspace.CurrentCamera
			local near = camera ~= nil
				and (camera.CFrame.Position - base.Position).Magnitude <= Show.Shadow.RimOnTopWithin
			r.rim.DepthMode = if near then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
		end
	end
end

-- Rolled parts over every pad: the reel until they land, then they rise and turn.
function RollShow.start()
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
			local landed = landedAt[tostring(model:GetAttribute("Lever") or "Parts")] or -math.huge
			if
				model:GetAttribute("Roller") == player.UserId
				and type(shownAt) == "number"
				and landed >= shownAt
				and landed < at
			then
				at = landed -- you landed (or skipped) before the server's timer
			end
			local r = reels[model]
			if not r then
				r = { shadow = nil, rim = nil, nextAt = 0, last = false, label = nil }
				reels[model] = r
			end
			if now < at then
				model:PivotTo(base - Vector3.new(0, 40, 0))
				local from = (if type(shownAt) == "number" then shownAt else at) + Show.Lever.Seconds
				if now >= from then
					stepReel(model, r, base, now, from, at, t)
					local tier = model:GetAttribute("RarityId")
					if
						not r.built
						and at - now <= BUILD_SECONDS
						and model:GetAttribute("Fast") ~= true
						and type(tier) == "string"
						and Show.is(tier, GameSounds.BuildFrom)
					then
						r.built = true
						Sounds.cue("Build", base.Position)
					end
				end
				continue
			end
			if r.shadow then
				r.shadow:Destroy()
				r.shadow = nil
				if r.rim then
					r.rim:Destroy()
					r.rim = nil
				end
			end
			if not r.label then
				r.label = makeLabel(model, base)
				local tier = model:GetAttribute("RarityId")
				if now - at < 1 then
					Sounds.reveal(if type(tier) == "string" then tier else "Wooden", base.Position)
				end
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
