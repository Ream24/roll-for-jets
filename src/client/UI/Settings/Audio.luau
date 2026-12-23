--!strict
-- The Audio tab (task 83): a mixer page (master, one slider per group, presets, switches) and a page per
-- group with a slider for each of its sounds. What there is to set is in Config/AudioSettings;
-- client/Mix holds the values and applies them while you drag.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AudioSettings"))
local Client = script:FindFirstAncestor("Client") :: Instance
local Mix = require(Client:WaitForChild("Mix"))
local PlaneSounds = require(Client:WaitForChild("PlaneSounds"))
local Sounds = require(Client:WaitForChild("Supports"):WaitForChild("Sounds"))
local Style = require(script.Parent:WaitForChild("Style"))

local Audio = {}

local SIDE = 118 -- the group list on the left
local SNAP = 3 -- a drag this close to 100 lands on it
local refreshers: { () -> () } = {}

-- Plays what a slider controls, at the volume it is set to.
local function test(row: Config.Row)
	local t = row.Test
	local ears = Sounds.ears()
	if not t or not ears then
		return
	end
	if t.Cue then
		Sounds.cue(t.Cue, ears, 1, Sounds.ears, nil, row.Id)
	elseif t.Explode then
		Sounds.explode(t.Explode, ears, Sounds.ears)
	elseif t.Reveal then
		Sounds.reveal(t.Reveal, ears)
	elseif t.Bed then
		task.spawn(PlaneSounds.preview, t.Bed, row.Id)
	elseif t.Weapon and t.Part == "Loop" then
		local hum = Sounds.loop(t.Weapon, function()
			return Sounds.ears() or ears
		end)
		if hum then
			task.delay(1.8, Sounds.quiet, hum)
		end
	elseif t.Weapon and t.Part then
		Sounds.play(t.Weapon, t.Part, ears, 1, Sounds.ears)
	end
end

