--!strict
-- Runs (task 6): launching from the pad, fuel, server-checked distance, ending, and the payout.
--
-- A run: the player presses Play (or the "Fly" prompt on the launch pad). The server builds their plane
-- (Plane.build), seats them in its PilotSeat, gives them physics ownership and lets the client fly
-- it (src/client/Flight). The server keeps the numbers that matter: fuel left, and the furthest
-- distance reached along the track (-Z), which may only grow as fast as the plane's speed allows.
-- The run ends when the plane drops to the ground, the pilot leaves the seat, or the player leaves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local Slots = require(Config:WaitForChild("Slots"))
local Flight = require(Config:WaitForChild("Flight"))
local Game = require(Config:WaitForChild("Game"))
local BoostConfig = require(Config:WaitForChild("Boost"))
local PlaneStats = require(Shared:WaitForChild("PlaneStats"))
local Taxi = require(Shared:WaitForChild("Taxi"))
local Launch = require(Config:WaitForChild("Launch"))
local Tree = require(Config:WaitForChild("SkillTree"))
local sapphireRng = Random.new()
local Remotes = require(Shared:WaitForChild("Remotes"))
local Lava = require(Shared:WaitForChild("Lava"))
local LavaConfig = require(Config:WaitForChild("Lava"))
local Plane = require(script.Parent:WaitForChild("Plane"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local Track = require(script.Parent:WaitForChild("Track"))
local Enemies = require(script.Parent:WaitForChild("Enemies"))
local GemTrails = require(script.Parent:WaitForChild("Gems"))
local ServerSupports = require(script.Parent:WaitForChild("Supports"))

type Active = {
	player: Player,
	model: Model,
	seat: VehicleSeat,
	speed: number,
	fuelMax: number,
	fuelLeft: number,
	startZ: number,
	progress: number, -- studs along the track, server-checked
	elapsed: number,
	ending: boolean,
	assisted: boolean, -- an admin flag helped this run; it never sets a best distance
	health: number,
	healthMax: number,
	enemies: Enemies.Handle,
	gems: GemTrails.Handle, -- gem trails along the route (task 53)
	gemsPicked: number,
	bounty: number,
	kills: number,
	-- Boost (task 48): nil when no Boost part is fitted.
	boost: BoostConfig.Burst?,
	boostUntil: number, -- os.clock() when the current burst ends
	boostReady: number, -- os.clock() when the next burst may start
	boostSlack: number, -- extra studs the distance cap allows for bursts so far
	lavaHits: { [string]: boolean }, -- "<stream>:<eruption>" already hit (#94), one hit each
}

-- The plane's body for crash checks against the track's scenery (a little smaller than it looks).
local CRASH_BOX = Vector3.new(6, 2.5, 9)

local Run = {}
local active: { [Player]: Active } = {}
local launching: { [Player]: boolean } = {} -- taking off down the runway (task 22)
local GROUND_Y = 0.35 -- top of the hangar slab and apron

local function data(): any?
	local m = script.Parent:FindFirstChild("Data")
	if m then
		return require(m) :: any
	end
	return nil
end

local function equippedFor(player: Player): { [string]: string }
	local Data = data()
	local profile = Data and Data.get(player)
	return if profile then profile.Equipped else {}
end

local function addFlightRig(model: Model): VehicleSeat
	local hull = model.PrimaryPart :: BasePart
	local seat = Instance.new("VehicleSeat")
	seat.Name = "PilotSeat"
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.Massless = true
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.HeadsUpDisplay = false
	seat.CFrame = hull.CFrame * CFrame.new(0, 0.9, -0.4)
	seat.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hull
	weld.Part1 = seat
	weld.Parent = seat

	-- The client drives these two (it owns the plane's physics).
	local att = Instance.new("Attachment")
	att.Name = "FlightAttachment"
	att.Parent = hull
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "FlightVelocity"
	velocity.Attachment0 = att
	velocity.MaxForce = math.huge
	velocity.VectorVelocity = Vector3.zero
	velocity.Parent = hull
	local align = Instance.new("AlignOrientation")
	align.Name = "FlightAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxTorque = math.huge
	align.Responsiveness = 25
	align.CFrame = hull.CFrame
	align.Parent = hull
	return seat
end

local function finish(run: Active, reason: string)
	if run.ending then
		return
	end
	run.ending = true
	active[run.player] = nil
	run.player:SetAttribute("Flying", false)

	local meters = math.floor(run.progress / Flight.StudsPerMeter)
	run.enemies:stop()
	run.gems:stop()
	-- Whole percentages keep 45 coins at +40% from flooring to 62 instead of 63.
	local Upgrades = require(script.Parent.Upgrades) :: any
	local percent = math.round(Upgrades.multiplier(run.player, "CoinBonus") * 100)
	local bounty = math.floor(run.bounty * Upgrades.multiplier(run.player, "BountyBonus"))
	local coins = math.floor(meters * Game.Economy.CoinsPerDistance * percent / 100) + bounty
	-- Skill tree currencies (task 52, Config/SkillTree Economy): gems every run; sapphires are rare,
	-- a small chance per kill plus one per new distance milestone.
	local economy = Tree.Economy
	local gems = math.floor(
		(math.floor(meters / economy.GemsPerMeters) + run.kills * economy.GemsPerKill + run.gemsPicked)
			* Upgrades.multiplier(run.player, "GemBonus")
	)
	local sapphires = 0
	local chance = economy.SapphireKillChance * Upgrades.multiplier(run.player, "SapphireChance")
	for _ = 1, run.kills do
		if sapphireRng:NextNumber() < chance then
			sapphires += 1
		end
	end
	local newBest = false
	local Data = data()
	if Data and run.player.Parent then
		Data.addCoins(run.player, coins)
		if not run.assisted then
			local before = (Data.get(run.player) or {}).BestDistance or 0
			newBest = Data.setBestDistance(run.player, meters)
			if newBest then
				local every = economy.SapphireEveryMeters
				sapphires += math.max(0, math.floor(meters / every) - math.floor(before / every))
			end
		end
		Data.addCurrency(run.player, "Gems", gems)
		Data.addCurrency(run.player, "Sapphires", sapphires)
	end
	if run.player.Parent then
		Remotes.RunEnded:FireClient(run.player, {
			DistanceMeters = meters,
			Coins = coins,
			Reason = reason,
			NewBest = newBest,
			Kills = run.kills,
			Bounty = bounty,
			Gems = gems,
			Sapphires = sapphires,
		})
	end

	local character = run.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
	run.model:Destroy()
	if run.player.Parent then
		run.player.ReplicationFocus = nil
		task.delay(1.5, function()
			if run.player.Parent and not active[run.player] then
				run.player:LoadCharacter()
			end
		end)
	end
end

function Run.launch(player: Player): boolean
	if active[player] or launching[player] then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end

	local equipped = equippedFor(player)
	-- Building from scratch: no flying until the required slots are fitted (Config/Build).
	local missing = PlaneStats.missing(equipped)
	if #missing > 0 then
		local names = {}
		for _, slotId in missing do
			table.insert(names, Slots.ById[slotId].Name)
		end
		Remotes.HangarEvent:FireClient(player, {
			Type = "Notice",
			Text = Build.Text.Missing:format(table.concat(names, ", ")),
		})
		return false
	end
	local stats = PlaneStats.compute(equipped)
	-- Supports on the open mounts (task 69): hung on the plane, and the combat loadout below.
	local Data = data()
	local profile = Data and Data.get(player)
	local mounts = if profile then ServerSupports.fitted(profile) else {}
	local model = Plane.build(equipped, mounts)
	model.Name = player.Name .. "_Plane"
	-- Skill tree stat bonuses (task 52): each stat times 1 + its nodes' bonus.
	local Upgrades = require(script.Parent.Upgrades) :: any
	for _, stat in { "Thrust", "Handling", "Fuel", "Health" } do
		local value = (stats :: any)[stat] * Upgrades.multiplier(player, stat);
		(stats :: any)[stat] = value
		model:SetAttribute(stat, value)
	end
	local seat = addFlightRig(model)
	local fuelMax =
		Flight.soften(Flight.BaseFuelSeconds + stats.Fuel * Flight.FuelSecondsPerPoint, Flight.FuelSoft, Flight.FuelMax)
	fuelMax *= require(script.Parent.Upgrades).multiplier(player, "FuelEfficiency")
	local speed =
		Flight.soften(Flight.BaseSpeed + stats.Thrust * Flight.SpeedPerThrust, Flight.SpeedSoft, Flight.SpeedMax)
	local turnRate = Flight.soften(
		Flight.BaseTurnRate + stats.Handling * Flight.TurnRatePerHandling,
		Flight.TurnSoft,
		Flight.TurnMax
	)
	model:SetAttribute("Speed", speed)
	model:SetAttribute("TurnRate", turnRate)
	model:SetAttribute("FuelMax", fuelMax)
	model:SetAttribute("FuelLeft", fuelMax)
	model:SetAttribute("DistanceMeters", 0)
	model:SetAttribute("HealthMax", stats.Health)
	model:SetAttribute("Health", stats.Health)
	model:SetAttribute("Kills", 0)
	model:SetAttribute("Pilot", player.UserId)
	local hull = model.PrimaryPart :: BasePart
	-- Launch (task 22): the plane starts on the runway, speeds down it and takes off. Every client
	-- animates it from the shared path (src/shared/Taxi); the server holds it anchored and only
	-- places it at the flight start, and starts the run, once takeoff ends.
	model:PivotTo(CFrame.new())
	local box, size = model:GetBoundingBox()
	local groundY = GROUND_Y + Launch.Clearance - (box.Position.Y - size.Y / 2)
	hull.Anchored = true
	model:SetAttribute("TaxiGroundY", groundY)
	model:SetAttribute("RunwayY", GROUND_Y)
	-- How many parts to expect: the plane reaches players piece by piece, and client/Launch fits the
	-- landing gear to the whole of it.
	local pieces = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			pieces += 1
		end
	end
	model:SetAttribute("Pieces", pieces)
	model:SetAttribute("TaxiStart", workspace:GetServerTimeNow())
	model:AddTag("Taxiing")
	model:PivotTo(Taxi.cframe(groundY, 0, speed))
	model.Parent = workspace
	-- Bring the pilot to the plane before sitting: the seat weld otherwise drags the plane to the
	-- character, which in a hangar is on the ground far from the launch point (an instant "Crashed").
	local pilot = character :: Model
	pilot:PivotTo(seat.CFrame * CFrame.new(0, 2, 0))
	seat:Sit(humanoid)
	launching[player] = true
	player:SetAttribute("Flying", true) -- hides the Play button during the takeoff too
	task.wait(Taxi.seconds())
	launching[player] = nil
	if not model.Parent or seat.Occupant ~= humanoid or not player.Parent then
		-- Got out (or left) before takeoff: no run.
		model:Destroy()
		if player.Parent then
			player:SetAttribute("Flying", false)
		end
		return false
	end
	model:RemoveTag("Taxiing")
	model:PivotTo(CFrame.new(Flight.LaunchPosition))
	-- Already moving at the takeoff's last speed, so it doesn't hang still until the pilot takes over.
	local onward = Vector3.new(0, 0, -Taxi.exitSpeed(speed))
	local drive = hull:FindFirstChild("FlightVelocity")
	if drive and drive:IsA("LinearVelocity") then
		drive.VectorVelocity = onward
	end
	hull.Anchored = false
	hull.AssemblyLinearVelocity = onward
	hull:SetNetworkOwner(player)
	player.ReplicationFocus = hull

	local run: Active = {
		player = player,
		model = model,
		seat = seat,
		speed = speed,
		fuelMax = fuelMax,
		fuelLeft = fuelMax,
		startZ = hull.Position.Z,
		progress = 0,
		elapsed = 0,
		ending = false,
		assisted = false,
		health = stats.Health,
		healthMax = stats.Health,
		lavaHits = {},
		enemies = Enemies.begin(
			player,
			if profile then ServerSupports.loadout(profile, equipped, Upgrades.multiplier(player, "Firepower")) else {}
		),
		gems = GemTrails.begin(player),
		gemsPicked = 0,
		bounty = 0,
		kills = 0,
		boost = if stats.Boost > 0 then BoostConfig.burst(stats.Boost) else nil,
		boostUntil = 0,
		boostReady = 0,
		boostSlack = 0,
	}
	if run.boost then
		-- Skill tree: faster boost recharge (task 52).
		run.boost.cooldown /= Upgrades.multiplier(player, "BoostCooldown")
		-- The client reads these to fly the burst and draw the cooldown; the server keeps the clock.
		model:SetAttribute("BoostBonus", run.boost.bonus)
		model:SetAttribute("BoostSeconds", run.boost.seconds)
		model:SetAttribute("BoostCooldown", run.boost.cooldown)
	end
	active[player] = run
	player:SetAttribute("Flying", true) -- hides the Play button and pauses auto roll (Hangars)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if seat.Occupant ~= humanoid and not run.ending then
			finish(run, "Bailed out")
		end
	end)
	return true
end

local function step(dt: number)
	for _, run in active do
		if run.ending then
			continue
		end
		local hull = run.model.PrimaryPart
		if not hull or not run.model.Parent then
			finish(run, "Plane lost")
			continue
		end
		run.elapsed += dt
		if Admin.flag(run.player, "InfiniteFuel") then
			run.assisted = true
		else
			run.fuelLeft = math.max(0, run.fuelLeft - dt)
		end

		-- Distance can never pass what the plane could have flown since launch at top speed (10% and a
		-- few studs of slack for lag), so teleporting forward gains nothing.
		local reached = run.startZ - hull.Position.Z
		local allowed = run.speed * run.elapsed * 1.1 + 30 + run.boostSlack
		if reached > run.progress then
			run.progress = math.min(reached, allowed)
		end
		run.model:SetAttribute("FuelLeft", run.fuelLeft)
		run.model:SetAttribute("DistanceMeters", math.floor(run.progress / Flight.StudsPerMeter))

		-- Enemies: your supports fire, they move and shoot; damage and bounty come back.
		local meters = run.progress / Flight.StudsPerMeter
		local velocity = hull.CFrame.LookVector * run.speed
		local damage, bounty, kills = run.enemies:step(hull.CFrame, velocity, meters)
		-- Cinder Rift lava (#94): each stream hurts at most once per eruption.
		for _, hit in Lava.hits(hull.Position, LavaConfig.HitSlack, workspace:GetServerTimeNow()) do
			local key = `{hit.stream.index}:{hit.cycle}`
			if not run.lavaHits[key] then
				run.lavaHits[key] = true
				damage += LavaConfig.Damage
			end
		end
		-- Gem trails (task 53): the server checks each pickup against the hull.
		local picked = run.gems:step(hull.CFrame, meters)
		if picked > 0 then
			run.gemsPicked += picked
			run.model:SetAttribute("GemsPicked", run.gemsPicked)
		end
		if Admin.flag(run.player, "NoDamage") then
			run.assisted = true
		elseif damage > 0 then
			run.health = math.max(0, run.health - damage)
			run.model:SetAttribute("Health", run.health)
		end
		if kills > 0 then
			run.bounty += bounty
			run.kills += kills
			run.model:SetAttribute("Kills", run.kills)
		end

		if run.health <= 0 then
			finish(run, "Shot down")
		elseif Track.hits(hull.CFrame, CRASH_BOX) then
			finish(run, "Crashed")
		elseif hull.Position.Y <= Flight.GroundY + 2 then
			finish(run, if run.fuelLeft > 0 then "Crashed" else "Out of fuel")
		elseif run.elapsed > Flight.MaxRunSeconds or hull.Position.Y < Flight.GroundY - 50 then
			finish(run, "Out of fuel")
		end
	end
end

function Run.start()
	RunService.Heartbeat:Connect(step)
	-- The Play button (bottom middle of the screen) launches your run from anywhere.
	Remotes.RequestPlay.OnServerEvent:Connect(function(player: Player)
		Run.launch(player)
	end)
	-- Boost (task 48, #67): no fuel, no limit, only a cooldown. The server owns the clock and widens
	-- the distance cap by exactly what one burst can add, so spamming the remote gains nothing.
	Remotes.RequestBoost.OnServerEvent:Connect(function(player: Player)
		local run = active[player]
		local burst = run and run.boost
		if not run or not burst or run.ending then
			return
		end
		local now = os.clock()
		if now < run.boostReady then
			return
		end
		run.boostUntil = now + burst.seconds
		run.boostReady = now + burst.cooldown
		local boosted = math.min(BoostConfig.SpeedMax, run.speed * (1 + burst.bonus))
		run.boostSlack += (boosted - run.speed) * burst.seconds * 1.1
		-- Server time, so every client sees the same burst (flames) and the pilot's cooldown bar.
		local t = workspace:GetServerTimeNow()
		run.model:SetAttribute("BoostUntil", t + burst.seconds)
		run.model:SetAttribute("BoostReadyAt", t + burst.cooldown)
	end)
	-- Studio only: lets tests launch a player without the Play button.
	if RunService:IsStudio() then
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevLaunch"
		hook.Event:Connect(function(player: Player)
			Run.launch(player)
		end)
		hook.Parent = game:GetService("ServerStorage")
	end
	Players.PlayerRemoving:Connect(function(player)
		local run = active[player]
		if run then
			finish(run, "Left the game")
		end
	end)
end

return Run
