--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Game = require(Config:WaitForChild("Game"))
local Items = require(Shared:WaitForChild("Items"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ProfileUpdated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)
local Reveal = require(script.Reveal)

local player = Players.LocalPlayer
local Roll = {}

function Roll.start()
	local cooldown = Game.Roll.CooldownSeconds
	local ui = View.create(player:WaitForChild("PlayerGui"))
	-- Phase 2: rolling happens at the levers in your hangar; the dock keeps the wallet and Inventory.
	-- Players without a hangar (Hangar = 0: more players than hangars) keep the Roll button.
	local function dockButtons()
		local hangar = player:GetAttribute("Hangar")
		local show = require(Config:WaitForChild("Hangars")).DockRollButtons or hangar == 0
		ui.roll.button.Visible = show
	end
	player:GetAttributeChangedSignal("Hangar"):Connect(dockButtons)
	dockButtons()

	-- Play launches your run (it replaced the Fly prompt in the hangar doorway). AUTO turns the
	-- hangar lever's auto roll on and off. Both hide while you fly; AUTO also needs a hangar.
	local autoOn = false
	local function playButtons()
		local flying = player:GetAttribute("Flying") == true
		local hangar = player:GetAttribute("Hangar")
		ui.play.Visible = not flying
		ui.auto.button.Visible = not flying and type(hangar) == "number" and hangar > 0
		ui.fast.button.Visible = ui.auto.button.Visible
	end
	player:GetAttributeChangedSignal("Flying"):Connect(playButtons)
	player:GetAttributeChangedSignal("Hangar"):Connect(playButtons)
	playButtons()
	ui.play.Activated:Connect(function()
		Remotes.RequestPlay:FireServer()
	end)
	-- Auto roll pulls the lever you used last (task 69); the button says which.
	local function autoLabel()
		ui.auto.set(autoOn)
		local state = ui.auto.button:FindFirstChild("State")
		if autoOn and state and state:IsA("TextLabel") then
			state.Text = if player:GetAttribute("AutoLever") == "Supports" then "ON · SUPPORTS" else "ON · PARTS"
		end
	end
	player:GetAttributeChangedSignal("AutoLever"):Connect(autoLabel)
	ui.auto.button.Activated:Connect(function()
		autoOn = not autoOn
		autoLabel()
		Remotes.SetAutoRoll:FireServer(autoOn)
	end)
	-- FAST SPIN (task 57): the roll show plays faster. The server keeps the flag on you.
	local fastOn = false
	ui.fast.button.Activated:Connect(function()
		fastOn = not fastOn
		ui.fast.set(fastOn)
		Remotes.SetFastSpin:FireServer(fastOn)
	end)
	local coins = 0
	local readyAt = 0
	-- One reveal per lever (task 69): pulling both levers plays both shows side by side.
	local reveals: { [string]: Frame } = {}
	local seatConnection: RBXScriptConnection? = nil

	local function refresh()
		local ready = os.clock() >= readyAt
		ui.roll.refresh(true, ready)
	end
	local function clear()
		for lever, frame in reveals do
			frame:Destroy()
			reveals[lever] = nil
		end
	end

	-- Re-check both controls at activation, including simultaneous touch and gamepad input.
	local function request()
		local now = os.clock()
		if not ui.gui.Enabled or now < readyAt then
			return
		end
		readyAt = now + cooldown
		refresh()
		ui.roll.cooldown(cooldown)
		Remotes.RequestRoll:FireServer()
		-- The server silently rejects requests made before data has loaded.
		local deadline = readyAt
		task.delay(cooldown, function()
			while os.clock() < deadline do
				task.wait()
			end
			refresh()
		end)
	end

	ui.roll.button.Activated:Connect(request)
	ProfileUpdated.OnClientEvent:Connect(function(profile)
		coins = profile.Coins
		ui.balance.Text = ("%d coins"):format(coins)
		refresh()
	end)
	Remotes.RollResult.OnClientEvent:Connect(function(result)
		local item = Items.get(result.ItemId)
		if not ui.gui.Enabled or not item or not item.Rollable then
			return
		end
		local old = reveals[item.Lever]
		if old then
			old:Destroy()
		end
		reveals[item.Lever] = Reveal.play(ui.gui, item.Id, result.Equipped, result.Kind, item.Lever)
	end)

	-- Someone landed Mythic or better: a banner at the top and a line in chat. (Your own roll's
	-- cinematic already said it, so yours only goes to chat.)
	local Rarities = require(Config:WaitForChild("Rarities"))
	Remotes.RollShout.OnClientEvent:Connect(function(msg: any)
		local part = type(msg) == "table" and Items.get(msg.ItemId)
		local tier = part and part.RarityId and Rarities.ById[part.RarityId]
		if not part or not tier or type(msg.Name) ~= "string" then
			return
		end
		local text = ("%s rolled %s %s %s!"):format(
			msg.Name,
			if string.find("AEIOU", string.sub(tier.Name, 1, 1), 1, true) then "an" else "a",
			string.upper(tier.Name),
			part.Name
		)
		local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			local hex = tier.Color:ToHex()
			pcall(function()
				general:DisplaySystemMessage(('<font color="#%s">%s</font>'):format(hex, text))
			end)
		end
		if msg.UserId == player.UserId then
			return
		end
		local banner = Instance.new("TextLabel")
		banner.Name = "RollShout"
		banner.AnchorPoint = Vector2.new(0.5, 0)
		banner.Position = UDim2.new(0.5, 0, 0, -60)
		banner.Size = UDim2.new(0.6, 0, 0, 46)
		banner.BackgroundColor3 = Color3.fromHex("#09162B")
		banner.BackgroundTransparency = 0.1
		banner.Font = Enum.Font.FredokaOne
		banner.TextScaled = true
		banner.TextColor3 = tier.Color:Lerp(Color3.new(1, 1, 1), 0.3)
		banner.Text = text .. "  (" .. part.TypeName .. ")"
		banner.ZIndex = 30
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = banner
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = tier.Color
		stroke.Thickness = 3
		stroke.Parent = banner
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 6)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = banner
		banner.Parent = ui.gui
		local TweenService = game:GetService("TweenService")
		TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 70) })
			:Play()
		task.delay(5, function()
			local out = TweenService:Create(banner, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -60) })
			out:Play()
			out.Completed:Wait()
			banner:Destroy()
		end)
	end)

	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		if character ~= player.Character then
			return
		end
		if seatConnection then
			seatConnection:Disconnect()
		end
		local function seated()
			local seat = humanoid.SeatPart
			ui.gui.Enabled = not (seat and seat:IsA("VehicleSeat") and seat.Name == "PilotSeat")
			if not ui.gui.Enabled then
				clear()
			end
		end
		seatConnection = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(seated)
		seated()
	end
	refresh()
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
end

return Roll
