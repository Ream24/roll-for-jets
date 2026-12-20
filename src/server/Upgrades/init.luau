--!strict
-- The skill tree's server side (task 52; replaces the three coin upgrades, whose levels live on as
-- tree nodes). RequestUpgrade buys one level of a node: the server checks it is unlocked and not
-- maxed and charges gems or a sapphire (shared/Skills). Other systems read bonuses through
-- Upgrades.multiplier(player, effect), with effect names from Config/SkillTree.Effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skills = require(Shared:WaitForChild("Skills"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Data = require(script.Parent.Data)

local Upgrades = {}
local MAX_PER_SECOND = 10

-- 1 + the summed bonus of the player's nodes with this effect.
function Upgrades.multiplier(player: Player, effect: string): number
	local profile = Data.get(player)
	return if profile then Skills.multiplier(profile.Upgrades, effect) else 1
end

local function buy(player: Player, id: string)
	local profile = Data.get(player)
	if not profile or not Skills.unlocked(profile.Upgrades, id) then
		return
	end
	local price, currency = Skills.cost(profile.Upgrades, id)
	if price then
		Data.buySkill(player, id, currency, price, Skills.level(profile.Upgrades, id) + 1)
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
		-- Studio tests: (player, "Gems" | "Sapphires", amount).
		local currency = Instance.new("BindableEvent")
		currency.Name = "DevCurrency"
		currency.Event:Connect(function(player: Player, kind: string, amount: number)
			Data.addCurrency(player, kind, amount)
		end)
		currency.Parent = game:GetService("ServerStorage")
	end
end

return Upgrades
