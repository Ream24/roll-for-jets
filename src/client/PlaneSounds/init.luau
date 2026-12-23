--!strict
-- What a plane sounds like (task 81, numbers in Config/GameSounds): the takeoff, an engine that follows
-- the plane's speed and boost, and the wind around you. Other pilots' engines are heard from
-- where they fly. Only listens to the attributes the server sets on each plane.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Taxi = require(Shared:WaitForChild("Taxi"))
local Config = require(Shared:WaitForChild("Config"):WaitForChild("GameSounds"))
local Levels = require(Shared:WaitForChild("Config"):WaitForChild("SupportSounds"))
local Sounds = require(script.Parent:WaitForChild("Supports"):WaitForChild("Sounds"))
local Mix = require(script.Parent:WaitForChild("Mix"))
local Beds = Config.Beds

type Bed = { player: AudioPlayer, spec: any, volume: number, pitch: number }
type Plane = {
	mine: boolean,
	folder: Folder,
	part: BasePart?, -- where another pilot's engine is heard from
	beds: { Bed },
	last: Vector3?,
	speed: number,
	tookOff: number?, -- the TaxiStart already heard
	gearUp: boolean,
	boostUntil: number,
}

local PlaneSounds = {}
local planes: { [Model]: Plane } = {}
local home: Folder
local preview: Folder? = nil
local PREVIEW_SECONDS = 2.5
local GEAR_UP_AT = 0.53 -- share of the takeoff when the wheels fold

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = from
	w.TargetInstance = to
	w.Parent = to
end

local function channelOf(plane: Plane, spec: any): string
	return if not plane.mine then "OtherPlanes" elseif spec == Beds.Wind then "Wind" else "Engine"
end

local function addBed(plane: Plane, spec: any, out: Instance)
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. spec.Asset
	player.Looping = true
	player.Volume = 0
	player.Parent = plane.folder
	local fader = Instance.new("AudioFader")
	fader.Volume = math.min(3, Levels.Level / spec.Loudness)
	fader.Parent = plane.folder
	wire(player, fader)
	wire(fader, out)
	table.insert(plane.beds, { player = player, spec = spec, volume = 0, pitch = spec.Pitch[1] })
end

local function newPlane(model: Model): Plane
	local folder = Instance.new("Folder")
	folder.Name = model.Name
	folder.Parent = home
	local mine = model:GetAttribute("Pilot") == Players.LocalPlayer.UserId
	local plane: Plane = {
		mine = mine,
		folder = folder,
		part = nil,
		beds = {},
		last = nil,
		speed = 0,
		tookOff = nil,
		gearUp = false,
		boostUntil = 0,
	}
	if mine then
		local out = Instance.new("AudioDeviceOutput")
		out.Parent = folder
		addBed(plane, Beds.Roar, out)
		addBed(plane, Beds.Rumble, out)
		addBed(plane, Beds.Wind, out)
	else
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.one * 0.1
		part.Parent = folder
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation({ [0] = 1, [Beds.OtherHearing.Full] = 1, [Beds.OtherHearing.Gone] = 0 })
		emitter.Parent = part
		plane.part = part
		addBed(plane, Beds.Roar, emitter)
	end
	return plane
end

-- The launch's one-off sounds.
local function stepTakeoff(model: Model, plane: Plane, now: number, follow: () -> Vector3?, at: Vector3)
	local start = model:GetAttribute("TaxiStart")
	if type(start) ~= "number" or not model:HasTag("Taxiing") then
		return
	end
	local t = now - start
	local channel = if plane.mine then nil else "OtherPlanes"
	if plane.tookOff ~= start then
		plane.tookOff = start
		plane.gearUp = false
		if t < 1 then
			Sounds.cue("Takeoff", at, 1, follow, nil, channel)
		end
	end
	-- client/Launch says how far along the path the plane is; it isn't even in time (task 84).
	local along = model:GetAttribute("LaunchProgress")
	local share = if type(along) == "number" then along else t / Taxi.seconds()
	if not plane.gearUp and share >= GEAR_UP_AT then
		plane.gearUp = true
		Sounds.cue("GearUp", at, 1, follow, nil, channel)
	end
end

