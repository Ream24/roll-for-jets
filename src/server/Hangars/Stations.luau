--!strict
-- The stations inside a hangar (phase 2, tasks 20-21): the roll levers and pad, the build bay,
-- and the shop, upgrade bench and leaderboard. Builds them and handles the server side of using
-- them. Every action checks that the player owns this hangar.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local H = require(Config:WaitForChild("Hangars"))
local Rarities = require(Config:WaitForChild("Rarities"))
local RollShow = require(Config:WaitForChild("RollShow"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Art = require(Config:WaitForChild("HangarArt"))
local Kits = require(script.Parent:WaitForChild("Kits"))

local C = H.Colors
local Stations = {}

export type Context = {
	index: number,
	center: Vector3,
	model: Model,
	owner: () -> Player?,
}

local function server(name: string): any?
	local m = script.Parent.Parent:FindFirstChild(name)
	return if m then require(m) :: any else nil
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function prompt(parent: Instance, action: string, object: string, station: string): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.MaxActivationDistance = H.PromptDistance
	pp.RequiresLineOfSight = false
	pp.HoldDuration = 0
	pp:SetAttribute("Station", station)
	pp.Parent = parent
	return pp
end

-- A prop from ServerStorage.HangarProps (generated models kept in the place), scaled, turned so
-- its front faces `facing`, standing on the floor at `at`. A plain stand-in block if it's missing.
local function prop(name: string, at: Vector3, facing: Vector3, scale: number, size: Vector3, parent: Instance): Model
	local folder = ServerStorage:FindFirstChild("HangarProps")
	local source = folder and folder:FindFirstChild(name)
	local m: Model
	if source and source:IsA("Model") then
		m = source:Clone()
		m:ScaleTo(m:GetScale() * scale)
		local bcf = m:GetBoundingBox()
		local cur = Vector3.new(bcf.LookVector.X, 0, bcf.LookVector.Z).Unit
		local yaw = function(v: Vector3): number
			return math.atan2(-v.X, -v.Z)
		end
		local c = bcf.Position
		m:PivotTo(CFrame.new(c) * CFrame.Angles(0, yaw(facing) - yaw(cur), 0) * CFrame.new(-c) * m:GetPivot())
		local cf, sz = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + (at - cf.Position) + Vector3.new(0, sz.Y / 2 + 0.45, 0))
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
	else
		m = Instance.new("Model")
		part({
			Name = "StandIn",
			Size = size,
			CFrame = CFrame.lookAt(
				at + Vector3.new(0, size.Y / 2 + 0.45, 0),
				at + Vector3.new(0, size.Y / 2 + 0.45, 0) + facing
			),
			Color = C.Paint,
			Material = Enum.Material.Metal,
		}, m)
	end
	m.Name = name
	m.Parent = parent
	return m
end

local function sign(parent: Instance, text: string, at: Vector3, facing: Vector3, width: number)
	local Building = require(script.Parent:WaitForChild("Building")) :: any
	local p = part({
		Name = "StationSign",
		Size = Vector3.new(width, 2.6, 0.4),
		CFrame = CFrame.lookAt(at, at + facing),
		Color = Color3.fromRGB(12, 18, 36),
		CanQuery = false,
		CanCollide = false,
	}, parent)
	Building.text(p, Enum.NormalId.Front, text, C.Trim, 40)
end

---------------------------------------------------------------------------------------------
-- Astra's station kits (task 25) over the stand-ins. The stand-ins keep their jobs (prompts,
-- the lever's moving arm, the pad's colour) but go invisible; the kits follow them.

local STATION_KITS = {
	"RollLever",
	"RollPad",
	"BuildStand",
	"Gantry",
	"BuildConsole",
	"ShopCounter",
	"UpgradeBench",
	"LeaderboardFrame",
}
local useArt = false

local function hideAll(root: Instance, keep: { [string]: boolean }?)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not (keep and keep[d.Name]) then
			Kits.hide(d)
		end
	end
end

local function station(ctx: Context, key: string, parent: Instance): Model?
	return Kits.put(Art.Stations[key], ctx.center, parent)
