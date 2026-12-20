--!strict

local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage").Overdrive
local Types = require(shared.Types)
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local GearVisuals = require(shared.GearVisuals)
local Avatar = require(shared.Avatar)
local Profiles = require(script.Parent.Profiles)
local Progression = require(script.Parent.Progression)
local Replication = require(script.Parent.Replication)
local HitDetection = require(script.Parent.HitDetection)

type Hit = { attacker: Player, fighter: Types.FighterId, time: number }
export type State = {
	fighter: Types.FighterId,
	phase: Types.Phase,
	shiftLocked: boolean,
	move: Types.Move,
	knockouts: number,
	falls: number,
	protectedUntil: number,
	lastHit: Hit?,
	deathConnection: RBXScriptConnection?,
	returnTimer: thread?,
}
local states: { [number]: State } = {}
local PlayerState = {}

local function setPhase(player: Player, state: State, phase: Types.Phase)
	state.phase = phase
	Replication.set(player, "OverdrivePhase", phase)
end

local function clearCharacter(player: Player, state: State)
	if state.deathConnection then state.deathConnection:Disconnect() end
	state.deathConnection = nil
	if state.returnTimer then task.cancel(state.returnTimer) end
	state.returnTimer = nil
	state.lastHit = nil
	Replication.set(player, "ChargeAt", 0)
	if player.Character then player.Character:Destroy() end
end

local function spawnPosition(player: Player): Vector3
	local arena = Config.arena
	local activePositions: { Vector3 } = {}
	for _, other in Players:GetPlayers() do
		local otherState = states[other.UserId]
		if other ~= player and otherState and otherState.phase == "Arena" then
			local _, _, root = HitDetection.body(other)
			if root then table.insert(activePositions, root.Position) end
		end
	end
	local bestPosition = Vector3.zero
	local bestDistance = -1
	for _, coordinate in arena.spawns do
		local spot = Vector3.new(coordinate.X, arena.floor + arena.spawnHeight, coordinate.Y)
		local nearest = math.huge
		for _, position in activePositions do nearest = math.min(nearest, (position - spot).Magnitude) end
		if nearest > bestDistance then bestPosition, bestDistance = spot, nearest end
	end
	return bestPosition
end

function PlayerState.add(player: Player)
	if states[player.UserId] then return end
	local fighter = Config.defaultFighter :: Types.FighterId
	local state: State = {
		fighter = fighter, phase = "Loading", move = Roster.fighters[fighter].weapon, shiftLocked = true,
		knockouts = 0, falls = 0, protectedUntil = 0,
	}
	states[player.UserId] = state
	Replication.set(player, "Fighter", fighter)
	player:SetAttribute("ShiftLocked", state.shiftLocked)
	Replication.set(player, "KOs", 0)
	Replication.set(player, "Falls", 0)
	setPhase(player, state, "Loading")
	local loaded = Profiles.open(player, function()
		if states[player.UserId] ~= state then return end
		setPhase(player, state, "Unavailable")
		Progression.remove(player)
		clearCharacter(player, state)
	end)
	if states[player.UserId] ~= state then return end
	if loaded and Profiles.isActive(player) then
		Progression.start(player)
		setPhase(player, state, "Lobby")
	else
		setPhase(player, state, "Unavailable")
	end
end

function PlayerState.remove(player: Player)
	local state = states[player.UserId]
	states[player.UserId] = nil
	if state then clearCharacter(player, state) end
	Progression.remove(player)
	Profiles.close(player)
end

function PlayerState.select(player: Player, fighter: Types.FighterId)
	local state = states[player.UserId]
	if not state or state.phase ~= "Lobby" then return end
	state.fighter = fighter
	Replication.set(player, "Fighter", fighter)
end

function PlayerState.upgrade(player: Player, fighter: Types.FighterId, level: number)
	local state = states[player.UserId]
	if not state or state.phase ~= "Lobby" or state.fighter ~= fighter then return end
	Progression.upgrade(player, fighter, level)
end

function PlayerState.lobby(player: Player)
	local state = states[player.UserId]
	if not state or (state.phase ~= "Arena" and state.phase ~= "Returning") then return end
	setPhase(player, state, "Lobby")
	clearCharacter(player, state)
end

