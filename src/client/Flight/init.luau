--!strict
-- Flight controller (task 6). When the local player sits in a plane's PilotSeat, this flies it:
-- the plane moves forward on its own, W/S (or the thumbstick) climbs and dives, A/D turns.
-- The VehicleSeat turns keyboard, gamepad and mobile input into ThrottleFloat and SteerFloat.
-- The client owns the plane's physics, so it drives FlightVelocity and FlightAlign directly.
-- The server keeps fuel and distance (attributes on the plane model) and ends the run.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Flight = require(Shared:WaitForChild("Config"):WaitForChild("Flight"))
local BoostConfig = require(Shared:WaitForChild("Config"):WaitForChild("Boost"))
local PHONE = require(Shared:WaitForChild("Config"):WaitForChild("PhoneLayout"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer

local Track = require(Shared:WaitForChild("Config"):WaitForChild("Track"))
local Units = require(Shared:WaitForChild("Units"))
local Taxi = require(Shared:WaitForChild("Taxi"))
local Speedometer = require(script:WaitForChild("Speedometer"))
local FlightController = {}
local routeFill: Frame? = nil
local nextGate: TextLabel? = nil
local speedDial: Speedometer.Dial? = nil

-- Distance on the odometer: studs flown (shared/Units), the unit word smaller than the number.
local function distanceText(meters: number): string
	return Units.group(Units.studs(meters)) .. ' <font size="14">studs</font>'
end

local function updateDistance(label: TextLabel, meters: number)
	local m = math.max(0, math.floor(meters))
	label.Text = distanceText(m)
	local step = Track.GateEveryMeters
	local nextAt = (math.floor(m / step) + 1) * step
	local endAt = Track.Biomes[#Track.Biomes].EndMeters
	if nextGate and routeFill then
		local biome = Track.biomeAt(m)
		local accent = Track.BeaconColor[biome.Id]
		nextGate.Text = if m >= endAt then "OPEN SKY" else "NEXT GATE " .. Units.group(Units.studs(nextAt))
		nextGate.TextColor3 = accent
		routeFill.BackgroundColor3 = accent
		routeFill.Size = UDim2.fromScale(if m >= endAt then 1 else (m % step) / step, 1)
	end
end

local hud: ScreenGui? = nil
local distLabel: TextLabel? = nil
local fuelFill: Frame? = nil
local note: TextLabel? = nil
local healthFill: Frame? = nil
local flash: Frame? = nil
local fuelValue: TextLabel? = nil
local healthValue: TextLabel? = nil
local boostButton: TextButton? = nil
local boostFill: Frame? = nil
local boostLabel: TextLabel? = nil
local flyingModel: Model? = nil -- the plane the local player is flying, for the Boost input
-- Bumped by every flight, so the results screen's delayed hide can't close a newer flight's HUD.
local flightId = 0

local FUEL_COLOR = Color3.fromRGB(255, 176, 0)
local FUEL_LOW_COLOR = Color3.fromRGB(255, 90, 40)
local HEALTH_COLOR = Color3.fromRGB(80, 220, 110)
local HEALTH_LOW_COLOR = Color3.fromRGB(235, 60, 60)
local LOW = 0.25 -- below this share a bar turns its warning color

local function makeBar(gui: ScreenGui, name: string, label: string, y: number, color: Color3): (Frame, TextLabel)
	-- A labelled bar: name on the left, value on the right, fill shrinks from the right.
	local bar = Instance.new("Frame")
	bar.Name = name
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, y)
	bar.Size = UDim2.fromOffset(300, 22)
	bar.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	bar.BackgroundTransparency = 0.35
	bar.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bar
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Transparency = 0.5
	stroke.Thickness = 1.5
	stroke.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = bar
	corner:Clone().Parent = fill
	local function text(n: string, align: Enum.TextXAlignment): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = n
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(8, 0)
		t.Size = UDim2.new(1, -16, 1, 0)
		t.Font = Enum.Font.GothamBold
		t.TextSize = 14
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.3
		t.TextXAlignment = align
		t.ZIndex = 2
		t.Parent = bar
		return t
	end
	text("Label", Enum.TextXAlignment.Left).Text = label
	return fill, text("Value", Enum.TextXAlignment.Right)
end

local function makeHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FlightHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false

	local instrument = Instance.new("Frame")
	instrument.Name = "Odometer"
	instrument.AnchorPoint = Vector2.new(0.5, 0)
	instrument.Position = UDim2.new(0.5, 0, 0, 50)
	instrument.Size = UDim2.fromOffset(300, 51)
	instrument.BackgroundColor3 = Color3.fromRGB(14, 29, 53)
	instrument.BackgroundTransparency = 0.09
	instrument.Parent = gui
	local edge = Instance.new("UICorner")
	edge.CornerRadius = UDim.new(0, 10)
	edge.Parent = instrument
	local dist = Instance.new("TextLabel")
	dist.Name = "Distance"
	dist.Position = UDim2.fromOffset(12, 1)
	dist.Size = UDim2.fromOffset(154, 36)
	dist.BackgroundTransparency = 1
	dist.Font = Enum.Font.GothamBlack
	dist.TextSize = 25
	dist.TextXAlignment = Enum.TextXAlignment.Left
	dist.TextColor3 = Color3.new(1, 1, 1)
	dist.RichText = true
	dist.Text = distanceText(0)
	dist.Parent = instrument
	local gate = dist:Clone()
	gate.Name = "NextGate"
	gate.TextXAlignment = Enum.TextXAlignment.Right
	gate.Position = UDim2.fromOffset(152, 2)
	gate.Size = UDim2.fromOffset(136, 36)
	gate.TextSize = 13
	gate.Parent = instrument
	nextGate = gate
	-- Round speedometer in studs per second, left of the odometer (Flight/Speedometer).
	speedDial = Speedometer.create(gui, instrument)
	local strip = Instance.new("Frame")
	strip.Size = UDim2.fromOffset(276, 5)
	strip.Position = UDim2.fromOffset(12, 38)
	strip.BorderSizePixel = 0
	strip.BackgroundColor3 = Color3.fromRGB(61, 82, 111)
	strip.Parent = instrument
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Parent = strip
	routeFill = fill
	local intervals = Track.GateEveryMeters / Track.MarkerEveryMeters
	for i = 1, intervals - 1 do
		local tickMark = Instance.new("Frame")
		tickMark.Position = UDim2.fromScale(i / intervals, 0)
		tickMark.Size = UDim2.new(0, 3, 1, 0)
		tickMark.BackgroundColor3 = instrument.BackgroundColor3
		tickMark.BorderSizePixel = 0
		tickMark.ZIndex = 2
		tickMark.Parent = strip
	end
	updateDistance(dist, 0)

	local fFill, fValue = makeBar(gui, "FuelBar", "FUEL", 108, FUEL_COLOR)
	local hFill, hValue = makeBar(gui, "HealthBar", "HEALTH", 136, HEALTH_COLOR)

	local n = Instance.new("TextLabel")
	n.Name = "Note"
	n.AnchorPoint = Vector2.new(0.5, 0)
	n.Position = UDim2.new(0.5, 0, 0, 166)
	n.Size = UDim2.fromOffset(420, 30)
	n.BackgroundTransparency = 1
	n.Font = Enum.Font.GothamBold
	n.TextSize = 20
	n.TextColor3 = Color3.new(1, 1, 1)
	n.TextStrokeTransparency = 0.4
	n.Text = ""
	n.Parent = gui

	-- Boost (task 48): a round button bottom right. It is the touch control and, on every device, the
	-- cooldown readout (fills up as it recharges). Hidden when no Boost part is fitted.
	local b = Instance.new("TextButton")
	b.Name = "BoostButton"
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, -28, 1, -150)
	b.Size = UDim2.fromOffset(96, 96)
	b.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	b.BackgroundTransparency = 0.3
	b.AutoButtonColor = false
	b.Text = ""
	b.Visible = false
	b.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = b
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.fromRGB(90, 200, 255)
	ring.Thickness = 3
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = b
	local bf = Instance.new("Frame")
	bf.Name = "Charge"
	bf.AnchorPoint = Vector2.new(0.5, 1)
	bf.Position = UDim2.fromScale(0.5, 1)
	bf.Size = UDim2.fromScale(1, 1)
	bf.BackgroundColor3 = Color3.fromRGB(90, 200, 255)
	bf.BackgroundTransparency = 0.45
	bf.BorderSizePixel = 0
	bf.Parent = b
	round:Clone().Parent = bf
	local bl = Instance.new("TextLabel")
	bl.Name = "Label"
	bl.BackgroundTransparency = 1
	bl.Size = UDim2.fromScale(1, 1)
	bl.Font = Enum.Font.FredokaOne
	bl.TextSize = 20
	bl.TextColor3 = Color3.new(1, 1, 1)
	bl.TextStrokeTransparency = 0.3
	bl.Text = "BOOST"
	bl.ZIndex = 3
	bl.Parent = b
	boostButton, boostFill, boostLabel = b, bf, bl
	-- Phones: the default spot (above the jump button) covers the gem counter on short screens, so
	-- sit left of the jump button instead, bottoms aligned (Config/PhoneLayout).
	local function placeBoost()
		local short = gui.AbsoluteSize.Y < PHONE.ShortScreen
		local touchGui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
		if short and jump and jump.AbsoluteSize.X > 0 then
			local size = PHONE.BoostSize
			-- Both in screen pixels; this gui may sit below the top bar inset, so measure from its own edges.
			local far = gui.AbsolutePosition + gui.AbsoluteSize
			local right = far.X - jump.AbsolutePosition.X + PHONE.BoostGap
			local bottom = far.Y - (jump.AbsolutePosition.Y + jump.AbsoluteSize.Y)
			b.Size = UDim2.fromOffset(size, size)
			b.Position = UDim2.new(1, -right, 1, -bottom)
			bl.TextSize = 16
		else
			b.Size = UDim2.fromOffset(96, 96)
			b.Position = UDim2.new(1, -28, 1, -150)
			bl.TextSize = 20
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeBoost)
	b:GetPropertyChangedSignal("Visible"):Connect(placeBoost)
	placeBoost()

	-- A red edge flash when the plane takes damage.
	local f = Instance.new("Frame")
	f.Name = "DamageFlash"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = 0
	f.Parent = gui

	gui.Parent = player:WaitForChild("PlayerGui")
	hud, distLabel, note, flash = gui, dist, n, f
	fuelFill, fuelValue, healthFill, healthValue = fFill, fValue, hFill, hValue
