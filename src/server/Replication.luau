--!strict

local shared = game:GetService("ReplicatedStorage").Overdrive
local Types = require(shared.Types)
local effects = shared.Effects :: RemoteEvent
local Replication = {}

function Replication.set(player: Player, key: string, value: string | number)
	player:SetAttribute(key, value)
end

function Replication.send(player: Player, effect: Types.Effect)
	effects:FireClient(player, effect)
end

function Replication.broadcast(effect: Types.Effect)
	effects:FireAllClients(effect)
end

return Replication
