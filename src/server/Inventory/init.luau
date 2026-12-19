--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local Data = require(script.Parent.Data)

local Inventory = {}
local MAX_PER_SECOND = 10

function Inventory.start()
	local requests: { [Player]: { number } } = {}
	local synced: { [Player]: boolean } = {}

	-- Earlier UI listeners can consume the queued join snapshot. Allow one read
	-- of the caller's own profile after startup, with no client-supplied data.
	updated.OnServerEvent:Connect(function(player: Player)
		if synced[player] then
			return
		end
		synced[player] = true
		local profile = Data.get(player)
		if profile then
			updated:FireClient(player, profile)
		end -- Otherwise Data will publish when the load finishes.
	end)

	Remotes.RequestEquip.OnServerEvent:Connect(function(player: Player, partId: unknown)
		if type(partId) ~= "string" then
			return
		end
		local recent = requests[player] or {}
		local now = os.clock()
		if #recent >= MAX_PER_SECOND then
			if now - recent[1] < 1 then
				return
			end
			table.remove(recent, 1)
		end
		table.insert(recent, now)
		requests[player] = recent
		Data.equip(player, partId)
	end)

	Players.PlayerRemoving:Connect(function(player)
		requests[player] = nil
		synced[player] = nil
	end)
end

return Inventory
