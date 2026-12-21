--!strict
-- The Cinder Rift lava streams (#94), shared so the server (hits, server/Run) and every client
-- (drawing, client/Lava) agree on where each stream is at each moment. Time is
-- workspace:GetServerTimeNow(), folded into Config/Lava Cycle-second eruptions.
--
-- Each stream (assets/scenery/motion/Caldera/motion.json, type "magma"): with
-- u = (time in cycle - start) / seconds, from 0 to untilU, the head is at
-- origin + linear*u + quadratic*u*u, in game axes local to the world's start (add z0 to Z).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Cfg = require(Config:WaitForChild("Lava"))
local Flight = require(Config:WaitForChild("Flight"))
local Track = require(Config:WaitForChild("Track"))

export type Stream = {
	index: number,
	start: number,
	seconds: number,
	untilU: number,
	radius: number,
	origin: Vector3,
	linear: Vector3,
	quadratic: Vector3,
}

export type Head = { stream: Stream, u: number, position: Vector3 }

local Lava = {}

local streams: { Stream }? = nil

local function v(a: { number }, z0: number?): Vector3
	return Vector3.new(a[1], a[2], a[3] + (z0 or 0))
end

function Lava.streams(): { Stream }
	if streams then
		return streams
	end
	local list: { Stream } = {}
	local z0: number? = nil
	for _, b in Track.Biomes do
		if b.World == Cfg.World then
			z0 = Flight.LaunchPosition.Z - b.StartMeters * Flight.StudsPerMeter
		end
	end
	local folder = Shared:WaitForChild("Art"):FindFirstChild("WorldMotion")
	local m = folder and folder:FindFirstChild(Cfg.World)
	if m and z0 then
		local data = require(m :: ModuleScript) :: any
		for _, ev in data.events or {} do
			if ev.type == "magma" then
				table.insert(list, {
					index = #list + 1,
					start = ev.start,
					seconds = ev.seconds,
					untilU = ev.untilU,
					radius = ev.headRadius,
					origin = v(ev.origin, z0),
					linear = v(ev.linear),
					quadratic = v(ev.quadratic),
				})
			end
		end
	end
	streams = list
	return list
end

function Lava.at(s: Stream, u: number): Vector3
	return s.origin + s.linear * u + s.quadratic * (u * u)
end

-- Which eruption it is, and how far into it.
function Lava.clock(t: number): (number, number)
	return math.floor(t / Cfg.Cycle), t % Cfg.Cycle
end

-- The stream's progress u at cycle time c, or nil while it isn't flying.
function Lava.progress(s: Stream, c: number): number?
	local u = (c - s.start) / s.seconds
	if u < 0 or u - Cfg.TrailU > s.untilU then
		return nil
	end
	return u
end

-- Points along a flying stream, head first: the head (clamped to untilU) and the trail behind it.
function Lava.points(s: Stream, u: number): { Vector3 }
	local pts = {}
	local n = Cfg.TrailSamples
	for i = 0, n do
		local k = u - Cfg.TrailU * i / n
		if k >= 0 and k <= s.untilU then
			table.insert(pts, Lava.at(s, k))
		end
	end
	return pts
end

-- The streams that touch a sphere at `position` (radius `size`) at time t, with the eruption number.
function Lava.hits(position: Vector3, size: number, t: number): { { stream: Stream, cycle: number } }
	local found = {}
	local cycle, c = Lava.clock(t)
	for _, s in Lava.streams() do
		local u = Lava.progress(s, c)
		if u then
			for _, p in Lava.points(s, u) do
				if (p - position).Magnitude <= s.radius + size then
					table.insert(found, { stream = s, cycle = cycle })
					break
				end
			end
		end
	end
	return found
end

return Lava
