--!strict
-- The two roll levers in your hangar, client side (task 69):
--   * every lever arm swings smoothly on each client's own frames (the server only stamps the
--     arm's PulledAt; a server tween replicated in steps and looked choppy). Your own pull starts
--     at once, before the server answers.
--   * the special-roll panel beside each lever: that lever's Gold, Rainbow and Ultra counters,
--     with a bar filling toward the next one (each lever counts its own pulls).
--   * the category bar: near the parts lever, pick what it rolls (all parts, or one slot).
-- Timings in Config/RollShow Lever; positions in Config/Hangars Stations.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Game = require(Config:WaitForChild("Game"))
local Show = require(Config:WaitForChild("RollShow"))
local Slots = require(Config:WaitForChild("Slots"))
local SupportsConfig = require(Config:WaitForChild("Supports"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RollShow = require(script.Parent:WaitForChild("RollShow"))
local Sounds = require(script.Parent.Parent:WaitForChild("Supports"):WaitForChild("Sounds"))

local player = Players.LocalPlayer
local Levers = {}

local NAVY = Color3.fromRGB(14, 22, 44)
local WHITE = Color3.fromRGB(235, 240, 255)
local MUTED = Color3.fromRGB(120, 134, 170)
local ORANGE = Color3.fromRGB(255, 138, 28)

local function ownHangar(): Model?
	local root = workspace:FindFirstChild("Hangars")
	if not root then
		return nil
	end
	for _, h in root:GetDescendants() do
		if h:IsA("Model") and h:GetAttribute("OwnerUserId") == player.UserId then
			return h
		end
	end
	return nil
end

---------------------------------------------------------------------------------------------
-- Smooth lever swing
--
-- One pull, in degrees down from upright (Config/RollShow Lever):
--   wind-up  a quick lift back, the hand taking hold
--   pull     accelerating down, like a yank, to the bottom stop
--   rebound  bounces off the stop and settles
--   return   a damped spring back up: past upright a little, then settles
-- The curve runs on this client's own clock (os.clock): the server's PulledAt is turned into a
-- local start time once, so the arm never stutters when the server clock resyncs. A pull that
-- lands mid-swing (auto roll, fast spin) starts from wherever the arm is, so it never snaps.

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

-- Degrees down `e` seconds into a pull that began at `from` degrees; nil once it is at rest.
local function angleAt(e: number, from: number, fast: boolean): number?
	local L = Show.Lever
	local k = if fast then L.FastScale else 1
	local windUp, down, hold, settle = L.WindUp * k, L.Down * k, L.Hold * k, L.Settle * k
	if e < 0 then
		return from
	end
	if e < windUp then
		-- Ease from wherever the arm was to a few degrees behind upright.
		return from + (-L.WindUpAngle - from) * smooth(e / windUp)
	end
	e -= windUp
	if e < down then
		-- Accelerate into the stop (ease-in), so the bottom is hit with speed.
		local u = e / down
		return -L.WindUpAngle + (L.Angle + L.WindUpAngle) * u * u * u
	end
	e -= down
	if e < hold then
		-- Off the stop: a few shrinking bounces back up, never past the stop.
		local u = e / hold
		return L.Angle - L.Bounce * math.exp(-4 * u) * math.abs(math.sin(u * math.pi * 2.5))
	end
	e -= hold
	if e < settle then
		-- Damped spring from the bottom back to upright (overshoots by about Overshoot %).
		local zeta, w = L.Damping, L.Spring / k
		local wd = w * math.sqrt(1 - zeta * zeta)
		local a = L.Angle
			* math.exp(-zeta * w * e)
			* (math.cos(wd * e) + zeta / math.sqrt(1 - zeta * zeta) * math.sin(wd * e))
		if e > settle * 0.5 and math.abs(a) < 0.15 then
			return nil
		end
		return a
	end
	return nil
end

type Swing = {
	arm: BasePart,
	hinge: Vector3,
	start: number,
	from: number,
	fast: boolean,
	predicted: boolean,
	current: number,
}
local swings: { [BasePart]: Swing } = {}

local function restCFrame(hinge: Vector3, degrees: number): CFrame
	return CFrame.new(hinge) * CFrame.Angles(0, 0, math.rad(-degrees)) * CFrame.new(0, 3, 0)
end

-- `at`: the pull's start on this client's clock (os.clock).
local function swing(arm: BasePart, at: number, predicted: boolean)
	local hinge = arm:GetAttribute("Hinge")
	if typeof(hinge) ~= "Vector3" then
		return
	end
	local s = swings[arm]
	-- The server's stamp for a pull this client already started: keep the local swing.
	if s and not predicted and s.predicted and math.abs(at - s.start) < 0.8 then
		s.predicted = false
		return
	end
	swings[arm] = {
		arm = arm,
		hinge = hinge,
		start = at,
		from = if s then s.current else 0,
		fast = arm:GetAttribute("Fast") == true,
		predicted = predicted,
		current = if s then s.current else 0,
	}
	if os.clock() - at < 0.8 then
		Sounds.cue(if arm:GetAttribute("Fast") == true then "LeverFast" else "Lever", hinge)
	end
end

local function watchArm(arm: BasePart)
	arm:GetAttributeChangedSignal("PulledAt"):Connect(function()
		local at = arm:GetAttribute("PulledAt")
		if type(at) == "number" then
			-- Server time -> this client's clock, once per pull.
			swing(arm, os.clock() - (workspace:GetServerTimeNow() - at), false)
		end
	end)
end

local function armOf(prompt: ProximityPrompt): BasePart?
	local lever = prompt:FindFirstAncestor("RollLever")
	local arm = lever and lever:FindFirstChild("Arm")
	return if arm and arm:IsA("BasePart") then arm else nil
end

local function startSwings()
	task.spawn(function()
		local root = workspace:WaitForChild("Hangars", math.huge)
		if not root then
			return
		end
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Arm" and d:GetAttribute("Hinge") ~= nil then
				watchArm(d)
			end
		end
		root.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") and d.Name == "Arm" then
				task.defer(function()
					if d:GetAttribute("Hinge") ~= nil then
						watchArm(d)
					end
				end)
			end
		end)
	end)
	-- Your own pull: swing at once (the server's stamp a moment later is matched and skipped).
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt:GetAttribute("Station") ~= "Roll" or not prompt.Enabled then
			return
		end
		local arm = armOf(prompt)
		if arm then
			swing(arm, os.clock(), true)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for arm, s in swings do
			if not arm.Parent then
				swings[arm] = nil
				continue
			end
			local a = angleAt(now - s.start, s.from, s.fast)
			s.current = a or 0
			arm.CFrame = restCFrame(s.hinge, s.current)
			if a == nil then
				swings[arm] = nil
			end
		end
	end)
end

---------------------------------------------------------------------------------------------
-- Special-roll panels

local LEVER_COUNT: { [string]: string } = { Parts = "Rolls", Supports = "SupportRolls" }
local LEVER_TITLE: { [string]: string } = { Parts = "PARTS LEVER", Supports = "SUPPORTS LEVER" }

type Row = { name: TextLabel, left: TextLabel, fill: Frame, special: any }
type Panel = { gui: SurfaceGui, lever: string, rows: { Row } }

local function text(parent: Instance, value: string, size: UDim2, pos: UDim2, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Text = value
	t.TextScaled = true
	t.TextColor3 = color
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	t.Parent = parent
	return t
end

local function buildPanel(screen: BasePart, lever: string): Panel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SpecialPanel_" .. lever
	gui.Adornee = screen
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0
	gui.Brightness = 1.5
	gui.MaxDistance = 90
	local accent = if lever == "Supports" then SupportsConfig.LeverColor else ORANGE
	local title = text(gui, LEVER_TITLE[lever] or lever, UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 8), accent)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local sub = text(gui, "SPECIAL ROLLS", UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 42), MUTED)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local rows: { Row } = {}
	local rowH = 50
	for i, sp in Game.Roll.Special do
		local y = 70 + (i - 1) * (rowH + 6)
		local row = Instance.new("Frame")
		row.BackgroundColor3 = Color3.fromRGB(22, 32, 60)
		row.Size = UDim2.new(1, -24, 0, rowH)
		row.Position = UDim2.fromOffset(12, y)
		row.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = row
		local name = text(row, sp.Name, UDim2.new(0.62, -10, 0, 26), UDim2.fromOffset(10, 4), sp.Color)
		name.TextXAlignment = Enum.TextXAlignment.Left
		if sp.Rainbow then
			name.TextColor3 = Color3.new(1, 1, 1)
			RollShow.rainbow(name)
		end
		local left = text(row, "", UDim2.new(0.38, -10, 0, 26), UDim2.new(0.62, 0, 0, 4), WHITE)
		left.TextXAlignment = Enum.TextXAlignment.Right
		local track = Instance.new("Frame")
		track.BackgroundColor3 = Color3.fromRGB(8, 12, 28)
		track.Size = UDim2.new(1, -20, 0, 10)
		track.Position = UDim2.new(0, 10, 1, -16)
		track.Parent = row
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 5)
		tc.Parent = track
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = sp.Color
		fill.Size = UDim2.fromScale(0, 1)
		fill.Parent = track
		local fc = Instance.new("UICorner")
		fc.CornerRadius = UDim.new(0, 5)
		fc.Parent = fill
		table.insert(rows, { name = name, left = left, fill = fill, special = sp })
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return { gui = gui, lever = lever, rows = rows }
end

