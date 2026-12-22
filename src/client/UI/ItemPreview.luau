--!strict
-- 3D pictures of parts and supports in the UI, from ReplicatedStorage.PartPreviews (server
-- Plane/Previews). Used by the Index, the Inventory and the build bay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemPreview = {}

-- Where the camera looks from. Supports hang under the plane, so theirs is lower: their details
-- are on the front and sides, and from above you mostly see the mounting plate.
local PART_VIEW = Vector3.new(-0.75, 1.05, -1).Unit
local SUPPORT_VIEW = Vector3.new(-1, 0.3, -0.85).Unit
local TILE_ZOOM = 0.72 -- small list tiles don't spin, so they can frame the item tighter

function ItemPreview.viewport(parent: Instance, name: string): ViewportFrame
	local v = Instance.new("ViewportFrame")
	v.Name = name
	v.BackgroundTransparency = 1
	v.Ambient = Color3.fromRGB(170, 170, 185)
	v.LightColor = Color3.fromRGB(255, 255, 255)
	v.LightDirection = Vector3.new(-1, -2, -1.5)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = v
	v.CurrentCamera = cam
	v.Parent = parent
	return v
end

-- Puts a copy of `model` in a viewport, centered on the origin and framed to fit.
-- `zoom` below 1 moves the camera closer. Returns the copy (to spin it about the origin).
function ItemPreview.show(v: ViewportFrame, model: Model, zoom: number?): Model
	for _, c in v:GetChildren() do
		if c:IsA("Model") or c:IsA("WorldModel") then
			c:Destroy()
		end
	end
	local copy = model:Clone()
	local center = copy:GetBoundingBox()
	copy:PivotTo(center:ToObjectSpace(copy:GetPivot()))
	copy.Parent = v
	local _, size = copy:GetBoundingBox()
	local radius = size.Magnitude / 2
	local cam = v.CurrentCamera :: Camera
	local dist = radius / math.sin(math.rad(cam.FieldOfView / 2)) * 0.95 * (zoom or 1)
	local from = if copy:GetAttribute("Kind") then SUPPORT_VIEW else PART_VIEW
	cam.CFrame = CFrame.lookAt(from * dist, Vector3.zero)
	return copy
end

-- Shows an item by id, now or once the server has sent its preview.
function ItemPreview.item(v: ViewportFrame, id: string)
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("PartPreviews", 60)
		local model = folder and folder:WaitForChild(id, 60)
		if model and model:IsA("Model") and v.Parent then
			ItemPreview.show(v, model, TILE_ZOOM)
		end
	end)
end

return ItemPreview
