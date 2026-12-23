--!strict
-- Puts the landing gear's pieces (assets/models/landing-gear) in ReplicatedStorage.LaunchGearKit, so
-- client/Launch/Gear can build every plane's wheels for the takeoff.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Models"))
local Assets = require(script.Parent:WaitForChild("Assets"))

local LaunchGear = {}

function LaunchGear.start()
	local loaded, why = Assets.load(Models.LandingGear)
	if not loaded then
		warn("[LaunchGear] no landing gear:", why)
		return
	end
	local kit = Instance.new("Folder")
	kit.Name = "LaunchGearKit"
	for _, d in loaded:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Parent = kit
		end
	end
	loaded:Destroy()
	kit.Parent = ReplicatedStorage
end

return LaunchGear
