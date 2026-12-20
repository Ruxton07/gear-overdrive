--!strict

local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage").Overdrive
local Avatar = require(shared.Avatar)
local Roster = require(shared.Roster)

local FighterPreviews = {}

local function alignAccessories(model: Model)
	-- Anchored viewport rigs are never stepped by physics to resolve accessory joints.
	for _, accessory in model:GetChildren() do
		if not accessory:IsA("Accessory") then continue end
		local handle = accessory:FindFirstChild("Handle")
		if not handle or not handle:IsA("BasePart") then continue end
		local attachment = handle:FindFirstChildOfClass("Attachment")
		if not attachment then continue end
		for _, body in model:GetChildren() do
			if not body:IsA("BasePart") then continue end
			local mount = body:FindFirstChild(attachment.Name)
			if mount and mount:IsA("Attachment") then
				handle.CFrame = mount.WorldCFrame * attachment.CFrame:Inverse()
				break
			end
		end
	end
end

function FighterPreviews.build()
	for _, id in Roster.order do
		task.spawn(function()
			local description = Avatar.describe(Roster.fighters[id])
			local ok, model = pcall(function()
				return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
			end)
			description:Destroy()
			if not ok then
				warn("Overdrive could not load the roster preview for", id, model)
				return
			end
			model.Name = id
			model:PivotTo(CFrame.identity)
			for _, object in model:GetDescendants() do
				if object:IsA("BasePart") then object.Anchored = true end
				if object:IsA("BaseScript") then object:Destroy() end
			end
			alignAccessories(model)
			model.Parent = shared.FighterPreviews
		end)
	end
end

return FighterPreviews
