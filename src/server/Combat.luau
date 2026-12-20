--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local Types = require(shared.Types)
local GearVisuals = require(shared.GearVisuals)
local PlayerState = require(script.Parent.PlayerState)
local HitDetection = require(script.Parent.HitDetection)
local Replication = require(script.Parent.Replication)

export type Cooldowns = { ready: { [string]: number }, nextAttack: number, chargeAt: number?, chargingMove: string? }
local cooldowns: { [number]: Cooldowns } = {}
local Combat = {}

local function setCooldown(player: Player, timers: Cooldowns, move: Types.Move | Types.Passive, now: number)
	timers.ready[move.id] = now + move.cooldown
	Replication.set(player, "Ready_" .. move.id, timers.ready[move.id])
end

function Combat.reset(player: Player)
	cooldowns[player.UserId] = { ready = {}, nextAttack = 0 }
	Replication.set(player, "ChargeAt", 0)
	for _, id in Roster.order do
		local fighter = Roster.fighters[id]
		Replication.set(player, "Ready_" .. fighter.weapon.id, 0)
		for _, ability in fighter.abilities do Replication.set(player, "Ready_" .. ability.id, 0) end
		Replication.set(player, "Ready_" .. fighter.passive.id, 0)
	end
end

function Combat.remove(player: Player)
	cooldowns[player.UserId] = nil
end

function Combat.cancelCharge(player: Player)
	local timers = cooldowns[player.UserId]
	if not timers or not timers.chargeAt then return end
	timers.chargeAt = nil
	timers.chargingMove = nil
	local character = player.Character
	if character then GearVisuals.showBow(character, nil) end
	Replication.set(player, "ChargeAt", 0)
end

function Combat.beginCharge(player: Player)
	local fighterId, move = PlayerState.attackChoice(player)
	local timers = cooldowns[player.UserId]
	if not fighterId or not move or not move.charge or not timers or timers.chargeAt then return end
	local now = workspace:GetServerTimeNow()
	local character = HitDetection.body(player)
	if now < timers.nextAttack or now < (timers.ready[move.id] or 0) or not character then return end
	timers.chargeAt = now
	timers.chargingMove = move.id
	GearVisuals.showBow(character, move.color or Roster.fighters[fighterId].accent)
	Replication.set(player, "ChargeAt", now)
end

local function fireWeapon(player: Player, fighterId: Types.FighterId, fighter: Types.Fighter, aim: Vector3, now: number): boolean
	local character, _, root = HitDetection.body(player)
	if not character or not root then return false end
	local weapon = fighter.weapon
	local traces = HitDetection.weaponTraces(character, root, weapon, aim.Unit, GearVisuals.muzzlePositions(character))
	if #traces == 0 then return false end

	local bow = fighter.weaponModel == "litBow"
	-- The closest contact gets the burst when the beams end at different points.
	local burstTrace = traces[1]
	for _, trace in traces do
		if (trace.impact - trace.origin).Magnitude < (burstTrace.impact - burstTrace.origin).Magnitude then
			burstTrace = trace
		end
	end

	local damagePerTrace = if bow then weapon.damage else weapon.damage / 2
	local damage: { [Player]: number } = {}
	for _, trace in traces do
		local target = trace.target
		if target and target ~= player and PlayerState.canTarget(target, now) then
			damage[target] = (damage[target] or 0) + damagePerTrace
		end
		Replication.broadcast({
			kind = "Attack", style = if bow then "arrow" else "laser",
			origin = trace.origin, impact = trace.impact, range = weapon.range,
			color = weapon.color or fighter.accent, showImpact = if bow then nil else trace == burstTrace,
			stickDirection = if bow then trace.hitDirection else nil,
		})
	end
	for target, amount in damage do PlayerState.damage(target, player, fighterId, now, amount) end
	if bow then GearVisuals.renockArrow(character, weapon.cooldown) end
	return true
end

function Combat.attack(player: Player, aim: Vector3)
	local fighterId, move = PlayerState.attackChoice(player)
	local timers = cooldowns[player.UserId]
	if not fighterId or not move or not timers then return end

	local now = workspace:GetServerTimeNow()
	local chargeAt = timers.chargeAt
	local chargingMove = timers.chargingMove
	Combat.cancelCharge(player)
	if now < timers.nextAttack or now < (timers.ready[move.id] or 0) then return end
	if not HitDetection.validDirection(aim) then return end

	local look = player:GetCameraState().CFrame.LookVector
	if not (aim:Dot(look) >= Config.combat.minCameraAlignment) then return end
	local fighter = Roster.fighters[fighterId]
	if move == fighter.weapon then
		if fireWeapon(player, fighterId, fighter, aim, now) then
			PlayerState.endProtection(player)
			timers.nextAttack = now + Config.combat.globalCooldown
			setCooldown(player, timers, move, now)
		end
		return
	end

	local damage = move.damage
	local charge = move.charge
	if charge then
		if not chargeAt or chargingMove ~= move.id then return end
		local fraction = math.clamp((now - chargeAt) / charge.duration, 0, 1)
		damage *= math.max(charge.minimumPower, fraction)
	end

	local function canTarget(target: Player): boolean
		return target ~= player and PlayerState.canTarget(target, now)
	end
	local function applyDamage(target: Player, amount: number)
		PlayerState.damage(target, player, fighterId, now, amount)
	end
	local aimFrame = CFrame.lookAlong(Vector3.zero, aim.Unit)
	local fired = false
	local rays = if charge then charge.rays else 1
	for ray = 1, rays do
		local angle = if charge then charge.spread * (ray - (rays + 1) / 2) else 0
		local direction = (aimFrame * CFrame.Angles(0, angle, 0)).LookVector
		local origin, impact = HitDetection.resolve(player, move, direction, canTarget, damage, applyDamage)
		if not origin or not impact then break end
		fired = true
		local color = move.color or fighter.accent
		Replication.broadcast({ kind = "Attack", style = move.kind, origin = origin,
			impact = impact, color = color, range = move.range })
	end
	if fired then
		PlayerState.endProtection(player)
		timers.nextAttack = now + Config.combat.globalCooldown
		setCooldown(player, timers, move, now)
	end
end

function Combat.passive(player: Player)
	local fighterId = PlayerState.attackChoice(player)
	local timers = cooldowns[player.UserId]
	if not fighterId or not timers then return end
	local fighter = Roster.fighters[fighterId]
	local passive = fighter.passive
	local now = workspace:GetServerTimeNow()
	if now < (timers.ready[passive.id] or 0) then return end
	local character, _, root = HitDetection.body(player)
	if not character or not root then return end
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < Config.combat.minPlanarAim then return end

	root:SetAttribute("PassiveHeading", flat.Unit)
	root:SetAttribute("PassiveSpeed", passive.distance / passive.duration)
	root:SetAttribute("PassiveBlocked", false)
	root:SetAttribute("PassiveRollDuration", if passive.style == "roll" then passive.duration else nil)
	root:SetAttribute("PassiveEnds", time() + passive.duration)
	setCooldown(player, timers, passive, now)
	if passive.style == "roll" then
		GearVisuals.pauseAim(character, true)
		task.delay(passive.duration, function()
			if character.Parent then GearVisuals.pauseAim(character, false) end
		end)
	else
		Replication.broadcast({ kind = "Glide", character = character, duration = passive.duration, color = fighter.accent })
	end
end

return Combat
