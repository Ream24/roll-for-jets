--!strict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

require(script.Parent:WaitForChild("Flight")).start()
require(script.Parent:WaitForChild("AdminPanel")).start()

print("[Roll for Jets] client started")
