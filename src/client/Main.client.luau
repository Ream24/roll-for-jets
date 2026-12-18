--!strict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

require(script.Parent:WaitForChild("Flight")).start()

print("[Roll for Jets] client started")
