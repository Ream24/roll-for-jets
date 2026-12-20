--!strict
-- The launch (task 22): the plane rolls out of your hangar, taxis onto the runway, speeds down it
-- and lifts off into the flight start (Config/Flight LaunchPosition). Times in seconds, speeds in
-- studs per second. The path itself is in src/shared/Taxi.luau.
return {
	RolloutSeconds = 1.1, -- from inside the hangar doors out to the taxiway
	TaxiSpeed = 120, -- along the curve from your hangar to the end of the runway
	TaxiMinSeconds = 1.2,
	TakeoffSeconds = 2.4, -- down the runway and up to the flight start
	RunwayStartZ = 140, -- where the takeoff roll starts (the runway's near end is the taxiway)
	LiftOffZ = 70, -- the wheels leave the ground about here
	InsideFromDoor = 16, -- studs inside the doors where the plane starts
	Clearance = 0.4, -- studs between the plane's lowest point and the ground
}
