--!strict
-- The launch (task 22): the plane starts on the runway, speeds down it and lifts off into the
-- flight start (Config/Flight LaunchPosition). The path itself is in src/shared/Taxi.luau.
return {
	TakeoffSeconds = 3, -- down the runway and up to the flight start
	RunwayStartZ = 152, -- where the plane waits on the runway (its near end is about z = 163, past the speed rails)
	LiftOffZ = 70, -- the wheels leave the ground about here
	Clearance = 0.4, -- studs between the plane's lowest point and the ground
}
