--!strict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

require(script.Parent:WaitForChild("Flight")).start()
require(script.Parent:WaitForChild("AdminPanel")).start()
require(script.Parent:WaitForChild("Biomes")).start()
require(script.Parent:WaitForChild("WorldScenery")).start()
require(script.Parent:WaitForChild("WorldMotion")).start()
require(script.Parent:WaitForChild("Lava")).start()
require(script.Parent:WaitForChild("VFX")).start()
require(script.Parent:WaitForChild("Hangar")).start()
require(script.Parent:WaitForChild("Targeting")).start()
require(script.Parent:WaitForChild("Enemies")).start()
require(script.Parent:WaitForChild("Gems")).start()
require(script.Parent:WaitForChild("Launch")).start()
require(script.Parent:WaitForChild("UI"):WaitForChild("Roll")).start()
require(script.Parent:WaitForChild("UI"):WaitForChild("Upgrades")).start()
require(script.Parent:WaitForChild("UI"):WaitForChild("Inventory")).start()
require(script.Parent:WaitForChild("UI"):WaitForChild("Index")).start()
require(script.Parent:WaitForChild("UI"):WaitForChild("Settings")).start()

print("[Roll for Jets] client started")
