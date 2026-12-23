--!strict
-- A plane's stats are the sum of its equipped parts: one stat per slot. Weapons are supports now
-- (shared/Supports): their damage comes from the support mounts, not from a stat.
-- Shared so the server (flight, runs) and the client (UI) compute the same numbers.

local Config = script.Parent:WaitForChild("Config")
local Slots = require(Config:WaitForChild("Slots"))
local Parts = require(Config:WaitForChild("Parts"))
local Build = require(Config:WaitForChild("Build"))

export type Stats = {
	Thrust: number,
	Handling: number,
	Fuel: number,
	Health: number,
	Boost: number,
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

-- The part fitted in a slot, or nil if the slot is empty (Config/Build) or holds something invalid.
function PlaneStats.fitted(equipped: { [string]: string }, slotId: string): Parts.Part?
	local part = Parts.ById[equipped[slotId] or ""]
	return if part and part.SlotId == slotId then part else nil
end

-- The required slots of an airframe that are still empty, in fitting order.
function PlaneStats.missing(equipped: { [string]: string }, airframeId: string?): { string }
	local frame = Build.Airframes[airframeId or Build.DefaultAirframe]
	local out = {}
	for _, slotId in frame.Slots do
		if frame.Required[slotId] and not PlaneStats.fitted(equipped, slotId) then
			table.insert(out, slotId)
		end
	end
	return out
end

function PlaneStats.compute(equipped: { [string]: string }): Stats
	local stats = { Thrust = 0, Handling = 0, Fuel = 0, Health = 0, Boost = 0 }
	for _, slot in Slots.List do
		local key = slot.Stat :: string
		local part = PlaneStats.fitted(equipped, slot.Id)
		stats[key] = (stats :: any)[key] + (if part then part.Value else 0)
	end
	return stats :: Stats
end

return PlaneStats
