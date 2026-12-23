--!strict
-- The stations inside a hangar (phase 2, tasks 20-21): the roll levers and pad, the build bay,
-- and the shop, upgrade bench and leaderboard. Builds them and handles the server side of using
-- them. Every action checks that the player owns this hangar.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local H = require(Config:WaitForChild("Hangars"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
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

local function sign(parent: Instance, text: string, at: Vector3, facing: Vector3, width: number): TextLabel
	local Building = require(script.Parent:WaitForChild("Building")) :: any
	local p = part({
		Name = "StationSign",
		Size = Vector3.new(width, 2.6, 0.4),
		CFrame = CFrame.lookAt(at, at + facing),
		Color = Color3.fromRGB(12, 18, 36),
		CanQuery = false,
		CanCollide = false,
	}, parent)
	return Building.text(p, Enum.NormalId.Front, text, C.Trim, 40)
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

-- For a stand-in whose kit is solid itself.
local function passable(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
end

local function station(ctx: Context, key: string, parent: Instance): Model?
	return Kits.put(Art.Stations[key], ctx.center, parent)
end
---------------------------------------------------------------------------------------------
-- Roll: two levers, each with its own round pad and special-roll panel (task 69). The parts lever
-- rolls plane parts (all slots, or the one category the player picked); the supports lever rolls
-- only supports. The rolled item floats over that lever's pad (the client spins it).

export type LeverSpec = {
	Id: string, -- "Parts" or "Supports": the lever kind Roll.request takes
	Station: string, -- the station model's name (the client finds pads and panels by it)
	Lever: Vector3,
	Pad: Vector3,
	Panel: Vector3,
	Sign: string,
	Color: Color3?, -- knob and arm tint; nil keeps the classic red knob
}

local LEVERS: { LeverSpec } = {
	{
		Id = "Parts",
		Station = "RollStation",
		Lever = H.Stations.RollLever,
		Pad = H.Stations.RollPad,
		Panel = H.Stations.RollPanel,
		Sign = "ROLL",
	},
	{
		Id = "Supports",
		Station = "SupportStation",
		Lever = H.Stations.SupportLever,
		Pad = H.Stations.SupportPad,
		Panel = H.Stations.SupportPanel,
		Sign = "SUPPORTS",
		Color = SupportsConfig.LeverColor,
	},
}

local function lever(ctx: Context, spec: LeverSpec, parent: Instance): (BasePart, ProximityPrompt, TextLabel)
	local at = ctx.center + spec.Lever
	local holder = Instance.new("Model")
	holder.Name = "RollLever"
	holder:SetAttribute("Lever", spec.Id)
	holder.Parent = parent
	local inward = Vector3.new(1, 0, 0) -- levers stand on the left wall, facing the middle
	local tint = spec.Color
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
		Color = if tint then tint:Lerp(C.SteelDark, 0.55) else C.Paint,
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
	-- The arm turns about the hub (X axis). Up and back is ready; forward and down is pulled. The
	-- server never moves it: it stamps PulledAt and every client swings it smoothly (Hangar/Levers).
	local hinge = at + Vector3.new(0, 5, 0)
	local arm = part({
		Name = "Arm",
		Size = Vector3.new(0.5, 6, 0.5),
		CFrame = CFrame.new(hinge) * CFrame.new(0, 3, 0),
		Color = Color3.fromRGB(210, 216, 226),
		Material = Enum.Material.Metal,
		CanCollide = false,
	}, holder)
	local knob = part({
		Name = "Knob",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.8, 1.8, 1.8),
		CFrame = arm.CFrame * CFrame.new(0, 3.2, 0),
		Color = tint or Color3.fromRGB(220, 40, 40),
		Material = if tint then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CanCollide = false,
	}, holder)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = arm, knob
	weld.Parent = knob
	knob.Anchored = false
	knob.Massless = true
	if tint then
		local light = Instance.new("PointLight")
		light.Color = tint
		light.Range = 10
		light.Brightness = 1.2
		light.Parent = knob
	end
	arm:SetAttribute("Hinge", hinge)
	local pp = prompt(
		holder:FindFirstChild("Housing") :: Instance,
		"Pull",
		if spec.Id == "Supports" then "Roll supports" else "Roll parts",
		"Roll"
	)
	pp:SetAttribute("Lever", spec.Id)
	local label = sign(holder, spec.Sign, at + Vector3.new(-1.4, 14.5, 0), inward, 7) -- above the arm's reach
	if useArt then
		hideAll(holder, { StationSign = true }) -- before the kit goes in, or it would hide that too
		local base = Art.Stations.RollLever
		local kit =
			Kits.put({ Kit = base.Kit, At = spec.Lever + Vector3.new(0, 0.45, 0), Yaw = base.Yaw }, ctx.center, holder)
		if kit then
			-- The kit's arm and knob ride on the stand-in arm, which the clients swing.
			for _, piece in kit:GetChildren() do
				if piece:IsA("BasePart") and (piece.Name:find("^Arm_") or piece.Name:find("^Knob_")) then
					local ride = Instance.new("WeldConstraint")
					ride.Part0, ride.Part1 = arm, piece
					ride.Parent = piece
					piece.Anchored = false
					piece.Massless = true
					if tint and piece.Name:find("^Knob_") then
						piece.Color = tint
					end
				end
			end
		end
	end
	return arm, pp, label
end

-- The special-roll panel beside a lever (task 69): a screen on a post. The client draws that
-- lever's own counters on it (Gold, Rainbow and Ultra rolls; Hangar/Levers).
local function specialPanel(ctx: Context, spec: LeverSpec, parent: Instance)
	local at = ctx.center + spec.Panel
	local inward = Vector3.new(1, 0, 0)
	local holder = Instance.new("Model")
	holder.Name = "SpecialPanel"
	holder:SetAttribute("Lever", spec.Id)
	holder.Parent = parent
	part({
		Name = "Post",
		Size = Vector3.new(0.6, 3.4, 0.6),
		Position = at + Vector3.new(0, 1.7, 0),
		Color = C.SteelDark,
		Material = Enum.Material.Metal,
	}, holder)
	local frame = part({
		Name = "Frame",
		Size = Vector3.new(6.4, 4.6, 0.5),
		CFrame = CFrame.lookAt(at + Vector3.new(0, 5.6, 0), at + Vector3.new(0, 5.6, 0) + inward),
		Color = spec.Color or C.Trim,
		Material = Enum.Material.Metal,
	}, holder)
	local screen = part({
		Name = "Screen",
		Size = Vector3.new(6, 4.2, 0.2),
		CFrame = frame.CFrame * CFrame.new(0, 0, -0.2),
		Color = Color3.fromRGB(8, 12, 28),
		Material = Enum.Material.SmoothPlastic, -- not Glass: glass hides SurfaceGui text
		CanQuery = false,
	}, holder)
	screen.CastShadow = false
end

local CATEGORY_NAMES: { [string]: string } = {}
for _, slot in Slots.List do
	CATEGORY_NAMES[slot.Id] = string.upper(slot.Name)
end

local function rollStation(ctx: Context, spec: LeverSpec, parent: Instance)
	local center = ctx.center
	local padAt = center + spec.Pad
	local holder = Instance.new("Model")
	holder.Name = spec.Station
	holder:SetAttribute("Lever", spec.Id)
	holder.Parent = parent
	local r = H.RollPad.Radius
	local idle = spec.Color or Color3.fromRGB(81, 237, 255)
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
		Color = idle,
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
		local base = Art.Stations.RollPad
		-- The kit is centered on its pad: only its height comes from the art table.
		local kit = Kits.put({ Kit = base.Kit, At = spec.Pad + Vector3.new(0, base.At.Y, 0) }, center, holder)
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

	local arm, pp, label = lever(ctx, spec, holder)
	specialPanel(ctx, spec, holder)

	-- The parts lever's sign names its category (task 69): "ROLL · ENGINE".
	if spec.Id == "Parts" then
		local watched: Player? = nil
		local conn: RBXScriptConnection? = nil
		task.spawn(function()
			while holder.Parent do
				local owner = ctx.owner()
				if owner ~= watched then
					if conn then
						conn:Disconnect()
						conn = nil
					end
					watched = owner
					local function refresh()
						local c = owner and owner:GetAttribute("RollCategory")
						label.Text = if type(c) == "string" and CATEGORY_NAMES[c]
							then ("ROLL · %s"):format(CATEGORY_NAMES[c])
							else "ROLL · ALL"
					end
					if owner then
						conn = owner:GetAttributeChangedSignal("RollCategory"):Connect(refresh)
					end
					refresh()
				end
				task.wait(1)
			end
		end)
	end

	local showing: Model? = nil
	-- The rolled item waits under the pad until the roller's show lands (RollShow.landSeconds), then
	-- every client raises it (client Hangar/RollShow, tag "Levitate"). The ring changes colour then
	-- too, so nothing on the pad spoils the reveal.
	local function show(player: Player, result: { [string]: any })
		local Plane = server("Plane")
		local model = Plane and Plane.partModel(result.ItemId)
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
		model:SetAttribute("ItemId", result.ItemId)
		model:SetAttribute("Lever", spec.Id)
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

	-- One roll at a time: the lever stays off until the item has landed, its cinematic has played
	-- and you've had RollShow.MinView seconds to see it (Ream: a quick second pull skipped it).
	local busyUntil = 0
	local function use(player: Player, manual: boolean)
		if ctx.owner() ~= player or os.clock() < busyUntil then
			return
		end
		local Roll = server("Roll")
		local result = Roll and Roll.request(player, spec.Id)
		if result then
			if manual then
				-- Auto roll keeps pulling the lever you used last (task 69).
				player:SetAttribute("AutoLever", spec.Id)
			end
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
			-- Every client swings the arm from this stamp (smooth on their own frames; Hangar/Levers).
			arm:SetAttribute("PulledAt", workspace:GetServerTimeNow())
			arm:SetAttribute("Fast", fast or nil)
			show(player, result)
		end
	end
	pp.Triggered:Connect(function(player)
		use(player, true)
	end)
	-- Auto roll (the AUTO button; player attribute "AutoRoll", set by server Roll): pulls the lever
	-- the owner used last ("AutoLever", parts by default) whenever it is free and they aren't flying.
	task.spawn(function()
		while holder.Parent do
			local owner = ctx.owner()
			local which = owner and owner:GetAttribute("AutoLever")
			if
				owner
				and owner:GetAttribute("AutoRoll") == true
				and owner:GetAttribute("Flying") ~= true
				and (which or "Parts") == spec.Id
				and os.clock() >= busyUntil
			then
				use(owner, false)
			end
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------------------------------------
-- Build bay: your plane on the stand, made from the parts you've fitted. One prompt per slot.

local DISPLAY_SCALE = 1.6
local DISPLAY_CLEARANCE = 0.4 -- studs between the plane's lowest point and the stand
local SLOT_GHOST: { [string]: Vector3 } = {
	Hull = Vector3.new(3, 3, 11),
	Wings = Vector3.new(16, 0.6, 3.4),
	Engine = Vector3.new(2.6, 2.6, 2.4),
	FuelTank = Vector3.new(1.8, 1.8, 3.6),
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
	local trim = part({
		Name = "StandTrim",
		Size = Vector3.new(26.4, 0.3, 26.4),
		Position = at + Vector3.new(0, 1.65, 0),
		Color = C.Trim,
		Material = Enum.Material.Metal,
	}, holder)
	local oldGantry = prop("Gantry", at, Vector3.new(0, 0, -1), 1.7, Vector3.new(36, 30, 6), holder)
	-- This sign stands on the floor, so it blocks; the others hang overhead.
	local floorSign = sign(holder, "BUILD BAY", at + Vector3.new(0, 1.6, -20.6), Vector3.new(0, 0, -1), 12)
	local signPart = floorSign:FindFirstAncestorWhichIsA("BasePart")
	if signPart then
		signPart.CanCollide = true
	end

	local planeHolder = Instance.new("Model")
	planeHolder.Name = "Display"
	planeHolder.Parent = holder
	local slotsFolder = Instance.new("Folder")
	slotsFolder.Name = "Slots"
	slotsFolder.Parent = holder
	local rootCF = CFrame.new(at + Vector3.new(0, 6.5, 0))
	local standTop = trim.Position.Y + trim.Size.Y / 2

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
			-- The kit's console stands elsewhere: these two would block empty air.
			for _, p in { "ConsoleBase", "ConsoleScreen" } do
				(holder:FindFirstChild(p) :: BasePart).CanCollide = false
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

	local function refresh(equipped: { [string]: string }?, mounts: { [string]: string }?)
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
			local model: Model = Plane.build(eq, mounts)
			model:ScaleTo(DISPLAY_SCALE)
			model:PivotTo(rootCF)
			-- Belly supports (task 70) hang low: lift the plane if one would reach into the stand.
			local box, size = model:GetBoundingBox()
			local lift = standTop + DISPLAY_CLEARANCE - (box.Position.Y - size.Y / 2)
			if lift > 0 then
				model:PivotTo(rootCF + Vector3.new(0, lift, 0))
			end
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = d.Transparency < 1 -- you walk around the plane, not through it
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
			passable(shop)
		end
		if station(ctx, "UpgradeBench", parent) then
			hideAll(bench)
			passable(bench)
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
function Stations.build(ctx: Context): (equipped: { [string]: string }?, mounts: { [string]: string }?) -> ()
	local folder = Instance.new("Model")
	folder.Name = "Stations"
	folder.Parent = ctx.model
	useArt = Kits.ready(STATION_KITS)
	for _, spec in LEVERS do
		rollStation(ctx, spec, folder)
	end
	utilities(ctx, folder)
	return buildBay(ctx, folder)
end

return Stations
