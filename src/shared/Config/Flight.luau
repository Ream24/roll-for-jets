--!strict
-- Tuning numbers for flying and runs (task 6). Distances are in studs unless the name says meters.

local Flight = {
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

	-- Soft caps (task 35): the super-rare tiers (×6.5 to ×65) would fly thousands of studs per second.
	-- Up to Soft a value is used as is, so Mythic and below fly exactly as before; above it the value
	-- bends toward Max and never passes it. Infinite builds land near Max, at about the end of the track.
	SpeedSoft = 300,
	SpeedMax = 450,
	TurnSoft = 180,
	TurnMax = 260,
	FuelSoft = 50,
	FuelMax = 65,
}

-- A raw value bent toward max once it passes soft (see the soft caps above).
function Flight.soften(raw: number, soft: number, max: number): number
	if raw <= soft then
		return raw
	end
	local room = max - soft
	return soft + room * (1 - math.exp(-(raw - soft) / room))
end

return Flight
