--!strict
-- Gem pickups (task 53), server side. Each run lays trails of gems ahead of the plane; the server
-- decides where they are and which ones the plane flew through. Clients only draw them
-- (src/client/Gems), told through GemEvent.
--
-- Run (src/server/Run) calls Gems.begin when a run starts, :step every frame with the hull and the
-- distance flown, and :stop when the run ends. :step returns the gem value picked up this frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("Gems"))
local Remotes = require(Shared:WaitForChild("Remotes"))

export type Handle = {
	step: (self: Handle, hull: CFrame, meters: number) -> number,
	stop: (self: Handle) -> (),
}

type Gem = { at: Vector3, value: number, taken: boolean }
type Trail = { id: number, gems: { Gem }, lastZ: number }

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

-- Points of one trail starting at `start`, heading toward -Z.
local function shape(kind: string, start: Vector3, rng: Random): { Vector3 }
	local points = {}
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	for i = 0, Config.TrailLength - 1 do
		local f = i / math.max(1, Config.TrailLength - 1)
		local offset = Vector3.zero
		if kind == "Arc" then
			offset = Vector3.new(0, math.sin(f * math.pi) * 14, 0)
		elseif kind == "Slalom" then
			offset = Vector3.new(math.sin(f * math.pi * 2) * 12 * side, 0, 0)
		elseif kind == "Climb" then
			offset = Vector3.new(0, (f - 0.5) * 24 * side, 0)
		end
		table.insert(points, start + offset + Vector3.new(0, 0, -i * Config.GemGap))
	end
	return points
end

function Gems.begin(player: Player): Handle
	local rng = Random.new()
	local trails: { [number]: Trail } = {}
	local count = 0
	local nextMeters = Config.FirstAtMeters
	local stopped = false
	local handle = {} :: Handle

	local function lay(hull: CFrame, meters: number)
		count += 1
		nextId += 1
		local pos = hull.Position
		-- Place the trail where the plane will be AheadStuds later: along the track, near the
		-- plane's current height and side, so it is always reachable.
		local z = pos.Z - Config.AheadStuds
		local start = Vector3.new(
			pos.X + rng:NextNumber(-Config.SideReach, Config.SideReach),
			math.clamp(
				pos.Y + rng:NextNumber(-Config.SideReach, Config.SideReach) * 0.6,
				Config.MinAltitude,
				Config.MaxAltitude
			),
			z
		)
		local kind = Config.Shapes[rng:NextInteger(1, #Config.Shapes)]
		local points = shape(kind, start, rng)
		local value = 1 + math.floor(meters / Config.ValueEveryMeters)
		local gems: { Gem } = {}
		local values = {}
		for i, p in points do
			local big = i == #points and count % Config.BigEvery == 0
			local v = if big then value * Config.BigMultiplier else value
			gems[i] = { at = p, value = v, taken = false }
			values[i] = v
		end
		trails[nextId] = { id = nextId, gems = gems, lastZ = points[#points].Z }
		send(player, { Type = "Trail", Id = nextId, Points = points, Values = values })
	end

	function handle.step(_self: Handle, hull: CFrame, meters: number): number
		if stopped then
			return 0
		end
		while meters >= nextMeters do
			lay(hull, meters)
			nextMeters += spacingAt(meters)
		end
		local pos = hull.Position
		local picked = 0
		for id, trail in trails do
			for i, gem in trail.gems do
				if not gem.taken and (gem.at - pos).Magnitude <= Config.PickupRadius then
					gem.taken = true
					picked += gem.value
					send(player, { Type = "Take", Id = id, Index = i, Value = gem.value })
				end
			end
			-- Flown past the whole trail: forget it (the client fades it out on its own).
			if trail.lastZ > pos.Z + Config.DespawnBehind then
				trails[id] = nil
			end
		end
		return picked
	end

	function handle.stop(_self: Handle)
		if stopped then
			return
		end
		stopped = true
		table.clear(trails)
		send(player, { Type = "Clear" })
	end

	return handle
end

return Gems
