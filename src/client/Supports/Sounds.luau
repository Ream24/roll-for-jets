--!strict
-- Plays the sounds of supports and plane explosions (Config/SupportSounds) in 3D. Every recording has
-- its own few voices, made when a weapon that uses it is first seen, so a plane only loads what it carries.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("SupportSounds"))

export type Follow = () -> Vector3?
type Hearing = { Full: number, Gone: number }
type Layer = { clip: string, speed: number, volume: number, delay: number }
type Voice = {
	part: BasePart,
	player: AudioPlayer,
	fader: AudioFader,
	emitter: AudioEmitter,
	hearing: Hearing?,
	follow: Follow?,
	from: number, -- when it starts and stops, by os.clock
	till: number,
	volume: number, -- with the lift the fader has no room for
	fadeIn: number,
	fadeOut: number,
	loop: Loop?,
}
type Waiting = { at: number, start: () -> () }
export type Loop = { id: string, layers: { Layer }, next: { number }, follow: Follow, level: number, goal: number }

local Sounds = {}

local folder: Instance
local pools: { [number]: { Voice } } = {}
local waiting: { Waiting } = {}
local loops: { [Loop]: boolean } = {}
local lastHit: { [string]: number } = {}
local lastTake: { [string]: number } = {}

-- "a:0.5 b*1.2 | c" -> takes of layers. Read once per text.
local parsed: { [string]: { { Layer } } } = {}
local function takesOf(text: string): { { Layer } }
	local known = parsed[text]
	if known then
		return known
	end
	local takes = {}
	for _, take in string.split(text, "|") do
		local layers = {}
		for word in string.gmatch(take, "%S+") do
			local name = string.match(word, "^%w+") or ""
			if Config.Clips[name] then
				table.insert(layers, {
					clip = name,
					speed = tonumber(string.match(word, "%*([%d%.]+)")) or 1,
					volume = tonumber(string.match(word, ":([%d%.]+)")) or 1,
					delay = tonumber(string.match(word, "@([%d%.]+)")) or 0,
				})
			end
		end
		table.insert(takes, layers)
	end
	parsed[text] = takes
	return takes
end

local function newVoice(asset: number): Voice
	local part = Instance.new("Part")
	part.Name = "Voice"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.1
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. asset
	player.Parent = part
	local fader = Instance.new("AudioFader") -- lifts quiet recordings further than a player can
	fader.Parent = part
	local emitter = Instance.new("AudioEmitter")
	emitter.Parent = part
	local function wire(a: Instance, b: Instance)
		local w = Instance.new("Wire")
		w.SourceInstance = a
		w.TargetInstance = b
		w.Parent = part
	end
	wire(player, fader)
	wire(fader, emitter)
	part.Parent = folder
	return {
		part = part,
		player = player,
		fader = fader,
		emitter = emitter,
		hearing = nil,
		follow = nil,
		from = 0,
		till = 0,
		volume = 0,
		fadeIn = 0,
		fadeOut = 0,
		loop = nil,
	}
end

local function voiceFor(asset: number, now: number): Voice?
	local pool = pools[asset]
	if not pool then
		pool = {}
		pools[asset] = pool
	end
	local best: Voice? = nil
	for _, v in pool do
		if v.till <= now then
			best = v
			break
		elseif not v.loop and (not best or v.from < best.from) then
			best = v
		end
	end
	if (not best or best.till > now) and #pool < Config.MaxVoices then
		best = newVoice(asset)
		table.insert(pool, best :: Voice)
	end
	return best
end

local function hear(v: Voice, hearing: Hearing)
	if v.hearing == hearing then
		return
	end
	v.hearing = hearing
	v.emitter:SetDistanceAttenuation({
		[0] = 1,
		[hearing.Full] = 1,
		[hearing.Full + (hearing.Gone - hearing.Full) * 0.25] = 0.5,
		[hearing.Gone] = 0,
	})
end

-- How loud a voice is right now, with its fades.
local function levelOf(v: Voice, now: number): number
	local level = v.volume * math.clamp((v.till - now) / v.fadeOut, 0, 1)
	if v.fadeIn > 0 then
		level *= math.clamp((now - v.from) / v.fadeIn, 0, 1)
	end
	return if v.loop then level * v.loop.level else level
end

