--!strict
-- Support sounds (task 75). Each kind has one audio file holding every weapon's slices
-- (Config/SupportFx Sounds, Shared.Art.SupportSounds); a few voices per kind play slices of it in 3D.
-- Voices are made the first time a kind is heard, so a plane only loads what it carries.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SupportFx = require(Shared:WaitForChild("Config"):WaitForChild("SupportFx"))
local Slices =
	require(Shared:WaitForChild("Art"):WaitForChild("SupportSounds")) :: { [string]: { [string]: { number } } }

export type Follow = () -> Vector3?
type Voice = { part: BasePart, player: AudioPlayer, follow: Follow?, busyUntil: number }
export type Loop = { voice: Voice, goal: number, level: number, id: string }

local Sounds = {}

local folder: Instance
local pools: { [string]: { Voice } } = {}
local loops: { [Loop]: boolean } = {}
local spare: { Voice } = {} -- laser loops not in use
local lastHit: { [string]: number } = {}
local tuneStep: { [string]: number } = {}

local function kindOf(id: string): string
	return string.match(id, "^(%a+)_") or id
end

local function newVoice(kind: string): Voice?
	local asset = SupportFx.Sounds[kind]
	if not asset then
		return nil
	end
	local part = Instance.new("Part")
	part.Name = "Voice" .. kind
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.1
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. asset
	player.Parent = part
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[SupportFx.Hearing.Full] = 1,
		[SupportFx.Hearing.Full * 2.5] = 0.45,
		[SupportFx.Hearing.Gone] = 0,
	})
	emitter.Parent = part
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = part
	part.Parent = folder
	return { part = part, player = player, follow = nil, busyUntil = 0 }
end

local function pool(kind: string): { Voice }
	local p = pools[kind]
	if not p then
		p = {}
		for _ = 1, SupportFx.Voices[kind] or 4 do
			local v = newVoice(kind)
			if v then
				table.insert(p, v)
			end
		end
		pools[kind] = p
	end
	return p
end

-- Gets a kind's audio loading before its first shot.
function Sounds.prepare(id: string)
	pool(kindOf(id))
end

-- Plays one slice at `at`; `follow` keeps it on something that moves. Volume 1 = as configured.
function Sounds.play(id: string, part: string, at: Vector3, volume: number?, follow: Follow?)
	local slice = Slices[id] and Slices[id][part]
	if not slice then
		return
	end
	local now = os.clock()
	if part == "Hit" then
		if now - (lastHit[id] or 0) < SupportFx.HitGap then
			return
		end
		lastHit[id] = now
	end
	-- The voice that has been free the longest (or will be first).
	local best: Voice? = nil
	for _, v in pool(kindOf(id)) do
		if not best or v.busyUntil < best.busyUntil then
			best = v
		end
	end
	local v = best
	if not v or not v.player.IsReady then
		return
	end
	local pitch = 1 + (math.random() - 0.5) * 2 * SupportFx.PitchSpread
	local fx = SupportFx.ById[id]
	if fx and fx.Tune and part == "Fire" then
		local i = (tuneStep[id] or 0) % #fx.Tune + 1
		tuneStep[id] = i
		pitch = fx.Tune[i]
	end
	v.follow = follow
	v.part.Position = at
	v.busyUntil = now + (slice[2] - slice[1]) / pitch
	local p = v.player
	p:Stop()
	p.PlaybackRegion = NumberRange.new(slice[1], slice[2])
	p.PlaybackSpeed = pitch
	p.Volume = SupportFx.Volume * (SupportFx.PartVolume[part] or 1) * (volume or 1)
	p.TimePosition = slice[1]
	p:Play()
end

-- A laser's hum: starts silent, fades in; Sounds.quiet fades it out and frees it.
function Sounds.loop(id: string, follow: Follow): Loop?
	local slice = Slices[id] and Slices[id].Loop
	local v = slice and (table.remove(spare) or newVoice("Laser"))
	if not slice or not v then
		return nil
	end
	local p = v.player
	v.follow = follow
	p.PlaybackRegion = NumberRange.new(slice[1], slice[2])
	p.LoopRegion = NumberRange.new(slice[1], slice[2])
	p.Looping = true
	p.PlaybackSpeed = 1
	p.Volume = 0
	p.TimePosition = slice[1]
	p:Play()
	local l: Loop = { voice = v, goal = 1, level = 0, id = id }
	loops[l] = true
	return l
end

function Sounds.quiet(l: Loop)
	l.goal = 0
end

function Sounds.step(dt: number)
	for _, p in pools do
		for _, v in p do
			local at = v.follow and v.follow()
			if at then
				v.part.Position = at
			end
		end
	end
	for l in loops do
		local at = l.voice.follow and l.voice.follow()
		if at then
			l.voice.part.Position = at
		end
		l.level += math.clamp(l.goal - l.level, -dt / 0.15, dt / 0.12)
		l.voice.player.Volume = l.level * SupportFx.Volume * SupportFx.PartVolume.Loop
		if l.goal == 0 and l.level <= 0 then
			l.voice.player:Stop()
			l.voice.follow = nil
			loops[l] = nil
			table.insert(spare, l.voice)
		end
	end
end

function Sounds.start(parent: Instance)
	folder = parent
end

return Sounds
