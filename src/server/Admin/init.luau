--!strict
-- Admin tools (server side). Every action is checked here: the client panel only asks.
-- Flags live per player for this server session; nothing is saved.
--
-- Flags:
--   InfiniteFuel: fuel doesn't drain during runs. Such runs still pay coins but never set a
--   best distance, so testing can't spoil the leaderboard.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Admins = require(Shared:WaitForChild("Config"):WaitForChild("Admins"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Admin = {}

local FLAGS = { InfiniteFuel = true } -- known flag names
local flags: { [Player]: { [string]: boolean } } = {}

function Admin.isAdmin(player: Player): boolean
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	return table.find(Admins.UserIds, player.UserId) ~= nil
end

function Admin.flag(player: Player, name: string): boolean
	local f = flags[player]
	return f ~= nil and f[name] == true
end

local function sendState(player: Player)
	Remotes.AdminState:FireClient(player, flags[player] or {})
end

function Admin.start()
	local function joined(player: Player)
		if Admin.isAdmin(player) then
			flags[player] = {}
			sendState(player)
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, p in Players:GetPlayers() do
		joined(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		flags[player] = nil
	end)

	Remotes.AdminAction.OnServerEvent:Connect(function(player: Player, name: unknown, value: unknown)
		if not Admin.isAdmin(player) then
			return
		end
		if name == "Refresh" then
			sendState(player)
			return
		end
		if type(name) ~= "string" or not FLAGS[name] or type(value) ~= "boolean" then
			return
		end
		local f = flags[player] or {}
		flags[player] = f
		f[name] = value
		sendState(player)
	end)
end

return Admin
