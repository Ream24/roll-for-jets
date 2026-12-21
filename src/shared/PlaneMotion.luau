--!strict
-- Plays Astra's plane animations (task 37): assets/models/animations.json, mapped by Rojo to
-- ReplicatedStorage.Shared.Art.Animations. A straight port of assets/models/src/motion.py, so the
-- game moves exactly like her Blender previews. Shared: the server uses bind() to know which pieces
-- need a movable joint, the client uses evaluate() every frame.
--
-- Each tier maps to an ordered list of tracks. A track names one mesh ("Wings_Glow") or a chain
-- ("Wings_LoopInfinite" = Wings_LoopInfinite01, 02, ...). For time t: p = speed * t + phase.
-- Vectors are hull-local Roblox studs (+Y up, nose -Z). Colors are RGB bytes.

local Art = script.Parent:WaitForChild("Art")
local Tracks = table.clone(require(Art:WaitForChild("Animations")) :: any)
-- The old banks still have the long struts. Use their actual outlet heights
-- for rotating pod details until each replacement ID has been supplied.
local Models = require(script.Parent:WaitForChild("Config"):WaitForChild("Models"))
local flush = require(Art:WaitForChild("Boosts")) :: any
local legacy = require(Art:WaitForChild("Flames")) :: any
for tier, kit in flush do
	if not Models.FlushBoosts[tier] and Tracks[tier] then
		local delta = legacy[tier].nozzles[1].position[2] - kit.nozzles[1].position[2]
		local function shift(p: { number }): { number }
			return { p[1], p[2] + delta, p[3] }
		end
		local entries = table.clone(Tracks[tier])
		for i, entry in entries do
			if entry.pivot and string.sub(entry.mesh or entry.chain, 1, 6) == "Boost_" then
				local item = table.clone(entry)
				if type(entry.pivot[1]) == "table" then
					item.pivot = {}
					for j, point in entry.pivot do
						item.pivot[j] = shift(point)
					end
				else
					item.pivot = shift(entry.pivot)
				end
				entries[i] = item
			end
		end
		Tracks[tier] = entries
	end
end
-- The 3D flight auras (task 40, assets/vfx/auras.json): the same track format, one list per tier.
local AuraArt = require(Art:WaitForChild("Auras")) :: any
local AuraTracks: { [string]: any } = {}
for tierId, kit in AuraArt do
	AuraTracks[tierId] = kit.tracks
end

export type Entry = { track: any, index: number, count: number } -- index is zero-based
export type Pose = { cframe: CFrame, scale: number, color: Color3?, transparency: number? }

local PlaneMotion = {}

local MOVES = { bob = true, spin = true, rock = true, wave = true, orbit = true, breathe = true }
local TAU = 2 * math.pi

local function vec(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

local function rgb(v: { number }): Color3
	return Color3.fromRGB(v[1], v[2], v[3])
end

-- The tracks for each mesh name in one slot of a tier's plane. names: every mesh name present.
-- Returns name -> entries, in file order. Tiers without animations return an empty table.
-- set "Aura" reads the 3D aura tracks instead of the plane tracks.
function PlaneMotion.bind(tierId: string, names: { [string]: boolean }, set: string?): { [string]: { Entry } }
	local out: { [string]: { Entry } } = {}
	local tracks = if set == "Aura" then AuraTracks[tierId] else Tracks[tierId]
	if not tracks then
		return out
	end
	for _, track in tracks do
		local list: { string } = {}
		if track.chain then
			local i = 1
			while names[("%s%02d"):format(track.chain, i)] do
				table.insert(list, ("%s%02d"):format(track.chain, i))
				i += 1
			end
		elseif names[track.mesh] then
			list = { track.mesh }
		end
		for i, name in list do
			local entries = out[name] or {}
			table.insert(entries, { track = track, index = i - 1, count = #list })
			out[name] = entries
		end
	end
	return out
end

-- True if any entry moves or scales the mesh (it then needs a joint the client can drive).
function PlaneMotion.moves(entries: { Entry }): boolean
	for _, e in entries do
		if MOVES[e.track.type] then
			return true
		end
	end
	return false
end

-- Twinkle offsets, as motion.py: fractional part of sin(seed * 78.23) * 43758.54.
local function twinkleSeed(chain: string, i: number): number
	local sum = 0
	for c = 1, #chain do
		sum += string.byte(chain, c)
	end
	local x = math.sin((sum + i * 127) * 78.23) * 43758.54
	return x - math.floor(x)
end

-- The pose of one mesh at time t, relative to its rest pose. cframe is applied in hull space
-- before the rest offset (new C0 = cframe * rest); scale multiplies the rest size.
function PlaneMotion.evaluate(entries: { Entry }, t: number): Pose
	local world = CFrame.identity
	local scale = 1
	local color: Color3? = nil
	local transparency: number? = nil
	for _, e in entries do
		local r = e.track
		local kind = r.type
		local phase = t * (r.speed or 0) + (r.phase or 0)
		local wave = math.sin(phase)
		if r.beats then
			local best = 0
			for _, b in r.beats do
				best = math.max(best, ((1 + math.cos(phase - b * TAU)) * 0.5) ^ 14)
			end
			wave = 2 * best - 1
		end
		if kind == "fade" then
			-- Cycles through the listed transparencies, blending linearly (auras v2, task 46).
			local vals = r.values
			local n = #vals
			local x = (t * r.speed * n) % n
			local i = math.floor(x)
			local f = x - i
			transparency = (1 - f) * vals[i + 1] + f * vals[(i + 1) % n + 1]
		elseif kind == "bob" then
			world = CFrame.new(vec(r.offset) * wave) * world
		elseif kind == "breathe" then
			scale *= 1 + r.scale * wave
		elseif MOVES[kind] then
			local pivot = vec(if kind == "wave" then r.pivot[e.index + 1] else r.pivot)
			local angle = phase
			if kind == "rock" or kind == "wave" then
				angle = math.sin(phase - e.index * (r.phaseStep or 0)) * r.amplitude
			end
			-- Blender's preview negates the angle because its Y/Z swap flips handedness; in Roblox
			-- space the same turn is the positive angle.
			local turn = CFrame.fromAxisAngle(vec(r.axis).Unit, angle)
			world = CFrame.new(pivot) * turn * CFrame.new(-pivot) * world
		else
			local low, high = rgb(r.colors[1]), rgb(r.colors[2])
			local w = 0
			if kind == "pulse" then
				w = (wave + 1) * 0.5
			elseif kind == "chase" then
				local d = (phase - e.index) % e.count
				w = math.max(0, 1 - d / r.tail, 1 + d - e.count)
				if color then
					low = color
				end
			elseif kind == "twinkle" then
				w = math.max(0, math.cos(TAU * (t * r.rate + twinkleSeed(r.chain, e.index)))) ^ 6
			end
			color = low:Lerp(high, w)
		end
	end
	return { cframe = world, scale = scale, color = color, transparency = transparency }
end

return PlaneMotion
