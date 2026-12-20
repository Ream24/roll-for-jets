--!strict
-- Gem pickups (tasks 53, 54), server side. Each run places single big gems ahead of the plane,
-- each with a distance-based multiplier; the server decides where they are and which ones the
-- plane flew through. Clients only draw them (src/client/Gems), told through GemEvent.
--
-- Run (src/server/Run) calls Gems.begin when a run starts, :step every frame with the hull and the
-- distance flown, and :stop when the run ends. :step returns the gem value picked up this frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Gems"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Track = require(script.Parent:WaitForChild("Track"))

export type Handle = {
	step: (self: Handle, hull: CFrame, meters: number) -> number,
	stop: (self: Handle) -> (),
}

type Gem = { at: Vector3, value: number }

local Gems = {}
local nextId = 0

local function send(player: Player, msg: { [string]: any })
	if player.Parent then
		Remotes.GemEvent:FireClient(player, msg)
	end
end

local function spacingAt(meters: number): number
	for _, band in Config.Spacing do
		if meters < band.UpTo then
			return band.Every
		end
	end
	return Config.Spacing[#Config.Spacing].Every
end

-- The multiplier tier for a distance (the last tier whose FromMeters has been passed).
function Gems.tierAt(meters: number): (number, number)
	local index = 1
	for i, tier in Config.Tiers do
		if meters >= tier.FromMeters then
			index = i
		end
	end
	return index, Config.Tiers[index].Multiplier
end

function Gems.begin(player: Player): Handle
	local rng = Random.new()
	local gems: { [number]: Gem } = {}
	local nextMeters = Config.FirstAtMeters
	local stopped = false
	local handle = {} :: Handle

	local function place(hull: CFrame, meters: number)
		nextId += 1
		local pos = hull.Position
		-- Near the plane's current height and side, AheadStuds along the track: always reachable.
		local at = Vector3.new(
			pos.X + rng:NextNumber(-Config.SideReach, Config.SideReach),
			math.clamp(
				pos.Y + rng:NextNumber(-Config.SideReach, Config.SideReach) * 0.6,
				Config.MinAltitude,
				Config.MaxAltitude
			),
			pos.Z - Config.AheadStuds
		)
		-- Never inside scenery (canyon walls, arches): fall back to the plane's own line.
		if Track.hits(CFrame.new(at), Vector3.one * Config.Size) then
			at = Vector3.new(pos.X, pos.Y, at.Z)
		end
		local tier, multiplier = Gems.tierAt(meters)
		local value = Config.BaseValue * multiplier
		gems[nextId] = { at = at, value = value }
		send(player, { Type = "Gem", Id = nextId, At = at, Tier = tier, Value = value })
	end

	function handle.step(_self: Handle, hull: CFrame, meters: number): number
		if stopped then
			return 0
		end
		while meters >= nextMeters do
			place(hull, meters)
			nextMeters += spacingAt(meters)
		end
		local pos = hull.Position
		local picked = 0
		for id, gem in gems do
			if (gem.at - pos).Magnitude <= Config.PickupRadius then
				gems[id] = nil
				picked += gem.value
				send(player, { Type = "Take", Id = id, Value = gem.value })
			elseif gem.at.Z > pos.Z + Config.DespawnBehind then
				gems[id] = nil -- flown past; the client drops it on its own
			end
		end
		return picked
	end

	function handle.stop(_self: Handle)
		if stopped then
			return
		end
		stopped = true
		table.clear(gems)
		send(player, { Type = "Clear" })
	end

	return handle
end

return Gems
