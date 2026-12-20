--!strict

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Types = require(script.Parent.Parent.Types)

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

function Effects.attack(style: Types.MoveKind, origin: Vector3, impact: Vector3, color: Color3, range: number)
	local body = effectPart(color)
	local distance = (impact - origin).Magnitude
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
		fade(body, if style == "ray" then 0.15 else 0.29)
	else
		body:Destroy()
	end
	local flash = effectPart(color)
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one * 0.3
	flash.Position = impact
	fade(flash, 0.24, Vector3.one * 1.4)
end

return Effects
