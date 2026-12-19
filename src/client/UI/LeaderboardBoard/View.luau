--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Settings =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Game")).Leaderboard

type Standing = { Rank: number?, Meters: number }
export type Snapshot = {
	Mode: string,
	Top: { { Rank: number, UserId: number, Name: string, Meters: number } },
	Pilots: { [string]: Standing },
}

local View = {}
local navy = Color3.fromHex("#09162B")
local slate = Color3.fromHex("#1B3150")
local steel = Color3.fromHex("#B2C4DE")
local white = Color3.fromHex("#F5FAFF")
local cyan = Color3.fromHex("#46E1FA")
local orange = Color3.fromHex("#FF8A1C")
local medals = { Color3.fromHex("#FFD260"), Color3.fromHex("#DCE7FA"), Color3.fromHex("#FFA476") }
local modes = { Loading = "SYNCING", Global = "GLOBAL", Cached = "LAST SYNC", Server = "THIS SERVER" }
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right
local center = Enum.TextXAlignment.Center

local function distance(meters: number): string
	local digits = tostring(meters)
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return grouped:gsub("^ ", "") .. " m"
end

local function block(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function text(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	w: number,
	h: number,
	color: Color3,
	alignment: Enum.TextXAlignment
)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(x, (1 - h) / 2)
	label.Size = UDim2.fromScale(w, h)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextXAlignment = alignment
	label.TextColor3 = color
	label.Text = value
	label.AutoLocalize = false
	label.Parent = parent
	return label
end

local function rounded(frame: Frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.16, 0)
	corner.Parent = frame
end

function View.mount(part: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "HangarLeaderboard"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.ZOffset = 1 -- cover the concept's mock board without editing it
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.MaxDistance = Settings.BoardMaxDistance
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local function resize()
		gui.CanvasSize = Vector2.new(math.round(900 * math.clamp(part.Size.X / part.Size.Y, 0.6, 2)), 900)
	end
	resize()
	local resized = part:GetPropertyChangedSignal("Size"):Connect(resize)

	local panel = block(gui, "Panel", 0, 0, 1, 1, navy)
	local header = block(panel, "Header", 0, 0, 1, 0.111, slate)
	block(header, "Trim", 0, 0, 0.014, 1, orange)
	text(header, "Title", "BEST DISTANCES", 0.038, 0.64, 0.69, white, left).Font = Enum.Font.FredokaOne
	local badge = block(header, "Source", 0.715, 0.21, 0.26, 0.58, navy)
	rounded(badge)
	local source = text(badge, "Mode", "", 0.04, 0.92, 0.62, cyan, center)
	local columns = block(panel, "Columns", 0, 0.111, 1, 0.062, navy)
	text(columns, "Rank", "RANK", 0.025, 0.107, 0.53, steel, center)
	text(columns, "Pilot", "PILOT", 0.16, 0.44, 0.53, steel, left)
	text(columns, "Meters", "DISTANCE", 0.66, 0.3, 0.53, steel, right)

	local rows = {}
	local step = 0.695 / Settings.BoardRows
	for i = 1, Settings.BoardRows do
		local strip = block(panel, "Row" .. i, 0.02, 0.174 + (i - 1) * step, 0.96, step * 0.92, slate)
		rounded(strip)
		local rank = block(strip, "Place", 0.012, 0.1, 0.1, 0.8, navy)
		rounded(rank)
		rows[i] = {
			strip = strip,
			rank = rank,
			number = text(rank, "Rank", "", 0, 1, 0.78, white, center),
			name = text(strip, "Pilot", "", 0.145, 0.52, 0.78, white, left),
			meters = text(strip, "Distance", "", 0.68, 0.3, 0.78, white, right),
		}
	end
	local message = text(panel, "Message", "", 0.08, 0.84, 0.066, steel, center)
	local footer = block(panel, "Personal", 0.02, 0.884, 0.96, 0.097, cyan)
	rounded(footer)
	local personal = text(footer, "Rank", "", 0.025, 0.6, 0.58, navy, left)
	local best = text(footer, "Best", "", 0.65, 0.33, 0.58, navy, right)
	gui.Parent = part

	local userId = Players.LocalPlayer.UserId
	local function render(snapshot: Snapshot)
		source.Text = modes[snapshot.Mode] or "SYNCING"
		source.TextColor3 = if snapshot.Mode == "Global" then cyan else orange
		message.Visible = #snapshot.Top == 0
		message.Text = if snapshot.Mode == "Loading" then "Loading distances…" else "No flights recorded yet"
		for index, row in rows do
			local entry = snapshot.Top[index]
			row.strip.Visible = entry ~= nil
			if entry then
				local medal = medals[entry.Rank]
				local own = entry.UserId == userId
				row.strip.BackgroundColor3 = if own
					then Color3.fromHex("#14566C")
					elseif index % 2 == 0 then Color3.fromHex("#122540")
					else slate
				row.rank.BackgroundColor3 = medal or navy
				row.number.TextColor3 = if medal then navy else steel
				row.number.Text = tostring(entry.Rank)
				row.name.Text = entry.Name
				row.name.TextColor3 = if own then cyan else white
				row.meters.Text = distance(entry.Meters)
			end
		end
		local mine = snapshot.Pilots[tostring(userId)]
		if mine and mine.Rank then
			personal.Text = "YOUR RANK   #" .. mine.Rank
		elseif mine or snapshot.Mode == "Loading" then
			personal.Text = "YOUR RANK   …"
		else
			personal.Text = "UNRANKED"
		end
		best.Text = if mine then distance(mine.Meters) else "—"
	end
	local function unmount()
		resized:Disconnect()
		gui:Destroy()
	end
	return { render = render, unmount = unmount }
end

return View
