--!strict
-- Skill tree rules (task 52), shared so the client shows exactly what the server charges.
-- `levels` is the profile's Upgrades table: node id -> level.
local Tree = require(script.Parent:WaitForChild("Config"):WaitForChild("SkillTree"))

local Skills = {}

export type State = "maxed" | "owned" | "available" | "locked" | "hidden"

function Skills.level(levels: { [string]: number }, id: string): number
	local node = Tree.ById[id]
	return if node then math.clamp(levels[id] or 0, 0, node.MaxLevel) else 0
end

-- The price of the next level: amount and currency ("Gems" or "Sapphires"), or nil when maxed.
function Skills.cost(levels: { [string]: number }, id: string): (number?, string)
	local node = Tree.ById[id]
	if not node then
		return nil, "Gems"
	end
	local level = Skills.level(levels, id)
	if level >= node.MaxLevel then
		return nil, if node.Sapphire then "Sapphires" else "Gems"
	end
	if node.Sapphire then
		return 1, "Sapphires"
	end
	return math.round((node.Cost or 0) * (node.Growth or Tree.DefaultGrowth) ^ level), "Gems"
end

-- A node opens once its parent has at least one level (the root is always open).
function Skills.unlocked(levels: { [string]: number }, id: string): boolean
	local node = Tree.ById[id]
	return node ~= nil and (node.Parent == nil or Skills.level(levels, node.Parent) > 0)
end

-- How a node is drawn: bought to the top, bought, buyable, a padlock one step past the edge, or
-- not shown yet (start small, keep unlocking).
function Skills.state(levels: { [string]: number }, id: string): State
	local node = Tree.ById[id]
	if not node then
		return "hidden"
	end
	local level = Skills.level(levels, id)
	if level >= node.MaxLevel then
		return "maxed"
	elseif level > 0 then
		return "owned"
	elseif Skills.unlocked(levels, id) then
		return "available"
	elseif node.Parent and Skills.unlocked(levels, node.Parent) then
		return "locked"
	end
	return "hidden"
end

-- The summed bonus of every node with this effect (0.15 = +15%).
function Skills.bonus(levels: { [string]: number }, effect: string): number
	local total = 0
	for _, node in Tree.Nodes do
		if node.Effect == effect then
			total += node.PerLevel * Skills.level(levels, node.Id)
		end
	end
	return total
end

function Skills.multiplier(levels: { [string]: number }, effect: string): number
	return 1 + Skills.bonus(levels, effect)
end

return Skills
