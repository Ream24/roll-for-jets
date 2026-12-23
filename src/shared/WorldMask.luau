--!strict
-- Overlay worlds (Kestrel Air Station, #106): a world laid on top of another, which hides some of
-- the rows under it. The server (Track/Worlds) and every client (WorldScenery) ask here which
-- layout rows to leave out, so crash boxes and visuals always agree.
--
-- Each overlay in Config/Track Overlays names the world it replaces rows in. Its mask is
-- Shared.Art.WorldMasks.<Overlay> (assets/scenery/<overlay>/replace.json, one-based rows of the
-- replaced world's layout) and its phone mask Shared.Art.WorldMobile.<Overlay> (mobile.json,
-- one-based rows of the overlay itself). A mask only applies once the overlay's kit library has
-- an asset id in Config/Models Worlds, so the old scenery stays until the new one can load.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Models = require(Config:WaitForChild("Models")) :: any
local TrackConfig = require(Config:WaitForChild("Track"))

local WorldMask = {}

local function rowsOf(folderName: string, name: string): { [number]: boolean }
	local set: { [number]: boolean } = {}
	local folder = Shared:WaitForChild("Art"):FindFirstChild(folderName)
	local m = folder and folder:FindFirstChild(name)
	if m then
		local data = require(m :: ModuleScript) :: any
		for _, i in data.skipRowsOneBased or {} do
			set[i] = true
		end
	end
	return set
end

-- True when the world's kit library has been uploaded (Config/Models Worlds).
function WorldMask.ready(worldId: string): boolean
	return type((Models.Worlds or {})[worldId]) == "number"
end

-- Rows of `worldId`'s layout to leave out. `low`: phones and low graphics also drop the
-- overlay's optional rows.
function WorldMask.skipped(worldId: string, low: boolean): { [number]: boolean }
	local skip: { [number]: boolean } = {}
	for _, o in TrackConfig.Overlays do
		if o.Replaces == worldId and WorldMask.ready(o.World) then
			for i in rowsOf("WorldMasks", o.World) do
				skip[i] = true
			end
		end
		if o.World == worldId and low then
			for i in rowsOf("WorldMobile", o.World) do
				skip[i] = true
			end
		end
	end
	return skip
end

return WorldMask
