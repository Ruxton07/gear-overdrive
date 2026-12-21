--!strict

local Lighting = game:GetService("Lighting")
local Config = require(game:GetService("ReplicatedStorage").Overdrive.Config)

local Arena = {}
local ground = Config.arena.floor
local grass = Color3.fromRGB(61, 122, 57)
local dirt = Color3.fromRGB(108, 79, 58)
local concrete = Color3.fromRGB(104, 105, 111)
local darkConcrete = Color3.fromRGB(73, 75, 82)
local roof = Color3.fromRGB(168, 55, 41)

function Arena.build()
	local map = Instance.new("Model")
	map.Name = Config.arena.name
	map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local function block(name: string, size: Vector3, position: Vector3, tint: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position + Vector3.yAxis * ground
		part.Color = tint
		part.Anchored = true
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.Parent = map
		return part
	end

	local function patch(name: string, center: Vector3, width: number, length: number, depth: number)
		local turfHeight = 0.8
		block(name .. " soil", Vector3.new(width, depth, length), center - Vector3.yAxis * (depth / 2 + turfHeight), dirt)
		local turf = block(name .. " turf", Vector3.new(width, turfHeight, length), center - Vector3.yAxis * (turfHeight / 2), grass)
		turf.Material = Enum.Material.Plastic
		turf.TopSurface = Enum.SurfaceType.Studs
	end

	local function ramp(name: string, bottom: Vector3, top: Vector3, width: number)
		local slab = block(name, Vector3.new(width, 1, (top - bottom).Magnitude), (bottom + top) / 2, concrete)
		slab.CFrame = CFrame.lookAt(slab.Position, top + Vector3.yAxis * ground)
	end

	local function lookout(name: string, center: Vector3)
		for _, x in { -3.5, 3.5 } do
			for _, z in { -3.5, 3.5 } do
				block(name .. " support", Vector3.new(1.3, 7, 1.3), center + Vector3.new(x, 3.5, z), concrete)
			end
		end
		block(name .. " roof", Vector3.new(10, 1.4, 10), center + Vector3.yAxis * 7.7, roof)
	end

	patch("Main island", Vector3.zero, 106, 90, 16)
	patch("North terrace", Vector3.new(-21, 2, -29), 30, 23, 2)
	patch("North upper terrace", Vector3.new(-23, 4, -33), 22, 13, 2)
	patch("South terrace", Vector3.new(21, 2, 29), 30, 23, 2)
	patch("South upper terrace", Vector3.new(23, 4, 33), 22, 13, 2)
	patch("East shelf", Vector3.new(32, 2, -16), 24, 16, 2)
	patch("West shelf", Vector3.new(-32, 2, 16), 24, 16, 2)

	local bridgeWidth = 10
	local bridgeZ = -4
	local deckHeight = 7.5
	block("Crossing", Vector3.new(48, 1, bridgeWidth), Vector3.new(0, deckHeight, bridgeZ), concrete)
	ramp("West ramp", Vector3.new(-44, -0.45, bridgeZ), Vector3.new(-23.5, deckHeight, bridgeZ), bridgeWidth)
	ramp("East ramp", Vector3.new(44, -0.45, bridgeZ), Vector3.new(23.5, deckHeight, bridgeZ), bridgeWidth)
	for _, x in { -20, 20 } do
		block("Crossing pier", Vector3.new(5, 7, 6), Vector3.new(x, 3.5, bridgeZ), darkConcrete)
	end

	lookout("North lookout", Vector3.new(-23, 4, -33))
	lookout("South lookout", Vector3.new(23, 4, 33))
	for _, point in {
		Vector3.new(-31, 0, -19), Vector3.new(31, 0, 19), Vector3.new(-13, 0, 12), Vector3.new(13, 0, -15),
	} do
		block("Stone cover", Vector3.new(8, 4.5, 4), point + Vector3.yAxis * 2.25, darkConcrete)
	end

	local base = workspace:FindFirstChild("Baseplate")
	if base and base:IsA("BasePart") then
		base.Transparency = 1
		base.CanCollide = false
		base.CanQuery = false
		for _, surface in base:GetChildren() do
			if surface:IsA("Decal") then surface.Transparency = 1 end
		end
	end
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		spawn.Transparency = 1
		spawn.CanCollide = false
		for _, surface in spawn:GetChildren() do
			if surface:IsA("Decal") then surface.Transparency = 1 end
		end
	end
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(125, 132, 143)
	Lighting.OutdoorAmbient = Color3.fromRGB(147, 159, 177)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
	atmosphere.Density = 0.24
	atmosphere.Haze = 1.45
	atmosphere.Color = Color3.fromRGB(180, 218, 248)
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.34
	clouds.Density = 0.62
	clouds.Color = Color3.fromRGB(245, 249, 255)
	clouds.Parent = workspace.Terrain
	map.Parent = workspace
	return map
end

return Arena
