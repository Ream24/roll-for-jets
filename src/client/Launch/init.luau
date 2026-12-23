--!strict
-- The launch (task 22, Kestrel takeoff #106), client side. Every plane tagged "Taxiing" is moved
-- along the shared launch path (src/shared/Taxi) each frame from the server's start time, so it
-- rolls, lifts off and climbs the same way for everyone. The server holds the plane anchored and
-- places it at the flight start when the takeoff ends; nothing here decides anything.
--
-- On top of the path, for every viewer: landing gear (a nose strut and two mains, sized from the
-- plane's bounds, since the jet meshes have none) that folds away on takeoff.json's gear channel,
-- and the exhaust power ramp (the LaunchPower attribute, read by VFX/Fx3d).
--
-- For the launching player only: takeoff.json's cinematic camera, pulled back for big planes and
-- widened for narrow screens, easing into the normal flight camera at the end. Reduced Motion
-- uses a steady chase view instead. Camera and field of view are restored on handoff, death,
-- leaving the seat or the plane being removed.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Taxi = require(Shared:WaitForChild("Taxi"))
local Cfg = require(Shared:WaitForChild("Config"):WaitForChild("Launch"))
local Flight = require(Shared:WaitForChild("Config"):WaitForChild("Flight"))

local Drama = require(script:WaitForChild("Drama"))

local Launch = {}

type Gear = { model: Model, parts: { { part: BasePart, rest: CFrame, hinge: CFrame, fold: number } } }
type Plane = { gear: Gear?, span: number, show: Drama.Show? }

local planes: { [Model]: Plane } = {}
local gearFolder: Folder? = nil

local GEAR_COLOR = Color3.fromRGB(58, 62, 72)
local TIRE_COLOR = Color3.fromRGB(26, 27, 31)

-- One strut with its wheel, hanging from `hinge` (plane space). It folds by turning about the
-- hinge's X axis, forward for the nose and backward for the mains.
local function strut(gear: Gear, hinge: CFrame, length: number, fold: number)
	local g = Cfg.Gear
	local leg = Instance.new("Part")
	leg.Size = Vector3.new(g.StrutStuds, length, g.StrutStuds)
	leg.Color = GEAR_COLOR
	leg.Material = Enum.Material.Metal
	local wheel = Instance.new("Part")
	wheel.Shape = Enum.PartType.Cylinder
	wheel.Size = Vector3.new(g.WheelStuds * 0.45, g.WheelStuds, g.WheelStuds)
	wheel.Color = TIRE_COLOR
	wheel.Material = Enum.Material.SmoothPlastic
	for _, p in { leg, wheel } do
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		p.Parent = gear.model
	end
	table.insert(gear.parts, { part = leg, rest = CFrame.new(0, -length / 2, 0), hinge = hinge, fold = fold })
	table.insert(gear.parts, { part = wheel, rest = CFrame.new(0, -length, 0), hinge = hinge, fold = fold })
end

local function buildGear(model: Model): (Gear?, number)
	local pivot = model:GetPivot()
	local box, size = model:GetBoundingBox()
	local center = pivot:PointToObjectSpace(box.Position)
	local span = math.max(size.X, size.Y, size.Z)
	if not gearFolder then
		return nil, span
	end
	local g = Cfg.Gear
	local gear: Gear = { model = Instance.new("Model"), parts = {} }
	gear.model.Name = "LaunchGear"
	local bottom = center.Y - size.Y / 2
	local ground = bottom - Cfg.Clearance -- the runway, in plane space
	local nose = center.Z - size.Z / 2 * g.NoseAt
	local mains = center.Z + size.Z / 2 * g.MainsAt
	local apart = size.X * g.MainsApart
	-- Each strut hangs from the solid hull right above it (flames and glass don't count), so it
	-- meets the belly whatever the plane's shape; a little inside so no gap shows.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	-- Plane parts are built with CanQuery off; turn it on here for the fit only (this client's copy).
	local queried: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d.CanQuery then
			d.CanQuery = true
			table.insert(queried, d)
		end
	end
	local function hang(x: number, z: number, fold: number)
		local from = pivot:PointToWorldSpace(Vector3.new(x, bottom - 1, z))
		local up = pivot.UpVector * (size.Y + 2)
		local belly = bottom
		for _ = 1, 6 do
			local hit = workspace:Raycast(from, up, params)
			if not hit then
				break
			end
			if hit.Instance.Transparency < 0.5 and hit.Instance.Material ~= Enum.Material.Neon then
				belly = pivot:PointToObjectSpace(hit.Position).Y
				break
			end
			from = hit.Position + pivot.UpVector * 0.01
			up = pivot.UpVector * (size.Y + 2)
		end
		belly += 0.2
		strut(gear, CFrame.new(x, belly, z), belly - (ground + g.WheelStuds / 2), fold)
	end
	hang(center.X, nose, 1)
	hang(center.X - apart, mains, -1)
	hang(center.X + apart, mains, -1)
	for _, d in queried do
		d.CanQuery = false
	end
	gear.model.Parent = gearFolder
	return gear, span
end

local function placeGear(gear: Gear, pivot: CFrame, folded: number)
	local parts, frames = {}, {}
	local angle = folded * math.pi / 2
	for _, p in gear.parts do
		table.insert(parts, p.part)
		table.insert(frames, pivot * p.hinge * CFrame.Angles(-p.fold * angle, 0, 0) * p.rest)
		-- Gone once tucked in: the hull hides the rest of the fold.
		p.part.Transparency = if folded > 0.92 then 1 else 0
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function drop(model: Model)
	local plane = planes[model]
	if plane and plane.gear then
		plane.gear.model:Destroy()
	end
	if plane and plane.show then
		Drama.stop(plane.show)
	end
	planes[model] = nil
	if model.Parent then
		model:SetAttribute("LaunchPower", nil)
		model:SetAttribute("LaunchProgress", nil)
	end
end

---------------------------------------------------------------------------------------------
-- The launching player's camera

local camModel: Model? = nil -- the local player's taxiing plane while the cinematic runs
local savedFov = 70
local savedZoom = 0 -- the player's own camera distance, which the flight camera keeps

-- takeoff.json's vertical FOV frames a 16:9 screen; keep the same width on narrower screens.
local function fovFor(authored: number, camera: Camera): number
	local view = camera.ViewportSize
	local aspect = if view.Y > 0 then view.X / view.Y else 16 / 9
	if aspect >= 16 / 9 then
		return authored
	end
	local half = math.tan(math.rad(authored) / 2) * (16 / 9) / aspect
	return math.min(math.deg(2 * math.atan(half)), 90)
end

local function releaseCamera()
	if not camModel then
		return
	end
	camModel = nil
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = savedFov
end

local function holdCamera(model: Model)
	local camera = workspace.CurrentCamera
	if camModel == model or not camera then
		return
	end
	camModel = model
	savedFov = camera.FieldOfView
	savedZoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	camera.CameraType = Enum.CameraType.Scriptable
end

local function stepCamera(model: Model, plane: Plane, s: Taxi.Sample, t: number, k: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	holdCamera(model)
	local shot: CFrame
	if GuiService.ReducedMotionEnabled then
		-- A steady chase view: level with the runway, no orbit.
		local flat = CFrame.new(s.pivot.Position) * CFrame.fromOrientation(0, select(2, s.pivot:ToOrientation()), 0)
		local eye = flat:PointToWorldSpace(Cfg.Camera.ReducedOffset)
		shot = CFrame.lookAt(eye, s.pivot.Position)
	else
		-- Pull the authored camera back from the plane for bigger planes.
		local pull = math.clamp(plane.span / Cfg.Camera.ReferenceSpan, 1, Cfg.Camera.MaxPullBack)
		local offset = s.camera.Position - s.pivot.Position
		shot = s.camera.Rotation + (s.pivot.Position + offset * pull)
	end
	local fov = fovFor(s.fov, camera)
	-- The last BlendSeconds ease into the flight camera: the normal camera keeps the current
	-- direction and puts itself the player's zoom distance from the pilot, so end exactly there.
	local blend = math.clamp((t - (Taxi.seconds() - Cfg.Camera.BlendSeconds)) / Cfg.Camera.BlendSeconds, 0, 1)
	blend = blend * blend * (3 - 2 * blend)
	if blend > 0 then
		local player = Players.LocalPlayer
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local focus = if head and head:IsA("BasePart") then head.Position else s.pivot.Position
		local zoom = math.clamp(savedZoom, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
		local flight = focus - shot.LookVector * zoom
		shot = shot.Rotation + shot.Position:Lerp(flight, blend)
	end
	local rush = 0
	if not GuiService.ReducedMotionEnabled then
		local shake, wider = Drama.camera(k)
		shot *= shake
		rush = wider
	end
	camera.CFrame = shot
	camera.FieldOfView = fov + rush + (savedFov - fov) * blend
end

---------------------------------------------------------------------------------------------

-- The runway's height: the plane rests Clearance above it at its lowest point.
local function runwayY(model: Model, groundY: number): number
	local known = model:GetAttribute("RunwayY")
	if type(known) == "number" then
		return known
	end
	local box, size = model:GetBoundingBox()
	local y = groundY + (box.Position.Y - size.Y / 2 - model:GetPivot().Position.Y) - Cfg.Clearance
	model:SetAttribute("RunwayY", y)
	return y
end

function Launch.start()
	local folder = Instance.new("Folder")
	folder.Name = "LaunchGear"
	folder.Parent = workspace
	gearFolder = folder
	local me = Players.LocalPlayer

	CollectionService:GetInstanceRemovedSignal("Taxiing"):Connect(function(model)
		if model:IsA("Model") then
			drop(model)
			if camModel == model then
				releaseCamera()
			end
		end
	end)

	RunService.PreRender:Connect(function()
		local now = workspace:GetServerTimeNow()
		for _, model in CollectionService:GetTagged("Taxiing") do
			if model:IsA("Model") and model.Parent then
				local groundY = model:GetAttribute("TaxiGroundY")
				local start = model:GetAttribute("TaxiStart")
				if type(groundY) == "number" and type(start) == "number" then
					local t = now - start
					local top = (model:GetAttribute("Speed") :: number?) or Flight.BaseSpeed
					local s = Taxi.sample(groundY, t, top)
					local plane = planes[model]
					if not plane then
						-- Built at the plane's rest pose, so the gear fits its bounds.
						model:PivotTo(s.pivot)
						local gear, span = buildGear(model)
						plane = { gear = gear, span = span, show = Drama.new(model, folder) }
						planes[model] = plane
					end
					local k = Taxi.progress(t, top) -- along the path, so the show stays in step with it
					model:SetAttribute("LaunchProgress", k)
					local pivot = s.pivot * Drama.body(k, GuiService.ReducedMotionEnabled)
					model:PivotTo(pivot)
					model:SetAttribute("LaunchPower", Drama.power(k, s.power))
					if plane.show then
						Drama.step(plane.show, k, s.pivot, pivot, runwayY(model, groundY))
					end
					if plane.gear then
						placeGear(plane.gear, pivot, s.gear)
					end
					if model:GetAttribute("Pilot") == me.UserId then
						local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
						local character = me.Character
						local humanoid = character and character:FindFirstChildOfClass("Humanoid")
						local seated = seat and humanoid and seat.Occupant == humanoid and humanoid.Health > 0
						if seated and t < Taxi.seconds() then
							stepCamera(model, plane, s, t, k)
						elseif camModel == model then
							releaseCamera()
						end
					end
				end
			end
		end
		-- Planes destroyed while taxiing (left, crashed, reset) take their gear and camera with them.
		for model in planes do
			if not model.Parent then
				drop(model)
			end
		end
		if camModel and not (camModel :: Model).Parent then
			releaseCamera()
		end
	end)
end

return Launch
