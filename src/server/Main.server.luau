--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Facing = require(shared.Facing)
local Arena = require(script.Parent.Arena)
local Combat = require(script.Parent.Combat)
local FighterPreviews = require(script.Parent.FighterPreviews)
local PlayerState = require(script.Parent.PlayerState)

Players.CharacterAutoLoads = false
Arena.build()
FighterPreviews.build()
Facing.start()

local lastRequests: { [number]: { [string]: number } } = {}
Players.PlayerAdded:Connect(PlayerState.add)
Players.PlayerRemoving:Connect(function(player)
	lastRequests[player.UserId] = nil
	Combat.remove(player)
	PlayerState.remove(player)
end)
for _, player in Players:GetPlayers() do task.spawn(PlayerState.add, player) end

local request = shared.Request :: RemoteEvent
request.OnServerEvent:Connect(function(player: Player, payload: unknown)
	if type(payload) ~= "table" then return end
	local action = payload.action
	if type(action) ~= "string" then return end
	local interval = Config.requestIntervals[action]
	if not interval then return end
	local now = workspace:GetServerTimeNow()
	local timings = lastRequests[player.UserId]
	if not timings then
		timings = {}
		lastRequests[player.UserId] = timings
	end
	if now - (timings[action] or 0) < interval then return end
	timings[action] = now

	if action == "Select" then
		local fighter = payload.fighter
		if fighter == "Ben" or fighter == "Beatrix" then PlayerState.select(player, fighter) end
	elseif action == "Upgrade" then
		local fighter = payload.fighter
		local level = payload.level
		if (fighter == "Ben" or fighter == "Beatrix") and type(level) == "number" then
			PlayerState.upgrade(player, fighter, level)
		end
	elseif action == "ShiftLock" then
		if type(payload.enabled) == "boolean" then PlayerState.setShiftLock(player, payload.enabled) end
	elseif action == "Ready" then
		if type(payload.move) == "string" and PlayerState.readyMove(player, payload.move) then
			Combat.cancelCharge(player)
		end
	elseif action == "Deploy" then
		PlayerState.deploy(player, Combat.reset)
	elseif action == "Lobby" then
		PlayerState.lobby(player)
	elseif action == "Fire" then
		if typeof(payload.aim) == "Vector3" then Combat.attack(player, payload.aim) end
	elseif action == "BeginCharge" then
		Combat.beginCharge(player)
	elseif action == "CancelCharge" then
		Combat.cancelCharge(player)
	elseif action == "Passive" then
		Combat.passive(player)
	end
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < Config.combat.fallCheckInterval then return end
	elapsed = 0
	PlayerState.checkFalls()
end)
