--!strict
-- Plays one of the 4x4 flipbook sheets from Config/Vfx on an ImageLabel, tinted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Vfx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Vfx"))

local FRAMES = 16

local Flipbook = {}

-- A centered, square label playing the sheet. Looping sheets play until the label is destroyed;
-- one-shots destroy their label at the end. With `still`, a loop shows its first frame and a
-- one-shot shows nothing (returns nil).
function Flipbook.label(
	parent: GuiObject,
	sheetId: string,
	color: Color3,
	pixels: number,
	zIndex: number,
	still: boolean
): ImageLabel?
	local sheet = Vfx.Sheets[sheetId]
	if not sheet or (still and not sheet.Loop) then
		return nil
	end
	local frame = sheet.Size / 4
	local label = Instance.new("ImageLabel")
	label.Name = sheetId
	label.BackgroundTransparency = 1
	label.Image = sheet.Image
	label.ImageColor3 = color
	label.ImageRectSize = Vector2.new(frame, frame)
	label.ImageRectOffset = Vector2.zero
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(pixels, pixels)
	label.ZIndex = zIndex
	label.Parent = parent
	if still then
		return label
	end

	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if not label.Parent then
			connection:Disconnect()
			return
		end
		local index = math.floor((os.clock() - started) * sheet.Fps)
		if index >= FRAMES then
			if not sheet.Loop then
				connection:Disconnect()
				label:Destroy()
				return
			end
			index %= FRAMES
		end
		label.ImageRectOffset = Vector2.new(index % 4, index // 4) * frame
	end)
	label.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return label
end

return Flipbook
