--!strict
-- What players see: every distance in studs and every speed in studs per second (Ream, 2026-12-21).
-- The game still counts distance in meters underneath (saved bests, leaderboards, track layout), so
-- old saves keep working; Config/Flight StudsPerMeter turns meters into the studs actually flown.
local Flight = require(script.Parent:WaitForChild("Config"):WaitForChild("Flight"))

local Units = {}

-- Studs flown for a distance in meters, rounded.
function Units.studs(meters: number): number
	return math.floor(math.max(0, meters) * Flight.StudsPerMeter + 0.5)
end

-- 61250 -> "61,250".
function Units.group(n: number): string
	local digits = tostring(math.floor(n))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

-- A distance in meters as "61,250 studs".
function Units.distance(meters: number): string
	return Units.group(Units.studs(meters)) .. " studs"
end

-- A speed in studs per second as "312 studs/s".
function Units.speed(studsPerSecond: number): string
	return Units.group(math.floor(studsPerSecond + 0.5)) .. " studs/s"
end

return Units