local function step(dt: number)
	local now = Workspace:GetServerTimeNow()
	local ears = Sounds.ears()
	for _, model in Workspace:GetChildren() do
		if model:IsA("Model") and not planes[model] and model:GetAttribute("Pilot") ~= nil then
			planes[model] = newPlane(model)
		end
	end
	for model, plane in planes do
		if not model.Parent then
			plane.folder:Destroy()
			planes[model] = nil
			continue
		end
		local at = model:GetPivot().Position
		local last = plane.last
		plane.last = at
		if last and dt > 0 then
			local moved = math.min((at - last).Magnitude / dt, 900)
			plane.speed += (moved - plane.speed) * math.min(1, dt * Beds.Ease)
		end
		if plane.part then
			plane.part.Position = at
		end
		local function follow(): Vector3?
			return if plane.mine then Sounds.ears() elseif model.Parent then model:GetPivot().Position else nil
		end
		local from = if plane.mine and ears then ears else at
		stepTakeoff(model, plane, now, follow, from)

		local boostUntil = model:GetAttribute("BoostUntil")
		local boosting = type(boostUntil) == "number" and boostUntil > now
		if boosting and boostUntil ~= plane.boostUntil then
			plane.boostUntil = boostUntil :: number
			Sounds.cue("Boost", from, 1, follow, nil, if plane.mine then nil else "OtherPlanes")
		end

		-- On the runway the engines follow the launch's power, in the air the plane's speed.
		local power = model:GetAttribute("LaunchPower")
		local fuel = model:GetAttribute("FuelLeft")
		local engine = if type(power) == "number" then math.clamp(power, 0.3, 1) else 1
		if boosting then
			engine = Beds.Boost
		elseif type(fuel) == "number" and fuel <= 0 then
			engine = Beds.Glide
		end
		local u = math.clamp(plane.speed / Beds.Fast, 0, 1)
		local near = plane.mine or ears == nil or (at - ears).Magnitude < Beds.OtherHearing.Gone
		for _, bed in plane.beds do
			local v, p = bed.spec.Volume, bed.spec.Pitch
			local volume = v[1] + (v[2] - v[1]) * u
			if bed.spec ~= Beds.Wind then
				volume *= engine
			end
			if not plane.mine then
				volume *= Beds.OtherVolume
			end
			local ease = math.min(1, dt * Beds.Ease)
			bed.volume += (volume - bed.volume) * ease
			bed.pitch += (p[1] + (p[2] - p[1]) * u - bed.pitch) * ease
			bed.player.Volume = bed.volume * Mix.gain(channelOf(plane, bed.spec))
			bed.player.PlaybackSpeed = bed.pitch
			if near and not bed.player.IsPlaying and bed.player.IsReady then
				bed.player:Play()
			elseif not near and bed.player.IsPlaying then
				bed.player:Stop()
			end
		end
	end
end

-- The TEST button in Settings > Audio: a few seconds of a running sound at flying speed. `name` is a bed,
-- or "Other" for another pilot's engine.
function PlaneSounds.preview(name: string, channel: string)
	local spec = if name == "Other" then Beds.Roar else (Beds :: any)[name]
	if preview then
		preview:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Preview"
	folder.Parent = home
	preview = folder
	local out = Instance.new("AudioDeviceOutput")
	out.Parent = folder
	local fader = Instance.new("AudioFader")
	fader.Volume = math.min(3, Levels.Level / spec.Loudness)
	fader.Parent = folder
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. spec.Asset
	player.Looping = true
	player.PlaybackSpeed = spec.Pitch[2]
	player.Volume = 0
	player.Parent = folder
	wire(player, fader)
	wire(fader, out)
	player:Play()
	local volume = spec.Volume[2] * (if name == "Other" then Beds.OtherVolume else 1)
	local start = os.clock()
	while folder.Parent and os.clock() - start < PREVIEW_SECONDS do
		local t = os.clock() - start
		local fade = math.clamp(math.min(t, PREVIEW_SECONDS - t) / 0.3, 0, 1)
		player.Volume = volume * fade * Mix.gain(channel)
		RunService.RenderStepped:Wait()
	end
	folder:Destroy()
end

function PlaneSounds.start()
	home = Instance.new("Folder")
	home.Name = "PlaneSounds"
	home.Parent = Workspace
	RunService.RenderStepped:Connect(step)
end

return PlaneSounds
