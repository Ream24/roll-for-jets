--!strict
-- Server entry point. Requiring Remotes here makes the server create them first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

require(script.Parent:WaitForChild("Admin")).start()
require(script.Parent:WaitForChild("Roll")).start()
require(script.Parent:WaitForChild("Inventory")).start()
require(script.Parent:WaitForChild("Upgrades")).start()
task.spawn(function()
	require(script.Parent:WaitForChild("Plane")).start()
	-- The hangars show planes and parts, so they wait for the plane meshes.
	require(script.Parent:WaitForChild("Hangars")).start()
end)
task.spawn(function()
	require(script.Parent:WaitForChild("Enemies")).start()
end)
require(script.Parent:WaitForChild("Track")).start()
require(script.Parent:WaitForChild("Run")).start()
require(script.Parent:WaitForChild("Leaderboard")).start()

print("[Roll for Jets] server started")
