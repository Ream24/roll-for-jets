--!strict
-- The track (task 7): one long route along -Z from the launch point, split into biomes.
-- The server builds it at start from these numbers (src/server/Track); the client uses the
-- biome looks for sky and haze (src/client/Biomes). Distances are in meters, like the HUD.

export type Biome = {
	Id: string,
	Name: string,
	StartMeters: number,
	EndMeters: number,
	Ground: Color3,
	GroundMaterial: Enum.Material,
	-- Client sky and haze while inside this biome.
	Haze: Color3,
	HazeDensity: number,
	Ambient: Color3,
	Snow: boolean?, -- snowfall around the camera while inside this biome
}

local Track = {}

Track.Seed = 1234 -- same seed, same track, for every server

Track.Width = 2400 -- studs of ground across the track
Track.SegmentLength = 1000 -- studs per ground slab

-- The flight corridor: scenery that can block you stays out of the middle of it.
Track.CorridorHalfWidth = 120

Track.MarkerEveryMeters = 100
Track.GateEveryMeters = 500

Track.Biomes = {
	{
		Id = "Meadow",
		Name = "Meadow",
		StartMeters = 0,
		EndMeters = 1500,
		Ground = Color3.fromRGB(106, 168, 79),
		GroundMaterial = Enum.Material.Grass,
		Haze = Color3.fromRGB(199, 225, 255),
		HazeDensity = 0.25,
		Ambient = Color3.fromRGB(110, 120, 130),
	},
	{
		Id = "Canyon",
		Name = "Canyon",
		StartMeters = 1500,
		EndMeters = 4000,
		Ground = Color3.fromRGB(204, 142, 86),
		GroundMaterial = Enum.Material.Sand,
		Haze = Color3.fromRGB(255, 196, 140),
		HazeDensity = 0.28,
		Ambient = Color3.fromRGB(140, 110, 90),
	},
	{
		Id = "Glacier",
		Name = "Glacier",
		StartMeters = 4000,
		EndMeters = 9000,
		Ground = Color3.fromRGB(232, 240, 248),
		GroundMaterial = Enum.Material.Snow,
		Haze = Color3.fromRGB(205, 228, 255),
		HazeDensity = 0.32,
		Ambient = Color3.fromRGB(120, 135, 160),
		Snow = true,
	},
} :: { Biome }

-- The biome at a distance in meters (the last one continues past its end).
function Track.biomeAt(meters: number): Biome
	for _, biome in Track.Biomes do
		if meters < biome.EndMeters then
			return biome
		end
	end
	return Track.Biomes[#Track.Biomes]
end

return Track
