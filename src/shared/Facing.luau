--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)

local Facing = {}

function Facing.start()
	RunService:BindToSimulation(function()
		local localPlayer = Players.LocalPlayer
		local players = if localPlayer then { localPlayer } else Players:GetPlayers()
		for _, player in players do
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
			if not character or not character:GetAttribute("OverdriveFighter") or not root or not root:IsA("BasePart")
				or not humanoid or humanoid.Health <= 0 then continue end
			if localPlayer and RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then continue end
			local look = player:GetCameraState().CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > Config.combat.minPlanarAim then
				root.CFrame = CFrame.lookAlong(root.Position, flat)
			end
		end
	end)
end

return Facing
