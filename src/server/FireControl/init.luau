--!strict
-- Who may shoot right now (task 77). Auto fire (the default): always. Manual fire: only while the
-- player holds the trigger. Either way weapons only fire at locked enemies (Supports/Combat).
-- The choice is saved with the player (Data) and shows as the "ManualFire" attribute.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Data = require(script.Parent:WaitForChild("Data"))

local FireControl = {}

local held: { [Player]: boolean } = {}

function FireControl.mayFire(player: Player): boolean
	return player:GetAttribute("ManualFire") ~= true or held[player] == true
end

function FireControl.start()
	Remotes.SetManualFire.OnServerEvent:Connect(function(player: Player, on: unknown)
		if type(on) == "boolean" then
			Data.setManualFire(player, on)
		end
	end)
	Remotes.SetTrigger.OnServerEvent:Connect(function(player: Player, down: unknown)
		held[player] = if down == true and player.Parent == Players then true else nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		held[player] = nil
	end)
end

return FireControl