function PlayerState.deploy(player: Player, resetCooldowns: (Player) -> ())
	local state = states[player.UserId]
	if not state or not Profiles.isActive(player) then return end
	if state.phase ~= "Lobby" then return end
	setPhase(player, state, "Deploying")
	clearCharacter(player, state)

	local fighter = Roster.fighters[state.fighter]
	local desc = Avatar.describe(fighter)
	local ok, problem = pcall(function()
		player:LoadCharacterWithHumanoidDescriptionAsync(desc)
	end)
	desc:Destroy()
	if states[player.UserId] ~= state then return end
	if state.phase ~= "Deploying" then
		clearCharacter(player, state)
		return
	end
	local character, humanoid = HitDetection.body(player)
	if not ok or not character or not humanoid then
		warn("Overdrive could not deploy", player.Name, problem)
		setPhase(player, state, "Lobby")
		clearCharacter(player, state)
		Replication.send(player, { kind = "Notice", text = "Deployment failed. Try again." })
		return
	end

	local regen = character:FindFirstChild("Health")
	if regen and regen:IsA("Script") then regen:Destroy() end
	humanoid.MaxHealth = fighter.health
	humanoid.Health = fighter.health
	humanoid.WalkSpeed = fighter.speed
	character:SetAttribute("OverdriveShiftLocked", state.shiftLocked)
	humanoid.DisplayName = state.fighter
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	Avatar.disableAccessoryCollisions(character)
	state.move = fighter.weapon
	GearVisuals.equip(character, fighter)
	local position = spawnPosition(player)
	local spawnFrame = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
	character:PivotTo(spawnFrame)
	character:SetAttribute("SpawnHeading", spawnFrame.LookVector)
	character:SetAttribute("OverdriveFighter", true)
	state.protectedUntil = workspace:GetServerTimeNow() + Config.combat.spawnProtection
	Replication.set(player, "ReadyMove", state.move.id)
	resetCooldowns(player)

	state.deathConnection = humanoid.Died:Once(function()
		if state.phase ~= "Arena" or player.Character ~= character then return end
		local now = workspace:GetServerTimeNow()
		state.falls += 1
		Replication.set(player, "Falls", state.falls)
		local hit = state.lastHit
		if hit and now - hit.time <= Config.combat.creditWindow then
			local attackerState = states[hit.attacker.UserId]
			if attackerState and Progression.award(hit.attacker, hit.fighter, player) then
				attackerState.knockouts += 1
				Replication.set(hit.attacker, "KOs", attackerState.knockouts)
			end
		end
		GearVisuals.showBow(character, nil)
		Replication.set(player, "ChargeAt", 0)
		setPhase(player, state, "Returning")
		state.returnTimer = task.delay(Config.combat.lobbyReturnDelay, function()
			state.returnTimer = nil
			if states[player.UserId] == state and state.phase == "Returning" then
				PlayerState.lobby(player)
			end
		end)
	end)

	setPhase(player, state, "Arena")
end

function PlayerState.setShiftLock(player: Player, enabled: boolean)
	local state = states[player.UserId]
	if not state or state.phase ~= "Arena" or state.shiftLocked == enabled then return end
	local character = HitDetection.body(player)
	if not character then return end

	state.shiftLocked = enabled
	character:SetAttribute("OverdriveShiftLocked", enabled)
	player:SetAttribute("ShiftLocked", enabled)
end

function PlayerState.readyMove(player: Player, moveId: string): boolean
	local state = states[player.UserId]
	if not state or state.phase ~= "Arena" or state.move.id == moveId then return false end
	local character = HitDetection.body(player)
	if not character then return false end
	local fighter = Roster.fighters[state.fighter]
	local move: Types.Move? = nil
	if moveId == fighter.weapon.id then
		move = fighter.weapon
	else
		for _, ability in fighter.abilities do
			if ability.id == moveId and Progression.owns(player, state.fighter, ability) then
				move = ability
				break
			end
		end
	end
	if not move then return false end
	state.move = move
	GearVisuals.showWeapon(character, move == fighter.weapon)
	Replication.set(player, "ReadyMove", move.id)
	return true
end

function PlayerState.attackChoice(player: Player): (Types.FighterId?, Types.Move?)
	local state = states[player.UserId]
	if not state or state.phase ~= "Arena" or not Profiles.isActive(player) then return nil, nil end
	return state.fighter, state.move
end

function PlayerState.canTarget(target: Player, now: number): boolean
	local state = states[target.UserId]
	return state ~= nil and state.phase == "Arena" and now >= state.protectedUntil
end

function PlayerState.damage(target: Player, attacker: Player, fighter: Types.FighterId, now: number, damage: number)
	local state = states[target.UserId]
	local _, humanoid = HitDetection.body(target)
	if not state or not humanoid or not PlayerState.canTarget(target, now) then return end
	state.lastHit = { attacker = attacker, fighter = fighter, time = now }
	humanoid:TakeDamage(damage)
	Replication.send(attacker, { kind = "Hit", damage = damage })
end

function PlayerState.endProtection(player: Player)
	local state = states[player.UserId]
	if state then state.protectedUntil = 0 end
end

function PlayerState.checkFalls()
	local threshold = Config.arena.floor - Config.arena.fallDepth
	for _, player in Players:GetPlayers() do
		local state = states[player.UserId]
		if state and state.phase == "Arena" then
			local _, humanoid, root = HitDetection.body(player)
			if humanoid and root and root.Position.Y < threshold then humanoid.Health = 0 end
		end
	end
end

return PlayerState
