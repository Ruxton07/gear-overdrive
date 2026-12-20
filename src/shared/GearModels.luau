--!strict

local arrowVisual = require(script.Parent.Config).arrowVisual

type ModelName = "laser" | "bow" | "arrow"
type Mesh = { meshId: number, textureId: number, size: Vector3, scale: Vector3, color: Color3 }

-- Geometry and textures from the Roblox catalog tools. The original tools are never executed.
local models: { [ModelName]: Mesh } = {
	laser = {
		meshId = 181346014, textureId = 181346066, size = Vector3.new(0.5, 1.25, 2.25),
		scale = Vector3.one, color = Color3.fromRGB(163, 165, 162),
	},
	bow = {
		meshId = 159721306, textureId = 159721355, size = Vector3.new(0.28, 1.2, 3.12),
		scale = Vector3.new(1.5, 2.5, 1.8), color = Color3.fromRGB(163, 165, 162),
	},
	arrow = {
		meshId = 159721292, textureId = 159721355, size = Vector3.new(0.2, 0.2, 2),
		scale = Vector3.one, color = arrowVisual.glowColor,
	},
}

local GearModels = {
	laserCatalogId = 183355892,
	bowCatalogId = 160198008,
	arrowOnBow = CFrame.new(0.14, 0.37, 0) * CFrame.Angles(math.pi / 2, 0, 0),
	laserMuzzle = Vector3.new(-0.1, 0.385, -1.165),
}

function GearModels.create(modelName: ModelName, name: string): Part
	local spec = models[modelName]
	local isArrow = modelName == "arrow"
	local scale = if isArrow then arrowVisual.modelScale else 1
	local part = Instance.new("Part")
	part.Name = name
	part.Size = spec.size * scale
	part.Color = spec.color
	part.Material = if isArrow then Enum.Material.Neon else Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://" .. spec.meshId
	mesh.TextureId = "rbxassetid://" .. spec.textureId
	mesh.Scale = spec.scale * scale
	mesh.Parent = part
	return part
end

return GearModels
