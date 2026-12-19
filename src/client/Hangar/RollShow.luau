--!strict
-- The 3D half of the roll show (task 31, timings in Config/RollShow). UI/Roll/Reveal drives it:
-- pull() when the result arrives, charge() during the tease, land() when the reel stops,
-- cinematic() for Mythic and up, stop() when the show ends or is skipped.
-- It also raises every rolled part out of its pad (tag "Levitate"; the server hides the part under
-- the pad until RevealAt, and your own land() can bring yours up early when you skip).
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Show = require(Config:WaitForChild("RollShow"))
local H = require(Config:WaitForChild("Hangars"))
local VFX = require((script:FindFirstAncestor("Client") :: Instance):WaitForChild("VFX"))

local player = Players.LocalPlayer
local RollShow = {}

local landedAt = -math.huge -- server time of your latest land (a skip lands early)
local temp: { Instance } = {} -- parts and tweens of the current show, cleared by stop()
local cameraHeld = false

local function station(): Model?
	local root = workspace:FindFirstChild("Hangars")
	if not root then
		return nil
	end
	for _, h in root:GetDescendants() do
		if h:IsA("Model") and h:GetAttribute("OwnerUserId") == player.UserId then
			return h:FindFirstChild("RollStation", true) :: Model?
		end
	end
	return nil
end

local function padTop(): Vector3?
	local s = station()
	local pad = s and s:FindFirstChild("Pad") :: BasePart?
	return pad and pad.Position + Vector3.new(0, 0.6, 0)
end

local function effectPart(name: string, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Parent = workspace
	table.insert(temp, p)
	return p
end

local function tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

-- Lever pull: sparks off the knob (gold coins for the Lucky lever) and a small camera dip.
function RollShow.pull(lucky: boolean)
	local s = station()
	local lever = s and s:FindFirstChild(if lucky then "LuckyLever" else "RollLever")
	local knob = lever and lever:FindFirstChild("Knob", true) :: BasePart?
	if knob then
		task.delay(Show.Lever.Seconds * 0.45, function()
			VFX.burst(if lucky then "CoinBurst" else "HitSpark", knob.Position, if lucky then 0.6 else 1.6)
		end)
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and not GuiService.ReducedMotionEnabled then
		local kick = Vector3.new(0, -Show.Lever.CameraKick, 0)
		TweenService:Create(humanoid, TweenInfo.new(0.08), { CameraOffset = kick }):Play()
		task.delay(0.08, function()
			TweenService:Create(
				humanoid,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ CameraOffset = Vector3.zero }
			):Play()
		end)
	end
end

