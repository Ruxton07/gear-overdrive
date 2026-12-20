--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Roster = require(shared.Roster)
local Types = require(shared.Types)
local Profiles = require(script.Parent.Profiles)
local Replication = require(script.Parent.Replication)

local Progression = {}

function Progression.sync(player: Player)
	for _, fighter in Roster.order do
		Replication.set(player, "KOs" .. fighter, Profiles.knockouts(player, fighter))
	end
end

function Progression.owns(player: Player, fighter: Types.FighterId, gear: Types.Move): boolean
	return Profiles.isActive(player) and Profiles.knockouts(player, fighter) >= (gear.kos or 0)
end

function Progression.award(player: Player, fighter: Types.FighterId, victim: Player): boolean
	local count = Profiles.recordKnockout(player, fighter)
	if not count then return false end
	Replication.set(player, "KOs" .. fighter, count)
	local name = "KO  ·  " .. victim.DisplayName
	for _, gear in Roster.fighters[fighter].abilities do
		if gear.kos == count then name = "ABILITY UNLOCKED  ·  " .. gear.name end
	end
	Replication.send(player, { kind = "Notice", text = name })
	return true
end

return Progression
