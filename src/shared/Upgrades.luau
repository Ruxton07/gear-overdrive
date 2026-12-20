--!strict

local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

local Upgrades = {}

function Upgrades.cost(fighter: Types.Fighter, level: number): number?
	local nextLevel = level + 1
	local price = Config.economy.upgradeCosts[nextLevel]
	if not price then return nil end
	for _, ability in fighter.abilities do
		if (ability.unlockLevel or Config.economy.startingLevel) >= nextLevel then return price end
	end
	return nil
end

return Upgrades
