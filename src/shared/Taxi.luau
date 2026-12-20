--!strict
-- The launch path (task 22), shared so the server and every client agree on where a plane is at
-- each moment: it starts on the runway, speeds down it and climbs into Config/Flight
-- LaunchPosition, facing down the track (-Z).
--
-- Taxi.cframe(groundY, t) gives the plane's pivot `t` seconds into the launch (groundY: the pivot
-- height that puts the plane's wheels on the runway); Taxi.seconds() is how long it takes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Launch = require(Config:WaitForChild("Launch"))

local Taxi = {}

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, s: number): Vector3
	local u = 1 - s
	return p0 * (u * u * u) + p1 * (3 * u * u * s) + p2 * (3 * u * s * s) + p3 * (s * s * s)
end

local function at(groundY: number, s: number): Vector3
	local launch = Flight.LaunchPosition
	local runway = Vector3.new(launch.X, groundY, Launch.RunwayStartZ)
	-- On the ground until about LiftOffZ, then a climb that levels out at the flight start.
	local lift = Vector3.new(launch.X, groundY, Launch.LiftOffZ)
	local climb = Vector3.new(launch.X, launch.Y, launch.Z + (Launch.LiftOffZ - launch.Z) * 0.45)
	return bezier(runway, lift, climb, launch, s)
end

function Taxi.seconds(): number
	return Launch.TakeoffSeconds
end

-- The plane's pivot `t` seconds in, facing along the path so it pitches up as it climbs.
function Taxi.cframe(groundY: number, t: number): CFrame
	local k = math.clamp(t / Launch.TakeoffSeconds, 0, 1)
	if k >= 1 then
		return CFrame.new(Flight.LaunchPosition)
	end
	local s = k * (0.35 + 0.65 * k) -- speeds up down the runway
	local p = at(groundY, s)
	local dir = at(groundY, math.min(1, s + 0.02)) - p
	if dir.Magnitude < 1e-3 then
		dir = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(p, p + dir.Unit)
end

return Taxi
