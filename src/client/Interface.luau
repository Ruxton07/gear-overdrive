--!strict

local shared = script.Parent.Parent
local Types = require(shared.Types)
local Roster = require(shared.Roster)
local Config = require(shared.Config)

local Interface = {}
local background = Color3.fromRGB(16, 23, 35)
local panel = Color3.fromRGB(26, 37, 53)
local borderColor = Color3.fromRGB(65, 82, 105)
local ink = Color3.fromRGB(241, 246, 252)
local muted = Color3.fromRGB(177, 194, 214)
local saffron = Color3.fromRGB(255, 181, 87)
local heavy = Enum.Font.GothamBlack
local normal = Enum.Font.GothamMedium
local mono = Enum.Font.RobotoMono

local function frame(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3): Frame
	local object = Instance.new("Frame")
	object.Name = name
	object.BackgroundColor3 = color
	object.BorderSizePixel = 0
	object.Position = position
	object.Size = size
	object.Parent = parent
	return object
end

local function box(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3): Frame
	return frame(parent, name, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color)
end

local function outline(object: GuiObject, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Parent = object
	return stroke
end

local function label(parent: Instance, name: string, value: string, x: number, y: number, w: number, h: number,
	size: number, color: Color3?, font: Enum.Font?): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Text = value
	text.TextColor3 = color or ink
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(x, y)
	text.Size = UDim2.fromOffset(w, h)
	text.TextSize = size
	text.Font = font or normal
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Parent = parent
	return text
end

local function button(parent: Instance, name: string, value: string, x: number, y: number, w: number, h: number,
	color: Color3, textColor: Color3?): TextButton
	local control = Instance.new("TextButton")
	control.Name = name
	control.Text = value
	control.TextSize = 17
	control.Font = heavy
	control.TextColor3 = textColor or ink
	control.BackgroundColor3 = color
	control.BorderSizePixel = 0
	control.Position = UDim2.fromOffset(x, y)
	control.Size = UDim2.fromOffset(w, h)
	control.Parent = parent
	return control
end

local function scale(parent: Instance): UIScale
	local result = Instance.new("UIScale")
	result.Parent = parent
	return result
end

function Interface.build(parent: PlayerGui, send: (Types.Request) -> ())
	local screen = Instance.new("ScreenGui")
	screen.Name = "OverdriveUI"
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.DisplayOrder = 20
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = parent

	local surface = frame(screen, "Lobby", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), background)
	surface.BackgroundTransparency = 0.26
	local lobby = frame(surface, "Roster", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(746, 546), background)
	lobby.AnchorPoint = Vector2.new(0.5, 0.5)
	local lobbyScale = scale(lobby)
	outline(lobby, borderColor)
	box(lobby, "Accent", 0, 0, 746, 3, saffron)
	label(lobby, "Game", "GEAR OVERDRIVE!", 26, 20, 495, 56, 43, ink, heavy)
	label(lobby, "Mode", string.upper(Config.arena.name) .. "  /  FREE-FOR-ALL", 28, 82, 440, 17, 13, saffron, mono)
	local status = label(lobby, "Status", "", 469, 82, 249, 17, 13, muted, mono)
	status.TextXAlignment = Enum.TextXAlignment.Right

	local cards: { [string]: { edge: UIStroke, badge: TextLabel } } = {}
	for i, id in Roster.order do
		local fighter = Roster.fighters[id]
		local card = button(lobby, id, "", 28 + (i - 1) * 350, 115, 340, 166, panel)
		local edge = outline(card, borderColor)
		local art = Instance.new("ViewportFrame")
		art.Name = "Fighter"
		art.BackgroundTransparency = 1
		art.Position = UDim2.fromOffset(148, 1)
		art.Size = UDim2.fromOffset(191, 164)
		art.Ambient = Color3.fromRGB(136, 153, 187)
		art.LightColor = Color3.fromRGB(255, 230, 212)
		art.LightDirection = Vector3.new(-1, -1, 0.5)
		art.Parent = card
		local world = Instance.new("WorldModel")
		world.Parent = art
		local camera = Instance.new("Camera")
		camera.FieldOfView = 41
		camera.CFrame = CFrame.lookAt(Vector3.new(-3.9, 1.35, -9.6), Vector3.new(0, 0.25, 0))
		camera.Parent = art
		art.CurrentCamera = camera
		task.spawn(function()
			local preview = shared:WaitForChild("FighterPreviews"):WaitForChild(id, 20)
			if preview and preview:IsA("Model") and world.Parent then
				preview:Clone().Parent = world
			end
		end)
		box(card, "FighterColor", 0, 0, 4, 166, fighter.accent)
		label(card, "Role", fighter.role, 18, 18, 150, 17, 12, fighter.accent, mono)
		label(card, "Name", id, 17, 45, 181, 43, 33, ink, heavy)
		label(card, "Stats", string.format("%d HP  /  %d SPD", fighter.health, fighter.speed), 18, 93, 172, 18, 13, muted, mono)
		local badge = label(card, "Selection", "", 18, 130, 151, 17, 12, fighter.accent, mono)
		card.Activated:Connect(function() send({ action = "Select", fighter = id }) end)
		cards[id] = { edge = edge, badge = badge }
	end

	local description = label(lobby, "FighterDescription", "", 28, 293, 690, 44, 16, ink)
	description.TextWrapped = true
	local gearTitle = label(lobby, "GearTitle", "LOADOUT", 28, 349, 185, 22, 13, saffron, mono)
	local progress = label(lobby, "Progress", "", 428, 349, 290, 22, 13, muted, mono)
	progress.TextXAlignment = Enum.TextXAlignment.Right
	local details: { { name: TextLabel, status: TextLabel } } = {}
	for index = 1, 4 do
		local tile = box(lobby, "Gear" .. index, 28 + (index - 1) * 175, 377, 165, 63, panel)
		outline(tile, borderColor)
		details[index] = {
			name = label(tile, "Move", "", 10, 9, 149, 20, 14, ink, heavy),
			status = label(tile, "Unlock", "", 10, 35, 149, 17, 12, muted, mono),
		}
	end

	local footer = label(lobby, "Help", "", 28, 468, 434, 55, 14, muted)
	footer.TextWrapped = true
	local deploy = button(lobby, "Deploy", "DEPLOY", 482, 474, 236, 46, saffron, background)
	deploy.Activated:Connect(function() send({ action = "Deploy" }) end)

	local hud = frame(screen, "CombatHUD", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), background)
	hud.BackgroundTransparency = 1
	hud.Visible = false
	local top = frame(hud, "Scoreboard", UDim2.new(0.5, 0, 0, 13), UDim2.fromOffset(226, 53), background)
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.BackgroundTransparency = 0.09
	outline(top, borderColor)
	local scoreTitle = label(top, "Arena", string.upper(Config.arena.name), 0, 4, 226, 22, 15, saffron, heavy)
	scoreTitle.TextXAlignment = Enum.TextXAlignment.Center
	local score = label(top, "Score", "", 0, 26, 226, 20, 12, muted, mono)
	score.TextXAlignment = Enum.TextXAlignment.Center

	local field = frame(hud, "Loadout", UDim2.new(0.5, 0, 1, -21), UDim2.fromOffset(498, 114), background)
	field.AnchorPoint = Vector2.new(0.5, 1)
	field.BackgroundTransparency = 1
	local hudScale = scale(field)
	local health = box(field, "Health", 0, 0, 498, 33, background)
	outline(health, borderColor)
	local fill = box(health, "Fill", 0, 0, 498, 3, saffron)
	local healthText = label(health, "Value", "", 10, 4, 478, 26, 15, ink, heavy)
	local slots: { { button: TextButton, name: TextLabel, status: TextLabel, edge: UIStroke } } = {}
	for index = 1, 4 do
		local tile = button(field, if index == 4 then "Ability" else "Gear" .. index, "",
			(index - 1) * 126, 43, 120, 64, background)
		slots[index] = {
			button = tile,
			name = label(tile, "Move", "", 7, 9, 107, 22, 12, ink, heavy),
			status = label(tile, "State", "", 7, 35, 107, 17, 11, muted, mono),
			edge = outline(tile, borderColor),
		}
	end

	local reticle = frame(hud, "Reticle", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(2, 2), ink)
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	local pieces = {
		box(reticle, "Top", 0, -11, 2, 7, ink),
		box(reticle, "Bottom", 0, 6, 2, 7, ink),
		box(reticle, "Left", -11, 0, 7, 2, ink),
		box(reticle, "Right", 6, 0, 7, 2, ink),
	}
	for _, piece in pieces do outline(piece, background) end
	outline(reticle, background)

	local fire = button(hud, "Fire", "FIRE", 0, 0, 86, 56, panel)
	fire.AnchorPoint = Vector2.new(1, 1)
	fire.Position = UDim2.new(1, -21, 1, -146)
	fire.Visible = false
	outline(fire, borderColor)
	local leave = button(hud, "Lobby", "M  /  LOBBY", 0, 0, 129, 34, background)
	leave.AnchorPoint = Vector2.new(1, 0)
	leave.Position = UDim2.new(1, -16, 0, 17)
	outline(leave, borderColor)
	leave.Activated:Connect(function() send({ action = "Lobby" }) end)

	local death = frame(hud, "Death", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(310, 138), background)
	death.AnchorPoint = Vector2.new(0.5, 0.5)
	outline(death, borderColor)
	label(death, "Title", "KNOCKED OUT", 17, 13, 276, 33, 22, ink, heavy)
	local redeploy = button(death, "Redeploy", "", 17, 57, 276, 34, saffron, background)
	redeploy.Activated:Connect(function() send({ action = "Deploy" }) end)
	local back = button(death, "Back", "RETURN TO LOBBY", 17, 100, 276, 25, panel)
	back.TextSize = 12
	back.Activated:Connect(function() send({ action = "Lobby" }) end)

	local toast = label(screen, "Notice", "", 0, 0, 430, 33, 15, saffron, heavy)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 80)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.TextStrokeTransparency = 0.23
	toast.Visible = false

	return {
		screen = screen, surface = surface, lobbyScale = lobbyScale, cards = cards, status = status,
		description = description, gearTitle = gearTitle, progress = progress, details = details,
		footer = footer, deploy = deploy, hud = hud, hudScale = hudScale, slots = slots, fill = fill,
		healthText = healthText, score = score, reticle = reticle, fire = fire, leave = leave,
		death = death, redeploy = redeploy, toast = toast, neutral = borderColor, accent = saffron,
		resize = function(size: Vector2, touch: boolean)
			lobbyScale.Scale = math.min(1, (size.X - 28) / 746, (size.Y - 54) / 546)
			hudScale.Scale = math.min(1, (size.X - (if touch then 184 else 24)) / 498)
			field.Position = UDim2.new(0.5, 0, 1, if touch then -12 else -21)
		end,
	}
end

return Interface
