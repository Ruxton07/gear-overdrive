--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local Types = require(shared.Types)
local Upgrades = require(shared.Upgrades)
local Profiles = require(script.Parent.Profiles)
local Replication = require(script.Parent.Replication)

type Progress = { levels: { [string]: number } }

local Progression = {}
local sessions: { [number]: Progress } = {}
local tuning = Config.economy

function Progression.start(player: Player)
	local session: Progress = { levels = {} }
	sessions[player.UserId] = session
	Replication.set(player, "Gold", Profiles.gold(player))
	for _, fighter in Roster.order do
		session.levels[fighter] = tuning.startingLevel
		Replication.set(player, "Level_" .. fighter, tuning.startingLevel)
	end
end

function Progression.remove(player: Player)
	sessions[player.UserId] = nil
end

function Progression.owns(player: Player, fighter: Types.FighterId, move: Types.Move): boolean
	local session = sessions[player.UserId]
	return session ~= nil and Profiles.isActive(player)
		and session.levels[fighter] >= (move.unlockLevel or tuning.startingLevel)
end

function Progression.upgrade(player: Player, fighter: Types.FighterId, expectedLevel: number)
	local session = sessions[player.UserId]
	if not session or not Profiles.isActive(player) then return end
	local level = session.levels[fighter]
	if level ~= expectedLevel then return end
	local price = Upgrades.cost(Roster.fighters[fighter], level)
	if not price then return end
	local gold = Profiles.gold(player)
	if gold < price then
		Replication.send(player, { kind = "Notice", text = string.format("Need %d more Gold", price - gold) })
		return
	end
	if not Profiles.setGold(player, gold - price) then return end
	session.levels[fighter] = level + 1
	Replication.set(player, "Gold", gold - price)
	Replication.set(player, "Level_" .. fighter, level + 1)
	Replication.send(player, { kind = "Notice", text = string.format("%s reached Level %d", fighter, level + 1) })
end

function Progression.award(player: Player, fighter: Types.FighterId, victim: Player): boolean
	local session = sessions[player.UserId]
	if not session or not Profiles.recordKnockout(player, fighter) then return false end
	local previousGold = Profiles.gold(player)
	local gold = math.min(previousGold + tuning.goldPerKnockout, tuning.maxGold)
	if not Profiles.setGold(player, gold) then return false end
	Replication.set(player, "Gold", gold)
	local name = string.format("KO  ·  %s  ·  +%d Gold", victim.DisplayName, gold - previousGold)
	Replication.send(player, { kind = "Notice", text = name })
	return true
end

return Progression
