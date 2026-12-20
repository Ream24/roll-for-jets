--!strict
-- The Index's server side (task 51): plane reward claims. Data checks the plane is complete and
-- unclaimed, pays the coins and saves the claim; the luck bonus is read by Roll on every roll.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Index = {}

local last: { [Player]: number } = {}

function Index.start()
	local Data = require(script.Parent:WaitForChild("Data")) :: any
	Remotes.ClaimPlane.OnServerEvent:Connect(function(player: Player, rarityId: unknown)
		local now = os.clock()
		if now - (last[player] or 0) < 0.3 or type(rarityId) ~= "string" then
			return
		end
		last[player] = now
		local reward = Data.claimPlane(player, rarityId)
		if reward then
			Remotes.ClaimPlane:FireClient(player, rarityId, reward)
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return Index
