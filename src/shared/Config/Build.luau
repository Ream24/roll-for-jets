--!strict
-- Building planes from scratch (phase 2, task 21). A plane is an airframe with slots; you fit one
-- of your parts into each slot at the build bay in your hangar. Everything here is meant to grow:
-- new airframes, more slots per airframe, new slot kinds (add them to Config/Slots first).
--
-- An empty slot is stored as "" in the profile's Equipped table. Required slots must be filled
-- before you can launch.

export type Airframe = {
	Id: string,
	Name: string,
	Slots: { string }, -- slot ids from Config/Slots, in fitting order
	Required: { [string]: boolean },
}

local Build = {}

Build.Empty = ""

Build.Airframes = {
	Starter = {
		Id = "Starter",
		Name = "Starter frame",
		Slots = { "Hull", "Wings", "Engine", "FuelTank", "Weapon", "Boost" },
		Required = { Hull = true, Wings = true, Engine = true },
	},
} :: { [string]: Airframe }

Build.DefaultAirframe = "Starter"

-- New players start with their wooden parts in the inventory and an empty frame on the stand.
-- Players from phase 1 keep the plane they have.
Build.NewPlayersStartEmpty = true

-- Text shown when you try to fly with a required slot empty (%s: the slot names).
Build.Text = {
	Missing = "Your plane still needs: %s. Fit it at the build bay.",
}

return Build
