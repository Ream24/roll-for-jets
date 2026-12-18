--!strict
-- Tuning numbers for flying and runs (task 6). Distances are in studs unless the name says meters.

return {
	-- Speed in studs per second: BaseSpeed + Thrust * SpeedPerThrust.
	BaseSpeed = 60,
	SpeedPerThrust = 4,

	-- Fuel in seconds of flight: BaseFuelSeconds + Fuel * FuelSecondsPerPoint.
	BaseFuelSeconds = 6,
	FuelSecondsPerPoint = 0.75,

	-- Turning in degrees per second: BaseTurnRate + Handling * TurnRatePerHandling.
	BaseTurnRate = 40,
	TurnRatePerHandling = 2.5,

	MaxPitchDegrees = 40, -- how steeply you can climb or dive
	MaxYawDegrees = 70, -- how far you can turn away from the track's direction
	BankDegrees = 35, -- visual roll while turning
	InvertPitch = false, -- false: W / up climbs

	-- Out of fuel: the nose drops to this angle and speed decays to GlideMinSpeed.
	GlidePitchDegrees = -25,
	GlideSpeedDecay = 0.35, -- fraction of speed lost per second
	GlideMinSpeed = 40,

	-- World layout. The track runs along -Z from the launch point.
	GroundY = 0, -- a run ends when the plane drops to this height
	MaxAltitude = 400,
	LaunchPadPosition = Vector3.new(0, 1, 30),
	LaunchPosition = Vector3.new(0, 60, 0),

	StudsPerMeter = 3.5, -- distance shown to players in meters
	MaxRunSeconds = 600, -- safety limit for one run
}