end
---------------------------------------------------------------------------------------------
-- Roll: two levers and a round pad. The rolled part floats over the pad (the client spins it).

local function lever(ctx: Context, at: Vector3, golden: boolean, parent: Instance): (BasePart, ProximityPrompt)
	local holder = Instance.new("Model")
	holder.Name = if golden then "LuckyLever" else "RollLever"
	holder.Parent = parent
	local inward = Vector3.new(1, 0, 0) -- levers stand on the left wall, facing the middle
	part({
		Name = "Base",
		Size = Vector3.new(3, 1.2, 4),
		Position = at + Vector3.new(0, 0.6, 0),
		Color = C.SteelDark,
		Material = Enum.Material.DiamondPlate,
	}, holder)
	part({
		Name = "Housing",
		Size = Vector3.new(2.2, 4.4, 2.2),
		Position = at + Vector3.new(0, 3.4, 0),
		Color = if golden then Color3.fromRGB(120, 86, 20) else C.Paint,
		Material = Enum.Material.Metal,
	}, holder)
	part({
		Name = "Hub",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.6, 1.6, 1.6),
		CFrame = CFrame.new(at + Vector3.new(0, 5, 0)) * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.SteelDark,
		Material = Enum.Material.Metal,
	}, holder)
	-- The arm turns about the hub (X axis). Up and back is ready; forward and down is pulled.
	local hinge = at + Vector3.new(0, 5, 0)
	local arm = part({
		Name = "Arm",
		Size = Vector3.new(0.5, 6, 0.5),
		CFrame = CFrame.new(hinge) * CFrame.Angles(0, 0, 0) * CFrame.new(0, 3, 0),
		Color = if golden then Color3.fromRGB(255, 200, 40) else Color3.fromRGB(210, 216, 226),
		Material = if golden then Enum.Material.Foil else Enum.Material.Metal,
		CanCollide = false,
	}, holder)
	local knob = part({
		Name = "Knob",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.8, 1.8, 1.8),
		CFrame = arm.CFrame * CFrame.new(0, 3.2, 0),
		Color = if golden then Color3.fromRGB(255, 205, 50) else Color3.fromRGB(220, 40, 40),
		Material = if golden then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CanCollide = false,
	}, holder)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = arm, knob
	weld.Parent = knob
	knob.Anchored = false
	if golden then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 200, 60)
		light.Range = 10
		light.Brightness = 1.2
		light.Parent = knob
	end
	arm:SetAttribute("Hinge", hinge)
	local pp = prompt(holder:FindFirstChild("Housing") :: Instance, "Pull", "Roll", "Roll")
	sign(holder, if golden then "LUCKY" else "ROLL", at + Vector3.new(-1.4, 14.5, 0), inward, 6) -- above the arm's reach
	if useArt then
		hideAll(holder, { StationSign = true }) -- before the kit goes in, or it would hide that too
		local kit = station(ctx, if golden then "LuckyLever" else "RollLever", holder)
		if kit then
			-- The kit's arm and knob ride on the stand-in arm, which pull() swings.
			for _, piece in kit:GetChildren() do
				if piece:IsA("BasePart") and (piece.Name:find("^Arm_") or piece.Name:find("^Knob_")) then
					local ride = Instance.new("WeldConstraint")
					ride.Part0, ride.Part1 = arm, piece
					ride.Parent = piece
					piece.Anchored = false
					piece.Massless = true
				end
			end
		end
	end
	return arm, pp
end

local function pull(arm: BasePart)
	local hinge = arm:GetAttribute("Hinge") :: Vector3
	local up = CFrame.new(hinge) * CFrame.new(0, 3, 0)
	local down = CFrame.new(hinge) * CFrame.Angles(0, 0, math.rad(-100)) * CFrame.new(0, 3, 0)
	local t1 =
		TweenService:Create(arm, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = down })
	t1:Play()
	t1.Completed:Once(function()
		TweenService:Create(arm, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = up })
			:Play()
	end)
end

