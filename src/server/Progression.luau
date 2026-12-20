--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local Types = require(shared.Types)
local Upgrades = require(shared.Upgrades)
local Profiles = require(script.Parent.Profiles)
local Replication = require(script.Parent.Replication)

type Progress = { gold: number, levels: { [string]: number } }

local Progression = {}
local sessions: { [number]: Progress } = {}
local tuning = Config.economy

function Progression.start(player: Player)
	local session: Progress = { gold = tuning.startingGold, levels = {} }
	sessions[player.UserId] = session
	Replication.set(player, "Gold", session.gold)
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
	if session.gold < price then
		Replication.send(player, { kind = "Notice", text = string.format("Need %d more Gold", price - session.gold) })
		return
	end
	session.gold -= price
	session.levels[fighter] = level + 1
	Replication.set(player, "Gold", session.gold)
	Replication.set(player, "Level_" .. fighter, level + 1)
	Replication.send(player, { kind = "Notice", text = string.format("%s reached Level %d", fighter, level + 1) })
end

function Progression.award(player: Player, fighter: Types.FighterId, victim: Player): boolean
	local session = sessions[player.UserId]
	if not session or not Profiles.recordKnockout(player, fighter) then return false end
	local previousGold = session.gold
	session.gold = math.min(session.gold + tuning.goldPerKnockout, tuning.maxGold)
	Replication.set(player, "Gold", session.gold)
	local name = string.format("KO  ·  %s  ·  +%d Gold", victim.DisplayName, session.gold - previousGold)
	Replication.send(player, { kind = "Notice", text = name })
	return true
end

return Progression
