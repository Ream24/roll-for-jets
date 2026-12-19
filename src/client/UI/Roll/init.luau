--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Game = require(Config:WaitForChild("Game"))
local Parts = require(Config:WaitForChild("Parts"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ProfileUpdated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)
local Reveal = require(script.Reveal)

local player = Players.LocalPlayer
local Roll = {}

function Roll.start()
	local cost = Game.Roll.LuckyRollCost
	local cooldown = Game.Roll.CooldownSeconds
	local ui = View.create(player:WaitForChild("PlayerGui"), cost)
	-- Phase 2: rolling happens at the levers in your hangar; the dock keeps the wallet and Inventory.
	-- Players without a hangar (Hangar = 0: more players than hangars) keep the buttons.
	local function dockButtons()
		local hangar = player:GetAttribute("Hangar")
		local show = require(Config:WaitForChild("Hangars")).DockRollButtons or hangar == 0
		ui.roll.button.Visible = show
		ui.lucky.button.Visible = show
	end
	player:GetAttributeChangedSignal("Hangar"):Connect(dockButtons)
	dockButtons()
	local coins = 0
	local readyAt = 0
	local reveal: Frame? = nil
	local seatConnection: RBXScriptConnection? = nil

	local function refresh()
		local ready = os.clock() >= readyAt
		ui.roll.refresh(true, ready)
		ui.lucky.refresh(coins >= cost, ready)
	end
	local function clear()
		if reveal then
			reveal:Destroy()
			reveal = nil
		end
	end

	-- Re-check both controls at activation, including simultaneous touch and gamepad input.
	local function request(lucky: boolean)
		local now = os.clock()
		if not ui.gui.Enabled or now < readyAt or (lucky and coins < cost) then
			return
		end
		readyAt = now + cooldown
		refresh()
		ui.roll.cooldown(cooldown)
		ui.lucky.cooldown(cooldown)
		Remotes.RequestRoll:FireServer(lucky)
		-- The server silently rejects requests made before data has loaded.
		local deadline = readyAt
		task.delay(cooldown, function()
			while os.clock() < deadline do
				task.wait()
			end
			refresh()
		end)
	end

	ui.roll.button.Activated:Connect(function()
		request(false)
	end)
	ui.lucky.button.Activated:Connect(function()
		request(true)
	end)
	ProfileUpdated.OnClientEvent:Connect(function(profile)
		coins = profile.Coins
		ui.balance.Text = ("%d coins"):format(coins)
		refresh()
	end)
	Remotes.RollResult.OnClientEvent:Connect(function(result)
		local part = Parts.ById[result.PartId]
		if not ui.gui.Enabled or not part or not part.Rollable then
			return
		end
		clear()
		reveal = Reveal.play(ui.gui, ui.dock, part.Id, result.Equipped, result.Lucky)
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
