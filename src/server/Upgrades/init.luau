--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Data = require(script.Parent.Data)

local Upgrades = {}
local MAX_PER_SECOND = 10

function Upgrades.multiplier(player: Player, id: string): number
	local profile = Data.get(player)
	return Config.multiplier(id, if profile then profile.Upgrades[id] or 0 else 0)
end

local function buy(player: Player, id: string)
	local profile = Data.get(player)
	if not profile or not Config.ById[id] then
		return
	end
	local level = profile.Upgrades[id] or 0
	local price = Config.price(id, level)
	if price and Data.spendCoins(player, price) then
		Data.setUpgradeLevel(player, id, level + 1)
	end
end

function Upgrades.start()
	local requests: { [Player]: { number } } = {}
	Remotes.RequestUpgrade.OnServerEvent:Connect(function(player: Player, id: unknown)
		if type(id) ~= "string" then
			return
		end
		local now = os.clock()
		local recent = requests[player] or {}
		if #recent >= MAX_PER_SECOND then
			if now - recent[1] < 1 then
				return
			end
			table.remove(recent, 1)
		end
		table.insert(recent, now)
		requests[player] = recent
		buy(player, id)
	end)
	Players.PlayerRemoving:Connect(function(player)
		requests[player] = nil
	end)

	if RunService:IsStudio() then
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevCoins"
		hook.Event:Connect(function(player: Player, amount: number)
			Data.addCoins(player, amount)
		end)
		hook.Parent = game:GetService("ServerStorage")
	end
end

return Upgrades