local function startPanels()
	local upgrades: { [string]: number } = {}
	local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
	updated.OnClientEvent:Connect(function(snapshot: any)
		if type(snapshot) == "table" and type(snapshot.Upgrades) == "table" then
			upgrades = snapshot.Upgrades
		end
	end)
	local panels: { [string]: Panel } = {}
	task.spawn(function()
		while true do
			local hangar = ownHangar()
			for _, lever in { "Parts", "Supports" } do
				local p = panels[lever]
				local adornee = p and p.gui.Adornee
				if not adornee or not adornee:IsDescendantOf(workspace) then
					if p then
						p.gui:Destroy()
						panels[lever] = nil
					end
					local station = hangar and RollShow.station(lever)
					local panel = station and station:FindFirstChild("SpecialPanel")
					local screen = panel and panel:FindFirstChild("Screen")
					if screen and screen:IsA("BasePart") then
						panels[lever] = buildPanel(screen, lever)
					end
				end
				p = panels[lever]
				local count = player:GetAttribute(LEVER_COUNT[lever])
				if p and type(count) == "number" then
					for _, row in p.rows do
						local sp = row.special
						if not Show.unlocked(sp, upgrades) then
							row.left.Text = "LOCKED"
							row.left.TextColor3 = MUTED
							row.name.TextTransparency = 0.5
							row.fill.Size = UDim2.fromScale(0, 1)
							continue
						end
						row.name.TextTransparency = 0
						local left = Show.untilSpecial(count, sp)
						row.left.Text = if left == 1 then "NEXT!" else ("IN %d"):format(left)
						row.left.TextColor3 = if left == 1 then sp.Color else WHITE
						row.fill.Size = UDim2.fromScale((sp.Every - left) / sp.Every, 1)
					end
				end
			end
			task.wait(0.3)
		end
	end)
