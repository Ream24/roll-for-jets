--!strict
-- Client entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

print("[Roll for Jets] client started")