end

-- The controls line under the bars, for the device in use (UserInputService.PreferredInput).
local function flyHint(hasBoost: boolean): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return if hasBoost
			then "Stick up/down climb · left/right turn · tap BOOST"
			else "Stick up/down climb · left/right turn"
	elseif input == Enum.PreferredInput.Gamepad then
		return if hasBoost then "Left stick climb and turn · X boost" else "Left stick climb and turn"
	end
	return if hasBoost then "W/S climb and dive · A/D turn · E boost" else "W/S climb and dive · A/D turn"
end

-- With manual fire on (Settings, task 77), how to shoot too.
local function hint(hasBoost: boolean): string
	if player:GetAttribute("ManualFire") ~= true then
		return flyHint(hasBoost)
	end
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Stick to fly · hold FIRE to shoot"
	elseif input == Enum.PreferredInput.Gamepad then
		return if hasBoost then "Stick to fly · X boost · hold R2 to fire" else "Stick to fly · hold R2 to fire"
	end
	return if hasBoost then "WASD fly · E boost · hold F or click to fire" else "WASD fly · hold F or click to fire"
end

local function fly(seat: VehicleSeat)
	local model = seat.Parent :: Model
	-- Occupant can arrive a moment after SeatPart.
	local since = os.clock()
	while not seat.Occupant and model.Parent and os.clock() - since < 3 do
		task.wait()
	end
	-- The launch (task 22): no controls or HUD until the plane has taxied out and taken off.
	while model:HasTag("Taxiing") and model.Parent and seat.Occupant do
		task.wait()
	end
	if not model.Parent or not seat.Occupant then
		return
	end
	local hull = model.PrimaryPart :: BasePart
	local velocity = hull:WaitForChild("FlightVelocity") :: LinearVelocity
	local align = hull:WaitForChild("FlightAlign") :: AlignOrientation
	local speed = (model:GetAttribute("Speed") :: number?) or Flight.BaseSpeed
	local turnRate = math.rad((model:GetAttribute("TurnRate") :: number?) or Flight.BaseTurnRate)
	local maxPitch = math.rad(Flight.MaxPitchDegrees)
	local maxYaw = math.rad(Flight.MaxYawDegrees)
	local yaw, pitch, roll = 0, 0, 0
	-- Take over where the takeoff animation is on this screen, at its speed (task 84).
	local flying = 0 -- seconds since then
	local groundY, taxiStart = model:GetAttribute("TaxiGroundY"), model:GetAttribute("TaxiStart")
	if type(groundY) == "number" and type(taxiStart) == "number" then
		model:PivotTo(Taxi.sample(groundY, workspace:GetServerTimeNow() - taxiStart, speed).pivot)
	end
	local onward = Vector3.new(0, 0, -Taxi.exitSpeed(speed))
	velocity.VectorVelocity = onward
	hull.AssemblyLinearVelocity = onward
	local lastHealth = (model:GetAttribute("Health") :: number?) or 0
	flightId += 1

	local hasBoost = model:GetAttribute("BoostBonus") ~= nil
	local boostMult = 1 -- eases toward 1 + bonus while a burst runs
	flyingModel = model
	if hud and note then
		hud.Enabled = true
		note.Text = hint(hasBoost)
	end
	if boostButton then
		boostButton.Visible = hasBoost
	end

	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		if seat.Occupant == nil or not model.Parent then
			conn:Disconnect()
			if flyingModel == model then
				flyingModel = nil
			end
			if boostButton then
				boostButton.Visible = false
			end
			return
		end
		local fuelLeft = (model:GetAttribute("FuelLeft") :: number?) or 0
		local fuelMax = (model:GetAttribute("FuelMax") :: number?) or 1
		local up = seat.ThrottleFloat * (if Flight.InvertPitch then -1 else 1)
		local turn = seat.SteerFloat

		if fuelLeft > 0 then
			pitch = math.clamp(pitch + up * turnRate * 0.8 * dt, -maxPitch, maxPitch)
			if hull.Position.Y > Flight.MaxAltitude then
				pitch = math.min(pitch, 0)
			end
		else
			-- Gliding: the nose drops and the plane slows down.
			local target = math.rad(Flight.GlidePitchDegrees)
			pitch += (target - pitch) * math.min(1, dt * 1.5)
			speed = math.max(Flight.GlideMinSpeed, speed * (1 - Flight.GlideSpeedDecay * dt))
		end
		yaw = math.clamp(yaw - turn * turnRate * dt, -maxYaw, maxYaw)
		roll += (-turn * math.rad(Flight.BankDegrees) - roll) * math.min(1, dt * 5)

		local look = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		align.CFrame = look * CFrame.Angles(0, 0, roll)
		-- Boost: the server starts the burst (BoostUntil, server time); fuel or gliding doesn't matter.
		local now = workspace:GetServerTimeNow()
		local boostUntil = (model:GetAttribute("BoostUntil") :: number?) or 0
		local target = if now < boostUntil then 1 + ((model:GetAttribute("BoostBonus") :: number?) or 0) else 1
		boostMult += (target - boostMult) * math.min(1, dt * (if target > boostMult then 6 else 2))
		flying += dt
		local cruise = if fuelLeft > 0 then Taxi.flightSpeed(speed, flying) else speed
		local flySpeed = if boostMult > 1.001 then math.min(BoostConfig.SpeedMax, cruise * boostMult) else cruise
		velocity.VectorVelocity = look.LookVector * flySpeed
		if speedDial then
			speedDial.set(flySpeed, dt)
		end
		if hasBoost and boostFill and boostLabel then
			local readyAt = (model:GetAttribute("BoostReadyAt") :: number?) or 0
			local cooldown = (model:GetAttribute("BoostCooldown") :: number?) or 1
			local charge = if now >= readyAt then 1 else math.clamp(1 - (readyAt - now) / cooldown, 0, 1)
			boostFill.Size = UDim2.fromScale(1, charge)
			boostLabel.Text = if now < boostUntil
				then "BOOST!"
				elseif charge >= 1 then "BOOST"
				else ("%d"):format(math.ceil(readyAt - now))
		end

		if distLabel and fuelFill and note then
			-- Shown from this client's own position (the server's number lags a little); the server
			-- still decides the distance that pays out.
			local meters = (Flight.LaunchPosition.Z - hull.Position.Z) / Flight.StudsPerMeter
			updateDistance(distLabel, meters)
			local fuelShare = math.clamp(fuelLeft / fuelMax, 0, 1)
			fuelFill.Size = UDim2.fromScale(fuelShare, 1)
			fuelFill.BackgroundColor3 = if fuelShare < LOW then FUEL_LOW_COLOR else FUEL_COLOR
			if fuelValue then
				fuelValue.Text = ("%.1f s"):format(math.max(0, fuelLeft))
			end
			local health = (model:GetAttribute("Health") :: number?) or 0
			local healthMax = (model:GetAttribute("HealthMax") :: number?) or 1
			local healthShare = math.clamp(health / healthMax, 0, 1)
			if healthFill then
				healthFill.Size = UDim2.fromScale(healthShare, 1)
				healthFill.BackgroundColor3 = if healthShare < LOW then HEALTH_LOW_COLOR else HEALTH_COLOR
			end
			if healthValue then
				healthValue.Text = ("%d / %d"):format(math.ceil(math.max(0, health)), math.ceil(healthMax))
			end
			if health < lastHealth and flash then
				flash.BackgroundTransparency = 0.6
				TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			end
			lastHealth = health
			if fuelLeft <= 0 then
				note.Text = "Out of fuel: gliding"
			end
		end
	end)
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	-- The Seated event can come before the seat itself has reached this client (seatPart nil), so
	-- follow SeatPart, which is set once it is here.
	local current: BasePart? = nil
	local function check()
		local seat = humanoid.SeatPart
		if seat == current then
			return
		end
		current = seat
		if seat and seat:IsA("VehicleSeat") and seat.Name == "PilotSeat" then
			fly(seat)
		end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(check)
	humanoid.Seated:Connect(check)
	check()
