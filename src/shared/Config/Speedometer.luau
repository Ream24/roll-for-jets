--!strict
-- The round speedometer beside the odometer (Ream, 2026-12-21). Speeds are studs per second.
return {
	Max = 700, -- top of the dial: Boost.SpeedMax
	BoostFrom = 450, -- dial turns orange from here: Flight.SpeedMax, only boost goes past it
	TickEvery = 100, -- a tick mark every 100 studs/s
	LabelEvery = 200, -- a number every 200 studs/s
	Sweep = 240, -- degrees from 0 to Max, centred on straight up
	Size = 150, -- pixels across
	PhoneSize = 100, -- on short screens (PhoneLayout.ShortScreen)
	Gap = 22, -- pixels between the dial and the odometer
	NeedleRate = 12, -- how fast the needle catches up (higher is snappier)
}
