--!strict
-- Support combat (task 69): the server side of every fitted support during a run. Enemies (server
-- Enemies) owns the enemies and their shots and calls step() every frame; this decides what each
-- support hits. Kinds and numbers: Config/Supports. The client draws it (client/Supports) from the
-- events sent here, plus the Hit and Kill events Enemies sends for the damage.
--
--   Gun      every 1/Rate s: the nearest enemy in its forward cone takes Damage
--   Missile  every 1/Rate s, with an enemy in its lock cone: a homing missile; on impact (or when
--            it runs out of time) everything within Splash is hurt (the target fully, others 60%)
--   Beam     Rate ticks a second at the nearest enemy in its cone, piercing up to Pierce enemies
--            along the line
--   Flak     every 1/Rate s: a shell bursts at the nearest enemy in its cone (Splash like missiles)
--   Drone    every 1/Rate s: the nearest enemy within Range in any direction
--   Defense  every 1/Rate s: shoots down the nearest enemy bullet or bomb within Range

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SupportsConfig = require(Shared:WaitForChild("Config"):WaitForChild("Supports"))
local Supports = require(Shared:WaitForChild("Supports"))

local SPLASH_SHARE = 0.6 -- damage to enemies caught in a blast that weren't its target

export type Loadout = {
	{
		mountId: string,
		offset: CFrame, -- hull root -> muzzle
		stats: Supports.Stats,
	}
}

-- What Enemies hands to step(): each living enemy's position and hit size, and the enemy shots.
export type Target = { pos: Vector3, radius: number }
export type EnemyShot = { id: number, pos: Vector3 }

type Missile = {
	id: number,
	pos: Vector3,
	vel: Vector3,
	target: number?,
	t0: number,
	damage: number,
	splash: number,
	turn: number,
}

type MountState = {
	mountId: string,
	offset: CFrame,
	stats: Supports.Stats,
	nextFire: number,
	beamTarget: number?,
}

export type Handle = {
	step: (
		self: Handle,
		now: number,
		hull: CFrame,
		targets: { [number]: Target },
		shots: { EnemyShot },
		hurt: (id: number, damage: number) -> (),
		removeShot: (id: number) -> ()
	) -> (),
	stop: (self: Handle) -> (),
}

local Combat = {}

local nextMissile = 0

-- The nearest target within `range` of `from` whose direction is inside `cone` degrees of `look`
-- (nil cone: any direction). Bigger enemies are easier to hit: the cone widens by their size.
local function nearest(
	targets: { [number]: Target },
	from: Vector3,
	look: Vector3,
	range: number,
	cone: number?
): (number?, Target?)
	local cosCone = if cone then math.cos(math.rad(cone)) else -2
	local bestId, best, bestDist = nil, nil, math.huge
	for id, t in targets do
		local offset = t.pos - from
		local dist = offset.Magnitude
		if dist <= 0 or dist > range or dist >= bestDist then
			continue
		end
		if cone then
			local widened = math.min(cosCone, math.cos(math.atan(t.radius / dist)))
			if offset.Unit:Dot(look) < widened then
				continue
			end
		end
		bestId, best, bestDist = id, t, dist
	end
	return bestId, best
end

-- Hurts everything within `radius` of `at`: `primary` takes full damage, the rest SPLASH_SHARE.
local function blast(
	targets: { [number]: Target },
	at: Vector3,
	radius: number,
	damage: number,
	primary: number?,
	hurt: (number, number) -> ()
)
	for id, t in targets do
		if id == primary then
			hurt(id, damage)
		elseif (t.pos - at).Magnitude <= radius + t.radius then
			hurt(id, damage * SPLASH_SHARE)
		end
	end
end

