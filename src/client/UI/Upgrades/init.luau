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
local shown: ((boolean) -> ())? = nil

function Upgrades.start()
	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local roll = parent:WaitForChild("RollUI") :: ScreenGui
	local ui = View.create(parent, roll:WaitForChild("Dock") :: Frame, function(id: string)
		if roll.Enabled then
			Remotes.RequestUpgrade:FireServer(id)
		end
	end)

	shown = ui.show
	-- Phase 2: the upgrade bench in your hangar opens this panel, so the dock launcher hides
	-- for players who have a hangar.
	local launcher = ui.gui:FindFirstChild("Upgrades") -- the dock button (direct child)
	local player = Players.LocalPlayer
	local function launcherVisible()
		if launcher and launcher:IsA("GuiObject") then
			local hangar = player:GetAttribute("Hangar")
			launcher.Visible = not (type(hangar) == "number" and hangar > 0)
		end
	end
	player:GetAttributeChangedSignal("Hangar"):Connect(launcherVisible)
	launcherVisible()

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

-- Opens the upgrades panel (the hangar's upgrade bench calls this).
function Upgrades.open()
	if shown then
		shown(true)
	end
end

return Upgrades
