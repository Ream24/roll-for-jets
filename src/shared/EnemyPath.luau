--!strict
-- Where an enemy, bullet or bomb is at a given time. The server (hits, damage) and the client
-- (drawing) both use these, with times from workspace:GetServerTimeNow(), so they agree exactly.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local EnemiesConfig = require(Config:WaitForChild("Enemies"))

export type Spawn = {
	Id: number,
	Kind: string,
	T0: number,
	Origin: Vector3,
	Velocity: Vector3,
	Phase: number,
}

local EnemyPath = {}

function EnemyPath.position(s: Spawn, t: number): Vector3
	local dt = t - s.T0
	local p = s.Origin + s.Velocity * dt
	local kind = EnemiesConfig.Kinds[s.Kind]
	if kind and kind.Weave and kind.WeaveRate then
		p += Vector3.new(kind.Weave * math.sin(kind.WeaveRate * dt + s.Phase), 0, 0)
	end
	return p
end

-- Facing: along its velocity (enemies fly toward +Z, the player).
function EnemyPath.cframe(s: Spawn, t: number): CFrame
	local p = EnemyPath.position(s, t)
	local ahead = EnemyPath.position(s, t + 0.05)
	if (ahead - p).Magnitude < 1e-3 then
		return CFrame.lookAt(p, p + Vector3.new(0, 0, 1))
	end
	return CFrame.lookAt(p, ahead)
end

function EnemyPath.bullet(from: Vector3, dir: Vector3, t0: number, t: number): Vector3
	return from + dir * EnemiesConfig.BulletSpeed * (t - t0)
end

function EnemyPath.bomb(from: Vector3, drift: Vector3, t0: number, t: number): Vector3
	local dt = t - t0
	return from + drift * dt + Vector3.new(0, -0.5 * EnemiesConfig.BombGravity * dt * dt, 0)
end

return EnemyPath
