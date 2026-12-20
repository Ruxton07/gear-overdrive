--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local shared = game:GetService("ReplicatedStorage").Overdrive
local Config = require(shared.Config)
local Roster = require(shared.Roster)
local Types = require(shared.Types)

type Profile = {
	Data: Types.SavedData,
	IsActive: (Profile) -> boolean,
	AddUserId: (Profile, number) -> (),
	ListenToRelease: (Profile, () -> ()) -> (),
	Release: (Profile) -> (),
}
type ProfileStore = {
	Mock: ProfileStore,
	LoadProfileAsync: (ProfileStore, string, string) -> Profile?,
}
type ProfileServiceAPI = { GetProfileStore: (string, Types.SavedData) -> ProfileStore }

local Profiles = {}
local serviceModule = ServerScriptService:FindFirstChild("ProfileService")
local store: ProfileStore? = nil
if serviceModule and serviceModule:IsA("ModuleScript") then
	local service = require(serviceModule) :: ProfileServiceAPI
	local profileStore = service.GetProfileStore(Config.profile.storeName, {
		version = Config.profile.version,
		knockouts = { Ben = 0, Beatrix = 0 },
		gold = Config.economy.startingGold,
		lastPlayedAt = 0,
	})
	store = if RunService:IsStudio() then profileStore.Mock else profileStore
else
	warn("Overdrive requires ServerScriptService.ProfileService")
end

local active: { [number]: Profile } = {}
local loading: { [number]: boolean } = {}

local function validate(data: unknown): Types.SavedData?
	if type(data) ~= "table" then return nil end
	local version = data.version
	local source = data.knockouts
	-- Version 0 used fighter IDs as top-level counters.
	if version == 0 then source = data end
	if version ~= 0 and version ~= 1 and version ~= Config.profile.version then return nil end
	if type(source) ~= "table" then return nil end
	local counters: { [string]: number } = {}
	for _, fighter in Roster.order do
		local count = source[fighter]
		if type(count) ~= "number" or count < 0 or count > Config.profile.maxKnockouts or count % 1 ~= 0 then
			return nil
		end
		counters[fighter] = count
	end
	local gold, lastPlayedAt = Config.economy.startingGold, 0
	if version == Config.profile.version then
		local balance, activity = data.gold, data.lastPlayedAt
		if type(balance) ~= "number" or balance < 0 or balance > Config.economy.maxGold or balance % 1 ~= 0
			or type(activity) ~= "number" or activity < 0 or activity % 1 ~= 0 then
			return nil
		end
		gold, lastPlayedAt = balance, activity
	end
	return { version = Config.profile.version, knockouts = counters, gold = gold, lastPlayedAt = lastPlayedAt }
end

function Profiles.open(player: Player, onRelease: () -> ()): boolean
	local joinedAt = os.time()
	local userId = player.UserId
	if not store or loading[userId] or active[userId] then return false end
	local profileStore = store
	loading[userId] = true
	local success, profile = pcall(function()
		return profileStore:LoadProfileAsync(Config.profile.keyPrefix .. userId, "ForceLoad")
	end)
	loading[userId] = nil
	if not success or not profile then return false end
	if player.Parent ~= Players or not profile:IsActive() then
		profile:Release()
		return false
	end
	local data = validate(profile.Data)
	if not data then
		-- Release without replacing a malformed or newer save with defaults.
		profile:Release()
		return false
	end
	if data.lastPlayedAt == 0 or joinedAt - data.lastPlayedAt > Config.economy.goldCarryoverSeconds then
		data.gold = Config.economy.startingGold
	end
	data.lastPlayedAt = os.time()
	profile.Data = data
	if userId > 0 then profile:AddUserId(userId) end
	active[userId] = profile
	profile:ListenToRelease(function()
		if active[userId] ~= profile then return end
		active[userId] = nil
		onRelease()
	end)
	return true
end

function Profiles.isActive(player: Player): boolean
	local profile = active[player.UserId]
	return profile ~= nil and profile:IsActive()
end

function Profiles.knockouts(player: Player, fighter: Types.FighterId): number
	local profile = active[player.UserId]
	return if profile and profile:IsActive() then profile.Data.knockouts[fighter] else 0
end

function Profiles.recordKnockout(player: Player, fighter: Types.FighterId): number?
	local profile = active[player.UserId]
	if not profile or not profile:IsActive() then return nil end
	local count = math.min(profile.Data.knockouts[fighter] + 1, Config.profile.maxKnockouts)
	profile.Data.knockouts[fighter] = count
	return count
end

function Profiles.gold(player: Player): number
	local profile = active[player.UserId]
	return if profile and profile:IsActive() then profile.Data.gold else Config.economy.startingGold
end

function Profiles.setGold(player: Player, gold: number): boolean
	local profile = active[player.UserId]
	if not profile or not profile:IsActive() then return false end
	profile.Data.gold = gold
	profile.Data.lastPlayedAt = os.time()
	return true
end

function Profiles.close(player: Player)
	local profile = active[player.UserId]
	active[player.UserId] = nil
	if profile and profile:IsActive() then
		profile.Data.lastPlayedAt = os.time()
		profile:Release()
	end
end

-- Autosaves capture recent activity even if a server closes before PlayerRemoving runs.
task.spawn(function()
	while true do
		task.wait(Config.economy.goldCheckpointInterval)
		local now = os.time()
		for _, profile in active do
			if profile:IsActive() and profile.Data.gold > 0 then profile.Data.lastPlayedAt = now end
		end
	end
end)

return Profiles
