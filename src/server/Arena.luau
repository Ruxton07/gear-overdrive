--!strict

local Lighting = game:GetService("Lighting")
local Config = require(game:GetService("ReplicatedStorage").Overdrive.Config)

local Arena = {}
local ground = Config.arena.floor
local grass = Color3.fromRGB(72, 135, 66)
local moss = Color3.fromRGB(91, 151, 73)
local dirt = Color3.fromRGB(126, 91, 65)
local rock = Color3.fromRGB(100, 111, 121)
local darkRock = Color3.fromRGB(72, 83, 96)
local plank = Color3.fromRGB(151, 110, 68)
local timber = Color3.fromRGB(93, 69, 51)
local roof = Color3.fromRGB(192, 114, 55)
local gold = Color3.fromRGB(252, 191, 80)
local blue = Color3.fromRGB(69, 150, 181)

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

	local function patch(name: string, center: Vector3, width: number, length: number, depth: number, tint: Color3?)
		block(name .. " soil", Vector3.new(width, depth, length), center - Vector3.yAxis * (depth / 2 + 0.4), dirt)
		local turf = block(name .. " turf", Vector3.new(width, 0.8, length), center - Vector3.yAxis * 0.4, tint or grass)
		turf.Material = Enum.Material.Plastic
		turf.TopSurface = Enum.SurfaceType.Studs
	end

	local function beam(name: string, a: Vector3, b: Vector3, width: number, thickness: number, tint: Color3): Part
		local part = block(name, Vector3.new(width, thickness, (b - a).Magnitude), (a + b) / 2, tint)
		part.CFrame = CFrame.lookAt(part.Position, b + Vector3.yAxis * ground)
		return part
	end

	local function bridge(name: string, a: Vector3, b: Vector3, width: number)
		-- One smooth collision surface under evenly spaced deck slats.
		local base = beam(name, a, b, width, 0.9, timber)
		local count = math.ceil(base.Size.Z / 2.35)
		for index = 1, count do
			local z = ((index - 0.5) / count - 0.5) * base.Size.Z
			local board = block("Bridge slat", Vector3.new(width, 0.15, base.Size.Z / count - 0.09), Vector3.zero, plank)
			board.CFrame = base.CFrame * CFrame.new(0, 0.48, z)
			board.CanCollide = false
			board.CanQuery = false
		end
		for _, side in { -1, 1 } do
			local offset = base.CFrame.RightVector * (side * (width / 2 - 0.19))
			local start, finish = a + offset, b + offset
			local rise = Vector3.yAxis * 2.05
			beam("Bridge rail", start + rise, finish + rise, 0.29, 0.33, timber)
			local posts = math.ceil(base.Size.Z / 9)
			for index = 0, posts do
				block("Bridge post", Vector3.new(0.49, 2.35, 0.49),
					start:Lerp(finish, index / posts) + Vector3.yAxis * 1.23, timber)
			end
		end
	end

	local function tower(center: Vector3, signal: Color3)
		block("Lookout foundation", Vector3.new(12, 1.15, 12), center + Vector3.yAxis * 0.55, darkRock)
		block("Lookout base", Vector3.new(9, 4.8, 9), center + Vector3.yAxis * 2.8, rock)
		block("Lookout deck", Vector3.new(12, 0.9, 12), center + Vector3.yAxis * 5.3, timber)
		for _, x in { -5, 5 } do
			for _, z in { -5, 5 } do
				block("Lookout post", Vector3.new(0.78, 6.8, 0.78), center + Vector3.new(x, 8.75, z), timber)
			end
			block("Lookout rail", Vector3.new(0.37, 0.4, 10.3), center + Vector3.new(x, 6.85, 0), timber)
		end
		for tier = 0, 4 do
			local edge = 14 - tier * 2.55
			block("Lookout roof", Vector3.new(edge, 0.82, edge),
				center + Vector3.new(0, 12.3 + tier * 0.76, 0), roof)
		end
		block("Flagpole", Vector3.new(0.23, 4, 0.23), center + Vector3.new(0, 17.5, 0), darkRock)
		block("Signal pennant", Vector3.new(3, 1.45, 0.19), center + Vector3.new(1.55, 18.45, 0), signal)
	end

	local function tree(center: Vector3, height: number)
		block("Trunk", Vector3.new(1.1, height, 1.1), center + Vector3.yAxis * (height / 2), timber)
		block("Leaves", Vector3.new(5.6, 2.6, 4.8), center + Vector3.yAxis * (height - 0.2), Color3.fromRGB(71, 130, 75))
		block("Leaves", Vector3.new(3.7, 2.0, 3.6), center + Vector3.yAxis * (height + 1.5), moss)
	end

	patch("Main island", Vector3.new(0, 0, 0), 102, 86, 15)
	block("Island underside", Vector3.new(82, 8, 69), Vector3.new(-3, -19, -1), dirt)
	block("Island underside ridge", Vector3.new(55, 6, 49), Vector3.new(4, -25, 2), darkRock)
	patch("West apron", Vector3.new(-55, -0.03, 22), 8.2, 34, 11)
	patch("East apron", Vector3.new(55, -0.03, -22), 8.2, 34, 11)
	patch("North overlook", Vector3.new(-18, 2, -32), 32, 17, 7, moss)
	patch("North ridge", Vector3.new(-20, 4, -36), 25, 10, 6)
	patch("South overlook", Vector3.new(23, 2, 32), 35, 17, 7, moss)
	patch("South ridge", Vector3.new(26, 4, 36), 24, 10, 6)
	patch("Center bench", Vector3.new(6, 1.8, 13), 28, 16, 4, moss)
	patch("Center upper step", Vector3.new(10, 3.5, 15), 17, 9, 4)
	patch("East high shelf", Vector3.new(30, 2, -15), 21, 13, 5)
	patch("West high shelf", Vector3.new(-27, 2, 19), 18, 11, 5)
	patch("North annex", Vector3.new(47, 4, -53), 32, 19, 13, moss)
	patch("South annex", Vector3.new(-45, 4, 54), 29, 21, 13, moss)
	patch("Outer fragment", Vector3.new(69, -5, -2), 13, 17, 9)
	patch("Outer fragment", Vector3.new(-72, -4, -24), 13, 18, 9)
	patch("Outer fragment", Vector3.new(7, -8, 62), 13, 9, 7)
	bridge("North footbridge", Vector3.new(39, -0.4, -34), Vector3.new(46, 3.6, -48), 7)
	bridge("South footbridge", Vector3.new(-37, -0.4, 35), Vector3.new(-44, 3.6, 51), 7)

	bridge("West ramp", Vector3.new(-38, -0.4, 2), Vector3.new(-20, 7.6, -8), 8)
	bridge("Crossing", Vector3.new(-20, 7.6, -8), Vector3.new(27, 7.6, 4), 8)
	bridge("East ramp", Vector3.new(27, 7.6, 4), Vector3.new(43, -0.4, 13), 8)
	for _, pier in { Vector2.new(-20, -8), Vector2.new(27, 4) } do
		block("Viaduct pier", Vector3.new(4.5, 7.2, 4.5), Vector3.new(pier.X, 3.5, pier.Y), rock)
		block("Viaduct capital", Vector3.new(7.2, 0.75, 5.5), Vector3.new(pier.X, 7.05, pier.Y), darkRock)
	end

	tower(Vector3.new(46, 4, -57), blue)
	tower(Vector3.new(-45, 4, 57), gold)
	beam("Lookout steps", Vector3.new(55, 3.6, -50), Vector3.new(51, 9.35, -54), 3.7, 0.7, plank)
	beam("Lookout steps", Vector3.new(-54, 3.6, 50), Vector3.new(-49, 9.35, 54), 3.7, 0.7, plank)
	for _, point in {
		Vector3.new(-46, 0, -19), Vector3.new(-47, 0, 32), Vector3.new(45, 0, 30),
		Vector3.new(53, 0, -27), Vector3.new(-17, 4, -37), Vector3.new(23, 4, 37),
		Vector3.new(69, -5, -2), Vector3.new(-72, -4, -24),
	} do tree(point, 5.5) end

	for _, point in {
		Vector3.new(-29, 0, -24), Vector3.new(-7, 0, 21), Vector3.new(18, 0, -24),
		Vector3.new(33, 0, 25), Vector3.new(48, 0, -14), Vector3.new(-38, 0, 28),
	} do
		block("Stone cover", Vector3.new(6, 3.7, 3.6), point + Vector3.yAxis * 1.85, rock)
		block("Stone cap", Vector3.new(6.5, 0.65, 4), point + Vector3.yAxis * 3.7, darkRock)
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
