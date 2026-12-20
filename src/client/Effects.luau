--!strict

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local shared = script.Parent.Parent
local Config = require(shared.Config)
local GearModels = require(shared.GearModels)
local Types = require(shared.Types)
local arrowVisual = Config.arrowVisual
local laserImpactVisual = Config.laserImpactVisual

local Effects = {}

local function effectPart(color: Color3): Part
	local part = Instance.new("Part")
	part.Name = "OverdriveEffect"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	return part
end

local function fade(part: Part, duration: number, size: Vector3?)
	part.Parent = workspace
	local goals = { Transparency = 1, Size = size or part.Size }
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
	Debris:AddItem(part, duration + 0.05)
end

local function arrowShot(origin: Vector3, impact: Vector3, stickDirection: Vector3?)
	local segment = impact - origin
	local distance = segment.Magnitude
	local hasFlight = distance > 0.06
	local direction = if hasFlight then segment.Unit else stickDirection
	if not direction then return end

	local flightTime = 0
	if hasFlight then
		flightTime = math.clamp(distance / arrowVisual.speed, arrowVisual.minFlightTime, arrowVisual.maxFlightTime)
		local trace = effectPart(arrowVisual.traceColor)
		trace.Name = "ArrowAirTrace"
		trace.Material = Enum.Material.SmoothPlastic
		trace.Transparency = arrowVisual.traceTransparency
		trace.Size = Vector3.new(arrowVisual.traceWidth, arrowVisual.traceWidth, distance)
		trace.CFrame = CFrame.lookAlong((origin + impact) / 2, direction)
		fade(trace, flightTime + arrowVisual.fadeTime)
	end

	local arrow = GearModels.create("arrow", "OverdriveArrow")
	arrow.Anchored = true
	arrow.CastShadow = false
	local tipOffset = direction * (arrow.Size.Z / 2)
	local endPosition = impact - tipOffset
	if stickDirection then endPosition += direction * arrowVisual.embedDepth end
	local endFrame = CFrame.lookAlong(endPosition, direction)
	arrow.CFrame = if hasFlight then CFrame.lookAlong(origin - tipOffset, direction) else endFrame
	local glow = Instance.new("PointLight")
	glow.Color = arrowVisual.glowColor
	glow.Range = arrowVisual.glowRange
	glow.Brightness = arrowVisual.glowBrightness
	glow.Parent = arrow
	arrow.Parent = workspace

	if stickDirection then Debris:AddItem(arrow, flightTime + arrowVisual.impactLifetime) end
	if not hasFlight then return end
	local travel = TweenService:Create(arrow, TweenInfo.new(flightTime, Enum.EasingStyle.Linear), {
		CFrame = endFrame,
	})
	if not stickDirection then
		travel.Completed:Once(function()
			if arrow.Parent then fade(arrow, arrowVisual.fadeTime) end
		end)
		Debris:AddItem(arrow, flightTime + arrowVisual.fadeTime + 0.15)
	end
	travel:Play()
end

local function laserImpact(frame: CFrame, color: Color3)
	local impactColor = Color3.new():Lerp(color, laserImpactVisual.brightness)
	local cube = effectPart(impactColor)
	cube.Name = "LaserImpactCube"
	cube.Size = Vector3.one * laserImpactVisual.startSize
	cube.CFrame = frame
	cube.Transparency = laserImpactVisual.startTransparency

	local crossed = cube:Clone()
	crossed.CFrame = frame * CFrame.Angles(0, 0, math.pi / 4)
	crossed.Color = impactColor:Lerp(Color3.new(1, 1, 1), laserImpactVisual.highlightBlend)

	local expanded = Vector3.one * laserImpactVisual.endSize
	fade(cube, laserImpactVisual.fadeTime, expanded)
	fade(crossed, laserImpactVisual.fadeTime, expanded)
end

function Effects.attack(style: Types.AttackStyle, origin: Vector3, impact: Vector3, color: Color3, range: number,
	showImpact: boolean?, stickDirection: Vector3?)
	if style == "arrow" then
		arrowShot(origin, impact, stickDirection)
		return
	end
	local body = effectPart(color)
	local segment = impact - origin
	local distance = segment.Magnitude
	if style == "pulse" then
		body.Shape = Enum.PartType.Ball
		body.Size = Vector3.one
		body.Position = origin
		body.Transparency = 0.65
		fade(body, 0.36, Vector3.new(range * 2, 2.5, range * 2))
	elseif distance > 0.06 then
		local width = if style == "rail" then 0.65 elseif style == "arc" then 1.1 else 0.16
		body.Size = Vector3.new(width, width, distance)
		body.CFrame = CFrame.lookAt((origin + impact) / 2, impact)
		fade(body, if style == "ray" or style == "laser" then 0.15 else 0.29)
	else
		body:Destroy()
	end
	if style == "laser" then
		if showImpact ~= false then
			local frame = if distance > 0.06 then CFrame.lookAlong(impact, segment.Unit) else CFrame.new(impact)
			laserImpact(frame, color)
		end
		return
	end
	local flash = effectPart(color)
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one * 0.3
	flash.Position = impact
	fade(flash, 0.24, Vector3.one * 1.4)
end

type RootJoint = Motor6D | AnimationConstraint
type PassivePose = { start: number, duration: number, base: CFrame, previous: CFrame }

local poses: { [RootJoint]: PassivePose } = {}

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for joint, pose in poses do
		local alpha = math.clamp((now - pose.start) / pose.duration, 0, 1)
		if not joint.Parent then
			poses[joint] = nil
			continue
		end
		if joint.Transform ~= pose.previous then pose.base = joint.Transform end
		if alpha == 1 then
			if joint.Transform == pose.previous then joint.Transform = pose.base end
			poses[joint] = nil
			continue
		end
		local turn = CFrame.new(0, -0.68 * math.sin(math.pi * alpha), 0) * CFrame.Angles(-2 * math.pi * alpha, 0, 0)
		local mount = joint.C0
		joint.Transform = mount:Inverse() * turn * mount * pose.base
		pose.previous = joint.Transform
	end
end)

function Effects.passive(character: Model, style: "roll" | "glide", duration: number, color: Color3)
	if not character then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	if style == "roll" then
		for _, joint in character:GetDescendants() do
			if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) and joint.Part0 == root then
				local transform = joint.Transform
				poses[joint] = { start = os.clock(), duration = duration, base = transform, previous = transform }
				break
			end
		end
	else
		local trail = effectPart(color)
		trail.Shape = Enum.PartType.Ball
		trail.Size = Vector3.new(1, 0.3, 1)
		trail.Position = root.Position - Vector3.yAxis * 1.3
		trail.Transparency = 0.48
		fade(trail, duration, Vector3.new(4, 0.25, 4))
	end
end

return Effects