local function rollStation(ctx: Context, parent: Instance)
	local center = ctx.center
	local padAt = center + H.Stations.RollPad
	local holder = Instance.new("Model")
	holder.Name = "RollStation"
	holder.Parent = parent
	local r = H.RollPad.Radius
	part({
		Name = "PadBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, r * 2 + 1.4, r * 2 + 1.4),
		CFrame = CFrame.new(padAt + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = C.SteelDark,
		Material = Enum.Material.DiamondPlate,
	}, holder)
	local ring = part({
		Name = "PadRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, r * 2, r * 2),
		CFrame = CFrame.new(padAt + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(81, 237, 255),
		Material = Enum.Material.Neon,
	}, holder)
	local disc = part({
		Name = "Pad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, r * 2 - 1.6, r * 2 - 1.6),
		CFrame = CFrame.new(padAt + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(20, 28, 52),
		Material = Enum.Material.Glass,
		Reflectance = 0.2,
	}, holder)
	local glow = Instance.new("PointLight")
	glow.Color = ring.Color
	glow.Range = 16
	glow.Brightness = 1.5
	glow.Parent = disc
	local beam = part({
		Name = "Beam",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(14, r * 1.4, r * 1.4),
		CFrame = CFrame.new(padAt + Vector3.new(0, 7.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = ring.Color,
		Material = Enum.Material.ForceField,
		Transparency = 0.6,
		CanCollide = false,
		CanQuery = false,
	}, holder)
	beam.CastShadow = false
	if useArt then
		local kit = station(ctx, "RollPad", holder)
		local kitRing = kit and kit:FindFirstChild("Pad_Ring") :: BasePart?
		if kit then
			for _, p in { "PadBase", "PadRing", "Pad" } do
				Kits.hide(holder:FindFirstChild(p) :: BasePart)
			end
		end
		if kitRing then
			kitRing.Color = ring.Color
			ring:GetPropertyChangedSignal("Color"):Connect(function()
				kitRing.Color = ring.Color
			end)
		end
	end

	local arm, pp = lever(ctx, center + H.Stations.RollLever, false, holder)

	local idle = Color3.fromRGB(81, 237, 255)
	local showing: Model? = nil
	-- The rolled part waits under the pad until the roller's show lands (RollShow.landSeconds), then
	-- every client raises it (client Hangar/RollShow, tag "Levitate"). The ring changes colour then
	-- too, so nothing on the pad spoils the reveal.
	local function show(player: Player, result: { [string]: any })
		local Plane = server("Plane")
		local model = Plane and Plane.partModel(result.PartId)
		if not model then
			return
		end
		if showing then
			showing:Destroy()
		end
		local _, size = model:GetBoundingBox()
		local fit = 7 / math.max(size.X, size.Y, size.Z, 0.1) -- about 7 studs across
		model:ScaleTo(model:GetScale() * fit)
		local base = padAt + Vector3.new(0, H.RollPad.FloatHeight, 0)
		local fast = player:GetAttribute("FastSpin") == true
		local land = if result.RarityId then RollShow.landSeconds(result.RarityId, fast) else 0
		model:PivotTo(CFrame.new(base - Vector3.new(0, 40, 0))) -- hidden until it lands
		model:SetAttribute("BaseCFrame", CFrame.new(base))
		model:SetAttribute("RarityId", result.RarityId)
		model:SetAttribute("PartId", result.PartId)
		model:SetAttribute("Kind", result.Kind)
		model:SetAttribute("Fast", fast or nil) -- every client speeds up the rise (task 57)
		model:SetAttribute("Roller", player.UserId)
		model:SetAttribute("ShownAt", workspace:GetServerTimeNow())
		model:SetAttribute("RevealAt", workspace:GetServerTimeNow() + land)
		CollectionService:AddTag(model, "Levitate")
		model.Parent = holder
		showing = model
		local color = if result.RarityId then Rarities.ById[result.RarityId].Color else Color3.fromRGB(200, 150, 90)
		task.delay(land, function()
			if showing == model then
				ring.Color, glow.Color, beam.Color = color, color, color
			end
		end)
		local stay = RollShow.cinematicSeconds(result.RarityId or "Common", fast)
			+ H.RollPad.ShowSeconds * RollShow.pace(fast)
		task.delay(land + stay, function()
			if showing == model then
				model:Destroy()
				showing = nil
				ring.Color, glow.Color, beam.Color = idle, idle, idle
			end
		end)
	end

	-- One roll at a time: the lever stays off until the part has landed, its cinematic has played
	-- and you've had RollShow.MinView seconds to see it (Ream: a quick second pull skipped it).
	local busyUntil = 0
	local function use(player: Player)
		if ctx.owner() ~= player or os.clock() < busyUntil then
			return
		end
		local Roll = server("Roll")
		local result = Roll and Roll.request(player)
		if result then
			local rarity = result.RarityId or "Common"
			local fast = player:GetAttribute("FastSpin") == true
			local hold = RollShow.landSeconds(rarity, fast)
				+ RollShow.cinematicSeconds(rarity, fast)
				+ RollShow.MinView * RollShow.pace(fast)
			busyUntil = os.clock() + hold
			pp.Enabled = false
			task.delay(hold, function()
				pp.Enabled = true
			end)
			pull(arm)
			show(player, result)
		end
	end
	pp.Triggered:Connect(use)
	-- Auto roll (the AUTO button; player attribute "AutoRoll", set by server Roll): pulls for the
	-- owner whenever the lever is free and they aren't flying.
	task.spawn(function()
		while holder.Parent do
			local owner = ctx.owner()
			if
				owner
				and owner:GetAttribute("AutoRoll") == true
				and owner:GetAttribute("Flying") ~= true
				and os.clock() >= busyUntil
			then
				use(owner)
			end
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------------------------------------
-- Build bay: your plane on the stand, made from the parts you've fitted. One prompt per slot.

local DISPLAY_SCALE = 1.6
local SLOT_GHOST: { [string]: Vector3 } = {
	Hull = Vector3.new(3, 3, 11),
	Wings = Vector3.new(16, 0.6, 3.4),
	Engine = Vector3.new(2.6, 2.6, 2.4),
	FuelTank = Vector3.new(1.8, 1.8, 3.6),
	Weapon = Vector3.new(1, 1, 3),
}

local function buildBay(ctx: Context, parent: Instance)
	local at = ctx.center + H.Stations.BuildBay
	local holder = Instance.new("Model")
	holder.Name = "BuildBay"
	holder.Parent = parent
	for _, s in { -1, 1 } do
		part({
			Name = "BayLine",
			Size = Vector3.new(1, 0.14, 40),
			Position = at + Vector3.new(s * 19, 0.45, 0),
			Color = C.Line,
			CanQuery = false,
		}, holder)
		part({
			Name = "BayLine",
			Size = Vector3.new(38, 0.14, 1),
			Position = at + Vector3.new(0, 0.45, s * 20),
			Color = C.Line,
			CanQuery = false,
		}, holder)
	end
	part({
		Name = "Stand",
		Size = Vector3.new(26, 1.6, 26),
		Position = at + Vector3.new(0, 0.8, 0),
		Color = C.SteelDark,
		Material = Enum.Material.DiamondPlate,
	}, holder)
	part({
		Name = "StandTrim",
		Size = Vector3.new(26.4, 0.3, 26.4),
		Position = at + Vector3.new(0, 1.65, 0),
		Color = C.Trim,
		Material = Enum.Material.Metal,
	}, holder)
	local oldGantry = prop("Gantry", at, Vector3.new(0, 0, -1), 1.7, Vector3.new(36, 30, 6), holder)
	sign(holder, "BUILD BAY", at + Vector3.new(0, 1.6, -20.6), Vector3.new(0, 0, -1), 12)

	local planeHolder = Instance.new("Model")
	planeHolder.Name = "Display"
	planeHolder.Parent = holder
	local slotsFolder = Instance.new("Folder")
	slotsFolder.Name = "Slots"
	slotsFolder.Parent = holder
	local rootCF = CFrame.new(at + Vector3.new(0, 6.5, 0))

	-- Ghost outlines show where a slot is still empty. One console in front of the stand opens
	-- the build panel (client), with a tab per slot: stacked prompts on the plane would hide each other.
	local ghosts: { [string]: BasePart } = {}
	local frame = Build.Airframes[Build.DefaultAirframe]
	for _, slotId in frame.Slots do
		local ghost = part({
			Name = slotId,
			Size = (SLOT_GHOST[slotId] or Vector3.new(2, 2, 2)) * DISPLAY_SCALE,
			CFrame = rootCF,
			Color = Color3.fromRGB(81, 237, 255),
			Material = Enum.Material.ForceField,
			Transparency = 0.2,
			CanCollide = false,
			CanQuery = false,
		}, slotsFolder)
		ghost.CastShadow = false
		ghosts[slotId] = ghost
	end
	local consoleAt = at + Vector3.new(0, 0, -16)
	part({
		Name = "ConsoleBase",
		Size = Vector3.new(4, 3.2, 2),
		Position = consoleAt + Vector3.new(0, 1.6, 0),
		Color = C.SteelDark,
		Material = Enum.Material.DiamondPlate,
	}, holder)
	local screen = part({
		Name = "ConsoleScreen",
		Size = Vector3.new(3.6, 2.2, 0.3),
		CFrame = CFrame.new(consoleAt + Vector3.new(0, 3.9, -0.3)) * CFrame.Angles(math.rad(-25), math.pi, 0),
		Color = Color3.fromRGB(81, 237, 255),
		Material = Enum.Material.Neon,
	}, holder)
	local Building = require(script.Parent:WaitForChild("Building")) :: any
	local screenText = Building.text(screen, Enum.NormalId.Front, "BUILD", Color3.fromRGB(12, 18, 36), 60)
	-- The prompt sits on whichever screen is visible: Astra's console screen is 6.68 studs off centre.
	local promptHost: BasePart = screen
	if useArt then
		local stand = station(ctx, "BuildStand", holder)
		local gantry = station(ctx, "Gantry", holder)
		local kitConsole = station(ctx, "BuildConsole", holder)
		if stand and gantry and kitConsole then
			for _, p in { "Stand", "StandTrim", "ConsoleBase", "ConsoleScreen" } do
				Kits.hide(holder:FindFirstChild(p) :: BasePart)
			end
			oldGantry:Destroy()
			-- The console's label moves onto the kit's screen.
			local kitScreen = kitConsole:FindFirstChild("ConsoleScreen")
			local gui = screenText.Parent :: SurfaceGui
			if kitScreen and kitScreen:IsA("BasePart") then
				gui.Parent = kitScreen
				gui.Face = Enum.NormalId.Front
				promptHost = kitScreen
			end
		end
	end
	local console = prompt(promptHost, "Build", "Your plane", "Build")
	console.Triggered:Connect(function(player)
		if ctx.owner() ~= player then
			return
		end
		local Data = server("Data")
		local profile = Data and Data.get(player)
		local PlaneStats = require(Shared:WaitForChild("PlaneStats")) :: any
		local missing = profile and PlaneStats.missing(profile.Equipped) or {}
		Remotes.HangarEvent:FireClient(player, { Type = "OpenFit", SlotId = missing[1] or frame.Slots[1] })
	end)

	local function refresh(equipped: { [string]: string }?)
		planeHolder:ClearAllChildren()
		local Plane = server("Plane")
		local PlaneStats = require(Shared:WaitForChild("PlaneStats")) :: any
		local eq = equipped or {}
		local missing = #PlaneStats.missing(eq)
		screenText.Text = if equipped == nil
			then "BUILD"
			elseif missing > 0 then ("%d TO FIT"):format(missing)
			else "READY"
		if Plane then
			local model: Model = Plane.build(eq)
			model:ScaleTo(DISPLAY_SCALE)
			model:PivotTo(rootCF)
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
				elseif d:IsA("Constraint") or d:IsA("WeldConstraint") or d:IsA("JointInstance") then
					d:Destroy()
				end
			end
			model.Parent = planeHolder
			-- Move each ghost onto its slot's attachment; hide it once the slot is fitted.
			local root = model.PrimaryPart
			for slotId, ghost in ghosts do
				local attach = root and root:FindFirstChild("Attach_" .. slotId)
				if attach and attach:IsA("Attachment") then
					ghost.CFrame = attach.WorldCFrame
				end
				ghost.Transparency = if PlaneStats.fitted(eq, slotId) then 1 else 0.2
			end
		end
	end
	refresh(nil)
	return refresh
end

---------------------------------------------------------------------------------------------
-- Shop, upgrades and leaderboard: smaller props with prompts. The client opens their panels.

local function utilities(ctx: Context, parent: Instance)
	local c = ctx.center
	local shop = prop("ShopCounter", c + H.Stations.Shop, Vector3.new(-1, 0, 0), 0.85, Vector3.new(6, 6, 9), parent)
	prompt(shop.PrimaryPart or shop:FindFirstChildWhichIsA("BasePart", true) :: Instance, "Open", "Shop", "Shop")
	sign(parent, "SHOP", c + H.Stations.Shop + Vector3.new(3.5, 11, 0), Vector3.new(-1, 0, 0), 7)
	local bench =
		prop("UpgradeBench", c + H.Stations.Upgrades, Vector3.new(-1, 0, 0), 0.95, Vector3.new(4, 6, 7), parent)
	prompt(
		bench.PrimaryPart or bench:FindFirstChildWhichIsA("BasePart", true) :: Instance,
		"Open",
		"Upgrades",
		"Upgrades"
	)
	sign(parent, "UPGRADES", c + H.Stations.Upgrades + Vector3.new(2.5, 11, 0), Vector3.new(-1, 0, 0), 9)
	if useArt then
		if station(ctx, "ShopCounter", parent) then
			hideAll(shop)
		end
		if station(ctx, "UpgradeBench", parent) then
			hideAll(bench)
		end
	end
	local facing = Vector3.new(-1, 0, 0) -- the board hangs on the right wall, facing the middle
	local board = prop("Scoreboard", c + H.Stations.Leaderboard, facing, 1.2, Vector3.new(2, 16, 16), parent)
	board.Name = "Leaderboard"
	-- Astra's frame carries its own LeaderboardScreen, which the board draws on.
	if useArt and station(ctx, "LeaderboardFrame", parent) then
		board:Destroy()
		return
	end
	-- Task 26 (Astra) draws the board on a part named LeaderboardScreen, laid over the prop's screen.
	local screenPart: BasePart? = nil
	for _, d in board:GetDescendants() do
		if d:IsA("BasePart") and d.Name:lower():find("screen", 1, true) then
			screenPart = d
		end
	end
	if screenPart then
		-- How far the screen part reaches along a world direction, from its center
		local function reach(dir: Vector3): number
			local cf, s = screenPart.CFrame, screenPart.Size
			return math.abs(cf.RightVector:Dot(dir)) * s.X / 2
				+ math.abs(cf.UpVector:Dot(dir)) * s.Y / 2
				+ math.abs(cf.LookVector:Dot(dir)) * s.Z / 2
		end
		local side = Vector3.new(0, 1, 0):Cross(facing)
		local at = screenPart.Position + facing * (reach(facing) + 0.15)
		local face = part({
			Name = "LeaderboardScreen",
			Size = Vector3.new(reach(side) * 2 * 0.9, reach(Vector3.yAxis) * 2 * 0.86, 0.2),
			CFrame = CFrame.lookAt(at, at + facing),
			Color = Color3.fromRGB(8, 12, 28),
			Material = Enum.Material.SmoothPlastic, -- not Glass: glass hides SurfaceGui text
		}, parent)
		face.CastShadow = false
	end
end

-- Builds every station in a hangar. Returns refreshBay(equipped) to redraw the build bay.
function Stations.build(ctx: Context): (equipped: { [string]: string }?) -> ()
	local folder = Instance.new("Model")
	folder.Name = "Stations"
	folder.Parent = ctx.model
	useArt = Kits.ready(STATION_KITS)
	rollStation(ctx, folder)
	utilities(ctx, folder)
	return buildBay(ctx, folder)
end

return Stations
