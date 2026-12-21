--!strict
-- The launch (task 22, Kestrel takeoff #106): the plane starts on the runway, speeds down it and
-- lifts off into the flight start (Config/Flight LaunchPosition). The path itself is
-- Astra's takeoff.json, sampled in src/shared/Taxi.luau; its runway numbers are listed here.
return {
	TakeoffSeconds = 5, -- down the runway and up to the flight start (takeoff.json is exactly 5 s)
	RunwayStartZ = 502, -- where the plane waits on the runway (its near end is z = 513.25, past the speed rails)
	RunwayFarZ = 230, -- the runway's far end
	LiftOffZ = 420, -- the nose comes up about here
	-- Studs between the plane's lowest point and the runway: the landing gear (client/Launch) fills it.
	Clearance = 1.6,
	Gear = {
		WheelStuds = 1.1, -- wheel diameter
		StrutStuds = 0.28, -- strut thickness
		NoseAt = 0.72, -- nose strut, fraction of the way from the middle to the nose
		MainsAt = 0.18, -- main struts, fraction from the middle toward the tail
		MainsApart = 0.32, -- main struts, fraction of the plane's width from the middle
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
