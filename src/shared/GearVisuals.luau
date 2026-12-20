--!strict

local Types = require(script.Parent.Types)

local GearVisuals = {}

local function plate(parent: Instance, body: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, glow: boolean?)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = body.CFrame * offset
	part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Anchored = body.Anchored
	part.Parent = parent
	if not part.Anchored then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

function GearVisuals.equip(character: Model, fighter: Types.Fighter, move: Types.Move)
	local existing = character:FindFirstChild("HeldGear")
	if existing then existing:Destroy() end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then return end
	local folder = Instance.new("Folder")
	folder.Name = "HeldGear"
	folder.Parent = character
	local length = if move.kind == "arc" then 0.65 elseif move.kind == "rail" then 2.15 else 1.22
	local offset = CFrame.new(0, -0.15, -length * 0.34)
	plate(folder, hand, "Housing", Vector3.new(0.55, 0.51, length), offset, fighter.armor)
	plate(folder, hand, "Emitter", Vector3.new(0.34, 0.23, 0.08),
		offset * CFrame.new(0, 0, -length / 2 - 0.04), fighter.accent, true)
	plate(folder, hand, "Power cell", Vector3.new(0.21, 0.11, length * 0.65),
		offset * CFrame.new(0, 0.28, 0), fighter.accent, true)
end

return GearVisuals