end

---------------------------------------------------------------------------------------------
-- Category bar for the parts lever

local CATEGORY_RANGE = 22 -- studs from the parts lever where the bar shows

local function startCategories()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RollCategory"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, 16, 0.45, 0)
	bar.Size = UDim2.fromOffset(176, 0)
	bar.AutomaticSize = Enum.AutomaticSize.Y
	bar.BackgroundColor3 = NAVY
	bar.BackgroundTransparency = 0.08
	bar.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = bar
	local stroke = Instance.new("UIStroke")
	stroke.Color = ORANGE
	stroke.Thickness = 2
	stroke.Parent = bar
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = bar
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bar
	local title = text(bar, "LEVER ROLLS", UDim2.new(1, 0, 0, 24), UDim2.new(), ORANGE)
	title.LayoutOrder = 0

	local buttons: { [string]: TextButton } = {}
	local options = { { Id = "All", Name = "All parts" } }
	for _, slot in Slots.List do
		table.insert(options, { Id = slot.Id, Name = slot.Name })
	end
	for i, opt in options do
		local b = Instance.new("TextButton")
		b.Name = opt.Id
		b.LayoutOrder = i
		b.Size = UDim2.new(1, 0, 0, 34)
		b.AutoButtonColor = true
		b.Text = opt.Name
		b.TextScaled = true
		b.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		b.Parent = bar
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = b
		local bp = Instance.new("UIPadding")
		bp.PaddingTop = UDim.new(0, 6)
		bp.PaddingBottom = UDim.new(0, 6)
		bp.Parent = b
		b.Activated:Connect(function()
			Remotes.SetRollCategory:FireServer(opt.Id)
		end)
		buttons[opt.Id] = b
	end
	local function paint()
		local current = player:GetAttribute("RollCategory")
		local picked = if type(current) == "string" and buttons[current] then current else "All"
		for id, b in buttons do
			local on = id == picked
			b.BackgroundColor3 = if on then ORANGE else Color3.fromRGB(40, 52, 86)
			b.TextColor3 = if on then NAVY else WHITE
		end
	end
	player:GetAttributeChangedSignal("RollCategory"):Connect(paint)
	paint()

	task.spawn(function()
		while true do
			local show = false
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local station = root and player:GetAttribute("Flying") ~= true and RollShow.station("Parts")
			local lever = station and station:FindFirstChild("RollLever")
			local base = lever and lever:FindFirstChild("Base") :: BasePart?
			if root and base then
				show = (root.Position - base.Position).Magnitude <= CATEGORY_RANGE
			end
			gui.Enabled = show
			task.wait(0.2)
		end
	end)
end

function Levers.start()
	startSwings()
	startPanels()
	startCategories()
end

return Levers
