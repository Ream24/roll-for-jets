--!strict
-- Astra's biome worlds (#88): places the scenery kits from assets/scenery/motion/<World>/layout.json (#94).
-- Each world is one uploaded kit library (Config/Models Worlds), split before upload by
-- tools/upload/split_kits.py into pieces named "<Kit>__<Paint_hex|Glow_hex>[__c<N>]", all on the
-- kit's own pivot. A layout row is { kit, group, X, Y, Z, uniformScale, yawRadians } in game studs,
-- with Z local to the world's start: scale about the pivot, turn around +Y, then move to
-- (X, Y, Z + the start's z) (Astra's README, scenery guide).
--
-- The server places no scenery parts (Ream, 2026-12-21: phones streamed the world in too late at
-- flight speed and showed empty sky). It publishes each kit once, painted, to
-- ReplicatedStorage.WorldKits.<World>.<Kit>, and every client builds the scenery around its own
-- camera (client/WorldScenery). Tall kits still get one invisible
-- box in Track.Scenery on the server, a little smaller than the kit, so flying into a mesa or a tower still ends
-- the run as the old scenery did. Flat kits (water, shores) get none: the ground rule is unchanged
-- (a run ends at Flight.GroundY).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Models = require(Config:WaitForChild("Models")) :: any
local TrackConfig = require(Config:WaitForChild("Track"))
local Assets = require(script.Parent.Parent:WaitForChild("Assets"))

local Architecture = require(Shared:WaitForChild("Architecture"))
local WorldMask = require(Shared:WaitForChild("WorldMask"))
local Worlds = {}

type Piece = { part: MeshPart, offset: CFrame, paint: string }
type Kit = { pieces: { Piece }, lo: Vector3, hi: Vector3 }

local layouts = Shared:WaitForChild("Art"):WaitForChild("Worlds")

