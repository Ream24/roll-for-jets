--!strict
-- Astra's biome worlds (#88): places the scenery kits from assets/scenery/motion/<World>/layout.json (#94).
-- Each world is one uploaded kit library (Config/Models Worlds), split before upload by
-- tools/upload/split_kits.py into pieces named "<Kit>__<Paint_hex|Glow_hex>[__c<N>]", all on the
-- kit's own pivot. A layout row is { kit, group, X, Y, Z, uniformScale, yawRadians } in game studs,
-- with Z local to the world's start: scale about the pivot, turn around +Y, then move to
-- (X, Y, Z + the start's z) (Astra's README, scenery guide).
--
-- Everything placed here is looks only (no collision, queries or touch) and goes in Track.Decor,
-- one model per 500 m section so streaming loads a section whole. Tall kits also get one invisible
-- box in Track.Scenery, a little smaller than the kit, so flying into a mesa or a tower still ends
-- the run as the old scenery did. Flat kits (water, shores) get none: the ground rule is unchanged
-- (a run ends at Flight.GroundY).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Flight = require(Config:WaitForChild("Flight"))
local Models = require(Config:WaitForChild("Models")) :: any
local TrackConfig = require(Config:WaitForChild("Track"))
local Assets = require(script.Parent.Parent:WaitForChild("Assets"))

local Architecture = require(script.Parent:WaitForChild("Architecture"))
local Worlds = {}

type Piece = { part: MeshPart, offset: CFrame, paint: string }
type Kit = { pieces: { Piece }, lo: Vector3, hi: Vector3 }

local SECTION_STUDS = 1750 -- 500 m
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

local function section(decor: Instance, world: string, index: number): Model
	local name = `{world}_{index}`
	local existing = decor:FindFirstChild(name)
	if existing then
		return existing :: Model
	end
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = decor
	return m
end

-- Builds one world's layout. Returns how many kits it placed.
function Worlds.build(biome: TrackConfig.Biome, decor: Instance, scenery: Instance): number
	local worldId = biome.World
	local assetId = worldId and (Models.Worlds or {})[worldId]
	local layoutModule = worldId and layouts:FindFirstChild(worldId)
	if not worldId or type(assetId) ~= "number" or not layoutModule then
		return 0
	end
	local layout = require(layoutModule :: ModuleScript) :: any
	local kits = loadKits(assetId)
	local moving, flexKits = movingRows(worldId)
	local z0 = Flight.LaunchPosition.Z - biome.StartMeters * Flight.StudsPerMeter
	local proxyHeight = TrackConfig.WorldProxy.MinHeight
	local shrink = TrackConfig.WorldProxy.Shrink
	local placed = 0
	local serial: { [string]: number } = {}
	for i, row in layout.instances do
		local kitName, x, y, z, s, yaw = row[1], row[3], row[4], row[5], row[6], row[7]
		local kit = kits[kitName]
		if kit then
			local root = CFrame.new(x, y, z0 + z) * CFrame.Angles(0, yaw, 0)
			local holder: Instance = section(decor, worldId, math.floor(-z / SECTION_STUDS))
			-- Moving rows and swaying kits get their own model, so client/WorldMotion can find and
			-- move them locally. Root is the row's rest pivot; the pieces keep their offsets from it.
			if moving[i] or flexKits[kitName] then
				local group = Instance.new("Model")
				group.Name = kitName
				group:SetAttribute("World", worldId)
				group:SetAttribute("Row", i)
				group:SetAttribute("Kit", kitName)
				group:SetAttribute("Root", root)
				group.Parent = holder
				holder = group
			end
			serial[kitName] = (serial[kitName] or 0) + 1
			local palette, height = Architecture.details(kitName, serial[kitName], root, s, holder)
			local stretch = Vector3.new(s, s * height, s)
			for _, piece in kit.pieces do
				local p = piece.part:Clone()
				p.Size *= stretch
				if palette and palette[piece.paint] then
					p.Color = palette[piece.paint]
				end
				if palette and p.Material == Enum.Material.Neon then
					p.Color = p.Color:Lerp(Color3.fromRGB(90, 66, 50), 0.34)
				end
				p.CFrame = root * (piece.offset.Rotation + piece.offset.Position * stretch)
				p.Parent = holder
			end
			local size = (kit.hi - kit.lo) * stretch
			-- Rough width across the track after the turn, to keep boxes out of the flight lane.
			local reach = math.max(size.X, size.Z) * shrink / 2
			local cx = root:PointToWorldSpace((kit.hi + kit.lo) / 2 * s).X
			local inLane = math.abs(cx) - reach < TrackConfig.CorridorHalfWidth
			local still = not moving[i]
			if size.Y >= proxyHeight and row[2] ~= "Sky" and still and not inLane then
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
