--!strict
local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local TrackConfig = require(Config:WaitForChild("Track"))
local Flight = require(Config:WaitForChild("Flight"))
local S = require(Config:WaitForChild("Scenery"))
local Meadow = require(script.Parent.Meadow)
local C = S.Canyon
local Canyon = {}
local v = Vector3.new

local function sign(panel: BasePart, value: string, paint: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Lettering"
	gui.Face = Enum.NormalId.Back
	gui.LightInfluence = 0
	gui.MaxDistance = C.SignRange
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = C.SignPixelsPerStud
	gui.Parent = panel
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(C.SignTextScale, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.TextColor3 = S.Colors[paint]
	text.Font = Enum.Font.FredokaOne
	text.Text = value
	text.Parent = gui
end

function Canyon.build(rng: Random, biome: TrackConfig.Biome, scenery: Instance, decor: Instance)
	local scene = Meadow.scene(scenery, decor)
	local kit, part, at = scene.kit, scene.part, scene.at
	local span = biome.EndMeters - biome.StartMeters
	local function district(d: number)
		return (d >= C.Town.Start - C.Setback and d <= C.Town.Finish + C.Setback)
			or (d >= C.City.Start - C.Setback and d <= C.City.Finish + C.Setback)
	end

	-- Set walls back behind the two street grids and clip even the last
	-- scaled mesa's footprint at the Glacier boundary.
	for _, side in S.Sides do
		for tier, count in { C.WallCount, C.OuterCount } do
			for i = 1, count do
				local id = C.WallKits[rng:NextInteger(1, #C.WallKits)]
				local bounds = if tier == 1 then C.WallScale else C.OuterScale
				local scale = rng:NextNumber(bounds[1], bounds[2])
				local margin = S.Size[id].Z * scale / (2 * Flight.StudsPerMeter)
				local d = biome.StartMeters + margin + (i - 1) * (span - 2 * margin) / (count - 1)
				local x = if tier == 1
					then (if district(d) then C.CityWallX else C.WallX) + rng:NextNumber(-C.WallJitter, C.WallJitter)
					else rng:NextNumber(C.OuterX[1], C.OuterX[2])
				kit(id, at(side * x, d), scale)
			end
		end
	end
	for _, d in C.Arches do
		kit("Arch", at(0, d))
	end
	scene.path("DryBank", "Sand", C.Creek, C.BedWidth, C.BedDepth)
	scene.path("DryChannel", "Dirt", C.Creek, C.ChannelWidth, C.ChannelDepth)

	local function street(d: number)
		for _, cross in C.Crossings do
			if math.abs(d - cross) < C.StreetClearance then
				return true
			end
		end
		return false
	end
	for _, d in C.Crossings do
		part("MainStreet", "Road", at(0, d, C.StreetSize.Y / 2), C.StreetSize)
	end

	for _, side in S.Sides do
		local roadX = C.RoadX * side
		for i = 1, C.RoadSections do
			local d = biome.StartMeters + (i - 0.5) * span / C.RoadSections
			part(
				"Highway",
				"Road",
				at(roadX, d, C.RoadDepth / 2),
				v(C.RoadWidth, C.RoadDepth, span * Flight.StudsPerMeter / C.RoadSections)
			)
		end
		for i = 1, C.Dashes do
			local d = biome.StartMeters + (i - 0.5) * span / C.Dashes
			if not street(d) then
				part("Lane", "Cream", at(roadX, d, C.RoadDepth), C.Dash)
			end
		end

		for _, area in { C.Town, C.City } do
			for lane, count in { area.Blocks, area.RearBlocks } do
				local x = side * (if lane == 1 then area.X else area.BackX)
				for i = 1, count do
					local d = area.Start + (i - 0.5) * (area.Finish - area.Start) / count
					if street(d) or (area == C.City and math.abs(d - C.BridgeAt) < C.BridgeClearance) then
						continue
					end
					local id = area.Types[rng:NextInteger(1, #area.Types)]
					local base = at(x, d, 0, side * 90)
					kit(id, base)
					if area == C.Town and lane == 1 and i % C.SignEvery == 0 then
						local panel = part(
							"Neon",
							"Blue",
							at(x, d, C.NeonHeight, side * 90 + 180) * CFrame.new(0, 0, S.Size[id].Z / 2),
							C.NeonSize
						)
						sign(panel, C.Neon[rng:NextInteger(1, #C.Neon)], "Pink")
					elseif area == C.City and id == "Highrise" and not scene.loaded[id] then
						local roof = base * CFrame.new(0, S.Size[id].Y * C.RoofRatio, -C.HelipadSetback)
						part("Helipad", "Slate", roof, C.HelipadSize)
						for _, s in S.Sides do
							part(
								"H",
								"Light",
								roof * CFrame.new(C.HelipadOffset * s, C.HelipadSize.Y / 2, 0),
								C.HelipadBar
							)
						end
						part(
							"H",
							"Light",
							roof * CFrame.new(0, C.HelipadSize.Y / 2, 0),
							v(C.HelipadOffset * 2, C.HelipadBar.Y, C.HelipadBar.X)
						)
					end
				end
			end
			local count = if area == C.Town then C.Palms else C.CityPalms
			for i = 1, count do
				local d = area.Start + (area.Finish - area.Start) * (i - 0.5) / count
				if not street(d) then
					kit("Palm", at(side * C.PalmX, d))
				end
			end
			for i = 1, C.Cars do
				local d = area.Start + (area.Finish - area.Start) * (i - 0.5) / C.Cars
				if not street(d) then
					kit("Car", at(side * C.CarX, d, 0, side * 90 + 90))
				end
			end
		end
	end
	kit("WaterTower", at(C.WaterX, C.WaterAt))
	kit("GasStation", at(C.GasX, C.GasAt, 0, 180))
	sign(
		part(
			"FuelSign",
			"Blue",
			at(C.GasX, C.GasAt, S.Size.GasStation.Y) * CFrame.new(0, 0, S.Size.GasStation.Z / 2),
			C.GasSign
		),
		"MESA FUEL",
		"Stripe"
	)
	kit("Hotel", at(C.MesaObstacle[1], C.MesaObstacle[2], 0, 180))
	for _, obstacle in C.TowerObstacles do
		kit("Beacon", at(obstacle[1], obstacle[2], 0, 180))
	end
	for _, side in S.Sides do
		kit("Highrise", at(C.BridgeTowerX * side, C.BridgeAt, 0, side * 90))
	end
	kit("Skybridge", at(0, C.BridgeAt, C.BridgeBase))
	for _, board in C.Signs do
		local base = at(board.X, board.At)
		kit("Billboard", base * CFrame.Angles(0, math.pi, 0))
		sign(
			part("BillboardFace", "Blue", base * CFrame.new(0, C.SignHeight, C.SignOffset), C.SignSize),
			board.Text,
			"Light"
		)
	end

	local step = (C.PowerEnd - C.PowerStart) / (C.Poles - 1)
	for i = 1, C.Poles do
		local d = C.PowerStart + (i - 1) * step
		part("Pole", "Bark", at(C.PoleX, d, C.PoleSize.Y / 2), C.PoleSize)
		part("Crossarm", "Bark", at(C.PoleX, d, C.PoleSize.Y), C.ArmSize)
		if i < C.Poles then
			for _, side in S.Sides do
				local x = C.PoleX + side * C.WireGap
				part(
					"Wire",
					"Slate",
					at(x, d + step / 2, C.PoleSize.Y),
					v(C.WireSize, C.WireSize, step * Flight.StudsPerMeter)
				)
			end
		end
	end
	part("Airstrip", "Road", at(C.RunwayX, C.RunwayAt, C.RunwaySize.Y / 2), C.RunwaySize)
	for i = 1, C.Lights do
		local z = C.RunwaySize.Z * ((i - 0.5) / C.Lights - 0.5)
		local line = at(C.RunwayX, C.RunwayAt, C.RunwaySize.Y) * CFrame.new(0, 0, z)
		part("Centerline", "Cream", line, C.RunwayMark)
		for _, side in S.Sides do
			part("RunwayLight", "Stripe", line * CFrame.new(side * C.RunwaySize.X / 2, 0, 0), C.LightSize)
		end
	end
end

return Canyon
