--!strict
-- Cinder Rift lava streams (#94, src/shared/Lava.luau): six arcs from the volcano cross the
-- flight lane every Cycle seconds. The arcs themselves come from Astra's Caldera motion.json.
return {
	World = "Caldera", -- the world whose motion.json holds the magma events
	Cycle = 7, -- seconds; one eruption per cycle, the same clock on server and clients
	Damage = 25, -- per hit; one hit per stream per eruption (Ream to tune; enemy rams do 20-30)
	HitSlack = 6, -- studs added to each head's radius for the plane's size
	TrailU = 0.37, -- how much of the arc behind the head still burns (README)
	TrailSamples = 5, -- points along the trail that also hit and are drawn
	TelegraphSeconds = 1.2, -- the vent glows this long before the first stream leaves
	DrawRadius = 3000, -- studs from the camera within which clients draw the streams
	Color = Color3.fromRGB(255, 120, 30),
	GlowColor = Color3.fromRGB(255, 200, 90),
}