-- The tease: rings of the rarity's colour rise off the pad, faster and faster, for `seconds`.
function RollShow.charge(rarityId: string, seconds: number)
	local at = padTop()
	if not at then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local r = H.RollPad.Radius
	task.spawn(function()
		local t0 = os.clock()
		local gap = 0.35
		while os.clock() - t0 < seconds do
			local ring = effectPart("PadCharge", color)
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.15, r * 2, r * 2)
			ring.Transparency = 0.2
			ring.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
			tween(ring, 0.7, {
				CFrame = CFrame.new(at + Vector3.new(0, H.RollPad.FloatHeight, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				Size = Vector3.new(0.05, r * 0.8, r * 0.8),
				Transparency = 1,
			})
			task.delay(0.75, function()
				ring:Destroy()
			end)
			task.wait(gap)
			gap = math.max(0.08, gap * 0.8)
		end
	end)
end

-- The reel stopped: bring your part up now (also when you skipped) and burst at the pad.
function RollShow.land(rarityId: string)
	landedAt = workspace:GetServerTimeNow()
	local at = padTop()
	if at then
		VFX.burst("CoinBurst", at + Vector3.new(0, 2, 0), 1.5)
		if Show.is(rarityId, Show.FlashFrom) then
			VFX.burst("Explosion", at + Vector3.new(0, H.RollPad.FloatHeight, 0), 0.6)
		end
	end
end

-- Mythic and up: the camera pulls in on the pad and a beam of the rarity's colour comes down.
function RollShow.cinematic(rarityId: string, seconds: number)
	local at = padTop()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not at or not root then
		return
	end
	local color = Rarities.ById[rarityId].Color
	local c = Show.Cinematic
	local beam = effectPart("RollBeam", color)
	beam.Shape = Enum.PartType.Cylinder
	beam.Transparency = 0.25
	beam.Size = Vector3.new(60, 0.2, 0.2)
	beam.CFrame = CFrame.new(at + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	tween(beam, 0.5, { Size = Vector3.new(60, 5, 5) }, Enum.EasingStyle.Back)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 30
	light.Brightness = 4
	light.Parent = beam
	task.delay(seconds - 0.4, function()
		if beam.Parent then
			tween(beam, 0.4, { Size = Vector3.new(60, 0.2, 0.2), Transparency = 1 })
		end
	end)

	local camera = workspace.CurrentCamera
	if GuiService.ReducedMotionEnabled or (root.Position - at).Magnitude > c.MaxCameraRange then
		return
	end
	local focus = at + Vector3.new(0, H.RollPad.FloatHeight, 0)
	local side = (root.Position - at) * Vector3.new(1, 0, 1)
	side = if side.Magnitude > 0.1 then side.Unit else Vector3.new(0, 0, 1)
	local eye = at + side * c.CameraDistance + Vector3.new(0, c.CameraHeight, 0)
	cameraHeld = true
	camera.CameraType = Enum.CameraType.Scriptable
	tween(camera, 0.9, { CFrame = CFrame.lookAt(eye, focus) }, Enum.EasingStyle.Sine)
	-- A slow orbit while the part rises.
	task.spawn(function()
		local t0 = os.clock()
		while cameraHeld and os.clock() - t0 < seconds do
			if os.clock() - t0 > 0.9 then
				local a = (os.clock() - t0 - 0.9) * 0.25
				local spun = CFrame.Angles(0, a, 0):VectorToWorldSpace(side)
				camera.CFrame = CFrame.lookAt(at + spun * c.CameraDistance + Vector3.new(0, c.CameraHeight, 0), focus)
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

-- End of the show or a skip: give the camera back and clear the show's parts.
function RollShow.stop()
	if cameraHeld then
		cameraHeld = false
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	for _, item in temp do
		item:Destroy()
	end
	table.clear(temp)
end

-- Rolled parts over every pad: hidden under it until they land, then they rise and turn.
function RollShow.start()
	local start = os.clock()
	RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local now = workspace:GetServerTimeNow()
		for _, model in CollectionService:GetTagged("Levitate") do
			if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
				continue
			end
			local base = model:GetAttribute("BaseCFrame")
			if typeof(base) ~= "CFrame" then
				continue
			end
			local revealAt = model:GetAttribute("RevealAt")
			local shownAt = model:GetAttribute("ShownAt")
			local at = if type(revealAt) == "number" then revealAt else 0
			if
				model:GetAttribute("Roller") == player.UserId
				and type(shownAt) == "number"
				and landedAt >= shownAt
				and landedAt < at
			then
				at = landedAt -- you landed (or skipped) before the server's timer
			end
			if now < at then
				model:PivotTo(base - Vector3.new(0, 40, 0))
				continue
			end
			local rarityId = model:GetAttribute("RarityId")
			local cinematic = type(rarityId) == "string" and Show.is(rarityId, Show.CinematicFrom)
			local rise = if cinematic then Show.Rise.Cinematic else Show.Rise.Normal
			local k = math.clamp((now - at) / rise, 0, 1)
			local eased = 1 - (1 - k) ^ 3
			local lift = -H.RollPad.FloatHeight * (1 - eased) + math.sin(t * 2) * 0.6 * eased
			local spin = t * 1.2 + (1 - eased) * 6
			model:PivotTo(base * CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, 0))
		end
	end)
end

return RollShow
