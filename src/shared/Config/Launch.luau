--!strict
-- The launch (task 22, Kestrel takeoff #106): the plane starts on the runway, speeds down it and
-- lifts off into the flight start (Config/Flight LaunchPosition). The path itself is
-- Astra's takeoff.json, sampled in src/shared/Taxi.luau; its runway numbers are listed here.
return {
	TakeoffSeconds = 4.5, -- down the runway and up to the flight start (takeoff.json, a little faster)
	-- Speed (task 84): the plane keeps gaining speed through the climb and leaves the takeoff at its own
	-- top speed, kept between ExitMin and ExitMax. In flight it then eases the rest of the way.
	ExitMin = 120, -- studs per second
	ExitMax = 250,
	SteadyUntil = 0.16, -- shares of the takeoff: the path runs as authored until here,
	SlowestAt = 0.4, -- is slowest against the authored one here, then speeds up to the end
	GainPerSecond = 45, -- average studs per second gained each second in flight, until top speed
	GainMinSeconds = 0.8,
	ArriveSeconds = 1, -- the wheels wait at most this long for the whole plane to load on a player's screen
	RunwayStartZ = 502, -- where the plane waits on the runway (its near end is z = 513.25, past the speed rails)
	RunwayFarZ = 230, -- the runway's far end
	LiftOffZ = 420, -- the nose comes up about here
	-- Studs between the plane's lowest point and the runway: the landing gear (client/Launch) fills it.
	Clearance = 1.6,
	-- The wheels (task 86, client/Launch/Gear). Places are shares of half the hull's length from its middle;
	-- each leg goes to the first one where the hull has room for it folded up.
	Gear = {
		NoseAt = 0.9, -- the nose leg, toward the nose, as far back as NoseBack
		NoseBack = 0.4,
		MainsAt = 0.18, -- the main legs, toward the tail
		MainsWide = 2, -- studs from the middle, narrowing to MainsNarrow where the hull is slim
		MainsNarrow = 0.6,
		StandShare = 0.12, -- down, the main wheels stand this share of the plane's width from its middle
		StandMost = 2.6, -- but at most this many studs
		BraceAhead = 0.9, -- studs from the hinge to where the leg's brace meets the hull
		UpFrom = 0.53, -- shares of the takeoff: the wheels start folding here (the GearUp sound too)
		UpTo = 0.76, -- and the doors are shut here
		LegShare = 0.72, -- how much of that a leg takes to swing up
		MainsLater = 0.08, -- the mains follow the nose leg
		DoorDegrees = 92, -- how far the doors hang open
		Press = 0.3, -- studs the struts give on the runway
		Droop = 0.3, -- and stretch when the weight comes off
	},
	-- The show on top (task 82, client/Launch/Drama). Release, LiftOff and RollFrom/To are shares of the takeoff.
	Drama = {
		Release = 0.16, -- the brakes let go and the burners light
		LiftOff = 0.5, -- the wheels leave the runway
		BrakeDip = 1.4, -- degrees the nose is pressed down on the brakes
		Squat = 2.6, -- degrees it jumps up when they let go
		ExtraLift = 7, -- degrees more nose-up as it leaves the ground
		Roll = true, -- one roll around on the climb
		RollFrom = 0.66,
		RollTo = 0.92,
		PlaneShake = 0.16, -- studs
		CameraShake = 0.02, -- radians
		KickShare = 0.12, -- how long the jolt at the release lasts
		FovRush = 12, -- degrees wider while it speeds down the runway
		BurnerFlare = 1.7, -- flame size right after the release
		DustRate = 55, -- puffs per second behind the plane
		Glow = 1.2, -- the burners' light on the runway
		KickDust = 24, -- and at once at the release
		VaporSeconds = 0.9, -- how long the wingtip trails hang in the air
	},
	Camera = {
		-- takeoff.json frames the Rare demo plane; bigger planes pull the camera back in proportion.
		ReferenceSpan = 22, -- studs, the demo plane's largest bounding-box side
		MaxPullBack = 2.2, -- at most this many times the authored distance
		BlendSeconds = 0.6, -- the last part of the launch eases into the flight camera
		-- Reduced Motion: a steady chase view instead of the opening orbit (plane space, studs).
		ReducedOffset = Vector3.new(0, 9, 36),
	},
}
