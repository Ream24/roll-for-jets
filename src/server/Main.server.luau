--!strict
-- Server entry point. Requiring Remotes here makes the server create them first.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

require(script.Parent:WaitForChild("Admin")).start()
require(script.Parent:WaitForChild("Roll")).start()
require(script.Parent:WaitForChild("Run")).start()

print("[Roll for Jets] server started")