-- `send` delivers one event to the pilot's client (Enemies passes its EnemyEvent sender).
function Combat.new(loadout: Loadout, send: (msg: { [string]: any }) -> ()): Handle
	local mounts: { MountState } = {}
	for _, m in loadout do
		table.insert(
			mounts,
			{ mountId = m.mountId, offset = m.offset, stats = m.stats, nextFire = 0, beamTarget = nil }
		)
	end
	local missiles: { Missile } = {}
	local last: number? = nil
	local stopped = false

	local handle = {} :: Handle

	function handle.step(_self, now, hull, targets, shots, hurt, removeShot)
		if stopped then
			return
		end
		local dt = if last then math.clamp(now - last, 0, 0.1) else 0
		last = now
		local look = hull.LookVector

		for _, m in mounts do
			local st = m.stats
			local muzzle = (hull * m.offset).Position
			local fire = st.Fire

			if fire == "Beam" then
				-- A steady beam: retarget every tick, tell the client only when the target changes.
				if now >= m.nextFire then
					m.nextFire = now + 1 / st.Rate
					local id, t = nearest(targets, muzzle, look, st.Range, st.Cone)
					if id and t then
						hurt(id, st.Damage)
						-- Pierce: more enemies close to the line, beyond the first.
						local dir = (t.pos - muzzle).Unit
						local extra = st.Pierce - 1
						for otherId, o in targets do
							if extra <= 0 then
								break
							end
							if otherId ~= id then
								local rel = o.pos - muzzle
								local along = rel:Dot(dir)
								if
									along > 0
									and along <= st.Range
									and (rel - dir * along).Magnitude <= o.radius + 2
								then
									hurt(otherId, st.Damage)
									extra -= 1
								end
							end
						end
					end
					if id ~= m.beamTarget then
						m.beamTarget = id
						send({ Type = "Beam", Mount = m.mountId, Target = id or 0 })
					end
				end
				continue
			end

			if now < m.nextFire then
				continue
			end
			if fire == "Gun" then
				m.nextFire = now + 1 / st.Rate
				local id = nearest(targets, muzzle, look, st.Range, st.Cone)
				if id then
					hurt(id, st.Damage)
				end
			elseif fire == "Missile" then
				local id, t = nearest(targets, muzzle, look, st.Range, st.Cone)
				if id and t then
					m.nextFire = now + 1 / st.Rate
					nextMissile += 1
					table.insert(missiles, {
						id = nextMissile,
						pos = muzzle,
						vel = look * st.Speed,
						target = id,
						t0 = now,
						damage = st.Damage,
						splash = st.Splash,
						turn = st.Turn,
					})
					send({
						Type = "Missile",
						Id = nextMissile,
						Mount = m.mountId,
						Target = id,
						T0 = now,
						Speed = st.Speed,
						Turn = st.Turn,
					})
				end
			elseif fire == "Flak" then
				local id, t = nearest(targets, muzzle, look, st.Range, st.Cone)
				if id and t then
					m.nextFire = now + 1 / st.Rate
					blast(targets, t.pos, st.Splash, st.Damage, id, hurt)
					send({ Type = "Flak", Mount = m.mountId, At = t.pos, Splash = st.Splash })
				end
			elseif fire == "Drone" then
				local id = nearest(targets, hull.Position, look, st.Range, nil)
				if id then
					m.nextFire = now + 1 / st.Rate
					hurt(id, st.Damage)
					send({ Type = "Zap", Mount = m.mountId, Target = id })
				end
			elseif fire == "Defense" then
				local bestShot, bestDist = nil, st.Range
				for _, s in shots do
					local d = (s.pos - hull.Position).Magnitude
					if d < bestDist then
						bestShot, bestDist = s, d
					end
				end
				if bestShot then
					m.nextFire = now + 1 / st.Rate
					removeShot(bestShot.id)
					send({ Type = "Intercept", Mount = m.mountId, Shot = bestShot.id, At = bestShot.pos })
				end
			end
		end

		-- Missiles in the air: turn toward the target, fly, burst on contact or when time is up.
		for i = #missiles, 1, -1 do
			local ms = missiles[i]
			local t = ms.target and targets[ms.target]
			if not t then
				-- Target gone: lock the nearest enemy ahead of the missile, else fly straight.
				local id = nearest(targets, ms.pos, ms.vel.Unit, 400, 60)
				ms.target = id
				t = id and targets[id]
			end
			local speed = ms.vel.Magnitude
			if t then
				local want = (t.pos - ms.pos).Unit
				local have = ms.vel.Unit
				local angle = math.acos(math.clamp(have:Dot(want), -1, 1))
				local maxTurn = ms.turn * dt
				local dir = if angle <= maxTurn or angle < 1e-4 then want else (have:Lerp(want, maxTurn / angle)).Unit
				ms.vel = dir * speed
			end
			ms.pos += ms.vel * dt
			local hit = t ~= nil and (t.pos - ms.pos).Magnitude <= t.radius + 3
			if hit or now - ms.t0 > SupportsConfig.MissileLifetime then
				blast(targets, ms.pos, ms.splash, ms.damage, if hit then ms.target else nil, hurt)
				send({ Type = "Blast", Id = ms.id, At = ms.pos, Splash = ms.splash })
				table.remove(missiles, i)
			end
		end
	end

	function handle.stop(_self)
		stopped = true
		table.clear(missiles)
	end

	return handle
end

return Combat
