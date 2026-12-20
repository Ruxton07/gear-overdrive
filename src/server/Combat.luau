--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local PlayerState = require(script.Parent.PlayerState)
local HitDetection = require(script.Parent.HitDetection)
local Replication = require(script.Parent.Replication)

export type Cooldowns = { ready: { [string]: number }, nextAttack: number }
local cooldowns: { [number]: Cooldowns } = {}
local Combat = {}

function Combat.reset(player: Player)
	cooldowns[player.UserId] = { ready = {}, nextAttack = 0 }
	for _, fighter in Roster.order do
		for _, gear in Roster.fighters[fighter].gear do Replication.set(player, "Ready_" .. gear.id, 0) end
		Replication.set(player, "Ready_" .. Roster.fighters[fighter].ability.id, 0)
	end
end

function Combat.remove(player: Player)
	cooldowns[player.UserId] = nil
end

function Combat.attack(player: Player, ability: boolean, aim: Vector3)
	local fighter, move = PlayerState.attackChoice(player, ability)
	local timers = cooldowns[player.UserId]
	if not fighter or not move or not timers then return end

	local now = workspace:GetServerTimeNow()
	if now < timers.nextAttack or now < (timers.ready[move.id] or 0) then return end

	local look = player:GetCameraState().CFrame.LookVector
	if not (aim:Dot(look) >= Config.combat.minCameraAlignment) then return end

	local origin, impact = HitDetection.resolve(player, move, aim, function(target)
		return target ~= player and PlayerState.canTarget(target, now)
	end, function(target, damage)
		PlayerState.damage(target, player, fighter, now, damage)
	end)
	if not origin or not impact then return end

	PlayerState.endProtection(player)
	timers.nextAttack = now + Config.combat.globalCooldown
	timers.ready[move.id] = now + move.cooldown
	Replication.set(player, "Ready_" .. move.id, timers.ready[move.id])
	Replication.broadcast({
		kind = "Attack", style = move.kind, origin = origin, impact = impact,
		color = Roster.fighters[fighter].accent, range = move.range,
	})
end

return Combat
