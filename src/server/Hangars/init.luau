--!strict
-- The hangar area (phase 2, task 19): six hangars behind the launch point, one per player.
-- On joining you get a free hangar: your name goes up over the door, the doors open, and you
-- spawn inside. Everything between flights happens there (see Stations). Leaving frees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local H = require(Config:WaitForChild("Hangars"))
local Build = require(Config:WaitForChild("Build"))
local Launch = require(Config:WaitForChild("Launch"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Building = require(script:WaitForChild("Building"))
local Stations = require(script:WaitForChild("Stations"))

local C = H.Colors
local Hangars = {}

type Slot = {
	index: number,
	center: Vector3,
	built: Building.Built,
	owner: Player?,
	refreshBay: (equipped: { [string]: string }?, mounts: { [string]: string }?) -> (),
}

local slots: { Slot } = {}
local byPlayer: { [Player]: Slot } = {}
local fitTimes: { [Player]: { number } } = {} -- RequestFit rate limit
local drawn: { [Player]: string } = {} -- the Equipped last drawn on the stand, to skip identical rebuilds
local FITS_PER_SECOND = 6

local function equippedKey(equipped: { [string]: string }): string
	local keys = {}
	for slotId, partId in equipped do
		table.insert(keys, slotId .. "=" .. partId)
	end
	table.sort(keys)
	return table.concat(keys, ";")
end

local function data(): any?
	local m = script.Parent:FindFirstChild("Data")
	return if m then require(m) :: any else nil
end

local function centerOf(i: number): Vector3
	return Vector3.new((i - (H.Count + 1) / 2) * H.Spacing, 0, H.RowZ)
end

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- The apron, taxiway and runway in front of the hangars.
local function buildAirfield(parent: Instance)
	local m = Instance.new("Model")
	m.Name = "Airfield"
	m.Parent = parent
	local front = H.RowZ - H.Depth / 2
	local width = H.Count * H.Spacing + 80
	local apronDepth = H.Depth + 120
	part({
		Name = "Apron",
		Size = Vector3.new(width, 1, apronDepth),
		Position = Vector3.new(0, -0.18, front - 100 + apronDepth / 2),
		Color = C.Asphalt,
		Material = Enum.Material.Asphalt,
	}, m)
	local taxiZ = front - 40
	part({
		Name = "Taxiway",
		Size = Vector3.new(width - 60, 0.12, 1.5),
		Position = Vector3.new(0, 0.38, taxiZ),
		Color = C.Line,
		CanQuery = false,
	}, m)
	for i = 1, H.Count do
		local c = centerOf(i)
		part({
			Name = "Lead",
			Size = Vector3.new(1.5, 0.12, 40),
			Position = Vector3.new(c.X, 0.38, taxiZ + 20),
			Color = C.Line,
			CanQuery = false,
		}, m)
		local pad = part({
			Name = "Number",
			Size = Vector3.new(12, 0.1, 12),
			-- Turned to read the right way up from the hangar row (Ream: they faced the wrong way).
			CFrame = CFrame.new(c.X, 0.36, taxiZ - 16) * CFrame.Angles(0, -math.pi / 2, 0),
			Transparency = 1,
			CanQuery = false,
			CanCollide = false,
		}, m)
		-- 8 px per stud: TextScaled stops at 100 px, so the digit is about 10 studs tall. Painted
		-- look, like a runway marking (Ream: less goofy): a plain bold font, no outline.
		local digit = Building.text(pad, Enum.NormalId.Top, tostring(i), C.Line, 8)
		digit.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
		digit.TextTransparency = 0.1
		local outline = digit:FindFirstChildOfClass("UIStroke")
		if outline then
			outline:Destroy()
		end
	end
	-- Speed rails in front of the hangars, one each way (config SpeedRails). A rail is an anchored
	-- conveyor: its AssemblyLinearVelocity carries anyone standing on it. Low-key on purpose (Ream):
	-- a dark metal strip, thin coloured edges, and small painted arrows; only a faint glow.
	local R = H.SpeedRails
	local railLength = width - 60
	for lane, dir in { 1, -1 } do
		local z = front - R.FromDoor - R.Width / 2 - (lane - 1) * (R.Width + R.Gap)
		local color = R.Colors[lane]
		local rail = part({
			Name = "SpeedRail",
			Size = Vector3.new(railLength, 0.3, R.Width),
			Position = Vector3.new(0, 0.22, z),
			Color = Color3.fromRGB(46, 50, 58),
			Material = Enum.Material.Metal,
		}, m)
		rail.AssemblyLinearVelocity = Vector3.new(dir * R.Speed, 0, 0)
		for _, side in { -1, 1 } do
			part({
				Name = "RailEdge",
				Size = Vector3.new(railLength, 0.06, 0.25),
				Position = Vector3.new(0, 0.4, z + side * (R.Width / 2 - 0.15)),
				Color = color,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				CanQuery = false,
			}, m)
		end
		-- Arrows: a ">" whose tip points the way the rail moves (+X for dir 1).
		for x = -railLength / 2 + R.ChevronEvery, railLength / 2 - R.ChevronEvery, R.ChevronEvery do
			for _, arm in { -1, 1 } do
				part({
					Name = "Chevron",
					Size = Vector3.new(0.3, 0.06, R.Width * 0.4),
					CFrame = CFrame.new(x, 0.4, z + arm * R.Width * 0.14)
						* CFrame.Angles(0, -dir * arm * math.rad(40), 0),
					Color = color,
					Material = Enum.Material.SmoothPlastic,
					Transparency = 0.15,
					CanCollide = false,
					CanQuery = false,
				}, m)
			end
		end
	end
	-- Runway from just past the speed rails (Ream: it ran under them) to Config/Launch RunwayFarZ.
	local runwayNear = front - R.FromDoor - 2 * R.Width - R.Gap - 3 -- 3 studs clear of the outer rail
	local runwayLen = runwayNear - Launch.RunwayFarZ
	local mid = runwayNear - runwayLen / 2
	part({
		Name = "Runway",
		Size = Vector3.new(50, 1, runwayLen),
		Position = Vector3.new(0, -0.12, mid),
		Color = Color3.fromRGB(44, 46, 50),
		Material = Enum.Material.Asphalt,
	}, m)
	for _, x in { -23, 23 } do
		part({
			Name = "Edge",
			Size = Vector3.new(1, 0.12, runwayLen),
			Position = Vector3.new(x, 0.4, mid),
			Color = Color3.fromRGB(235, 235, 235),
			CanQuery = false,
		}, m)
	end
	for z = runwayNear - 12, runwayNear - runwayLen + 10, -24 do
		part({
			Name = "Dash",
			Size = Vector3.new(2, 0.12, 12),
			Position = Vector3.new(0, 0.4, z),
			Color = Color3.fromRGB(235, 235, 235),
			CanQuery = false,
		}, m)
	end
	-- Windsock by the runway, past the taxi curves so launching planes (task 22) clear it
	local base = Vector3.new(40, 0, taxiZ - 120)
	part({
		Name = "SockPole",
		Size = Vector3.new(0.8, 16, 0.8),
		Position = base + Vector3.new(0, 8, 0),
		Color = Color3.fromRGB(230, 230, 230),
		Material = Enum.Material.Metal,
	}, m)
	for k = 0, 3 do
		part({
			Name = "Sock",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 2.4 - k * 0.35, 2.4 - k * 0.35),
			Position = base + Vector3.new(1.4 + k * 2, 15.4, 0),
			Color = if k % 2 == 0 then C.Trim else Color3.fromRGB(245, 245, 245),
			CanCollide = false,
			CanQuery = false,
		}, m)
	end
end

-- Roll-up doors: opening rolls each panel up into a thin drum under the lintel.
local function setDoors(slot: Slot, open: boolean)
	local rolled = 1.6
	-- Clients puff steam across the doorway when DoorsOpen turns true (VFX, task 32).
	local d1, d2 = slot.built.Doors[1], slot.built.Doors[2]
	local doorway = (d1.Position + d2.Position) / 2
	slot.built.Model:SetAttribute("DoorAt", Vector3.new(doorway.X, 0, doorway.Z - 2))
	slot.built.Model:SetAttribute("DoorsOpen", open)
	-- Astra's shutter: one panel rolls up toward its top edge, the same way the stand-ins do.
	local panel = slot.built.DoorPanel
	if panel then
		local full = H.DoorHeight
		local height = if open then rolled else full
		local top = panel:GetAttribute("Top") :: number? or (panel.Position.Y + panel.Size.Y / 2)
		panel:SetAttribute("Top", top)
		local goal = {
			Size = Vector3.new(panel.Size.X, height, panel.Size.Z),
			CFrame = CFrame.new(panel.Position.X, top - height / 2, panel.Position.Z),
		}
		TweenService:Create(panel, TweenInfo.new(H.DoorOpenSeconds, Enum.EasingStyle.Sine), goal):Play()
	end
	for _, door in slot.built.Doors do
		local full = H.DoorHeight
		local height = if open then rolled else full
		local goal = {
			Size = Vector3.new(door.Size.X, height, door.Size.Z),
			CFrame = CFrame.new(door.Position.X, full - height / 2, door.Position.Z),
		}
		local bands = door:GetChildren()
		if open then
			for _, band in bands do
				if band:IsA("BasePart") then
					band.Transparency = 1
				end
			end
		end
		local tween = TweenService:Create(door, TweenInfo.new(H.DoorOpenSeconds, Enum.EasingStyle.Sine), goal)
		tween:Play()
		if not open then
			tween.Completed:Once(function()
				for _, band in bands do
					if band:IsA("BasePart") then
						band.Transparency = 0
					end
				end
			end)
		end
	end
end

-- Clears track scenery (trees, hills) standing on the airfield, so the area stays clean
-- whatever the first biome puts there.
local function clearAirfield()
	-- The track is parented only once it is fully built, and may start after the hangars.
	local track = workspace:WaitForChild("Track", 60)
	if not track then
		return
	end
	local width = H.Count * H.Spacing + 120
	local zMin, zMax = H.RowZ - H.Depth / 2 - 190, H.RowZ + H.Depth / 2 + 40
	-- Astra's world art (Track.Decor) is laid out around the airfield already (#94), and its ground
	-- pieces reach under the hangars, so only the fallback scenery is cleared.
	local decor = track:FindFirstChild("Decor")
	for _, d in track:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and d.Parent.Name ~= "Ground" and not (decor and d:IsDescendantOf(decor)) then
			local p = d.Position
			local r = math.max(d.Size.X, d.Size.Z) / 2
			if math.abs(p.X) - r < width / 2 and p.Z + r > zMin and p.Z - r < zMax and p.Y + d.Size.Y / 2 > 0.3 then
				d:Destroy()
			end
		end
	end
end

local function setSign(slot: Slot)
	local owner = slot.owner
	slot.built.NameLabel.Text = ("HANGAR %d  ·  %s"):format(
		slot.index,
		if owner then owner.DisplayName:upper() else "FREE"
	)
	local color = if owner then C.SignOwned else C.SignFree
	slot.built.NameLabel.TextColor3 = color
	slot.built.NameLight.Color = color
	slot.built.Model:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
end

local function spawnInside(player: Player, slot: Slot)
	local character = player.Character
	if not character then
		return
	end
	local inside = slot.center + Vector3.new(0, 3.5, -H.Depth / 2 + 16)
	character:PivotTo(CFrame.lookAt(inside, inside + Vector3.new(0, 0, 1)))
end

local function assign(player: Player)
	for _, slot in slots do
		if not slot.owner then
			slot.owner = player
			byPlayer[player] = slot
			setSign(slot)
			setDoors(slot, true)
			player:SetAttribute("Hangar", slot.index)
			local Data = data()
			-- waitFor errors if the player leaves before their data loads; that is fine here.
			local ok, profile = pcall(function()
				return Data and Data.waitFor(player)
			end)
			profile = if ok then profile else nil
			if profile and byPlayer[player] == slot then
				drawn[player] = equippedKey(profile.Equipped) .. "|" .. equippedKey(profile.Mounts)
				slot.refreshBay(profile.Equipped, profile.Mounts)
			end
			return
		end
	end
	-- More players than hangars: they get the old dock (Roll buttons, Inventory) instead.
	player:SetAttribute("Hangar", 0)
	warn(("[Hangars] no free hangar for %s; using the dock instead"):format(player.Name))
end

local function release(player: Player)
	local slot = byPlayer[player]
	if not slot then
		return
	end
	byPlayer[player] = nil
	slot.owner = nil
	setSign(slot)
	setDoors(slot, false)
	slot.refreshBay(nil)
end

-- The hangar a player owns, if any.
function Hangars.of(player: Player): number?
	local slot = byPlayer[player]
	return slot and slot.index
end

function Hangars.start()
	local old = workspace:FindFirstChild("Hangars")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Hangars"
	buildAirfield(root)
	for i = 1, H.Count do
		local center = centerOf(i)
		local built = Building.build(i, center, root)
		local slot: Slot
		slot = {
			index = i,
			center = center,
			built = built,
			owner = nil,
			refreshBay = function() end,
		}
		slot.refreshBay = Stations.build({
			index = i,
			center = center,
			model = built.Model,
			owner = function()
				return slot.owner
			end,
		})
		table.insert(slots, slot)
	end
	root.Parent = workspace
	task.spawn(clearAirfield)

	-- Fitting parts at the build bay
	Remotes.RequestFit.OnServerEvent:Connect(function(player: Player, slotId: unknown, partId: unknown)
		local now = os.clock()
		local recent = fitTimes[player] or {}
		if #recent >= FITS_PER_SECOND and now - recent[1] < 1 then
			return
		end
		table.insert(recent, now)
		if #recent > FITS_PER_SECOND then
			table.remove(recent, 1)
		end
		fitTimes[player] = recent
		local slot = byPlayer[player]
		local Data = data()
		if not slot or not Data or type(slotId) ~= "string" or type(partId) ~= "string" then
			return
		end
		if not table.find(Build.Airframes[Build.DefaultAirframe].Slots, slotId) then
			return
		end
		-- Only from inside your own hangar
		local character = player.Character
		local pos = character and character:GetPivot().Position
		local offset = if pos then pos - slot.center else nil
		if not offset or math.abs(offset.X) > H.Width / 2 or math.abs(offset.Z) > H.Depth / 2 + 8 then
			return
		end
		if partId == Build.Empty then
			Data.unequip(player, slotId)
		else
			local Parts = require(Config:WaitForChild("Parts")) :: any
			local p = Parts.ById[partId]
			if p and p.SlotId == slotId then
				Data.equip(player, partId)
			end
		end
	end)
	-- Supports on the plane's mounts (task 69), from the build bay's Supports tab. Same rules as
	-- fitting a part: rate limited, only from inside your own hangar. Data.mount checks the rest.
	Remotes.RequestMount.OnServerEvent:Connect(function(player: Player, mountId: unknown, supportId: unknown)
		local now = os.clock()
		local recent = fitTimes[player] or {}
		if #recent >= FITS_PER_SECOND and now - recent[1] < 1 then
			return
		end
		table.insert(recent, now)
		if #recent > FITS_PER_SECOND then
			table.remove(recent, 1)
		end
		fitTimes[player] = recent
		local slot = byPlayer[player]
		local Data = data()
		if not slot or not Data or type(mountId) ~= "string" or type(supportId) ~= "string" then
			return
		end
		local character = player.Character
		local pos = character and character:GetPivot().Position
		local offset = if pos then pos - slot.center else nil
		if not offset or math.abs(offset.X) > H.Width / 2 or math.abs(offset.Z) > H.Depth / 2 + 8 then
			return
		end
		Data.mount(player, mountId, supportId)
	end)

	local Data = data()
	if Data then
		Data.Changed:Connect(function(player: Player, snapshot: any)
			local slot = byPlayer[player]
			if slot then
				-- A roll publishes several times; only redraw when the fitted parts or supports changed.
				local key = equippedKey(snapshot.Equipped) .. "|" .. equippedKey(snapshot.Mounts or {})
				if drawn[player] ~= key then
					drawn[player] = key
					slot.refreshBay(snapshot.Equipped, snapshot.Mounts)
				end
			end
		end)
	end

	local function joined(player: Player)
		player.CharacterAdded:Connect(function()
			local slot = byPlayer[player]
			if slot then
				task.defer(spawnInside, player, slot)
			end
		end)
		task.spawn(function()
			assign(player)
			local slot = byPlayer[player]
			if slot and player.Character then
				spawnInside(player, slot)
			end
		end)
	end
	Players.PlayerAdded:Connect(joined)
	for _, p in Players:GetPlayers() do
		joined(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		fitTimes[player] = nil
		drawn[player] = nil
		release(player)
	end)
end

return Hangars
