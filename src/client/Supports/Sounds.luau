--!strict
-- Plays the sounds of supports and plane explosions (Config/SupportSounds) and the cues of the rest of
-- the game (Config/GameSounds: Sounds.cue) in 3D. Every recording has
-- its own few voices, made when a weapon that uses it is first seen, so a plane only loads what it carries.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("SupportSounds"))
local AudioSettings = require(Shared:WaitForChild("Config"):WaitForChild("AudioSettings"))
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))
local Mix = require(script.Parent.Parent:WaitForChild("Mix"))
local GameSounds = require(Shared:WaitForChild("Config"):WaitForChild("GameSounds"))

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
	channel: string, -- its slider in Settings > Audio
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
local lastCue: { [string]: number } = {}
local mixVersion = 0

local function clipOf(name: string): { number }
	return GameSounds.Clips[name] or Config.Clips[name]
end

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
			if clipOf(name) then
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
		channel = "",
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
	local free: Voice? = nil
	local oldest: Voice? = nil
	for _, v in pool do
		if not v.player.IsReady then
			continue
		elseif v.till <= now then
			free = v
			break
		elseif not v.loop and (not oldest or v.from < oldest.from) then
			oldest = v
		end
	end
	-- All busy: make another for next time, and cut the oldest now, as a new one still has to load.
	if not free and #pool < Config.MaxVoices then
		table.insert(pool, newVoice(asset))
	end
	return free or oldest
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
	local level = v.volume * Mix.gain(v.channel) * math.clamp((v.till - now) / v.fadeOut, 0, 1)
	if v.fadeIn > 0 then
		level *= math.clamp((now - v.from) / v.fadeIn, 0, 1)
	end
	return if v.loop then level * v.loop.level else level
end

local function playLayer(
	channel: string,
	layer: Layer,
	at: Vector3,
	volume: number,
	pitch: number,
	hearing: Hearing,
	follow: Follow?,
	loop: Loop?
): boolean
	local clip = clipOf(layer.clip)
	local now = os.clock()
	local v = voiceFor(clip[1], now)
	if not v then
		return false
	end
	local p = v.player
	local speed = layer.speed * pitch
	hear(v, hearing)
	v.channel = channel
	v.follow = follow
	v.loop = loop
	v.part.Position = at
	v.from = now
	v.till = now + (clip[3] - clip[2]) / speed
	v.volume = volume * layer.volume * math.max(1, Config.Level / clip[4] / 3)
	v.fadeIn = if loop then Config.LoopFade else 0
	v.fadeOut = if loop then Config.LoopFade else clip[5] or Config.Fade
	v.fader.Volume = math.min(3, Config.Level / clip[4])
	p:Stop()
	p.PlaybackRegion = NumberRange.new(clip[2], clip[3])
	p.PlaybackSpeed = speed
	p.Volume = math.min(3, levelOf(v, now))
	p.TimePosition = clip[2]
	p:Play()
	return true
end

local function playText(
	channel: string,
	text: string,
	at: Vector3,
	volume: number,
	hearing: Hearing,
	follow: Follow?,
	speed: number?
)
	if Mix.gain(channel) <= 0 then
		return
	end
	local takes = takesOf(text)
	local i = math.random(#takes)
	if #takes > 1 and i == lastTake[text] then
		i = i % #takes + 1
	end
	lastTake[text] = i
	local pitch = 1 + (math.random() * 2 - 1) * Config.PitchSpread
	pitch *= speed or 1
	for _, layer in takes[i] do
		if layer.delay > 0 then
			table.insert(waiting, {
				at = os.clock() + layer.delay,
				start = function()
					playLayer(channel, layer, follow and follow() or at, volume, pitch, hearing, follow)
				end,
			})
		else
			playLayer(channel, layer, at, volume, pitch, hearing, follow)
		end
	end
end

local function load(text: string, copies: number)
	for _, layers in takesOf(text) do
		for _, layer in layers do
			local asset = clipOf(layer.clip)[1]
			local pool = pools[asset] or {}
			pools[asset] = pool
			while #pool < copies do
				table.insert(pool, newVoice(asset))
			end
		end
	end
end

-- Gets a weapon's recordings loading before its first shot.
function Sounds.prepare(id: string)
	local set = Config.ById[id]
	for part, text in (set or {}) :: any do
		load(text, if part == "Loop" then 3 elseif part == "Fire" then 2 else 1) -- a hum's rounds overlap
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
	if part ~= "Hit" then
		Mix.action()
	end
	local channel = if part == "Hit" then "Impacts" else string.match(id, "^%a+") or "Weapons"
	playText(channel, text, at, Config.Volume * (Config.PartVolume[part] or 1) * (volume or 1), Config.Hearing, follow)
end

-- An enemy or your own plane blowing up.
function Sounds.explode(who: string, at: Vector3, follow: Follow?)
	local text = Config.Explosions[who]
	if text then
		Mix.action()
		playText(who .. "Boom", text, at, Config.ExplosionVolume[who] or 1, Config.ExplosionHearing, follow)
	end
end

-- A sound from Config/GameSounds. `volume` and `pitch` scale it; `channel` is its slider when it isn't
-- the cue's own.
function Sounds.cue(name: string, at: Vector3, volume: number?, follow: Follow?, pitch: number?, channel: string?)
	local cue = GameSounds.Cues[name]
	if not cue or not folder then
		return
	end
	local now = os.clock()
	if cue.Gap and now - (lastCue[name] or 0) < cue.Gap then
		return
	end
	lastCue[name] = now
	playText(
		channel or AudioSettings.Cues[name] or AudioSettings.Master,
		cue.Text,
		at,
		cue.Volume * (volume or 1),
		cue.Hearing,
		follow,
		pitch
	)
end

-- A rolled item landing on its pad.
function Sounds.reveal(rarityId: string, at: Vector3)
	local text = GameSounds.Reveal[rarityId]
	if text and folder then
		local tier, big = Rarities.ById[rarityId], Rarities.ById[AudioSettings.BigRevealFrom]
		local channel = if tier and tier.Order >= big.Order then "BigReveal" else "Reveal"
		playText(channel, text, at, GameSounds.RevealVolume, GameSounds.Cues.Lever.Hearing)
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
	local remixed = mixVersion ~= Mix.version -- a slider moved: sounds already playing follow it
	mixVersion = Mix.version
	for l in loops do
		if l.goal > 0 then
			Mix.action()
		end
	end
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
				local clip = clipOf(layer.clip)
				local at = l.follow() or Vector3.zero
				if
					playLayer(
						"LaserHum",
						layer,
						at,
						Config.Volume * Config.PartVolume.Loop,
						1,
						Config.Hearing,
						l.follow,
						l
					)
				then
					l.next[i] = now + (clip[3] - clip[2]) / layer.speed - Config.LoopFade
				end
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
			if remixed or v.loop or v.till - now < v.fadeOut then
				v.player.Volume = math.min(3, levelOf(v, now))
			end
		end
	end
end

function Sounds.start(parent: Instance)
	folder = parent
	for _, text in Config.Explosions do
		load(text, 1)
	end
	for _, cue in GameSounds.Cues do
		load(cue.Text, cue.Voices or 1)
	end
	for _, text in GameSounds.Reveal do
		load(text, 1)
	end
end

-- The camera, for sounds that are yours wherever it goes.
function Sounds.ears(): Vector3?
	local cam = Workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

return Sounds