end

-- The Boost input (Input Action System): E, gamepad X, or the on-screen button. Only asks; the server
-- checks the cooldown and starts the burst.
local function bindBoost()
	local context = Instance.new("InputContext")
	context.Name = "FlightContext"
	local action = Instance.new("InputAction")
	action.Name = "Boost"
	action.Type = Enum.InputActionType.Bool
	local key = Instance.new("InputBinding")
	key.Name = "KeyboardBinding"
	key.KeyCode = BoostConfig.Key
	key.Parent = action
	local pad = Instance.new("InputBinding")
	pad.Name = "GamepadBinding"
	pad.KeyCode = BoostConfig.GamepadButton
	pad.Parent = action
	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.UIButton = boostButton
	touch.Parent = action
	action.Parent = context
	context.Parent = player:WaitForChild("PlayerScripts")
	action.Pressed:Connect(function()
		local model = flyingModel
		if not model or model:GetAttribute("BoostBonus") == nil then
			return
		end
		if workspace:GetServerTimeNow() < ((model:GetAttribute("BoostReadyAt") :: number?) or 0) then
			return
		end
		Remotes.RequestBoost:FireServer()
	end)
end

function FlightController.start()
	makeHud()
	bindBoost()
	player:GetAttributeChangedSignal("ManualFire"):Connect(function()
		if flyingModel and note then
			note.Text = hint(flyingModel:GetAttribute("BoostBonus") ~= nil)
		end
	end)
	if player.Character then
		watch(player.Character)
	end
	player.CharacterAdded:Connect(watch)

	Remotes.RunEnded.OnClientEvent:Connect(function(summary: any)
		if not (hud and distLabel and note) then
			return
		end
		local shownFor = flightId
		hud.Enabled = true
		updateDistance(distLabel, summary.DistanceMeters)
		note.Text = ("%s · +%d coins%s%s%s%s"):format(
			tostring(summary.Reason),
			summary.Coins or 0,
			if (summary.Gems or 0) > 0 then (" · +%d gems"):format(summary.Gems) else "",
			if (summary.Sapphires or 0) > 0 then (" · +%d SAPPHIRE!"):format(summary.Sapphires) else "",
			if (summary.Kills or 0) > 0 then (" · %d shot down"):format(summary.Kills) else "",
			if summary.NewBest then " · new best!" else ""
		)
		task.delay(4, function()
			if hud and flightId == shownFor then -- a new flight keeps its HUD
				hud.Enabled = false
			end
		end)
	end)
end

return FlightController
