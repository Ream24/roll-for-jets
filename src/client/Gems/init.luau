--!strict
-- Gem pickups (task 53), client side: draws the trails the server lays ahead of your plane,
-- spins them, pops the ones the server says you collected, and counts gems on screen while you
-- fly. The server decides every pickup (src/server/Gems); this only shows them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local GemIcon = require(script.Parent:WaitForChild("UI"):WaitForChild("Upgrades"):WaitForChild("View"))

local GemsClient = {}

local NORMAL = Color3.fromHex("#5CD6FF")
local BIG = Color3.fromHex("#B98CFF")

type Drawn = { parts: { [number]: BasePart }, born: number }

function GemsClient.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "GemTrails"
	folder.Parent = workspace
	local trails: { [number]: Drawn } = {}
	local spinning: { [BasePart]: CFrame } = {}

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
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Position = UDim2.fromOffset(42, 0)
	count.Size = UDim2.new(1, -42, 1, 0)
	count.Font = Enum.Font.FredokaOne
	count.TextSize = 30
	count.TextColor3 = Color3.new(1, 1, 1)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Text = "0"
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromHex("#05070D")
	stroke.Parent = count
	count.Parent = row
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local total = 0

	local function clear()
		folder:ClearAllChildren()
		table.clear(trails)
		table.clear(spinning)
	end

	local function gemPart(at: Vector3, big: boolean): BasePart
		local p = Instance.new("Part")
		p.Name = "Gem"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = if big then BIG else NORMAL
		local s = if big then 5 else 3
		p.Size = Vector3.new(s, s, s)
		-- Stand the cube on a corner so it reads as a diamond.
		local base = CFrame.new(at) * CFrame.Angles(math.rad(45), 0, math.rad(35))
		p.CFrame = base
		spinning[p] = base
		p.Parent = folder
		return p
	end

	Remotes.GemEvent.OnClientEvent:Connect(function(msg: any)
		if msg.Type == "Trail" then
			local parts = {}
			for i, at in msg.Points do
				local value = msg.Values[i]
				parts[i] = gemPart(at, value > msg.Values[1])
			end
			trails[msg.Id] = { parts = parts, born = os.clock() }
		elseif msg.Type == "Take" then
			local trail = trails[msg.Id]
			local part = trail and trail.parts[msg.Index]
			if part then
				trail.parts[msg.Index] = nil
				spinning[part] = nil
				TweenService:Create(part, TweenInfo.new(0.18), { Size = part.Size * 2.2, Transparency = 1 }):Play()
				task.delay(0.2, function()
					part:Destroy()
				end)
			end
			total += msg.Value or 1
			count.Text = tostring(total)
			scale.Scale = 1.25
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		elseif msg.Type == "Clear" then
			clear()
		end
	end)

	-- Spin, and drop trails the plane has long passed (the server forgets them too).
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local spin = CFrame.Angles(0, t * 2.5, 0)
		for part, base in spinning do
			part.CFrame = CFrame.new(base.Position) * spin * (base - base.Position)
		end
		for id, trail in trails do
			if t - trail.born > 20 then
				for _, part in trail.parts do
					spinning[part] = nil
					part:Destroy()
				end
				trails[id] = nil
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
