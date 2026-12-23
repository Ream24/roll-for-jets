--!strict
-- Your roll's timeline (tasks 31 and 42, timings in Config/RollShow). The roll itself plays on your
-- hangar's pad in the world (client Hangar/RollShow: shadows of parts, then the real part rises
-- with a label), so nothing covers the screen while it spins. This drives your side of it: the
-- lever, the pad charge on a tease, the land, and from Mythic up the cinematic. A tap (after
-- SkipAfter) skips the current step. A small toast at the top says "Equipped!", and shows the
-- whole result for a player rolling without a pad (no hangar free). Removing the returned frame
-- stops everything.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Show = require(Config:WaitForChild("RollShow"))
local View = require(script.Parent.View)
local Cinematic = require(script.Parent.Cinematic)
local Client = script:FindFirstAncestor("Client") :: Instance
local RollShow = require(Client:WaitForChild("Hangar"):WaitForChild("RollShow"))

local white = Color3.fromHex("#F7FAFF")
local panel = Color3.fromHex("#09162B")
local center = UDim2.fromScale(0.5, 0.5)

-- A slim line at the top of the screen that slides in and out.
local function toast(root: Frame, text: string, color: Color3, seconds: number)
	local t = View.label(root, "Toast", text, 0, 26, color)
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, -50)
	t.Size = UDim2.new(0.5, 0, 0, 40)
	t.Font = Enum.Font.FredokaOne
	t.BackgroundColor3 = panel
	t.BackgroundTransparency = 0.15
	View.round(t, 12)
	View.stroke(t, color, 2)
	TweenService:Create(t, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 64) }):Play()
	task.delay(seconds, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -50) }):Play()
		end
	end)
end

local Reveal = {}

function Reveal.play(gui: ScreenGui, itemId: string, equipped: boolean, kind: string?, lever: string?): Frame
	local part = Items.get(itemId) :: Items.Item
	local tier = Rarities.ById[part.RarityId :: string]
	local cinematic = Show.is(tier.Id, Show.CinematicFrom)
	-- Fast spin (task 57): the server times the pad the same way, from the same attribute.
	local fast = Players.LocalPlayer:GetAttribute("FastSpin") == true
	local pace = Show.pace(fast)
	local still = GuiService.ReducedMotionEnabled
	local root = View.frame(gui, "Reveal", UDim2.fromScale(1, 1), center, nil)
	root.ZIndex = 0

	-- Taps skip the current step.
	local started = os.clock()
	local skip = false
	local cine: Frame? = nil
	local input = UserInputService.InputBegan:Connect(function(io: InputObject, processed: boolean)
		local tap = io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
			or io.KeyCode == Enum.KeyCode.ButtonA
		if processed or not tap or os.clock() - started < Show.SkipAfter then
			return
		end
		skip = true
		if cine then
			cine:Destroy()
			cine = nil
		end
	end)
	root.Destroying:Connect(function()
		input:Disconnect()
		if cine then
			cine:Destroy()
		end
		RollShow.stop()
	end)
	-- Waits up to `seconds`, ending early on a skip (and using it up).
	local function hold(seconds: number)
		local t0 = os.clock()
		while root.Parent and not skip and os.clock() - t0 < seconds do
			task.wait()
		end
		skip = false
	end

	RollShow.pull(kind)
	task.spawn(function()
		-- Lever, then the reel on the pad (RollShow.start plays it from the server's RevealAt).
		local tease = if Show.is(tier.Id, Show.TeaseFrom) then Show.Reel.Tease * pace else 0
		local reel = Show.reelSeconds(tier.Id, fast)
		if not still then
			hold(Show.Lever.Seconds + reel - tease)
			if tease > 0 and root.Parent then
				RollShow.charge(tier.Id, tease, lever)
				hold(tease)
			end
		end
		if not root.Parent then
			return
		end
		-- Land: your part rises now, even if you skipped ahead of the server's timer.
		RollShow.land(tier.Id, lever)
		if equipped then
			toast(root, ("Equipped!  %s"):format(part.Name), tier.Color:Lerp(white, 0.3), 2.5)
		end
		if not RollShow.hasPad(lever) then
			toast(root, ("%s  %s  •  %s"):format(string.upper(tier.Name), part.Name, part.TypeName), tier.Color, 3)
		end
		-- Cinematic (Mythic and up).
		if cinematic and not still then
			local seconds = Show.cinematicSeconds(tier.Id, fast)
			cine = Cinematic.play(gui, tier.Id, part.Name, part.TypeName, seconds)
			RollShow.cinematic(tier.Id, seconds, lever)
			hold(seconds)
			if cine then
				cine:Destroy()
				cine = nil
			end
			RollShow.stop()
		end
		hold((if cinematic then Show.Hold.Cinematic else Show.Hold.Normal) * pace)
		if root.Parent then
			root:Destroy()
		end
	end)
	return root
end

return Reveal
