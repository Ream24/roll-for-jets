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

local function easeInOut(x: number): number
	return if x < 0.5 then 4 * x * x * x else 1 - (-2 * x + 2) ^ 3 / 2
end

-- Back-out: passes the rest position a little and settles, like a spring-loaded handle.
local function easeOutBack(x: number, s: number): number
	local c = s + 1
	return 1 + c * (x - 1) ^ 3 + s * (x - 1) ^ 2
end

-- How far down the arm is (degrees) `e` seconds after the pull; nil once it is back at rest.
local function angleAt(e: number): number?
	local L = Show.Lever
	if e < 0 then
		return 0
	elseif e < L.Down then
		return L.Angle * easeInOut(e / L.Down)
	elseif e < L.Down + L.Hold then
		-- A small bounce at the bottom of the travel.
		local u = (e - L.Down) / L.Hold
		return L.Angle + L.Bounce * math.sin(u * math.pi)
	elseif e < L.Down + L.Hold + L.Up then
		local u = (e - L.Down - L.Hold) / L.Up
		return L.Angle * (1 - easeOutBack(u, L.Overshoot))
	end
	return nil
end

type Swing = { arm: BasePart, hinge: Vector3, start: number, localAt: number? }
local swings: { [BasePart]: Swing } = {}

local function restCFrame(hinge: Vector3, degrees: number): CFrame
	return CFrame.new(hinge) * CFrame.Angles(0, 0, math.rad(-degrees)) * CFrame.new(0, 3, 0)
end

local function swing(arm: BasePart, at: number, predicted: boolean)
	local hinge = arm:GetAttribute("Hinge")
	if typeof(hinge) ~= "Vector3" then
		return
	end
	local s = swings[arm]
	-- The server's stamp for a pull this client already started: keep the local swing.
	if s and not predicted and s.localAt and math.abs(at - s.localAt) < 0.8 then
		s.localAt = nil
		return
	end
	swings[arm] = { arm = arm, hinge = hinge, start = at, localAt = if predicted then at else nil }
end

local function watchArm(arm: BasePart)
	arm:GetAttributeChangedSignal("PulledAt"):Connect(function()
		local at = arm:GetAttribute("PulledAt")
		if type(at) == "number" then
			swing(arm, at, false)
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
			swing(arm, workspace:GetServerTimeNow(), true)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for arm, s in swings do
			if not arm.Parent then
				swings[arm] = nil
				continue
			end
			local a = angleAt(now - s.start)
			arm.CFrame = restCFrame(s.hinge, a or 0)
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
