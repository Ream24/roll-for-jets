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
	World: string?, -- Astra's scenery world (#88): assets/scenery/worlds/<World>, kits in Config/Models Worlds
}

local Track = {}

Track.Seed = 1234 -- same seed, same track, for every server

Track.Width = 2400 -- studs of ground across the track
Track.SegmentLength = 1000 -- studs per ground slab

-- The flight corridor: scenery that can block you stays out of the middle of it.
Track.CorridorHalfWidth = 120

Track.BeaconColor = {
	Meadow = Color3.fromRGB(32, 226, 190),
	Canyon = Color3.fromRGB(255, 115, 55),
	Glacier = Color3.fromRGB(72, 196, 255),
	Lagoon = Color3.fromRGB(15, 236, 237),
	Caldera = Color3.fromRGB(255, 82, 40),
	Celestia = Color3.fromRGB(252, 144, 238),
} :: { [string]: Color3 }
Track.MarkerEveryMeters = 100
Track.GateEveryMeters = 500

-- Astra's worlds are looks only; kits at least MinHeight studs tall also get an invisible crash box,
-- Shrink times their size, outside the corridor (server/Track/Worlds).
Track.WorldProxy = { MinHeight = 30, Shrink = 0.75 }

Track.Biomes = {
	{
		Id = "Meadow",
		Name = "Windmill Vale",
		World = "Meadow",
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
		Name = "Redstone Narrows",
		World = "Canyon",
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
		Name = "Frostline Reach",
		World = "Glacier",
		StartMeters = 4000,
		EndMeters = 9000,
		Ground = Color3.fromRGB(232, 240, 248),
		GroundMaterial = Enum.Material.Snow,
		Haze = Color3.fromRGB(205, 228, 255),
		HazeDensity = 0.32,
		Ambient = Color3.fromRGB(120, 135, 160),
		Snow = true,
	},
	{
		Id = "Lagoon",
		Name = "Jade Lagoon",
		World = "Lagoon",
		StartMeters = 9000,
		EndMeters = 11500,
		Ground = Color3.fromRGB(235, 220, 170),
		GroundMaterial = Enum.Material.Sand,
		Haze = Color3.fromRGB(198, 255, 255),
		HazeDensity = 0.24,
		Ambient = Color3.fromRGB(110, 135, 135),
	},
	{
		Id = "Caldera",
		Name = "Cinder Rift",
		World = "Caldera",
		StartMeters = 11500,
		EndMeters = 14000,
		Ground = Color3.fromRGB(52, 40, 46),
		GroundMaterial = Enum.Material.Basalt,
		Haze = Color3.fromRGB(255, 117, 83),
		HazeDensity = 0.34,
		Ambient = Color3.fromRGB(150, 90, 80),
	},
	{
		Id = "Celestia",
		Name = "Cloudspire",
		World = "Celestia",
		StartMeters = 14000,
		EndMeters = 16500,
		Ground = Color3.fromRGB(255, 236, 240),
		GroundMaterial = Enum.Material.SmoothPlastic,
		Haze = Color3.fromRGB(255, 204, 206),
		HazeDensity = 0.26,
		Ambient = Color3.fromRGB(140, 120, 160),
	},
} :: { Biome }

-- Overlay worlds (#106): drawn on top of a biome's world, hiding the rows listed in their
-- replace mask (Shared/WorldMask). Looks only: no crash boxes, no ground, no sky change.
export type Overlay = { World: string, StartMeters: number, Replaces: string }
Track.Overlays = {
	-- Kestrel Air Station: the starting area around the six hangars and the first 500 m of
	-- Windmill Vale. Its layout rows are absolute (StartMeters 0 puts its z0 at the launch point).
	{ World = "Kestrel", StartMeters = 0, Replaces = "Meadow" },
} :: { Overlay }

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
