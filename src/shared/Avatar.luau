--!strict

local Types = require(script.Parent.Types)

local Avatar = {}

function Avatar.describe(fighter: Types.Fighter): HumanoidDescription
	local outfit = fighter.outfit
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = fighter.skin
	description.LeftArmColor = fighter.skin
	description.RightArmColor = fighter.skin
	description.TorsoColor = fighter.suit
	description.LeftLegColor = fighter.armor
	description.RightLegColor = fighter.armor
	description.Shirt = outfit.shirt
	description.Pants = outfit.pants
	description.HairAccessory = tostring(outfit.hair)
	local facialAccessory = outfit.faceAccessory
	local backAccessory = outfit.backAccessory
	if facialAccessory then description.FaceAccessory = tostring(facialAccessory) end
	if backAccessory then description.BackAccessory = tostring(backAccessory) end
	return description
end

function Avatar.disableAccessoryCollisions(character: Model)
	for _, accessory in character:GetChildren() do
		if not accessory:IsA("Accessory") then continue end
		for _, part in accessory:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Massless = true
			end
		end
	end
end

return Avatar
