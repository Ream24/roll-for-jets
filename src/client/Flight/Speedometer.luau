--!strict
-- A round speedometer in studs per second, left of the odometer. Ticks every 100, numbers every
-- 200, the boost range (past normal top speed) in orange, a needle that eases to the real speed,
-- and the exact speed written in the middle. Numbers: Config/Speedometer.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CONFIG = require(Shared:WaitForChild("Config"):WaitForChild("Speedometer"))
local PHONE = require(Shared:WaitForChild("Config"):WaitForChild("PhoneLayout"))

local NAVY = Color3.fromRGB(14, 29, 53)
local TICK = Color3.fromRGB(200, 220, 245)
local BOOST = Color3.fromRGB(255, 138, 28)

local Speedometer = {}

export type Dial = {
	set: (speed: number, dt: number) -> (),
}

local function angleOf(speed: number): number
	local share = math.clamp(speed / CONFIG.Max, 0, 1)
	return -CONFIG.Sweep / 2 + share * CONFIG.Sweep
end

-- A point at `share` of the radius along `angle` (0 is straight up), as a scale of the dial.
local function at(angle: number, share: number): UDim2
	local rad = math.rad(angle)
	return UDim2.fromScale(0.5 + math.sin(rad) * share / 2, 0.5 - math.cos(rad) * share / 2)
end

-- A thin bar turned to `angle`, from r0 to r1 (shares of the radius). Lengths scale with the dial.
local function spoke(parent: GuiObject, angle: number, r0: number, r1: number, width: number, color: Color3)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = at(angle, (r0 + r1) / 2)
	f.Size = UDim2.new(0, width, (r1 - r0) / 2, 0)
	f.Rotation = angle
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Parent = parent
	return f
end

function Speedometer.create(gui: ScreenGui, odometer: GuiObject): Dial
	local size = CONFIG.Size

	local dial = Instance.new("Frame")
	dial.Name = "Speedometer"
	dial.AnchorPoint = Vector2.new(1, 0)
	dial.Position = odometer.Position + UDim2.fromOffset(-odometer.Size.X.Offset / 2 - CONFIG.Gap, 0)
	dial.Size = UDim2.fromOffset(size, size)
	dial.BackgroundColor3 = NAVY
	dial.BackgroundTransparency = 0.09
	dial.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = dial
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.fromRGB(61, 82, 111)
	rim.Thickness = 2
	rim.Parent = dial

	-- Fine ticks every 20, bold ticks and numbers every TickEvery / LabelEvery.
	for s = 0, CONFIG.Max, 20 do
		local major = s % CONFIG.TickEvery == 0
		local color = if s > CONFIG.BoostFrom then BOOST else TICK
		spoke(dial, angleOf(s), if major then 0.70 else 0.80, 0.90, if major then 2 else 1, color)
		if s % CONFIG.LabelEvery == 0 then
			local t = Instance.new("TextLabel")
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = at(angleOf(s), 0.52)
			t.Size = UDim2.fromScale(0.24, 0.1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.GothamBold
			t.TextScaled = true
			t.TextColor3 = color
			t.Text = tostring(s)
			t.Parent = dial
		end
	end

	local readout = Instance.new("TextLabel")
	readout.Name = "Readout"
	readout.AnchorPoint = Vector2.new(0.5, 0)
	readout.Position = UDim2.fromScale(0.5, 0.61)
	readout.Size = UDim2.fromScale(0.62, 0.2)
	readout.BackgroundTransparency = 1
	readout.Font = Enum.Font.GothamBlack
	readout.TextScaled = true
	readout.TextColor3 = Color3.new(1, 1, 1)
	readout.Text = "0"
	readout.Parent = dial
	local unit = readout:Clone()
	unit.Name = "Unit"
	unit.Position = UDim2.fromScale(0.5, 0.81)
	unit.Size = UDim2.fromScale(0.46, 0.1)
	unit.Font = Enum.Font.GothamBold
	unit.TextColor3 = TICK
	unit.Text = "studs/s"
	unit.Parent = dial

	-- The needle pivots on the centre: a bar whose bottom edge sits on the hub.
	local pivot = Instance.new("Frame")
	pivot.Name = "Needle"
	pivot.AnchorPoint = Vector2.new(0.5, 0.5)
	pivot.Position = UDim2.fromScale(0.5, 0.5)
	pivot.Size = UDim2.fromScale(1, 1)
	pivot.BackgroundTransparency = 1
	pivot.Rotation = angleOf(0)
	pivot.Parent = dial
	local needle = Instance.new("Frame")
	needle.AnchorPoint = Vector2.new(0.5, 1)
	needle.Position = UDim2.fromScale(0.5, 0.5)
	needle.Size = UDim2.new(0, 3, 0.41, 0)
	needle.BorderSizePixel = 0
	needle.BackgroundColor3 = Color3.new(1, 1, 1)
	needle.Parent = pivot
	local hub = Instance.new("Frame")
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.fromOffset(10, 10)
	hub.BackgroundColor3 = Color3.new(1, 1, 1)
	hub.Parent = dial
	local hubRound = round:Clone()
	hubRound.Parent = hub

	-- Smaller on short (phone) screens; the gui is not laid out when this runs, so follow it.
	local function fit()
		local h = gui.AbsoluteSize.Y
		local s = if h > 0 and h < PHONE.ShortScreen then CONFIG.PhoneSize else CONFIG.Size
		dial.Size = UDim2.fromOffset(s, s)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local shown = 0
	local function set(speed: number, dt: number)
		shown += (speed - shown) * (1 - math.exp(-CONFIG.NeedleRate * dt))
		pivot.Rotation = angleOf(shown)
		readout.Text = tostring(math.floor(speed + 0.5))
		local boosting = speed > CONFIG.BoostFrom + 0.5
		needle.BackgroundColor3 = if boosting then BOOST else Color3.new(1, 1, 1)
		readout.TextColor3 = if boosting then BOOST else Color3.new(1, 1, 1)
	end
	return { set = set }
end

return Speedometer
