--!strict
-- The landing gear of a plane that is taking off: a nose leg and two main legs, straight down like a
-- fighter's, from the pieces in assets/models/landing-gear. Each leg turns on a hinge inside the hull. While the plane rolls,
-- the wheels turn and the struts press against the runway; after lift-off the legs swing up into the hull
-- and the doors close behind them. Looks only, on every viewer's own screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Launch"))
local G = Cfg.Gear

local Gear = {}

-- Sizes in the model (its build.py): the leg, each kind's tire, how far above the axle the leg may end,
-- and how far beside its leg a main wheel sits.
local LEG = 1.6
local TIRE = { Main = 0.62, Nose = 0.5 }
local ABOVE = { Main = 0.5, Nose = 0.92 }
local BESIDE = 0.44

type Piece = { part: BasePart, at: CFrame }
type Leg = {
	hinge: Vector3, -- folded up, inside the hull
	stand: Vector3, -- from there to where it hangs while down
	extra: number, -- how much longer the leg is than its bay allows for; that much slides past the hinge
	beside: number, -- the leg stands this far to the side of its wheel
	turn: number, -- 1 folds toward the tail, -1 toward the nose
	length: number, -- hinge to axle, wheels on the runway
	tucked: number, -- and folded up
	radius: number,
	delay: number,
	leg: { Piece },
	foot: { Piece },
	axle: { Piece },
	wheel: { Piece },
	brace: { Piece }, -- one stud long; stretched between the hull and the leg
	braceSizes: { Vector3 },
	braceTop: Vector3, -- from the hinge
	braceLow: number, -- down the leg
	doors: { { at: CFrame, pieces: { Piece } } },
}
export type Gear = { model: Model, legs: { Leg }, rolled: number, lastZ: number? }

local COLORS: { [string]: Color3 } = {
	white = Color3.fromRGB(221, 225, 230),
	steel = Color3.fromRGB(124, 133, 145),
	dark = Color3.fromRGB(48, 53, 61),
	chrome = Color3.fromRGB(228, 233, 239),
	tire = Color3.fromRGB(23, 24, 27),
	hub = Color3.fromRGB(196, 202, 210),
	glow = Color3.fromRGB(255, 246, 220),
}
local METAL = { steel = true, chrome = true }

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Copies of one group's pieces, stretched, with their offsets from the group's origin.
local function take(kit: Instance, group: string, scale: Vector3, parent: Instance, paint: Color3): { Piece }
	local out: { Piece } = {}
	for _, source in kit:GetChildren() do
		local of, color = string.match(source.Name, "^Gear_(%a+)_(%a+)$")
		if of == group and color and source:IsA("BasePart") then
			local part = source:Clone()
			part.Size = source.Size * scale
			part.Color = COLORS[color] or paint
			part.Material = if color == "glow"
				then Enum.Material.Neon
				elseif METAL[color] then Enum.Material.Metal
				else Enum.Material.SmoothPlastic
			part.Parent = parent
			table.insert(out, { part = part, at = CFrame.new(source.Position * scale) })
		end
	end
	return out
end

type Fit = { x: number, z: number, y: number, turn: number, scale: number, length: number, tucked: number }