-- Rows that move (#94 motion.json): rigid and breach tracks name a layout row (one-based), flex
-- tracks a whole kit. Moving rows get no crash box, because the box would stay behind; swaying
-- (flex) kits keep theirs, since they barely move.
local function movingRows(worldId: string): ({ [number]: boolean }, { [string]: boolean })
	local rows: { [number]: boolean } = {}
	local kits: { [string]: boolean } = {}
	local motionFolder = Shared:WaitForChild("Art"):FindFirstChild("WorldMotion")
	local m = motionFolder and motionFolder:FindFirstChild(worldId)
	if not m then
		return rows, kits
	end
	local motion = require(m :: ModuleScript) :: any
	for _, track in motion.tracks or {} do
		if track.row then
			rows[track.row] = true
		end
		if track.kit then
			kits[track.kit] = true
		end
	end
	return rows, kits
end

local function colorOf(material: string): (Color3?, boolean)
	local kind, hex = string.match(material, "^(%a+)_(%x%x%x%x%x%x)$")
	if not hex then
		return nil, false
	end
	return Color3.fromHex(hex), kind == "Glow"
end

-- The kits of one library: pieces grouped by kit name, each with its offset from the kit pivot.
local function loadKits(assetId: number): { [string]: Kit }
	local kits: { [string]: Kit } = {}
	local model, problem = Assets.load(assetId)
	if not model then
		warn("[Track] Could not load world kits", assetId, problem)
		return kits
	end
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local kitName, rest = string.match(d.Name, "^(.-)__(.+)$")
			if kitName and rest then
				local material = string.match(rest, "^(.-)__c%d+$") or rest
				local part = d:Clone()
				part:ClearAllChildren()
				part.TextureID = ""
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				local color, glow = colorOf(material)
				if color then
					part.Color = color
				end
				part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
				local kit = kits[kitName]
				if not kit then
					kit = { pieces = {}, lo = Vector3.one * math.huge, hi = -Vector3.one * math.huge }
					kits[kitName] = kit
				end
				table.insert(kit.pieces, { part = part, offset = d.CFrame, paint = string.sub(material, 7) })
				local h = d.Size / 2
				kit.lo = kit.lo:Min(d.Position - h)
				kit.hi = kit.hi:Max(d.Position + h)
			end
		end
	end
	model:Destroy()
	return kits
end

-- Publishes one world's kits and builds its crash boxes. Returns how many layout rows have a kit.
-- `overlay`: an overlay world (Config/Track Overlays, #106) is looks only and gets no crash boxes.
-- Rows hidden by an overlay's mask (Shared/WorldMask) get no box either, since nothing is drawn there.
function Worlds.build(biome: { World: string?, StartMeters: number }, scenery: Instance, overlay: boolean?): number
	local worldId = biome.World
	local assetId = worldId and (Models.Worlds or {})[worldId]
	local layoutModule = worldId and layouts:FindFirstChild(worldId)
	if not worldId or type(assetId) ~= "number" or not layoutModule then
		return 0
	end
	local layout = require(layoutModule :: ModuleScript) :: any
	local kits = loadKits(assetId)
	local moving = movingRows(worldId)
	-- The templates the clients build from: one Model per kit, pieces at their offset from the pivot.
	local kitRoot = ReplicatedStorage:FindFirstChild("WorldKits")
	if not kitRoot then
		kitRoot = Instance.new("Folder")
		kitRoot.Name = "WorldKits"
		kitRoot.Parent = ReplicatedStorage
	end
	local library = Instance.new("Folder")
	library.Name = worldId
	-- How many pieces the library holds, so clients can wait until all of them have replicated
	-- (client/WorldScenery): building from a half-arrived library leaves kits half drawn.
	local pieceCount = 0
	for _, kit in kits do
		pieceCount += #kit.pieces
	end
	library:SetAttribute("Pieces", pieceCount)
	for kitName, kit in kits do
		local m = Instance.new("Model")
		m.Name = kitName
		for _, piece in kit.pieces do
			piece.part:SetAttribute("Paint", piece.paint)
			piece.part.CFrame = piece.offset
			piece.part.Parent = m
		end
		m.Parent = library
	end
	library.Parent = kitRoot
	local z0 = Flight.LaunchPosition.Z - biome.StartMeters * Flight.StudsPerMeter
	local proxyHeight = TrackConfig.WorldProxy.MinHeight
	local shrink = TrackConfig.WorldProxy.Shrink
	local placed = 0
	local serial: { [string]: number } = {}
	local hidden = WorldMask.skipped(worldId, false)
	for i, row in layout.instances do
		local kitName, x, y, z, s, yaw = row[1], row[3], row[4], row[5], row[6], row[7]
		local kit = kits[kitName]
		-- Serials count every row, hidden or not, so building variety stays the same as before.
		if kit and hidden[i] then
			serial[kitName] = (serial[kitName] or 0) + 1
		elseif kit then
			local root = CFrame.new(x, y, z0 + z) * CFrame.Angles(0, yaw, 0)
			-- Astra's building variety (#97): the client paints and details the same rows; the
			-- server only needs the height stretch so the crash box matches.
			serial[kitName] = (serial[kitName] or 0) + 1
			local _, height = Architecture.details(kitName, serial[kitName], root, s, nil)
			local stretch = Vector3.new(s, s * height, s)
			local size = (kit.hi - kit.lo) * stretch
			-- Rough width across the track after the turn, to keep boxes out of the flight lane.
			local reach = math.max(size.X, size.Z) * shrink / 2
			local cx = root:PointToWorldSpace((kit.hi + kit.lo) / 2 * s).X
			local inLane = math.abs(cx) - reach < TrackConfig.CorridorHalfWidth
			local still = not moving[i]
			if not overlay and size.Y >= proxyHeight and row[2] ~= "Sky" and still and not inLane then
				local center = (kit.hi + kit.lo) / 2 * stretch
				local proxy = Instance.new("Part")
				proxy.Name = kitName
				proxy.Anchored = true
				proxy.CanCollide = false
				proxy.CanTouch = false
				proxy.Transparency = 1
				proxy.Size = Vector3.new(size.X * shrink, size.Y * shrink, size.Z * shrink)
				proxy.CFrame = root * CFrame.new(center.X, center.Y - size.Y * (1 - shrink) / 2, center.Z)
				proxy.Parent = scenery
			end
			placed += 1
		end
		if i % 200 == 0 then
			task.wait()
		end
	end
	return placed
end

return Worlds