local function playLayer(
	layer: Layer,
	at: Vector3,
	volume: number,
	pitch: number,
	hearing: Hearing,
	follow: Follow?,
	loop: Loop?
)
	local clip = Config.Clips[layer.clip]
	local now = os.clock()
	local v = voiceFor(clip[1], now)
	if not v then
		return
	end
	local p = v.player
	if not p.IsReady then
		return
	end
	local speed = layer.speed * pitch
	hear(v, hearing)
	v.follow = follow
	v.loop = loop
	v.part.Position = at
	v.from = now
	v.till = now + (clip[3] - clip[2]) / speed
	v.volume = volume * layer.volume * math.max(1, Config.Level / clip[4] / 3)
	v.fadeIn = if loop then Config.LoopFade else 0
	v.fadeOut = if loop then Config.LoopFade else Config.Fade
	v.fader.Volume = math.min(3, Config.Level / clip[4])
	p:Stop()
	p.PlaybackRegion = NumberRange.new(clip[2], clip[3])
	p.PlaybackSpeed = speed
	p.Volume = math.min(3, levelOf(v, now))
	p.TimePosition = clip[2]
	p:Play()
end

local function playText(text: string, at: Vector3, volume: number, hearing: Hearing, follow: Follow?)
	local takes = takesOf(text)
	local i = math.random(#takes)
	if #takes > 1 and i == lastTake[text] then
		i = i % #takes + 1
	end
	lastTake[text] = i
	local pitch = 1 + (math.random() * 2 - 1) * Config.PitchSpread
	for _, layer in takes[i] do
		if layer.delay > 0 then
			table.insert(waiting, {
				at = os.clock() + layer.delay,
				start = function()
					playLayer(layer, follow and follow() or at, volume, pitch, hearing, follow)
				end,
			})
		else
			playLayer(layer, at, volume, pitch, hearing, follow)
		end
	end
end

local function load(text: string)
	for _, layers in takesOf(text) do
		for _, layer in layers do
			local asset = Config.Clips[layer.clip][1]
			if not pools[asset] then
				pools[asset] = { newVoice(asset) }
			end
		end
	end
end

-- Gets a weapon's recordings loading before its first shot.
function Sounds.prepare(id: string)
	local set = Config.ById[id]
	for _, text in (set or {}) :: any do
		load(text)
	end
end

-- Plays part of a weapon's set at `at`; `follow` keeps it on something that moves.
function Sounds.play(id: string, part: string, at: Vector3, volume: number?, follow: Follow?)
	local set = Config.ById[id] :: any
	local text = set and set[part]
	if not text then
		return
	end
	if part == "Hit" then
		local now = os.clock()
		if now - (lastHit[id] or 0) < Config.HitGap then
			return
		end
		lastHit[id] = now
	end
	playText(text, at, Config.Volume * (Config.PartVolume[part] or 1) * (volume or 1), Config.Hearing, follow)
end

-- An enemy or your own plane blowing up.
function Sounds.explode(who: string, at: Vector3, follow: Follow?)
	local text = Config.Explosions[who]
	if text then
		playText(text, at, Config.ExplosionVolume[who] or 1, Config.ExplosionHearing, follow)
	end
end

-- A laser's hum: fades in, and Sounds.quiet fades it out. Each round of it crosses into the next, so
-- the recording has no seam.
function Sounds.loop(id: string, follow: Follow): Loop?
	local set = Config.ById[id]
	local text = set and set.Loop
	if not text then
		return nil
	end
	local layers = takesOf(text)[1]
	local l: Loop = { id = id, layers = layers, next = table.create(#layers, 0), follow = follow, level = 0, goal = 1 }
	loops[l] = true
	return l
end

function Sounds.quiet(l: Loop)
	l.goal = 0
end

function Sounds.step(dt: number)
	local now = os.clock()
	for i = #waiting, 1, -1 do
		local w = waiting[i]
		if now >= w.at then
			table.remove(waiting, i)
			w.start()
		end
	end
	for l in loops do
		l.level = math.clamp(l.level + math.clamp(l.goal - l.level, -dt / 0.18, dt / 0.12), 0, 1)
		if l.goal == 0 and l.level <= 0 then
			loops[l] = nil
			continue
		end
		for i, layer in l.layers do
			if now >= l.next[i] then
				local clip = Config.Clips[layer.clip]
				l.next[i] = now + (clip[3] - clip[2]) / layer.speed - Config.LoopFade
				local at = l.follow() or Vector3.zero
				playLayer(layer, at, Config.Volume * Config.PartVolume.Loop, 1, Config.Hearing, l.follow, l)
			end
		end
	end
	for _, pool in pools do
		for _, v in pool do
			if v.till == 0 then
				continue
			end
			if now >= v.till or v.loop and v.loop.level <= 0 and v.loop.goal == 0 then
				v.player:Stop()
				v.till = 0
				v.follow = nil
				v.loop = nil
				continue
			end
			local at = v.follow and v.follow()
			if at then
				v.part.Position = at
			end
			if v.loop or v.till - now < v.fadeOut then
				v.player.Volume = math.min(3, levelOf(v, now))
			end
		end
	end
end

function Sounds.start(parent: Instance)
	folder = parent
	for _, text in Config.Explosions do
		load(text)
	end
end

-- The camera, for sounds that are yours wherever it goes.
function Sounds.ears(): Vector3?
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

return Sounds
