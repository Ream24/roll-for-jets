--!strict
-- Gem pickups (tasks 53, 54), client side: draws the big gems the server places ahead of your
-- plane, each with its multiplier floating above it ("x3", colored by tier), pops the ones the
-- server says you collected, and counts gems on screen while you fly. The server decides every
-- pickup (src/server/Gems); this only shows them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Gems"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local GemIcon = require(script.Parent:WaitForChild("UI"):WaitForChild("Upgrades"):WaitForChild("View"))

local GemsClient = {}

local INK = Color3.fromHex("#05070D")
local LIFETIME = 25 -- seconds before an uncollected gem is dropped on the client

type Drawn = { model: Model, core: BasePart, base: CFrame, born: number }

local function label(parent: Instance, text: string, color: Color3, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	local s = Instance.new("UIStroke")
	s.Thickness = size
	s.Color = INK
	s.Parent = t
	t.Parent = parent
	return t
end

function GemsClient.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "GemPickups"
	folder.Parent = workspace
	local drawn: { [number]: Drawn } = {}

	-- HUD: gem icon and count, top right, while flying.
	local hud = Instance.new("ScreenGui")
	hud.Name = "GemHud"
	hud.ResetOnSpawn = false
	hud.Enabled = false
	hud.Parent = player:WaitForChild("PlayerGui")
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(1, 0)
	row.Position = UDim2.new(1, -16, 0, 12) -- top right, clear of the fuel and health bars
	row.Size = UDim2.fromOffset(140, 40)
	row.Parent = hud
	local icon = GemIcon.gemIcon(row, "Gems", 36)
	icon.Position = UDim2.fromOffset(0, 2)
	local count = label(row, "0", Color3.new(1, 1, 1), 2)
	count.Position = UDim2.fromOffset(42, 0)
	count.Size = UDim2.new(1, -42, 1, 0)
	count.TextXAlignment = Enum.TextXAlignment.Left
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local total = 0

	local function clear()
		folder:ClearAllChildren()
		table.clear(drawn)
	end

	-- A big diamond: a neon core standing on its corner, a soft glass shell around it, a light,
	-- and the multiplier floating above.
	local function gemModel(at: Vector3, tier: Config.Tier): (Model, BasePart, CFrame)
		local model = Instance.new("Model")
		model.Name = "Gem"
		local base = CFrame.new(at) * CFrame.Angles(math.rad(45), 0, math.rad(35))
		local function piece(size: number, material: Enum.Material, transparency: number): Part
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = material
			p.Color = tier.Color
			p.Transparency = transparency
			p.Size = Vector3.one * size
			p.CFrame = base
			p.Parent = model
			return p
		end
		local core = piece(Config.Size * 0.6, Enum.Material.Neon, 0)
		local shell = piece(Config.Size, Enum.Material.Glass, 0.55)
		shell.Name = "Shell"
		local light = Instance.new("PointLight")
		light.Color = tier.Color
		light.Range = 18
		light.Brightness = 2
		light.Parent = core
		model.PrimaryPart = core

		local board = Instance.new("BillboardGui")
		board.Name = "Multiplier"
		board.Size = UDim2.fromScale(7, 3.5)
		board.StudsOffsetWorldSpace = Vector3.new(0, Config.Size * 0.9 + 2, 0)
		board.AlwaysOnTop = false
		board.LightInfluence = 0
		board.MaxDistance = 600
		label(board, "x" .. tier.Multiplier, tier.Color, 3)
		board.Adornee = core
		board.Parent = core
		model.Parent = folder
		return model, core, base
	end

	-- "+6" rising from where a gem was taken.
	local function popup(at: Vector3, value: number, color: Color3)
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.CFrame = CFrame.new(at)
		local board = Instance.new("BillboardGui")
		board.Size = UDim2.fromScale(8, 4)
		board.LightInfluence = 0
		board.AlwaysOnTop = true
		board.Parent = anchor
		local t = label(board, "+" .. value, color, 3)
		anchor.Parent = folder
		TweenService:Create(anchor, TweenInfo.new(0.8), { CFrame = CFrame.new(at + Vector3.new(0, 10, 0)) }):Play()
		TweenService:Create(t, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		task.delay(0.85, function()
			anchor:Destroy()
		end)
	end

	Remotes.GemEvent.OnClientEvent:Connect(function(msg: any)
		if msg.Type == "Gem" then
			local tier = Config.Tiers[msg.Tier] or Config.Tiers[1]
			local model, core, base = gemModel(msg.At, tier)
			drawn[msg.Id] = { model = model, core = core, base = base, born = os.clock() }
		elseif msg.Type == "Take" then
			local gem = drawn[msg.Id]
			if gem then
				drawn[msg.Id] = nil
				local at = gem.base.Position
				popup(at, msg.Value or 1, gem.core.Color)
				for _, part in gem.model:GetChildren() do
					if part:IsA("BasePart") then
						TweenService:Create(part, TweenInfo.new(0.2), { Size = part.Size * 2, Transparency = 1 }):Play()
					end
				end
				local board = gem.core:FindFirstChild("Multiplier")
				if board then
					board:Destroy()
				end
				task.delay(0.22, function()
					gem.model:Destroy()
				end)
			end
			total += msg.Value or 1
			count.Text = tostring(total)
			scale.Scale = 1.3
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		elseif msg.Type == "Clear" then
			clear()
		end
	end)

	-- Spin and bob; drop gems the plane has long passed (the server forgets them too).
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for id, gem in drawn do
			if t - gem.born > LIFETIME then
				gem.model:Destroy()
				drawn[id] = nil
				continue
			end
			local spin = CFrame.Angles(0, t * 2, 0)
			local bob = Vector3.new(0, math.sin(t * 2.5 + id) * 1.2, 0)
			local cf = CFrame.new(gem.base.Position + bob) * spin * (gem.base - gem.base.Position)
			for _, part in gem.model:GetChildren() do
				if part:IsA("BasePart") then
					part.CFrame = cf
				end
			end
		end
	end)

	-- The counter shows while flying and resets for each run.
	local function flying()
		local on = player:GetAttribute("Flying") == true
		if on and not hud.Enabled then
			total = 0
			count.Text = "0"
		end
		hud.Enabled = on
		if not on then
			clear()
		end
	end
	player:GetAttributeChangedSignal("Flying"):Connect(flying)
	flying()
end

return GemsClient