function Gear.new(plane: Model, parent: Instance): Gear?
	local kit = ReplicatedStorage:FindFirstChild("LaunchGearKit")
	local hull = plane:FindFirstChild("Hull")
	for _, child in plane:GetChildren() do
		if child.Name == "Hull" and child:IsA("Model") then
			hull = child -- the art; the part of the same name is only the frame
		end
	end
	if not kit or not hull then
		return nil
	end
	local pivot = plane:GetPivot()
	local box, size = plane:GetBoundingBox()
	local center = pivot:PointToObjectSpace(box.Position)
	local ground = center.Y - size.Y / 2 - Cfg.Clearance -- the runway, in plane space

	-- Plane parts are built with CanQuery off; it is on only while the hull is measured.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { hull }
	local queried: { BasePart } = {}
	for _, d in plane:GetDescendants() do
		if d:IsA("BasePart") and not d.CanQuery then
			d.CanQuery = true
			table.insert(queried, d)
		end
	end
	local paint = Color3.fromRGB(120, 128, 140)
	local up = pivot.UpVector * (size.Y + 4)
	local seen: { [string]: { number } } = {}
	-- The hull's lowest and highest point above a spot (plane space); nothing there reads as no room.
	local function room(x: number, z: number): (number, number)
		local key = string.format("%.1f %.1f", x, z)
		local known = seen[key]
		if not known then
			known = { math.huge, -math.huge }
			local from = pivot:PointToWorldSpace(Vector3.new(x, center.Y - size.Y / 2 - 1, z))
			local low = workspace:Raycast(from, up, params)
			local high = workspace:Raycast(from + up, -up, params)
			if low and high then
				known = { pivot:PointToObjectSpace(low.Position).Y, pivot:PointToObjectSpace(high.Position).Y }
				if low.Instance.Material ~= Enum.Material.Neon and low.Instance.Transparency < 0.5 then
					paint = low.Instance.Color
				end
			end
			seen[key] = known
		end
		return known[1], known[2]
	end

	-- Tries one place for a leg: how much hull is missing around the folded leg (0 or less fits), and the fit.
	local function try(x: number, z: number, turn: number, scale: number, kind: string): (number, Fit)
		local r = TIRE[kind] * scale
		local y, tucked, length, missing = center.Y, 2.6, 2.6, math.huge
		for _ = 1, 2 do
			local floor, roof = -math.huge, math.huge
			for step = 0, 5 do
				local along = z + turn * (-0.3 + (tucked + r + 0.3) * step / 5)
				for _, side in { -0.3, 0.3 } do
					local low, high = room(x + side * scale, along)
					floor, roof = math.max(floor, low), math.min(roof, high)
				end
			end
			if floor == math.huge then
				return math.huge, { x = x, z = z, y = y, turn = turn, scale = scale, length = 1, tucked = 1 }
			end
			y = floor + r + 0.06
			length = math.max(y - ground - r, ABOVE[kind] * scale + 0.6)
			tucked = length - 0.15
			missing = y + r + 0.06 - roof
		end
		return missing, { x = x, z = z, y = y, turn = turn, scale = scale, length = length, tucked = tucked }
	end
	-- The biggest wheels that fit, at the first place they do; else the place that comes closest.
	local function fit(xs: { number }, zs: { number }, turns: { number }, kind: string): Fit?
		local best: Fit?, least = nil, math.huge
		for _, share in { 1, 0.88, 0.76, 0.64 } do
			for _, z in zs do
				for _, x in xs do
					for _, turn in turns do
						local missing, found = try(x, z, turn, share, kind)
						if missing <= 0 then
							return found
						elseif missing < least then
							best, least = found, missing
						end
					end
				end
			end
		end
		return best
	end
	local function spots(from: number, to: number, count: number): { number }
		local out = {}
		for i = 0, count - 1 do
			table.insert(out, from + (to - from) * i / (count - 1))
		end
		return out
	end
	-- The hull's own middle and half length: engines and tails can reach far past it.
	local front, back = math.huge, -math.huge
	for _, d in hull:GetDescendants() do
		if d:IsA("BasePart") then
			local z = pivot:PointToObjectSpace(d.Position).Z
			front, back = math.min(front, z - d.Size.Z / 2), math.max(back, z + d.Size.Z / 2)
		end
	end
	if front > back then
		return nil
	end
	local middle, half = (front + back) / 2, (back - front) / 2
	local nose = fit({ center.X }, spots(middle - half * G.NoseAt, middle - half * G.NoseBack, 6), { 1 }, "Nose")
	local mains = fit(
		spots(G.MainsWide, G.MainsNarrow, 9),
		spots(middle + half * G.MainsAt, middle - half * 0.1, 4),
		{ 1, -1 },
		"Main"
	)
	-- The main legs stand wide, under the wing roots, and swing inward as they fold.
	local stand, standY = 0, 0
	if mains then
		stand, standY = mains.x, mains.y
		local skin = RaycastParams.new()
		skin.FilterType = Enum.RaycastFilterType.Include
		local solid: { Instance } = { hull }
		local wings = plane:FindFirstChild("Wings")
		if wings then
			table.insert(solid, wings)
		end
		skin.FilterDescendantsInstances = solid
		local wide = math.clamp(size.X * G.StandShare, mains.x, G.StandMost)
		-- Both spots count: a leg needs something solid above it on each side.
		local roof, found = math.huge, true
		for _, side in { -1, 1 } do
			local x = center.X + side * (wide - BESIDE * mains.scale)
			local from = pivot:PointToWorldSpace(Vector3.new(x, center.Y - size.Y / 2 - 1, mains.z))
			local hit = workspace:Raycast(from, up, skin)
			if hit then
				roof = math.min(roof, pivot:PointToObjectSpace(hit.Position).Y)
			else
				found = false
			end
		end
		if found then
			stand, standY = wide, math.max(roof + 0.12, mains.y - 0.4)
		end
	end
	for _, d in queried do
		d.CanQuery = false
	end
	if not nose or not mains then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "LaunchGear"
	local gear: Gear = { model = model, legs = {}, rolled = 0, lastZ = nil }
	local function add(f: Fit, side: number)
		local s = f.scale
		local kind = if side == 0 then "Nose" else "Main"
		local tire = TIRE[kind] * s
		local uniform = Vector3.one * s
		-- How far it stands out, and how much higher or lower than its folded place.
		local out = if side == 0 then 0 else stand - f.x
		local rise = if side == 0 then 0 else standY - f.y
		local length = math.max(f.length + rise, ABOVE[kind] * s + 0.6)
		local legLength = length - ABOVE[kind] * s
		local x = center.X + (if side == 0 then 0 else side * f.x)
		local brace = take(kit, "Brace", uniform, model, paint)
		local braceSizes = {}
		for i, p in brace do
			-- These stretch along their length every frame, so keep the one-stud size and offset.
			braceSizes[i] = Vector3.new(p.part.Size.X, p.part.Size.Y / s, p.part.Size.Z)
			p.at = CFrame.new(0, p.at.Y / s, 0)
		end
		local leg: Leg = {
			hinge = Vector3.new(x, f.y, f.z),
			stand = Vector3.new(side * out, rise, 0),
			extra = length - f.length,
			beside = -side * BESIDE * s,
			turn = f.turn,
			length = length,
			tucked = f.tucked,
			radius = tire,
			delay = if side == 0 then 0 else G.MainsLater,
			leg = take(kit, "Leg" .. kind, Vector3.new(s, legLength / LEG, s), model, paint),
			foot = take(kit, "Foot" .. kind, uniform, model, paint),
			axle = if side == 0 then {} else take(kit, "Axle", uniform, model, paint),
			wheel = take(kit, "Wheel" .. kind, uniform, model, paint),
			brace = brace,
			braceSizes = braceSizes,
			braceTop = Vector3.new(0, 0.1, -f.turn * G.BraceAhead),
			braceLow = legLength * 0.6,
			doors = {},
		}
		-- Doors along the whole bay, hinged at its outer edge (the nose has one on each side).
		local bay = f.tucked + tire + 0.3
		local wide = if side == 0 then 0.5 * s else 0.8 * s
		for _, edge in if side == 0 then { -1, 1 } else { side } do
			local at = CFrame.new(x + edge * 0.5 * s, f.y - tire - 0.04, f.z + f.turn * (bay / 2 - 0.3))
			table.insert(leg.doors, {
				at = if edge < 0 then at * CFrame.Angles(0, math.pi, 0) else at,
				pieces = take(kit, "Door", Vector3.new(wide, 1, bay), model, paint),
			})
		end
		table.insert(gear.legs, leg)
	end
	add(nose, 0)
	add(mains, -1)
	add(mains, 1)
	model.Parent = parent
	return gear
