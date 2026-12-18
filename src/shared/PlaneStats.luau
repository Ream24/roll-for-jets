--!strict
-- A plane's stats are the sum of its equipped parts: one stat per slot.
-- Shared so the server (flight, runs) and the client (UI) compute the same numbers.

local Config = script.Parent:WaitForChild("Config")
local Slots = require(Config:WaitForChild("Slots"))
local Parts = require(Config:WaitForChild("Parts"))

export type Stats = {
	Thrust: number,
	Handling: number,
	Fuel: number,
	Health: number,
	Firepower: number,
}

local PlaneStats = {}

-- Returns the part equipped in a slot, falling back to the wooden starter if the slot is empty,
-- unknown, or holds a part for a different slot.
function PlaneStats.partIn(equipped: { [string]: string }, slotId: string): Parts.Part
	local part = Parts.ById[equipped[slotId] or ""]
	if part and part.SlotId == slotId then
		return part
	end
	return Parts.ById[Parts.WoodenId(slotId)]
end

function PlaneStats.compute(equipped: { [string]: string }): Stats
	local stats = { Thrust = 0, Handling = 0, Fuel = 0, Health = 0, Firepower = 0 }
	for _, slot in Slots.List do
		local key = slot.Stat :: string
		stats[key] = (stats :: any)[key] + PlaneStats.partIn(equipped, slot.Id).Value
	end
	return stats :: Stats
end

return PlaneStats
