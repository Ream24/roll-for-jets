--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local updated = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ProfileUpdated") :: RemoteEvent
local View = require(script.View)

type Snapshot = { Coins: number, Upgrades: { [string]: number } }
local Upgrades = {}

function Upgrades.start()
	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local roll = parent:WaitForChild("RollUI") :: ScreenGui
	local ui = View.create(parent, roll:WaitForChild("Dock") :: Frame, function(id: string)
		if roll.Enabled then
			Remotes.RequestUpgrade:FireServer(id)
		end
	end)

	local function render(snapshot: Snapshot?)
		local coins = if snapshot then snapshot.Coins else 0
		ui.balance.Text = if snapshot then ("%d coins"):format(coins) else "Loading…"
		for _, upgrade in Config.List do
			local level = if snapshot then snapshot.Upgrades[upgrade.Id] or 0 else 0
			ui.rows[upgrade.Id](math.min(level, upgrade.MaxLevel), coins)
		end
	end
	-- Subscribe before Inventory starts and requests the shared join snapshot.
	render(nil)
	updated.OnClientEvent:Connect(render)

	local function followFlight()
		ui.gui.Enabled = roll.Enabled
		if not roll.Enabled then
			ui.show(false)
		end
	end
	roll:GetPropertyChangedSignal("Enabled"):Connect(followFlight)
	followFlight()
end

return Upgrades
