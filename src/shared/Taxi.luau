--!strict
-- The launch path (task 22, Kestrel takeoff #106), shared so the server and every client agree on
-- where a plane is at each moment: it starts on the runway at z 502, rolls, lifts its nose near
-- z 420 and climbs into Config/Flight LaunchPosition (0, 60, 0), facing down the track (-Z).
--
-- The motion is Astra's five-second launch (assets/scenery/kestrel/takeoff.json, Shared.Art.Takeoff):
-- 301 samples at 60 Hz, each { plane pivot XYZ + row-major rotation (12), launching player's
-- camera XYZ + rotation (12), gear fold 0..1, engine power, climb weight 0..1 }. It was authored
-- for the Rare demo plane, whose ground pivot is referenceGroundY; another plane adds
-- (its groundY - referenceGroundY) * (1 - climb) to both pivot and camera Y, so its wheels stay on
-- the runway and it still reaches the same flight start.
--
-- Taxi.cframe(groundY, t, topSpeed) gives the plane's pivot `t` seconds into the launch (groundY: the pivot
-- height that puts the plane's wheels on the runway); Taxi.seconds() is how long it takes;
-- Taxi.sample(groundY, t) also gives the camera, gear, power and climb.
--
-- The authored path stops gaining speed halfway. Given the plane's top speed, Taxi.progress runs the
-- same path a little slower on the runway and faster on the climb, in the same total time, so the
-- plane speeds up all the way and ends at Taxi.exitSpeed, where the flight takes over (task 84).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Launch = require(Config:WaitForChild("Launch"))

local Taxi = {}

export type Sample = {
	pivot: CFrame,
	camera: CFrame,
	gear: number, -- 0 down, 1 folded away
	power: number, -- engine power for the exhaust
	climb: number, -- 0 on the runway, 1 at the flight start
	fov: number, -- vertical field of view the camera was authored for (16:9)
}

type Frame = { pivot: CFrame, camera: CFrame, gear: number, power: number, climb: number }

local data = require(Shared:WaitForChild("Art"):WaitForChild("Takeoff")) :: any
local HZ: number = data.hz
local SECONDS: number = data.seconds
local REFERENCE_Y: number = data.referenceGroundY
local FOV: number = data.verticalFOV

local frames: { Frame } = table.create(#data.samples)
for i, s in data.samples do
	frames[i] = {
		pivot = CFrame.new(s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8], s[9], s[10], s[11], s[12]),
		camera = CFrame.new(s[13], s[14], s[15], s[16], s[17], s[18], s[19], s[20], s[21], s[22], s[23], s[24]),
		gear = s[25],
		power = s[26],
		climb = s[27],
	}
end

-- The authored path's speed at its end, studs per second.
local PATH_EXIT = (frames[#frames - 1].pivot.Position - frames[#frames].pivot.Position).Magnitude
	* HZ
	* SECONDS
	/ Launch.TakeoffSeconds

function Taxi.seconds(): number
	return Launch.TakeoffSeconds
end

-- How fast a plane with this top speed is going when the takeoff ends.
function Taxi.exitSpeed(topSpeed: number): number
	return math.clamp(topSpeed, Launch.ExitMin, Launch.ExitMax)
end

-- How far along the authored path (0..1) the plane is `t` seconds in. Its rate is 1 until
-- SteadyUntil, eases to `low` at SlowestAt and then to `last` at the end; `low` makes it add up to 1.
function Taxi.progress(t: number, topSpeed: number): number
	local u = math.clamp(t / Launch.TakeoffSeconds, 0, 1)
	local a, b = Launch.SteadyUntil, Launch.SlowestAt
	local last = Taxi.exitSpeed(topSpeed) / PATH_EXIT
	local low = (1 - a - (b - a) / 2 - last * (1 - b) / 2) / ((1 - a) / 2)
	if u <= a then
		return u
	elseif u <= b then
		local x = u - a
		return a + x + (low - 1) * x * x / (2 * (b - a))
	end
	local x = u - b
	return a + (b - a) * (1 + low) / 2 + low * x + (last - low) * x * x / (2 * (1 - b))
end

-- Flight speed `t` seconds after the takeoff: from the exit speed, easing into the top speed.
function Taxi.flightSpeed(topSpeed: number, t: number): number
	local from = Taxi.exitSpeed(topSpeed)
	local seconds = math.max(Launch.GainMinSeconds, math.abs(topSpeed - from) / Launch.GainPerSecond)
	local left = 1 - math.clamp(t / seconds, 0, 1)
	return topSpeed + (from - topSpeed) * left * left
end

-- Everything at `t` seconds in, linear between neighbouring samples (shortest-arc rotation) and
-- clamped to the last pair, so the end lands exactly on the flight start. Past the end the plane
-- flies straight on for a moment, until the server's handoff arrives.
function Taxi.sample(groundY: number, t: number, topSpeed: number): Sample
	local k = Taxi.progress(t, topSpeed) * SECONDS * HZ
	local over = math.clamp(t - Launch.TakeoffSeconds, 0, 0.5) * Taxi.exitSpeed(topSpeed)
	local n = #frames
	local i = math.min(math.floor(k), n - 2)
	local u = math.clamp(k - i, 0, 1)
	local a, b = frames[i + 1], frames[i + 2]
	local climb = a.climb + (b.climb - a.climb) * u
	local lift = Vector3.new(0, (groundY - REFERENCE_Y) * (1 - climb), -over)
	return {
		pivot = a.pivot:Lerp(b.pivot, u) + lift,
		camera = a.camera:Lerp(b.camera, u) + lift,
		gear = a.gear + (b.gear - a.gear) * u,
		power = a.power + (b.power - a.power) * u,
		climb = climb,
		fov = FOV,
	}
end

-- The plane's pivot `t` seconds in.
function Taxi.cframe(groundY: number, t: number, topSpeed: number): CFrame
	if t >= Launch.TakeoffSeconds then
		return CFrame.new(Flight.LaunchPosition)
	end
	return Taxi.sample(groundY, t, topSpeed).pivot
end

return Taxi
