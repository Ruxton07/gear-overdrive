--!strict

local Types = require(script.Parent.Types)
local GearModels = require(script.Parent.GearModels)
local GearVisuals = {}

local sides = { "Right", "Left" }
local laserGrip = CFrame.new(0, -0.20, -0.53)
local bowGrip = CFrame.new(0, -0.10, -0.12) * CFrame.Angles(-math.pi / 2, 0, 0)
local aimingHandRotation = CFrame.Angles(math.pi / 2, 0, 0)

local function mount(parent: Instance, body: BasePart, part: Part, offset: CFrame)
	part.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = part
	weld.Parent = part
	part.Parent = parent
end

local function plate(parent: Instance, body: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, glow: boolean?)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	mount(parent, body, part, offset)
end

local function handFor(character: Model, side: string): BasePart?
	local hand = character:FindFirstChild(side .. "Hand") or character:FindFirstChild(side .. " Arm")
	return if hand and hand:IsA("BasePart") then hand else nil
end

local function poseArm(character: Model, hand: BasePart, side: string, pose: CFrame, elbow: Vector3): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso = character:FindFirstChild("UpperTorso")
	local upperArm = character:FindFirstChild(side .. "UpperArm")
	if not humanoid or not torso or not upperArm then return false end

	local name = side .. "WeaponAim"
	local target = Instance.new("Attachment")
	target.Name = name .. "Target"
	target.CFrame = pose
	target.Parent = torso

	local pole = Instance.new("Attachment")
	pole.Name = name .. "Elbow"
	pole.Position = elbow
	pole.Parent = torso

	local aim = Instance.new("IKControl")
	aim.Name = name
	aim.Type = Enum.IKControlType.Transform
	aim.ChainRoot = upperArm
	aim.EndEffector = hand
	aim.Target = target
	aim.Pole = pole
	aim.SmoothTime = 0.07
	aim.Parent = humanoid
	return true
end

local function addMuzzle(body: BasePart, position: Vector3)
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = position
	muzzle.Parent = body
end

local function heldWeapon(character: Model): Tool?
	local weapon = character:FindFirstChildOfClass("Tool")
	return if weapon and weapon:GetAttribute("OverdriveWeapon") then weapon else nil
end

local function setAimEnabled(character: Model, enabled: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	for _, side in sides do
		local aim = humanoid and humanoid:FindFirstChild(side .. "WeaponAim")
		if aim and aim:IsA("IKControl") then aim.Enabled = enabled end
	end
end

function GearVisuals.pauseAim(character: Model, paused: boolean)
	character:SetAttribute("WeaponAimPaused", paused)
	local weapon = heldWeapon(character)
	setAimEnabled(character, not paused and weapon ~= nil and weapon:GetAttribute("WeaponVisible") == true)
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
	weapon:SetAttribute("WeaponVisible", true)

	if fighter.weaponModel == "dualLaser" then
		weapon:SetAttribute("CatalogAssetId", GearModels.laserCatalogId)
		for _, side in sides do
			local hand = handFor(character, side)
			if not hand then continue end
			local sign = if side == "Right" then 1 else -1
			local pose = CFrame.new(sign * 1.32, 0.26, -1.44) * aimingHandRotation
			local posed = poseArm(character, hand, side, pose, Vector3.new(sign * 2.08, -1.20, -0.35))
			local grip = if posed then aimingHandRotation:Inverse() * laserGrip else laserGrip
			local gun = GearModels.create("laser", side .. "Laser")
			addMuzzle(gun, GearModels.laserMuzzle)
			mount(weapon, hand, gun, grip)
		end
	else
		weapon:SetAttribute("CatalogAssetId", GearModels.bowCatalogId)
		local bowHand = handFor(character, "Left")
		if bowHand then
			local pose = CFrame.new(-1.12, 0.34, -1.44) * aimingHandRotation
			local posed = poseArm(character, bowHand, "Left", pose, Vector3.new(-2, -0.96, -0.16))
			local bow = GearModels.create("bow", "Bow")
			local arrow = GearModels.create("arrow", "NockedArrow")
			local grip = if posed then aimingHandRotation:Inverse() * bowGrip else bowGrip
			local tip = GearModels.arrowOnBow:PointToWorldSpace(-Vector3.zAxis * arrow.Size.Z / 2)
			addMuzzle(bow, tip)
			mount(weapon, bowHand, bow, grip)
			mount(weapon, bow, arrow, GearModels.arrowOnBow)
		end
	end
	weapon.Parent = character
end

function GearVisuals.muzzlePositions(character: Model): { Vector3 }
	local weapon = heldWeapon(character)
	local positions: { Vector3 } = {}
	if not weapon then return positions end
	for _, part in weapon:GetChildren() do
		local muzzle = part:FindFirstChild("Muzzle")
		if muzzle and muzzle:IsA("Attachment") then table.insert(positions, muzzle.WorldPosition) end
	end
	return positions
end

function GearVisuals.showWeapon(character: Model, visible: boolean)
	local weapon = heldWeapon(character)
	if not weapon then return end
	weapon:SetAttribute("WeaponVisible", visible)
	setAimEnabled(character, visible and character:GetAttribute("WeaponAimPaused") ~= true)
	for _, part in weapon:GetChildren() do
		if part:IsA("BasePart") then
			local nocking = part.Name == "NockedArrow" and weapon:GetAttribute("NockingArrow")
			part.Transparency = if visible and not nocking then 0 else 1
		end
	end
end

function GearVisuals.renockArrow(character: Model, seconds: number)
	local weapon = heldWeapon(character)
	if not weapon then return end
	local arrow = weapon:FindFirstChild("NockedArrow")
	if not arrow or not arrow:IsA("BasePart") then return end
	weapon:SetAttribute("NockingArrow", true)
	arrow.Transparency = 1
	task.delay(seconds, function()
		if weapon.Parent ~= character or arrow.Parent ~= weapon then return end
		weapon:SetAttribute("NockingArrow", false)
		if weapon:GetAttribute("WeaponVisible") then arrow.Transparency = 0 end
	end)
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
