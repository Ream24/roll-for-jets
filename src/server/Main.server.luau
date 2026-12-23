--!strict
-- Server entry point. Requiring Remotes here makes the server create them first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

-- Shift lock on for everyone (Ream): the player's own toggle in the Roblox menu, on PC.
local Players = game:GetService("Players")
game:GetService("StarterPlayer").EnableMouseLockOption = true
local function shiftLock(player: Player)
	player.DevEnableMouseLock = true
end
Players.PlayerAdded:Connect(shiftLock)
for _, p in Players:GetPlayers() do
	shiftLock(p)
end

require(script.Parent:WaitForChild("Admin")).start()
require(script.Parent:WaitForChild("Roll")).start()
require(script.Parent:WaitForChild("Inventory")).start()
require(script.Parent:WaitForChild("Upgrades")).start()
require(script.Parent:WaitForChild("Index")).start()
require(script.Parent:WaitForChild("FireControl")).start()
task.spawn(function()
	-- Support kits first: planes, previews and roll shadows are built from them (task 70).
	require(script.Parent:WaitForChild("Supports")).start()
	require(script.Parent:WaitForChild("Plane")).start()
	-- The hangars show planes and parts, so they wait for the plane meshes.
	require(script.Parent:WaitForChild("Hangars")).start()
end)
task.spawn(function()
	require(script.Parent:WaitForChild("LaunchGear")).start()
end)
task.spawn(function()
	require(script.Parent:WaitForChild("Enemies")).start()
end)
require(script.Parent:WaitForChild("Track")).start()
require(script.Parent:WaitForChild("Run")).start()
require(script.Parent:WaitForChild("Leaderboard")).start()

print("[Roll for Jets] server started")
