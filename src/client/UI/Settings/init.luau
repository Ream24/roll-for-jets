--!strict
-- The Settings window: a button at the top left, under Admin. Gameplay (task 77) is whether your weapons
-- fire by themselves or only while you hold the trigger; Audio (task 83) is the volume of everything.
-- The server saves both.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Client = script:FindFirstAncestor("Client") :: Instance
local Mix = require(Client:WaitForChild("Mix"))
local Audio = require(script:WaitForChild("Audio"))
local Style = require(script:WaitForChild("Style"))

local player = Players.LocalPlayer
local Settings = {}

local MODES = {
	{ Manual = false, Name = "AUTO", Text = "Weapons shoot by themselves as soon as an enemy is locked." },
	{
		Manual = true,
		Name = "MANUAL",
		Text = "Hold F, left click, R2 or the FIRE button to shoot. Weapons still only fire at locked enemies.",
	},
}

local function gameplay(page: Frame)
	Style.label(page, "Weapon fire", 15, Style.white, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(2, 4))
	local detail = Style.label(page, "", 13, Style.muted, UDim2.new(1, -4, 0, 60), UDim2.fromOffset(2, 78))
	local choices: { TextButton } = {}
	local function refresh()
		local manual = player:GetAttribute("ManualFire") == true
		for i, mode in MODES do
			local on = mode.Manual == manual
			choices[i].BackgroundColor3 = if on then Style.cyan else Style.slate
			choices[i].TextColor3 = if on then Style.navy else Style.white
			if on then
				detail.Text = mode.Text
			end
		end
	end
	for i, mode in MODES do
		local b = Style.button(
			page,
			mode.Name,
			mode.Name,
			UDim2.new(0.5, -4, 0, 38),
			UDim2.new((i - 1) * 0.5, (i - 1) * 4, 0, 32)
		)
		choices[i] = b
		b.Activated:Connect(function()
			Remotes.SetManualFire:FireServer(mode.Manual)
		end)
	end
	player:GetAttributeChangedSignal("ManualFire"):Connect(refresh)
	refresh()
end

function Settings.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SettingsUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9 -- under the admin panel
	local open = Style.button(gui, "Open", "SETTINGS", UDim2.fromOffset(84, 32), UDim2.fromOffset(12, 52))
	open.BackgroundColor3 = Style.navy
	Style.border(open)

	-- The window has its own layer, over every other menu and button while it is open.
	local top = Instance.new("ScreenGui")
	top.Name = "SettingsWindow"
	top.ResetOnSpawn = false
	top.DisplayOrder = 30
	top.Enabled = false
	local window = Style.frame(top, "Window", UDim2.new(1, -24, 1, -16), UDim2.fromScale(0.5, 0.5), Style.navy)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Active = true
	Style.round(window, 12)
	Style.border(window)
	local most = Instance.new("UISizeConstraint")
	most.MaxSize = Vector2.new(660, 560)
	most.Parent = window
	local close = Style.button(window, "Close", "X", UDim2.fromOffset(32, 32), UDim2.new(1, -44, 0, 10))
	close.BackgroundColor3 = Style.red

	local pages: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local function show(id: string)
		for key, page in pages do
			page.Visible = key == id
			tabs[key].BackgroundColor3 = if key == id then Style.cyan else Style.slate
			tabs[key].TextColor3 = if key == id then Style.navy else Style.white
		end
		if id == "Audio" then
			Audio.opened()
		end
	end
	for i, id in { "Gameplay", "Audio" } do
		tabs[id] = Style.button(
			window,
			id,
			string.upper(id),
			UDim2.fromOffset(112, 32),
			UDim2.fromOffset(12 + (i - 1) * 120, 10)
		)
		pages[id] = Style.frame(window, id .. "Page", UDim2.new(1, -24, 1, -64), UDim2.fromOffset(12, 52))
		tabs[id].Activated:Connect(function()
			show(id)
		end)
	end
	gameplay(pages.Gameplay)
	Audio.build(pages.Audio)
	show("Gameplay")

	local function toggle(on: boolean)
		top.Enabled = on
		if not on then
			Mix.flush()
		end
	end
	open.Activated:Connect(function()
		toggle(not top.Enabled)
	end)
	close.Activated:Connect(function()
		toggle(false)
	end)
	local playerGui = player:WaitForChild("PlayerGui")
	gui.Parent = playerGui
	top.Parent = playerGui
end

return Settings
