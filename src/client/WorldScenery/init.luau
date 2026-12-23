--!strict
-- Astra's world scenery (#88, #94), built by each client around its own camera.
--
-- The server publishes every kit once, painted, to ReplicatedStorage.WorldKits.<World>.<Kit>
-- (server/Track/Worlds) and keeps only the invisible crash boxes. Here each layout row
-- (Shared.Art.Worlds.<World>: { kit, group, X, Y, Z, scale, yaw }) is placed as the server used to:
-- scale about the kit pivot, turn around +Y, then move to (X, Y, Z + the world's start z).
--
-- The track runs along -Z, so the scenery is cut into Config/WorldScenery SectionStuds slices
-- and only the slices from Behind (toward +Z) to Ahead (toward -Z) of the camera exist, built a
-- few hundred parts per frame. Everything is looks only and local to this client.
--
-- Rows that move or sway get their own Model with the attributes World, Row, Kit and Root (rest
-- pivot) for client/WorldMotion, which watches workspace.WorldScenery.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Cfg = require(Config:WaitForChild("WorldScenery"))
local MotionCfg = require(Config:WaitForChild("WorldMotion"))
local Flight = require(Config:WaitForChild("Flight"))
local TrackConfig = require(Config:WaitForChild("Track"))
local Architecture = require(Shared:WaitForChild("Architecture"))
local WorldMask = require(Shared:WaitForChild("WorldMask"))

local WorldScenery = {}

type Row = { world: string, index: number, kit: Model, root: CFrame, scale: number, grouped: boolean, serial: number }
type Section = { rows: { Row }, model: Model?, built: boolean }

local sections: { [number]: Section } = {}
local folder: Folder

local function lowQuality(): boolean
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return true
	end
	local ok, level = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return ok and level > 0 and level < MotionCfg.LowQualityBelow
end

local function sectionOf(z: number): number
	return math.floor(-z / Cfg.SectionStuds)
end

-- Rows that need their own model: moving rows (rigid or breach tracks name the row) and kits
-- with a flex track.
local function groupedRows(worldId: string): ({ [number]: boolean }, { [string]: boolean })
	local rows: { [number]: boolean } = {}
	local kits: { [string]: boolean } = {}
	local art = Shared:WaitForChild("Art")
	local motionFolder = art:FindFirstChild("WorldMotion")
	local m = motionFolder and motionFolder:FindFirstChild(worldId)
	if m then
		local motion = require(m :: ModuleScript) :: any
		for _, t in motion.tracks or {} do
			if t.row then
				rows[t.row] = true
			end
			if t.kit then
				kits[t.kit] = true
			end
		end
	end
	return rows, kits
end

-- Waits (up to `timeout` s) until every piece the server published has replicated: the folder
-- arrives before its 1000+ parts do, and building from it early draws kits half finished.
local function arrived(library: Instance, timeout: number)
	local want = library:GetAttribute("Pieces")
	if type(want) ~= "number" then
		return
	end
	local deadline = os.clock() + timeout
	while os.clock() < deadline do
		local have = 0
		for _, d in library:GetDescendants() do
			if d:IsA("BasePart") then
				have += 1
			end
		end
		if have >= want then
			return
		end
		task.wait(0.25)
	end
	warn("[WorldScenery] library still incomplete after", timeout, "s:", library.Name)
end

local function index(worldId: string, library: Instance, startMeters: number)
	arrived(library, 60)
	local layoutModule = Shared:WaitForChild("Art"):WaitForChild("Worlds"):FindFirstChild(worldId)
	if not layoutModule then
		return
	end
	local layout = require(layoutModule :: ModuleScript) :: any
	local z0 = Flight.LaunchPosition.Z - startMeters * Flight.StudsPerMeter
	local movingRows, flexKits = groupedRows(worldId)
	-- Rows hidden under an overlay (#106), and the overlay's optional rows on phones.
	local hidden = WorldMask.skipped(worldId, lowQuality())
	local serial: { [string]: number } = {}
	for i, row in layout.instances do
		local kit = library:FindFirstChild(row[1])
		if kit and kit:IsA("Model") and hidden[i] then
			serial[row[1]] = (serial[row[1]] or 0) + 1
		elseif kit and kit:IsA("Model") then
			local root = CFrame.new(row[3], row[4], z0 + row[5]) * CFrame.Angles(0, row[7], 0)
			serial[row[1]] = (serial[row[1]] or 0) + 1
			local s = sectionOf(root.Z)
			local section = sections[s]
			if not section then
				section = { rows = {}, model = nil, built = false }
				sections[s] = section
			end
			table.insert(section.rows, {
				world = worldId,
				index = i,
				kit = kit,
				root = root,
				scale = row[6],
				grouped = movingRows[i] == true or flexKits[row[1]] == true,
				serial = serial[row[1]],
			})
		end
	end
end

-- Whether players bump into this row (Config/WorldScenery Solid).
local function isSolid(r: Row): boolean
	if r.grouped or r.root.Z < Cfg.SolidFromZ then
		return false
	end
	for _, word in Cfg.Solid do
		if string.find(r.kit.Name, word, 1, true) then
			return true
		end
	end
	return false
end

-- The plain block for this row, if its kit has one (Config/WorldScenery SolidBlocks).
local function addBlock(r: Row, parent: Instance)
	if r.grouped or r.root.Z < Cfg.SolidFromZ then
		return
	end
	for word, share in Cfg.SolidBlocks do
		if string.find(r.kit.Name, word, 1, true) then
			local box, size = r.kit:GetBoundingBox()
			local block = Instance.new("Part")
			block.Name = "Block"
			block.Anchored = true
			block.Transparency = 1
			block.CanQuery = false
			block.CanTouch = false
			block.CastShadow = false
			block.Size = Vector3.new(size.X * share[1], size.Y + Cfg.BlockDepth, size.Z * share[2]) * r.scale
			block.CFrame = r.root * CFrame.new((box.Position - Vector3.new(0, Cfg.BlockDepth / 2, 0)) * r.scale)
			block.Parent = parent
			return
		end
	end
end

-- Builds one section, yielding every `budget` parts. Returns false if it was cleared meanwhile.
local function build(s: number, section: Section, budget: number): boolean
	local model = Instance.new("Model")
	model.Name = "Section_" .. s
	section.model = model
	local made = 0
	for _, r in section.rows do
		local holder: Instance = model
		if r.grouped then
			local group = Instance.new("Model")
			group.Name = r.kit.Name
			group:SetAttribute("World", r.world)
			group:SetAttribute("Row", r.index)
			group:SetAttribute("Kit", r.kit.Name)
			group:SetAttribute("Root", r.root)
			holder = group
		end
		-- Astra's building variety (#97): repaint, stretch and detail by the row's serial per kit.
		local palette, height = Architecture.details(r.kit.Name, r.serial, r.root, r.scale, holder)
		local stretch = Vector3.new(r.scale, r.scale * height, r.scale)
		local solid = isSolid(r)
		addBlock(r, holder)
		for _, template in r.kit:GetChildren() do
			if template:IsA("BasePart") then
				local p = template:Clone()
				local offset = template.CFrame
				p.Size *= stretch
				local paint = template:GetAttribute("Paint")
				if palette and type(paint) == "string" and palette[paint] then
					p.Color = palette[paint]
				end
				if palette and p.Material == Enum.Material.Neon then
					p.Color = p.Color:Lerp(Color3.fromRGB(90, 66, 50), 0.34)
				end
				p.CFrame = r.root * (offset.Rotation + offset.Position * stretch)
				p.CanCollide = solid
				p.Parent = holder
				made += 1
			end
		end
		if holder ~= model then
			holder.Parent = model
		end
		if made >= budget then
			-- Parent what exists so far, then carry on next frame.
			if not model.Parent then
				model.Parent = folder
			end
			task.wait()
			made = 0
			if section.model ~= model then
				model:Destroy()
				return false
			end
		end
	end
	model.Parent = folder
	section.built = true
	return true
end

local function clear(section: Section)
	if section.model then
		section.model:Destroy()
	end
	section.model = nil
	section.built = false
end

function WorldScenery.start()
	folder = Instance.new("Folder")
	folder.Name = "WorldScenery"
	folder.Parent = workspace

	task.spawn(function()
		local kitsRoot = ReplicatedStorage:WaitForChild("WorldKits", 120)
		if not kitsRoot then
			return
		end
		for _, b in TrackConfig.Biomes do
			if b.World then
				local library = kitsRoot:WaitForChild(b.World, 60)
				if library then
					index(b.World, library, b.StartMeters)
				end
			end
		end
		-- Overlay worlds (#106): only once their kits are uploaded (Shared/WorldMask).
		for _, o in TrackConfig.Overlays do
			if WorldMask.ready(o.World) then
				local library = kitsRoot:WaitForChild(o.World, 60)
				if library then
					index(o.World, library, o.StartMeters)
				end
			end
		end

		local low = lowQuality()
		local ahead = if low then Cfg.LowAhead else Cfg.Ahead
		local behind = if low then Cfg.LowBehind else Cfg.Behind
		local budget = if low then Cfg.LowPiecesPerFrame else Cfg.PiecesPerFrame
		local busy = false

		RunService.Heartbeat:Connect(function()
			local camera = workspace.CurrentCamera
			if busy or not camera then
				return
			end
			local z = camera.CFrame.Position.Z
			local first, last = sectionOf(z + behind), sectionOf(z - ahead)
			-- Clear what fell out of range.
			for s, section in sections do
				if (s < first or s > last) and section.model then
					clear(section)
				end
			end
			-- Build the nearest missing section first.
			local here = sectionOf(z)
			local best: number? = nil
			for s = first, last do
				local section = sections[s]
				if section and not section.model then
					if not best or math.abs(s - here) < math.abs(best - here) then
						best = s
					end
				end
			end
			if best then
				busy = true
				task.spawn(function()
					build(best :: number, sections[best :: number], budget)
					busy = false
				end)
			end
		end)
	end)
end

return WorldScenery
