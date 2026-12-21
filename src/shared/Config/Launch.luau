--!strict
-- The launch (task 22): the plane starts on the runway, speeds down it and lifts off into the
-- flight start (Config/Flight LaunchPosition). The path itself is in src/shared/Taxi.luau.
-- The airfield sits 350 studs back in Windmill Vale (#94), so the climb from the strip to the
-- flight start is longer than the runway roll.
return {
	TakeoffSeconds = 5, -- down the runway and up to the flight start (3 before the move)
	RunwayStartZ = 502, -- where the plane waits on the runway (its near end is z = 513.25, past the speed rails)
	RunwayFarZ = 230, -- the runway's far end
	LiftOffZ = 420, -- the wheels leave the ground about here
	Clearance = 0.4, -- studs between the plane's lowest point and the ground
}
