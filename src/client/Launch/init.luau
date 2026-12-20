--!strict
-- The launch (task 22), client side: every plane tagged "Taxiing" is moved along the shared launch
-- path (src/shared/Taxi) each frame, from the server's start time, so it speeds down the runway
-- and takes off smoothly for everyone. The server holds the plane anchored
-- and places it at the flight start when the takeoff ends.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Taxi = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Taxi"))

local Launch = {}

function Launch.start()
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		for _, model in CollectionService:GetTagged("Taxiing") do
			if model:IsA("Model") and model.Parent then
				local groundY = model:GetAttribute("TaxiGroundY")
				local start = model:GetAttribute("TaxiStart")
				if type(groundY) == "number" and type(start) == "number" then
					model:PivotTo(Taxi.cframe(groundY, now - start))
				end
			end
		end
	end)
end

return Launch