end

-- `k`: share of the takeoff's path; `runway`: the runway's height in the world.
function Gear.step(gear: Gear, k: number, pivot: CFrame, runway: number)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local function put(pieces: { Piece }, frame: CFrame, hidden: boolean)
		for _, p in pieces do
			table.insert(parts, p.part)
			table.insert(frames, frame * p.at)
			p.part.Transparency = if hidden then 1 else 0
		end
	end
	local up = (k - G.UpFrom) / (G.UpTo - G.UpFrom)
	-- The wheels turn with the ground they cover, and run down once they start folding.
	gear.rolled += (pivot.Z - (gear.lastZ or pivot.Z)) * (1 - math.clamp(up * 2, 0, 1))
	gear.lastZ = pivot.Z
	for _, leg in gear.legs do
		local mine = up - leg.delay
		local fold = smooth(mine / G.LegShare)
		local shut = smooth((mine - G.LegShare * 0.8) / (1 - G.LegShare * 0.8 - leg.delay))
		local hinge = pivot
			* CFrame.new(leg.hinge + leg.stand * (1 - fold))
			* CFrame.Angles(-leg.turn * fold * math.pi / 2, 0, 0)
		-- Down, the strut reaches for the runway as far as its spring goes; folding, it slides together.
		local down = -hinge.UpVector.Y
		local reach = if down < -0.3 then (runway + leg.radius - hinge.Y) / down else leg.length
		reach = math.clamp(reach, leg.length - G.Press, leg.length + G.Droop)
		reach += (leg.tucked - reach) * fold
		local gone = fold >= 1
		local beside = CFrame.new(leg.beside, 0, 0)
		put(leg.leg, hinge * beside * CFrame.new(0, leg.extra * fold, 0), gone)
		local wheel = hinge * CFrame.new(0, -reach, 0)
		put(leg.foot, wheel * beside, gone)
		-- The axle's model reaches toward -X.
		put(leg.axle, wheel * beside * CFrame.Angles(0, if leg.beside < 0 then math.pi else 0, 0), gone)
		put(leg.wheel, wheel * CFrame.Angles(gear.rolled / leg.radius, 0, 0), gone)
		-- The brace runs from the hull ahead of the hinge to the middle of the leg.
		local top = pivot * (leg.hinge + leg.stand * (1 - fold) + Vector3.new(leg.beside, 0, 0) + leg.braceTop)
		local low = (hinge * beside * CFrame.new(0, -leg.braceLow, 0)).Position
		local long = (top - low).Magnitude
		local along = CFrame.lookAt(low, top, pivot.RightVector) * CFrame.Angles(-math.pi / 2, 0, 0)
		for i, p in leg.brace do
			local size = leg.braceSizes[i]
			p.part.Size = Vector3.new(size.X, size.Y * long, size.Z)
			table.insert(parts, p.part)
			table.insert(frames, along * CFrame.new(0, p.at.Y * long, 0))
			p.part.Transparency = if gone then 1 else 0
		end
		for _, door in leg.doors do
			put(door.pieces, pivot * door.at * CFrame.Angles(0, 0, math.rad(G.DoorDegrees) * (1 - shut)), shut >= 1)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Gear
