--!strict
-- Astra's hangar kits (tasks 24 and 25) as ready-to-place models. Each kit is loaded once (from
-- ServerStorage.ModelCache via Assets.load), painted from Config/HangarArt's palette, and turned
-- into pure decoration: anchored, no collision, no queries, no touch. The hangar's own invisible
-- parts keep doing the colliding, the prompts and the moving, and the kits are laid over them;
-- kits in HangarArt.Solid collide themselves and those in HangarArt.Blocks get plain blocks.
-- A kit that is missing or fails to load returns nil, and the caller keeps its stand-in geometry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Art = require(Config:WaitForChild("HangarArt"))
local Models = require(Config:WaitForChild("Models"))
local Assets = require(script.Parent.Parent:WaitForChild("Assets"))

local Kits = {}

local templates: { [string]: Model | false } = {}

local function paint(part: MeshPart)
	local key = if Art.Palette[part.Name] then part.Name else string.match(part.Name, "_([^_]+)$")
	local p = key and Art.Palette[key]
	if p then
		part.Color = p.Color
		part.Material = p.Material
		part.Transparency = p.Transparency or 0
	end
	part.TextureID = ""
end

local function template(name: string): Model?
	local cached = templates[name]
	if cached ~= nil then
		return cached or nil
	end
	local ids = (Models :: any).Hangar
	local id = ids and ids[name]
	if type(id) ~= "number" then
		templates[name] = false
		return nil
	end
	local loaded, problem = Assets.load(id)
	if not loaded then
		warn("[Hangars] Kit", name, "not loaded:", problem)
		templates[name] = false
		return nil
	end
	local kit = Instance.new("Model")
	kit.Name = name
	for _, d in loaded:GetDescendants() do
		if d:IsA("MeshPart") then
			local piece = d:Clone()
			piece:ClearAllChildren()
			paint(piece)
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Parent = kit
		end
	end
	loaded:Destroy()
	if #kit:GetChildren() == 0 then
		warn("[Hangars] Kit", name, "has no meshes")
		templates[name] = false
		return nil
	end
	-- The FBX keeps each kit's assembly datum at the origin, so the pivot is the identity.
	kit.WorldPivot = CFrame.identity
	templates[name] = kit
	return kit
end

-- True when every named kit loads; used to decide between the art and the stand-in geometry.
function Kits.ready(names: { string }): boolean
	for _, name in names do
		if not template(name) then
			return false
		end
	end
	return true
end

-- A copy of the kit with its datum at `cf`, parented to `parent`; nil if the kit isn't available.
function Kits.place(name: string, cf: CFrame, parent: Instance, scale: number?): Model?
	local t = template(name)
	if not t then
		return nil
	end
	local kit = t:Clone()
	if scale and scale ~= 1 then
		kit:ScaleTo(scale)
	end
	kit:PivotTo(cf)
	kit.Parent = parent
	return kit
end

-- Places a Config/HangarArt entry relative to a hangar's floor center.
function Kits.put(entry: Art.Place, center: Vector3, parent: Instance): Model?
	local cf = CFrame.new(center + entry.At) * CFrame.Angles(0, entry.Yaw or 0, 0)
	local kit = Kits.place(entry.Kit, cf, parent, entry.Scale)
	if kit and Art.Solid[entry.Kit] then
		for _, d in kit:GetDescendants() do
			if d:IsA("BasePart") and string.sub(d.Name, 1, 5) ~= "Floor" then
				d.CanCollide = true
			end
		end
	end
	for _, corners in if kit then Art.Blocks[entry.Kit] or {} else {} do
		local block = Instance.new("Part")
		block.Name = "Block"
		block.Anchored = true
		block.Transparency = 1
		block.CanQuery = false
		block.CanTouch = false
		block.CastShadow = false
		block.Size = corners[2] - corners[1]
		block.Position = center + (corners[1] + corners[2]) / 2
		block.Parent = kit
	end
	return kit
end

-- Hides stand-in geometry under the art: invisible, no shadow, still colliding where it did.
function Kits.hide(part: BasePart)
	part.Transparency = 1
	part.CastShadow = false
end

return Kits
