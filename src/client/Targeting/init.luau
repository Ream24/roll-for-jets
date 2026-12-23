--!strict
-- Auto lock and the trigger, client side (task 77).
-- The server says which enemies are being locked and when each lock is done (EnemyEvent "Lock" /
-- "Unlock", passed on by client/Enemies). This draws the red square around them: it closes in while
-- locking, then snaps solid. Nothing here decides a hit.
-- Manual fire (Settings): this also reads the trigger and tells the server when it is held.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Targeting"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Sounds = require(script.Parent:WaitForChild("Supports"):WaitForChild("Sounds"))

local player = Players.LocalPlayer
local Targeting = {}

type Lock = {
	at: number, -- server time the lock is done
	from: number, -- when the square appeared
	gui: BillboardGui,
	square: Frame,
	label: TextLabel,
	bars: { Frame },
	done: boolean,
}
local locks: { [number]: Lock } = {}
local held = false

local function bar(parent: Instance, x: number, y: number, w: UDim2): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(x, y)
	f.Position = UDim2.fromScale(x, y)
	f.Size = w
	f.BackgroundColor3 = Config.Color
	f.BorderSizePixel = 0
	local rim = Instance.new("UIStroke") -- a dark rim, so red shows on red rock too
	rim.Thickness = 1
	rim.Transparency = 0.4
	rim.Parent = f
	f.Parent = parent
	return f
end

function Targeting.lock(id: number, at: number, model: Model, radius: number)
	Targeting.unlock(id)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Lock"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = model.PrimaryPart
	-- Twice the square, so it has room to close in from outside.
	local studs, pixels = Config.SizePerRadius * radius * 2, Config.Pixels * 2
	gui.Size = UDim2.new(studs, pixels, studs, pixels)
	local square = Instance.new("Frame")
	square.Name = "Square"
	square.AnchorPoint = Vector2.new(0.5, 0.5)
	square.Position = UDim2.fromScale(0.5, 0.5)
	square.BackgroundTransparency = 1
	local limit = Instance.new("UISizeConstraint") -- an enemy right in front of you
	limit.MaxSize = Vector2.one * Config.MaxPixels
	limit.Parent = square
	square.Parent = gui
	local bars: { Frame } = {}
	for _, x in { 0, 1 } do
		for _, y in { 0, 1 } do -- a bracket in every corner
			table.insert(bars, bar(square, x, y, UDim2.new(0.3, 0, 0, 4)))
			table.insert(bars, bar(square, x, y, UDim2.new(0, 4, 0.3, 0)))
		end
	end
	local edge = Instance.new("UIStroke")
	edge.Color = Config.Color
	edge.Thickness = 1
	edge.Transparency = 0.45
	edge.Parent = square
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 1, 2)
	label.Size = UDim2.fromOffset(80, 14)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 12
	label.TextColor3 = Config.Color
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = square
	gui.Parent = model
	locks[id] = {
		at = at,
		from = workspace:GetServerTimeNow(),
		gui = gui,
		square = square,
		label = label,
		bars = bars,
		done = false,
	}
end

function Targeting.unlock(id: number)
	local l = locks[id]
	if l then
		locks[id] = nil
		l.gui:Destroy()
	end
end

-- May your weapons shoot at this enemy yet?
function Targeting.locked(id: number): boolean
	local l = locks[id]
	return l ~= nil and workspace:GetServerTimeNow() >= l.at
end

function Targeting.firing(): boolean
	return player:GetAttribute("ManualFire") ~= true or held
end

local function step()
	local now = workspace:GetServerTimeNow()
	for _, l in locks do
		if l.done then
			continue
		end
		local p = math.clamp((now - l.from) / math.max(l.at - l.from, 0.05), 0, 1)
		local size = 0.5 * (Config.StartScale + (1 - Config.StartScale) * p)
		l.square.Size = UDim2.fromScale(size, size)
		l.square.Rotation = 90 * (1 - p)
		local dim = if math.floor(now * 14) % 2 == 0 then 0 else 0.6 -- blinks until it is locked
		if p >= 1 then
			l.done = true
			local ears = Sounds.ears()
			if ears then
				Sounds.cue("Lock", ears, 1, Sounds.ears)
			end
			dim = 0
			l.label.Text = "LOCKED"
		end
		for _, b in l.bars do
			b.BackgroundTransparency = dim
		end
	end
end

-- The trigger (Input Action System). Only listens while you fly with manual fire on.
local function bindTrigger()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("FlightHud")
	local boost = hud:WaitForChild("BoostButton") :: TextButton
	local b = Instance.new("TextButton")
	b.Name = "FireButton"
	b.AnchorPoint = Vector2.new(1, 1)
	b.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	b.BackgroundTransparency = 0.3
	b.AutoButtonColor = false
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 20
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.3
	b.Text = "FIRE"
	b.Visible = false
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = b
	local ring = Instance.new("UIStroke")
	ring.Color = Config.Color
	ring.Thickness = 3
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Parent = b
	b.Parent = hud
	-- Left of the Boost button, wherever Flight puts that one.
	local function place()
		b.Size = boost.Size
		b.Position = boost.Position - UDim2.fromOffset(boost.Size.X.Offset + 14, 0)
	end
	boost:GetPropertyChangedSignal("Position"):Connect(place)
	boost:GetPropertyChangedSignal("Size"):Connect(place)
	place()

	local context = Instance.new("InputContext")
	context.Name = "FireContext"
	context.Enabled = false
	local action = Instance.new("InputAction")
	action.Name = "Fire"
	action.Type = Enum.InputActionType.Bool
	for name, key in
		{ Keyboard = Config.Key, Mouse = Config.MouseButton, Gamepad = Config.GamepadButton } :: { [string]: Enum.KeyCode }
	do
		local binding = Instance.new("InputBinding")
		binding.Name = name .. "Binding"
		binding.KeyCode = key
		binding.Parent = action
	end
	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.UIButton = b
	touch.Parent = action
	action.Parent = context
	context.Parent = player:WaitForChild("PlayerScripts")

	local function set(down: boolean)
		if held ~= down then
			held = down
			b.BackgroundColor3 = if down then Config.Color else Color3.fromRGB(20, 20, 30)
			Remotes.SetTrigger:FireServer(down)
		end
	end
	action.Pressed:Connect(function()
		set(true)
	end)
	action.Released:Connect(function()
		set(false)
	end)
	local function refresh()
		local on = player:GetAttribute("ManualFire") == true and player:GetAttribute("Flying") == true
		context.Enabled = on
		b.Visible = on and UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if not on then
			set(false)
		end
	end
	player:GetAttributeChangedSignal("ManualFire"):Connect(refresh)
	player:GetAttributeChangedSignal("Flying"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	refresh()
end

function Targeting.start()
	RunService.RenderStepped:Connect(step)
	task.spawn(bindTrigger)
end

return Targeting
