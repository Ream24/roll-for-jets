--!strict
-- The one place remotes are created. Server creates them; clients wait for them.
-- One name per line, so two people adding remotes don't edit the same line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"
local NAMES = {
	"RequestRoll",
	"RequestEquip",
	"RequestUpgrade",
	"RollResult",
	"RunEnded",
	"AdminAction",
	"AdminState",
	"EnemyEvent",
}

table.insert(NAMES, "ProfileUpdated")
table.insert(NAMES, "RequestFit")
table.insert(NAMES, "HangarEvent")
table.insert(NAMES, "RollShout")
table.insert(NAMES, "RequestPlay")
table.insert(NAMES, "SetAutoRoll")
table.insert(NAMES, "SetFastSpin")
table.insert(NAMES, "RequestBoost")
table.insert(NAMES, "ClaimPlane")
table.insert(NAMES, "GemEvent")
table.insert(NAMES, "SetRollCategory")
table.insert(NAMES, "RequestMount")
table.insert(NAMES, "SetManualFire")
table.insert(NAMES, "SetTrigger")
table.insert(NAMES, "SetAudio")

local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local function get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

return {
	RequestRoll = get("RequestRoll"),
	RequestEquip = get("RequestEquip"), -- client -> server: owned part id
	RequestUpgrade = get("RequestUpgrade"), -- client -> server: upgrade id
	RollResult = get("RollResult"),
	RunEnded = get("RunEnded"), -- server -> client: { DistanceMeters, Coins, Reason, NewBest }
	AdminAction = get("AdminAction"), -- client -> server: (flag name or "Refresh", value)
	AdminState = get("AdminState"), -- server -> admin client: { [flag]: boolean }
	EnemyEvent = get("EnemyEvent"), -- server -> client: enemy spawns, hits, kills, shots (task 14)
	RequestFit = get("RequestFit"), -- client -> server: (slot id, owned part id or "" to empty it) at your build bay
	HangarEvent = get("HangarEvent"), -- server -> client: { Type = "Rolled" | "Notice", ... } from your hangar
	RollShout = get("RollShout"), -- server -> all clients: { UserId, Name, ItemId } when someone lands Mythic or up (a part or a support)
	RequestPlay = get("RequestPlay"), -- client -> server: the Play button; launches your run
	SetAutoRoll = get("SetAutoRoll"), -- client -> server: boolean, auto roll at your hangar lever
	SetFastSpin = get("SetFastSpin"), -- client -> server: boolean, fast spin: the roll show plays faster (task 57)
	RequestBoost = get("RequestBoost"), -- client -> server: fire your Boost while flying (task 48; cooldown on the server)
	ClaimPlane = get("ClaimPlane"), -- client -> server: tier id, claim that plane's Index reward; server -> client: (tier id, reward)
	GemEvent = get("GemEvent"), -- server -> client: gem trails to draw and gems picked up during a run (task 53)
	SetRollCategory = get("SetRollCategory"), -- client -> server: slot id or "All", what the parts lever rolls (task 69)
	RequestMount = get("RequestMount"), -- client -> server: (mount id, owned support id or "" to empty it) at your build bay (task 69)
	SetManualFire = get("SetManualFire"), -- client -> server: boolean, manual fire on or off (Settings, task 77)
	SetAudio = get("SetAudio"), -- client -> server: the audio mix to save (Config/AudioSettings Saved, task 83)
	SetTrigger = get("SetTrigger"), -- client -> server: boolean, the manual trigger is held (task 77)
}
