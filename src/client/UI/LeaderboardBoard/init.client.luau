--!strict
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local View = require(script:WaitForChild("View"))

local screens: { [Instance]: { render: (View.Snapshot) -> (), unmount: () -> () } } = {}
local snapshot: View.Snapshot = { Mode = "Loading", Top = {}, Pilots = {} }

local function refresh()
	local value = ReplicatedStorage:GetAttribute("HangarBoard")
	if type(value) == "string" then
		snapshot = HttpService:JSONDecode(value)
		for _, screen in screens do
			screen.render(snapshot)
		end
	end
end

local function attach(item: Instance)
	if item.Name == "LeaderboardScreen" and item:IsA("BasePart") and not screens[item] then
		local screen = View.mount(item)
		screens[item] = screen
		screen.render(snapshot)
	end
end

ReplicatedStorage:GetAttributeChangedSignal("HangarBoard"):Connect(refresh)
refresh()
-- Handle existing parts and screens streamed in or built after the client starts.
workspace.DescendantAdded:Connect(attach)
workspace.DescendantRemoving:Connect(function(item)
	local screen = screens[item]
	if screen then
		screens[item] = nil
		screen.unmount()
	end
end)
for _, item in workspace:GetDescendants() do
	attach(item)
end
