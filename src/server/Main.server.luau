--!strict
-- Server entry point. Requiring Remotes here makes the server create them first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

print("[Roll for Jets] server started")
