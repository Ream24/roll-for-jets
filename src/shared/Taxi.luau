--!strict
-- The launch path (task 22), shared so the server and every client agree on where a plane is at
-- each moment: roll out of the hangar, a curved taxi from the hangar to the runway, then the
-- takeoff roll and climb into Config/Flight LaunchPosition, facing down the track (-Z).
--
-- Taxi.cframe(fromX, groundY, t) gives the plane's pivot `t` seconds into the launch;
-- Taxi.seconds(fromX) is how long the whole launch takes from the hangar at x = fromX.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Hangars = require(Config:WaitForChild("Hangars"))
local Launch = require(Config:WaitForChild("Launch"))

local Taxi = {}

local DOOR_Z = Hangars.RowZ - Hangars.Depth / 2
local TAXI_Z = DOOR_Z - 40 -- the yellow taxiway line (Hangars buildAirfield)

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, s: number): Vector3
	local u = 1 - s
	return p0 * (u * u * u) + p1 * (3 * u * u * s) + p2 * (3 * u * s * s) + p3 * (s * s * s)
end

type Segment = { seconds: number, at: (s: number) -> Vector3, ease: (t: number) -> number }

local function segments(fromX: number, groundY: number): { Segment }
	local inside = Vector3.new(fromX, groundY, DOOR_Z + Launch.InsideFromDoor)
	local out = Vector3.new(fromX, groundY, TAXI_Z)
	local runway = Vector3.new(0, groundY, Launch.RunwayStartZ)
	local launch = Flight.LaunchPosition
	-- Taxi curve: leaves the hangar heading -Z, swings across to the runway, arrives heading -Z.
	local bend = math.min(40, (TAXI_Z - Launch.RunwayStartZ) * 0.9)
	local t1 = out + Vector3.new(0, 0, -bend)
	local t2 = runway + Vector3.new(0, 0, bend)
	local taxiLength = 0
	local last = out
	for i = 1, 16 do
		local p = bezier(out, t1, t2, runway, i / 16)
		taxiLength += (p - last).Magnitude
		last = p
	end
	-- Takeoff: stays on the ground until about LiftOffZ, then climbs, level again at the start.
	local lift = Vector3.new(0, groundY, Launch.LiftOffZ)
	local climb = Vector3.new(0, launch.Y, launch.Z + (Launch.LiftOffZ - launch.Z) * 0.45)
	return {
		{
			seconds = Launch.RolloutSeconds,
			at = function(s)
				return inside:Lerp(out, s)
			end,
			ease = function(t)
				return t * t -- pulls away from standstill
			end,
		},
		{
			seconds = math.max(Launch.TaxiMinSeconds, taxiLength / Launch.TaxiSpeed),
			at = function(s)
				return bezier(out, t1, t2, runway, s)
			end,
			ease = function(t)
				return t
			end,
		},
		{
			seconds = Launch.TakeoffSeconds,
			at = function(s)
				return bezier(runway, lift, climb, launch, s)
			end,
			ease = function(t)
				return t * (0.6 + 0.4 * t) -- speeds up down the runway
			end,
		},
	}
end

function Taxi.seconds(fromX: number): number
	local total = 0
	for _, seg in segments(fromX, 0) do
		total += seg.seconds
	end
	return total
end

-- The plane's pivot `t` seconds in. Faces along the path, so it turns and pitches up naturally.
function Taxi.cframe(fromX: number, groundY: number, t: number): CFrame
	local segs = segments(fromX, groundY)
	for i, seg in segs do
		if t <= seg.seconds or i == #segs then
			local k = math.clamp(t / seg.seconds, 0, 1)
			local s = seg.ease(k)
			local p = seg.at(s)
			if k >= 1 and i == #segs then
				return CFrame.lookAt(p, p + Vector3.new(0, 0, -1))
			end
			local ahead = seg.at(math.min(1, s + 0.02))
			local dir = ahead - p
			if dir.Magnitude < 1e-3 then
				dir = p - seg.at(math.max(0, s - 0.02))
			end
			if dir.Magnitude < 1e-3 then
				dir = Vector3.new(0, 0, -1)
			end
			return CFrame.lookAt(p, p + dir.Unit)
		end
		t -= seg.seconds
	end
	return CFrame.new(Flight.LaunchPosition)
end

-- The middle of hangar `index` along X (Hangars server module: centerOf).
function Taxi.hangarX(index: number): number
	return (index - (Hangars.Count + 1) / 2) * Hangars.Spacing
end
return Taxi
