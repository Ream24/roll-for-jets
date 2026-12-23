--!strict
-- Where each support hangs on a plane (task 70), as an offset from the hull root.
-- Every plane has its own skin, and slots mix freely, so one fixed point per mount would leave
-- supports floating or buried. assets/models/supportSeats.json has a seat for every build, solved
-- against the real meshes by tools/supports/solve_seats.py (Astra's verified seats where they fit):
--   wings["<Wings>"].plain    the wing mounts
--   wings["<Wings>"].boosted  the wing mounts when Boost pods are under the wings
--   belly["<Hull>|<FuelTank or None>"]
-- The server uses the same seat to hang the model and to aim from its muzzle.

local Art = script.Parent:WaitForChild("Art")
local Config = script.Parent:WaitForChild("Config")
local Seats = require(Art:WaitForChild("SupportSeats")) :: any
local BoostMount = require(script.Parent:WaitForChild("BoostMount"))
local PlaneStats = require(script.Parent:WaitForChild("PlaneStats"))
local SupportsConfig = require(Config:WaitForChild("Supports"))

local SupportMount = {}

-- The tier fitted in a slot ("Wooden" for the starter part), or nil if the slot is empty.
local function tierIn(equipped: { [string]: string }, slotId: string): string?
	local part = PlaneStats.fitted(equipped, slotId)
	return if part then part.RarityId or "Wooden" else nil
end

-- The mount's offset for this build, or nil if there is nothing there to hang a support from yet
-- (no wings, or no hull, while building from scratch).
function SupportMount.offset(equipped: { [string]: string }, mount: SupportsConfig.Mount): CFrame?
	local hull, wings = tierIn(equipped, "Hull"), tierIn(equipped, "Wings")
	if mount.Side == 0 then
		if not hull then
			return nil
		end
		local at = Seats.belly[hull .. "|" .. (tierIn(equipped, "FuelTank") or "None")]
		return if at then CFrame.new(at[1], at[2], at[3]) else mount.Offset
	end
	if not wings then
		return nil
	end
	local row = Seats.wings[wings]
	if not row then
		return mount.Offset
	end
	local boost = tierIn(equipped, "Boost")
	local pods = boost ~= nil and BoostMount.find(hull or "Wooden", wings, boost).kind == BoostMount.UNDERWING
	local at = if pods then row.boosted else row.plain
	return CFrame.new(at[1] * mount.Side, at[2], at[3])
end

return SupportMount
