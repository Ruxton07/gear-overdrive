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
	part.Parent = parent
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = part
	weld.Parent = part
end

function GearVisuals.equip(character: Model, fighter: Types.Fighter)
	local move = fighter.weapon
	local weapon = Instance.new("Tool")
	weapon.Name = move.name
	weapon.ToolTip = move.description
	weapon.RequiresHandle = false
	weapon.CanBeDropped = false
	weapon.ManualActivationOnly = true
	weapon:SetAttribute("OverdriveWeapon", true)
	local hands = if move.paired then { "RightHand", "LeftHand" } else { "RightHand" }
	local accent = move.color or fighter.accent
	for _, handName in hands do
		local hand = character:FindFirstChild(handName)
			or character:FindFirstChild(if handName == "RightHand" then "Right Arm" else "Left Arm")
		if not hand or not hand:IsA("BasePart") then continue end
		local offset = CFrame.new(0, -0.15, -0.46)
		plate(weapon, hand, "Housing", Vector3.new(0.55, 0.51, 1.32), offset, fighter.armor)
		plate(weapon, hand, "Emitter", Vector3.new(0.34, 0.23, 0.08), offset * CFrame.new(0, 0, -0.70), accent, true)
		plate(weapon, hand, "Power cell", Vector3.new(0.21, 0.11, 0.86), offset * CFrame.new(0, 0.28, 0), accent, true)
	end
	weapon.Parent = character
end

function GearVisuals.showWeapon(character: Model, visible: boolean)
	local weapon = character:FindFirstChildOfClass("Tool")
	if not weapon or not weapon:GetAttribute("OverdriveWeapon") then return end
	for _, part in weapon:GetChildren() do
		if part:IsA("BasePart") then part.Transparency = if visible then 0 else 1 end
	end
end

function GearVisuals.showBow(character: Model, color: Color3?)
	local previous = character:FindFirstChild("ChargeBow")
	if previous then previous:Destroy() end
	if not color then return end
	local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	if not hand or not hand:IsA("BasePart") then return end
	local model = Instance.new("Folder")
	model.Name = "ChargeBow"
	model.Parent = character
	local body = Color3.fromRGB(48, 56, 67)
	local grip = Vector3.new(0, -0.15, -0.27)
	local function segment(name: string, a: Vector3, b: Vector3, width: number, tint: Color3, glow: boolean?)
		plate(model, hand, name, Vector3.new(width, width, (b - a).Magnitude),
			CFrame.lookAt((a + b) / 2, b), tint, glow)
	end
	local a = grip + Vector3.yAxis * 0.30
	local b = grip - Vector3.yAxis * 0.30
	segment("Grip", a, b, 0.26, body)
	for _, sign in { -1, 1 } do
		local inner = grip + Vector3.new(0, sign * 0.30, 0)
		local joint = grip + Vector3.new(0, sign * 0.95, -0.23)
		local tip = grip + Vector3.new(0, sign * 1.41, 0.28)
		segment("Limb", inner, joint, 0.15, body)
		segment("Emitter", joint, tip, 0.13, color, true)
		segment("String", tip, grip + Vector3.zAxis * 0.62, 0.035, color, true)
	end
end

return GearVisuals
