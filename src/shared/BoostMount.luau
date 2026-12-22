--!strict
-- Flush housings already grip both wings on every donor. Legacy kit placement follows.
-- Where the Boost pods sit on a plane (task 48). Ream: "move the boost to the back of the plane but
-- not underneath the engine." Astra built the pods as a pair under the wings (assets/models/boosts.json:
-- mounts.Left/Right are the pylon tops). tools/boost/solve_mounts.py moved them to the tail for every
-- hull × wings × boost mix, clear of the tailplanes and gripping the hull, and wrote the result to
-- assets/models/boostMounts.json: "<Hull>|<Wings>|<Boost>" -> { kind, x, y, z, scale }.
--   kind 0: on the sides of the tail, pylons pointing into the hull.
--   kind 1: on top of the tail, pylons pointing down.
--   kind 2: under the wings, exactly where Astra built them (no move, turn or scale). Used for the
--   premium Wings donors (#87, Config/Models UnderwingBoostWings), which have a pylon under each wing
--   at the kit's own pylon top.
--   (x, y, z): where the right pod's pylon top goes; the left pod mirrors x. scale shrinks a pod
--   that only fits smaller (a few low hulls with big wings).
-- Shared: the server places the pieces, the client moves their animations and flames the same way.

local Art = script.Parent:WaitForChild("Art")
local Table = require(Art:WaitForChild("BoostMounts")) :: any
local Kits = require(Art:WaitForChild("Boosts")) :: any
local Models = require(script.Parent:WaitForChild("Config"):WaitForChild("Models")) :: any

local UNDERWING = 2
local underwingWings: { [string]: boolean } = {}
for _, tier in Models.UnderwingBoostWings or {} do
	underwingWings[tier] = true
end

local Legacy = require(Art:WaitForChild("Flames")) :: any
local BoostMount = { UNDERWING = UNDERWING }

export type Mount = { kind: number, at: Vector3, scale: number, tier: string }

local DEFAULT = { 0, 1, 0.2, 2.5, 1 }

-- The mount for a plane: hull and wings tiers ("Wooden" for the starters) and the boost's tier.
function BoostMount.find(hullTier: string, wingsTier: string, boostTier: string): Mount
	if Models.FlushBoosts[boostTier] or underwingWings[wingsTier] then
		return { kind = UNDERWING, at = Vector3.zero, scale = 1, tier = boostTier }
	end
	local row = Table[hullTier .. "|" .. wingsTier .. "|" .. boostTier] or DEFAULT
	return { kind = row[1], at = Vector3.new(row[2], row[3], row[4]), scale = row[5] or 1, tier = boostTier }
end

-- The left (-1) or right (+1) pylon top in Astra's kit.
local function pylon(tier: string, side: number): Vector3
	local kit = Kits[tier] or Kits.Common
	local m = if side > 0 then kit.mounts.Right else kit.mounts.Left
	return Vector3.new(m[1], m[2], m[3])
end

-- Which pod a point or piece of the kit belongs to: +1 right (x > 0), -1 left.
function BoostMount.side(x: number): number
	return if x >= 0 then 1 else -1
end

-- Moves a CFrame from Astra's under-wing layout (hull space) to its place on the tail.
function BoostMount.apply(mount: Mount, cf: CFrame, side: number): CFrame
	if mount.kind == UNDERWING then
		return cf
	end
	local local_ = CFrame.new(-pylon(mount.tier, side)) * cf
	local scaled = local_ - local_.Position + local_.Position * mount.scale
	local turn = if mount.kind == 0 then side * math.pi / 2 else math.pi
	return CFrame.new(mount.at.X * side, mount.at.Y, mount.at.Z) * CFrame.Angles(0, 0, turn) * scaled
end

-- The same for a point (a nozzle).
function BoostMount.point(mount: Mount, p: Vector3, side: number): Vector3
	return BoostMount.apply(mount, CFrame.new(p), side).Position
end

-- The direction a nozzle fires after the move (rotation only).
function BoostMount.direction(mount: Mount, d: Vector3, side: number): Vector3
	if mount.kind == UNDERWING then
		return d
	end
	local turn = if mount.kind == 0 then side * math.pi / 2 else math.pi
	return CFrame.Angles(0, 0, turn):VectorToWorldSpace(d)
end

-- Every boost nozzle of a tier, moved: { position, direction, side }.
function BoostMount.nozzles(mount: Mount): { { position: Vector3, direction: Vector3, side: number } }
	local out = {}
	local kit = if Models.FlushBoosts[mount.tier] then Kits[mount.tier] else Legacy[mount.tier]
	for _, n in (kit and kit.nozzles) or {} do
		local p = Vector3.new(n.position[1], n.position[2], n.position[3])
		local d = Vector3.new(n.direction[1], n.direction[2], n.direction[3])
		local side = BoostMount.side(p.X) -- by position: the import mirrors X, so names can swap
		table.insert(out, {
			position = BoostMount.point(mount, p, side),
			direction = BoostMount.direction(mount, d, side),
			side = side,
		})
	end
	return out
end

return BoostMount
