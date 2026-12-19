--!strict
-- The slot-machine reel (task 31): a strip of real part cards scrolls through a window, slows
-- down and stops on the part the server rolled. The marker in the middle takes the colour of the
-- card under it, so the frame flickers through rarities as the strip slows. From TeaseFrom up the
-- last cards crawl past and a rarer near miss sits right after the result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Slots = require(Config:WaitForChild("Slots"))
local Show = require(Config:WaitForChild("RollShow"))
local View = require(script.Parent.View)

local CARD_W, CARD_H, GAP = 92, 74, 8
local PITCH = CARD_W + GAP
local panel = Color3.fromHex("#0E1F3A")
local white = Color3.fromHex("#F7FAFF")

-- Rollable parts by tier, and how often each tier shows up on the strip (for looks only; the
-- server already picked the result). Rarer tiers appear now and then so the strip feels alive.
local byTier: { [string]: { any } } = {}
for _, part in Parts.List do
	if part.Rollable and part.RarityId then
		byTier[part.RarityId] = byTier[part.RarityId] or {}
		table.insert(byTier[part.RarityId], part)
	end
end
local weights: { { tier: any, w: number } } = {}
for _, tier in Rarities.List do
	if byTier[tier.Id] then
		table.insert(weights, { tier = tier, w = 1 / tier.Order ^ 1.6 })
	end
end

local function randomPart(rng: Random, minOrder: number?): any
	local total = 0
	for _, e in weights do
		if not minOrder or e.tier.Order >= minOrder then
			total += e.w
		end
	end
	local roll = rng:NextNumber() * total
	for _, e in weights do
		if not minOrder or e.tier.Order >= minOrder then
			roll -= e.w
			if roll <= 0 then
				local list = byTier[e.tier.Id]
				return list[rng:NextInteger(1, #list)]
			end
		end
	end
	local list = byTier.Common
	return list[1]
end

local function card(parent: Frame, part: any, x: number): Frame
	local tier = Rarities.ById[part.RarityId]
	local c = View.frame(parent, "Card", UDim2.fromOffset(CARD_W, CARD_H), UDim2.new(0, x, 0.5, 0), panel)
	View.round(c, 10)
	View.stroke(c, tier.Color, 2)
	local glow = Instance.new("UIGradient")
	glow.Rotation = 90
	glow.Color = ColorSequence.new(panel, panel:Lerp(tier.Color, 0.45))
	glow.Parent = c
	local slot = View.label(c, "Slot", string.upper(Slots.ById[part.SlotId].Name), -24, 11, tier.Color)
	slot.Font = Enum.Font.GothamBlack
	local name = View.label(c, "Name", part.Name, 8, 15, white)
	name.Size = UDim2.new(1, -8, 0, 40)
	name.TextWrapped = true
	return c
end

local Reel = {}

-- Builds the strip in `window` (clipped) ending on `partId`. Call spin() to run it.
function Reel.new(window: Frame, partId: string): any
	local part = Parts.ById[partId]
	local tier = Rarities.ById[part.RarityId :: string]
	local rng = Random.new()
	local count = Show.Reel.Cards + tier.Order * 2
	local strip = View.frame(window, "Strip", UDim2.new(0, 0, 1, 0), UDim2.fromScale(0, 0.5), nil)
	strip.AnchorPoint = Vector2.new(0, 0.5)
	local cards: { Frame } = {}
	for i = 0, count + 2 do
		local p
		if i == count then
			p = part
		elseif i == count + 1 and Show.is(tier.Id, Show.TeaseFrom) then
			p = randomPart(rng, tier.Order + 1) or randomPart(rng) -- the near miss just past it
		elseif i % Show.Reel.FakeOutEvery == 0 then
			p = randomPart(rng, 3)
		else
			p = randomPart(rng)
		end
		table.insert(cards, card(strip, p, i * PITCH + CARD_W / 2))
	end
	-- The marker: two notches above and below the middle of the window.
	local marker = View.frame(window, "Marker", UDim2.new(0, CARD_W + 10, 1, -2), UDim2.fromScale(0.5, 0.5), nil)
	marker.ZIndex = 5
	View.round(marker, 12)
	local markerStroke = View.stroke(marker, white, 3)

	local self = { done = false, tier = tier }
	local target = count * PITCH -- strip offset that puts the result in the middle
	local offset = 0
	local function place()
		strip.Position = UDim2.new(0.5, -offset - CARD_W / 2, 0.5, 0)
		-- The marker takes the colour of the card under it.
		local under = cards[math.clamp(math.floor((offset + PITCH / 2) / PITCH) + 1, 1, #cards)]
		local stroke = under and under:FindFirstChildOfClass("UIStroke")
		if stroke then
			markerStroke.Color = stroke.Color
		end
	end
	place()

	function self.finish(_: any)
		if self.done then
			return
		end
		self.done = true
		offset = target
		place()
	end

	-- Fast at first, slowing down (quartic) over `seconds - tease`; then the tease crawls the last
	-- 2.5 cards over `tease` seconds. A small random stop point inside the card, then a snap.
	function self.spin(_: any, seconds: number, tease: number, onTease: (() -> ())?)
		local main = seconds - tease
		local crawl = if tease > 0 then 2.5 * PITCH else 0
		local miss = rng:NextNumber(-0.3, 0.3) * CARD_W
		local t0 = os.clock()
		local teased = false
		while not self.done do
			local t = os.clock() - t0
			if t < main then
				local u = t / main
				offset = (target - crawl + miss * 0.3) * (1 - (1 - u) ^ 4)
			elseif t < seconds then
				if not teased then
					teased = true
					if onTease then
						onTease()
					end
				end
				local u = (t - main) / tease
				offset = (target - crawl + miss * 0.3) + (crawl + miss * 0.7) * math.sin(u * math.pi / 2)
			elseif t < seconds + 0.15 then
				local u = (t - seconds) / 0.15
				offset = target + miss * (1 - u)
			else
				break
			end
			place()
			RunService.RenderStepped:Wait()
		end
		self.finish(self)
	end

	return self
end

return Reel
