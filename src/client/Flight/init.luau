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

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Flight = require(Shared:WaitForChild("Config"):WaitForChild("Flight"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer

local FlightController = {}

local hud: ScreenGui? = nil
local distLabel: TextLabel? = nil
local fuelFill: Frame? = nil
local note: TextLabel? = nil
local healthFill: Frame? = nil
local flash: Frame? = nil

local function makeHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FlightHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Enabled = false

	local dist = Instance.new("TextLabel")
	dist.Name = "Distance"
	dist.AnchorPoint = Vector2.new(0.5, 0)
	dist.Position = UDim2.new(0.5, 0, 0, 56)
	dist.Size = UDim2.fromOffset(300, 48)
	dist.BackgroundTransparency = 1
	dist.Font = Enum.Font.FredokaOne
	dist.TextSize = 40
	dist.TextColor3 = Color3.new(1, 1, 1)
	dist.TextStrokeTransparency = 0.4
	dist.Text = "0 m"
	dist.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "FuelBar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 108)
	bar.Size = UDim2.fromOffset(240, 14)
	bar.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	bar.BackgroundTransparency = 0.4
	bar.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 176, 0)
	fill.Parent = bar
	corner:Clone().Parent = fill

	local n = Instance.new("TextLabel")
	n.Name = "Note"
	n.AnchorPoint = Vector2.new(0.5, 0)
	n.Position = UDim2.new(0.5, 0, 0, 146)
	n.Size = UDim2.fromOffset(420, 30)
	n.BackgroundTransparency = 1
	n.Font = Enum.Font.GothamBold
	n.TextSize = 20
	n.TextColor3 = Color3.new(1, 1, 1)
	n.TextStrokeTransparency = 0.4
	n.Text = ""
	n.Parent = gui

	gui.Parent = player:WaitForChild("PlayerGui")
	-- Health bar under the fuel bar, and a red edge flash when the plane takes damage.
	local hbar = bar:Clone()
	hbar.Name = "HealthBar"
	hbar.Position = UDim2.new(0.5, 0, 0, 126)
	hbar.Parent = gui
	local hfill = hbar:FindFirstChild("Fill") :: Frame
	hfill.BackgroundColor3 = Color3.fromRGB(80, 220, 110)
	local f = Instance.new("Frame")
	f.Name = "DamageFlash"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = 0
	f.Parent = gui
	healthFill, flash = hfill, f

	hud, distLabel, fuelFill, note = gui, dist, fill, n
end

local function fly(seat: VehicleSeat)
	local model = seat.Parent :: Model
	local hull = model.PrimaryPart :: BasePart
	local velocity = hull:WaitForChild("FlightVelocity") :: LinearVelocity
	local align = hull:WaitForChild("FlightAlign") :: AlignOrientation
	local speed = (model:GetAttribute("Speed") :: number?) or Flight.BaseSpeed
	local turnRate = math.rad((model:GetAttribute("TurnRate") :: number?) or Flight.BaseTurnRate)
	local maxPitch = math.rad(Flight.MaxPitchDegrees)
	local maxYaw = math.rad(Flight.MaxYawDegrees)
	local yaw, pitch, roll = 0, 0, 0
	local lastHealth = (model:GetAttribute("Health") :: number?) or 0

	if hud and note then
		hud.Enabled = true
		note.Text = "W/S climb and dive · A/D turn"
	end

	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		if seat.Occupant == nil or not model.Parent then
			conn:Disconnect()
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
		velocity.VectorVelocity = look.LookVector * speed

		if distLabel and fuelFill and note then
			-- Shown from this client's own position (the server's number lags a little); the server
			-- still decides the distance that pays out.
			local meters = (Flight.LaunchPosition.Z - hull.Position.Z) / Flight.StudsPerMeter
			distLabel.Text = tostring(math.max(0, math.floor(meters))) .. " m"
			fuelFill.Size = UDim2.fromScale(math.clamp(fuelLeft / fuelMax, 0, 1), 1)
			local health = (model:GetAttribute("Health") :: number?) or 0
			local healthMax = (model:GetAttribute("HealthMax") :: number?) or 1
			if healthFill then
				healthFill.Size = UDim2.fromScale(math.clamp(health / healthMax, 0, 1), 1)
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
	humanoid.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart:IsA("VehicleSeat") and seatPart.Name == "PilotSeat" then
			fly(seatPart)
		end
	end)
end

function FlightController.start()
	makeHud()
	if player.Character then
		watch(player.Character)
	end
	player.CharacterAdded:Connect(watch)

	Remotes.RunEnded.OnClientEvent:Connect(function(summary: any)
		if not (hud and distLabel and note) then
			return
		end
		hud.Enabled = true
		distLabel.Text = tostring(summary.DistanceMeters) .. " m"
		note.Text = ("%s · +%d coins%s%s"):format(
			tostring(summary.Reason),
			summary.Coins or 0,
			if (summary.Kills or 0) > 0 then (" · %d shot down"):format(summary.Kills) else "",
			if summary.NewBest then " · new best!" else ""
		)
		task.delay(4, function()
			if hud then
				hud.Enabled = false
			end
		end)
	end)
end

return FlightController