-- One slider: name and hint, percent (type a number), mute, - and +, the track, and TEST.
local function slider(
	page: ScrollingFrame,
	order: number,
	id: string,
	name: string,
	hint: string,
	row: Config.Row?,
	big: boolean?
)
	local card = Style.frame(page, id, UDim2.new(1, 0, 0, 74), UDim2.new(), if big then Style.slate else Style.panel)
	card.LayoutOrder = order
	Style.round(card, 8)
	local title =
		Style.label(card, name, if big then 16 else 14, Style.white, UDim2.new(1, -150, 0, 18), UDim2.fromOffset(12, 7))
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.TextWrapped = false
	local sub = Style.label(card, hint, 11, Style.muted, UDim2.new(1, -150, 0, 14), UDim2.fromOffset(12, 25))
	sub.Font = Enum.Font.GothamMedium
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	sub.TextWrapped = false

	local value = Instance.new("TextBox")
	value.Name = "Value"
	value.Size = UDim2.fromOffset(56, 26)
	value.Position = UDim2.new(1, -66, 0, 8)
	value.BackgroundColor3 = Style.navy
	value.TextColor3 = Style.white
	value.Font = Enum.Font.GothamBold
	value.TextSize = 14
	value.ClearTextOnFocus = true
	Style.round(value, 6)
	value.Parent = card
	local mute = Style.button(card, "Mute", "MUTE", UDim2.fromOffset(62, 26), UDim2.new(1, -134, 0, 8))
	mute.TextSize = 12

	local right = if row and row.Test then 72 else 10
	local minus = Style.button(card, "Minus", "-", UDim2.fromOffset(30, 26), UDim2.fromOffset(10, 42))
	local plus = Style.button(card, "Plus", "+", UDim2.fromOffset(30, 26), UDim2.new(1, -right - 30, 0, 42))
	local track = Instance.new("TextButton") -- as tall as a finger, the line drawn inside it
	track.Name = "Track"
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundTransparency = 1
	track.Selectable = false -- a gamepad uses - and +
	track.Size = UDim2.new(1, -right - 30 - 62, 0, 30)
	track.Position = UDim2.fromOffset(52, 40)
	track.Parent = card
	local line = Style.frame(track, "Line", UDim2.new(1, 0, 0, 8), UDim2.new(0, 0, 0.5, -4), Style.navy)
	Style.round(line, 4)
	local fill = Style.frame(line, "Fill", UDim2.fromScale(0, 1), UDim2.new(), Style.cyan)
	Style.round(fill, 4)
	local normal =
		Style.frame(line, "Normal", UDim2.fromOffset(2, 14), UDim2.new(100 / Config.Max, -1, 0.5, -7), Style.muted)
	normal.BackgroundTransparency = 0.4 -- where 100 is
	local knob = Style.frame(line, "Knob", UDim2.fromOffset(18, 18), UDim2.new(), Style.white)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	Style.round(knob, 9)

	local function refresh()
		local level, muted = Mix.level(id), Mix.muted(id)
		local share = level / Config.Max
		fill.Size = UDim2.fromScale(share, 1)
		knob.Position = UDim2.fromScale(share, 0.5)
		local heard = Mix.gain(id) > 0
		fill.BackgroundColor3 = if heard then Style.cyan else Style.muted
		fill.BackgroundTransparency = if heard then 0 else 0.6
		knob.BackgroundColor3 = if heard then Style.white else Style.muted
		if not value:IsFocused() then
			value.Text = level .. "%"
		end
		value.TextColor3 = if muted then Style.muted else Style.white
		mute.Text = if muted then "MUTED" else "MUTE"
		mute.BackgroundColor3 = if muted then Style.red else Style.navy
	end
	table.insert(refreshers, refresh)
	refresh()

	mute.Activated:Connect(function()
		Mix.mute(id, not Mix.muted(id))
	end)
	minus.Activated:Connect(function()
		Mix.set(id, Mix.level(id) - Config.Step)
	end)
	plus.Activated:Connect(function()
		Mix.set(id, Mix.level(id) + Config.Step)
	end)
	value.FocusLost:Connect(function()
		local typed = tonumber(string.match(value.Text, "%d+"))
		if typed then
			Mix.set(id, typed)
		end
		refresh()
	end)
	if row and row.Test then
		local try = Style.button(card, "Test", "TEST", UDim2.fromOffset(56, 26), UDim2.new(1, -66, 0, 42))
		try.TextSize = 12
		try.TextColor3 = Style.navy
		try.BackgroundColor3 = Style.cyan
		try.Activated:Connect(function()
			test(row)
		end)
	end

	-- Dragging: the finger or mouse that pressed the track moves it until it lets go, anywhere.
	track.InputBegan:Connect(function(press: InputObject)
		local touch = press.UserInputType == Enum.UserInputType.Touch
		if not touch and press.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		page.ScrollingEnabled = false
		local function to(x: number)
			local share = (x - line.AbsolutePosition.X) / math.max(line.AbsoluteSize.X, 1)
			local percent = math.clamp(share, 0, 1) * Config.Max
			Mix.set(id, if math.abs(percent - 100) <= SNAP then 100 else percent)
		end
		to(press.Position.X)
		local moved = UserInputService.InputChanged:Connect(function(input: InputObject)
			if input == press or (not touch and input.UserInputType == Enum.UserInputType.MouseMovement) then
				to(input.Position.X)
			end
		end)
		local ended: RBXScriptConnection
		ended = UserInputService.InputEnded:Connect(function(input: InputObject)
			if input == press or (not touch and input.UserInputType == Enum.UserInputType.MouseButton1) then
				moved:Disconnect()
				ended:Disconnect()
				page.ScrollingEnabled = true
			end
		end)
	end)
end

local function heading(page: ScrollingFrame, order: number, text: string)
	local t = Style.label(page, text, 13, Style.cyan, UDim2.new(1, 0, 0, 18), UDim2.new())
	t.LayoutOrder = order
end

local function presets(page: ScrollingFrame, order: number)
	local box = Style.frame(page, "Presets", UDim2.new(1, 0, 0, 0), UDim2.new())
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.Wraps = true
	row.Padding = UDim.new(0, 6)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = box
	for i, preset in Config.Presets do
		local b = Style.button(box, preset.Id, preset.Name, UDim2.fromOffset(94, 30), UDim2.new())
		b.TextSize = 12
		b.LayoutOrder = i
		b.Activated:Connect(function()
			Mix.apply(preset.Levels)
		end)
		local function refresh()
			local on = Mix.matches(preset.Levels)
			b.BackgroundColor3 = if on then Style.cyan else Style.slate
			b.TextColor3 = if on then Style.navy else Style.white
		end
		table.insert(refreshers, refresh)
		refresh()
	end
end

local function switch(page: ScrollingFrame, order: number, id: string, name: string, hint: string)
	local card = Style.frame(page, id, UDim2.new(1, 0, 0, 46), UDim2.new(), Style.panel)
	card.LayoutOrder = order
	Style.round(card, 8)
	Style.label(card, name, 14, Style.white, UDim2.new(1, -90, 0, 18), UDim2.fromOffset(12, 6))
	local sub = Style.label(card, hint, 11, Style.muted, UDim2.new(1, -90, 0, 14), UDim2.fromOffset(12, 25))
	sub.Font = Enum.Font.GothamMedium
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	sub.TextWrapped = false
	local b = Style.button(card, "Switch", "", UDim2.fromOffset(56, 28), UDim2.new(1, -66, 0, 9))
	b.TextSize = 13
	b.Activated:Connect(function()
		Mix.setOption(id, not Mix.option(id))
	end)
	local function refresh()
		local on = Mix.option(id)
		b.Text = if on then "ON" else "OFF"
		b.BackgroundColor3 = if on then Style.cyan else Style.slate
		b.TextColor3 = if on then Style.navy else Style.white
	end
	table.insert(refreshers, refresh)
	refresh()
end

function Audio.build(parent: Frame)
	local side = Style.scroll(parent, "Groups", UDim2.new(0, SIDE, 1, 0), UDim2.new())
	local pages: { [string]: ScrollingFrame } = {}
	local tabs: { [string]: TextButton } = {}
	local function show(id: string)
		for key, page in pages do
			page.Visible = key == id
			tabs[key].BackgroundColor3 = if key == id then Style.cyan else Style.slate
			tabs[key].TextColor3 = if key == id then Style.navy else Style.white
		end
	end
	local function newPage(id: string, name: string, order: number): ScrollingFrame
		local page = Style.scroll(parent, id, UDim2.new(1, -SIDE - 8, 1, 0), UDim2.fromOffset(SIDE + 8, 0))
		local tab = Style.button(side, id, string.upper(name), UDim2.new(1, 0, 0, 34), UDim2.new())
		tab.TextSize = 13
		tab.LayoutOrder = order
		pages[id], tabs[id] = page, tab
		tab.Activated:Connect(function()
			show(id)
		end)
		return page
	end

	local mixer = newPage("Mixer", "Mixer", 0)
	slider(mixer, 1, Config.Master, "Master volume", "Everything in the game", nil, true)
	heading(mixer, 2, "PRESETS")
	presets(mixer, 3)
	heading(mixer, 4, "GROUPS")
	for i, group in Config.Groups do
		slider(mixer, 10 + i, group.Id, group.Name, group.Hint)
	end
	heading(mixer, 30, "OPTIONS")
	for i, option in Config.Options do
		switch(mixer, 30 + i, option.Id, option.Name, option.Hint)
	end
	for i, group in Config.Groups do
		if #group.Rows > 0 then
			local page = newPage(group.Id, group.Name, i)
			slider(page, 0, group.Id, "All: " .. string.lower(group.Name), group.Hint, nil, true)
			for n, row in group.Rows do
				slider(page, n, row.Id, row.Name, row.Hint, row)
			end
		end
	end
	show("Mixer")
	Mix.Changed:Connect(function()
		for _, refresh in refreshers do
			refresh()
		end
	end)
end

-- The weapon sounds behind TEST load the first time the tab is opened.
function Audio.opened()
	for _, group in Config.Groups do
		for _, row in group.Rows do
			if row.Test and row.Test.Weapon then
				Sounds.prepare(row.Test.Weapon)
			end
		end
	end
end

return Audio
