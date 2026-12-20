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
local mint = Color3.fromRGB(156, 255, 222)
local cloud = Color3.fromRGB(191, 231, 255)
local lemon = Color3.fromRGB(255, 226, 147)
local coral = Color3.fromRGB(255, 179, 165)
local lobbyShadow = Color3.fromRGB(18, 40, 63)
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

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function gradient(object: GuiObject, top: Color3, bottom: Color3): UIGradient
	local effect = Instance.new("UIGradient")
	effect.Color = ColorSequence.new(top, bottom)
	effect.Rotation = 90
	effect.Parent = object
	return effect
end

local function skyText(text: TextLabel): TextLabel
	text.TextStrokeColor3 = lobbyShadow
	text.TextStrokeTransparency = 0.30
	return text
end

local function menuButton(parent: GuiObject, name: string, value: string, x: number, y: number,
	width: number, height: number, accent: Color3, arrow: string): (TextButton, TextLabel)
	local control = button(parent, name, "", x, y, width, height, Color3.new(1, 1, 1))
	control.AutoButtonColor = false
	round(control, 16)
	gradient(control, Color3.fromRGB(119, 153, 170), Color3.fromRGB(34, 56, 83))
	local rim = outline(control, accent)
	rim.Transparency = 0.22
	rim.Thickness = 1.5

	local face = box(control, "Inset", 4, 4, width - 8, height - 8, Color3.new(1, 1, 1))
	round(face, 12)
	gradient(face, Color3.fromRGB(38, 69, 88), Color3.fromRGB(15, 31, 56))

	local caption = label(control, "Label", value, 17, 0, width - 70, height, 17, accent, heavy)
	local badge = box(control, "Arrow", width - height + 10, 9, height - 18, height - 18, accent)
	round(badge, 9)
	local symbol = label(badge, "Icon", arrow, 0, 0, height - 18, height - 18, 23, lobbyShadow, heavy)
	symbol.TextXAlignment = Enum.TextXAlignment.Center

	local function highlight(hovered: boolean)
		local on = hovered and control.Active
		rim.Transparency = if on then 0 else 0.22
		face.BackgroundColor3 = if on then Color3.fromRGB(181, 237, 255) else Color3.new(1, 1, 1)
	end
	control.MouseEnter:Connect(function() highlight(true) end)
	control.MouseLeave:Connect(function() highlight(false) end)
	control.SelectionGained:Connect(function() highlight(true) end)
	control.SelectionLost:Connect(function() highlight(false) end)
	return control, caption
end

local function preview(parent: GuiObject, id: Types.FighterId, x: number, y: number, w: number, h: number): ViewportFrame
	local art = Instance.new("ViewportFrame")
	art.Name = id .. "Preview"
	art.BackgroundTransparency = 1
	art.Position = UDim2.fromOffset(x, y)
	art.Size = UDim2.fromOffset(w, h)
	art.Ambient = Color3.fromRGB(159, 171, 198)
	art.LightColor = Color3.fromRGB(255, 230, 212)
	art.LightDirection = Vector3.new(-1, -1, 0.5)
	art.Parent = parent
	local world = Instance.new("WorldModel")
	world.Parent = art
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(-3.65, 1.15, -9.6), Vector3.new(0, 0.18, 0))
	camera.Parent = art
	art.CurrentCamera = camera
	task.spawn(function()
		local model = shared:WaitForChild("FighterPreviews"):WaitForChild(id, 20)
		if model and model:IsA("Model") and world.Parent then model:Clone().Parent = world end
	end)
	return art
end

function Interface.build(parent: PlayerGui, send: (Types.Request) -> ())
	local screen = Instance.new("ScreenGui")
	screen.Name = "OverdriveUI"
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.DisplayOrder = 20
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = parent

	local surface = frame(screen, "Lobby", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), lobbyShadow)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 15
	wash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.33),
		NumberSequenceKeypoint.new(0.40, 0.61),
		NumberSequenceKeypoint.new(1, 0.82),
	})
	wash.Parent = surface

	local lobby = frame(surface, "Layout", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(930, 530), background)
	lobby.BackgroundTransparency = 1
	lobby.AnchorPoint = Vector2.new(0.5, 0.5)
	local lobbyScale = scale(lobby)

	local home = box(lobby, "Home", 0, 0, 505, 530, background)
	home.BackgroundTransparency = 1
	skyText(label(home, "Mode", string.upper(Config.arena.name) .. "  /  FREE-FOR-ALL", 0, 106, 490, 20, 14, cloud, mono))
	local title = skyText(label(home, "Title", "GEAR\nOVERDRIVE!", 0, 135, 505, 138, 59, ink, heavy))
	title.LineHeight = 0.9
	local deploy, deployCaption = menuButton(home, "Deploy", "DEPLOY", 0, 294, 297, 64, mint, "›")
	deploy.Activated:Connect(function() send({ action = "Deploy" }) end)
	local openRoster = menuButton(home, "OpenRoster", "SELECT CHARACTER", 0, 372, 297, 51, cloud, "›")
	local status = skyText(label(home, "Status", "", 0, 433, 367, 48, 14, ink))
	status.TextWrapped = true

	local roster = box(lobby, "CharacterSelection", 0, 0, 504, 530, background)
	roster.BackgroundTransparency = 1
	roster.Visible = false
	local homeButton = menuButton(roster, "Back", "HOME", 0, 409, 145, 43, cloud, "‹")
	skyText(label(roster, "Title", "Select character", 0, 98, 480, 53, 39, ink, heavy))
	local cards: { [string]: { edge: UIStroke, badge: TextLabel } } = {}
	for i, id in Roster.order do
		local fighter = Roster.fighters[id]
		local card = button(roster, id, "", (i - 1) * 185, 168, 171, 218, Color3.new(1, 1, 1))
		card.AutoButtonColor = false
		round(card, 14)
		local edge = outline(card, cloud)
		local tint = gradient(card, Color3.fromRGB(61, 103, 130), Color3.fromRGB(23, 45, 72))
		tint.Transparency = NumberSequence.new(0.28, 0.08)
		preview(card, id, 1, 10, 169, 157)
		skyText(label(card, "Name", id, 14, 164, 143, 27, 20, ink, heavy))
		local badge = label(card, "Selection", "", 14, 192, 143, 15, 11, fighter.accent, mono)
		card.Activated:Connect(function() send({ action = "Select", fighter = id }) end)
		cards[id] = { edge = edge, badge = badge }
	end

	local profile = box(lobby, "SelectedCharacter", 535, 0, 395, 530, background)
	profile.BackgroundTransparency = 1
	local heroName = skyText(label(profile, "Name", "", 0, 28, 160, 43, 32, ink, heavy))
	skyText(label(profile, "HealthLabel", "HEALTH", 0, 90, 153, 17, 12, ink, mono))
	local heroHealth = skyText(label(profile, "Health", "", 0, 104, 160, 38, 30, mint, heavy))
	skyText(label(profile, "SpeedLabel", "SPEED", 0, 157, 153, 17, 12, ink, mono))
	local heroSpeed = skyText(label(profile, "Speed", "", 0, 171, 160, 38, 30, lemon, heavy))

	local portrait = box(profile, "Portrait", 161, 2, 233, 221, background)
	portrait.BackgroundTransparency = 1
	round(portrait, 16)
	local portraitEdge = outline(portrait, cloud)
	portraitEdge.Thickness = 2
	portraitEdge.Transparency = 0.18
	local heroPreviews: { [string]: ViewportFrame } = {}
	for _, id in Roster.order do
		heroPreviews[id] = preview(portrait, id, 0, 1, 233, 218)
	end
	local description = skyText(label(profile, "Description", "", 0, 242, 394, 64, 15, ink))
	description.TextWrapped = true
	description.TextYAlignment = Enum.TextYAlignment.Top

	skyText(label(profile, "Loadout", "LOADOUT", 0, 322, 121, 20, 13, cloud, mono))
	local progress = skyText(label(profile, "Progress", "", 221, 322, 173, 20, 12, lemon, mono))
	progress.TextXAlignment = Enum.TextXAlignment.Right
	local details: { { name: TextLabel, status: TextLabel } } = {}
	for index = 1, 5 do
		local row = box(profile, "Slot" .. index, 0, 351 + (index - 1) * 31, 394, 28, panel)
		row.BackgroundTransparency = 1
		skyText(label(row, "Key", if index == 5 then "F" else tostring(index), 0, 0, 24, 28, 14, cloud, mono))
		local state = skyText(label(row, "Unlock", "", 236, 0, 158, 28, 12, cloud, Enum.Font.GothamBold))
		state.TextXAlignment = Enum.TextXAlignment.Right
		details[index] = { name = skyText(label(row, "Move", "", 30, 0, 206, 28, 16, ink, heavy)), status = state }
	end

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

	local field = frame(hud, "Loadout", UDim2.new(0.5, 0, 1, -21), UDim2.fromOffset(538, 146), background)
	field.AnchorPoint = Vector2.new(0.5, 1)
	field.BackgroundTransparency = 1
	local hudScale = scale(field)
	local health = box(field, "Health", 92, 83, 354, 33, background)
	outline(health, borderColor)
	local fill = box(health, "Fill", 0, 0, 354, 3, saffron)
	local healthText = label(health, "Value", "", 10, 4, 334, 26, 15, ink, heavy)
	local slots: { { button: TextButton, key: TextLabel, name: TextLabel, status: TextLabel, edge: UIStroke } } = {}
	for index = 1, 5 do
		local tile = button(field, if index == 5 then "Passive" else "Slot" .. index, "",
			(index - 1) * 109, 0, 102, 72, background)
		local key = label(tile, "Key", "", 8, 5, 86, 16, 13, saffron, mono)
		slots[index] = {
			button = tile, key = key,
			name = label(tile, "Move", "", 8, 24, 86, 24, 12, ink, heavy),
			status = label(tile, "State", "", 8, 52, 86, 14, 10, muted, mono),
			edge = outline(tile, borderColor),
		}
		slots[index].name.TextWrapped = true
	end

	local infoButton = button(field, "InfoButton", "E  /  MOVE INFO", 180, 121, 178, 25, background)
	infoButton.TextSize = 11
	outline(infoButton, borderColor)
	local info = box(field, "MoveInfo", 0, -163, 538, 148, background)
	info.BackgroundTransparency = 0.05
	outline(info, borderColor)
	info.Visible = false
	local infoHeading = label(info, "Title", "", 16, 10, 506, 29, 21, ink, heavy)
	local infoDescription = label(info, "Description", "", 16, 47, 506, 55, 15, ink)
	infoDescription.TextWrapped = true
	infoDescription.TextYAlignment = Enum.TextYAlignment.Top
	local infoStats = label(info, "Stats", "", 16, 111, 506, 24, 12, saffron, mono)

	local charge = box(field, "Charge", 91, -43, 356, 32, background)
	outline(charge, borderColor)
	local chargeFill = box(charge, "Fill", 0, 29, 356, 3, saffron)
	local chargeText = label(charge, "Status", "", 9, 0, 338, 28, 12, ink, mono)
	chargeText.TextXAlignment = Enum.TextXAlignment.Center
	charge.Visible = false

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

	local death = frame(hud, "Death", UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(310, 93), background)
	death.AnchorPoint = Vector2.new(0.5, 0.5)
	death.BackgroundTransparency = 0.17
	round(death, 17)
	outline(death, cloud)
	local deathTitle = label(death, "Title", "KNOCKED OUT", 14, 14, 282, 30, 23, ink, heavy)
	deathTitle.TextXAlignment = Enum.TextXAlignment.Center
	local deathStatus = label(death, "Status", "Returning to lobby…", 14, 49, 282, 24, 14, cloud)
	deathStatus.TextXAlignment = Enum.TextXAlignment.Center

	local toast = label(screen, "Notice", "", 0, 0, 430, 33, 15, saffron, heavy)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 80)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.TextStrokeTransparency = 0.23
	toast.Visible = false

	return {
		screen = screen, surface = surface, home = home, roster = roster, cards = cards, status = status,
		heroName = heroName, heroHealth = heroHealth, heroSpeed = heroSpeed, heroPreviews = heroPreviews,
		portraitEdge = portraitEdge, deployCaption = deployCaption,
		description = description, progress = progress, details = details, deploy = deploy,
		openRoster = openRoster, homeButton = homeButton, hud = hud, slots = slots, fill = fill,
		healthText = healthText, score = score, reticle = reticle, fire = fire, leave = leave,
		info = info, infoButton = infoButton, infoHeading = infoHeading, infoDescription = infoDescription,
		infoStats = infoStats, charge = charge, chargeFill = chargeFill, chargeText = chargeText,
		death = death, field = field, toast = toast, neutral = borderColor, accent = saffron,
		availableColor = cloud, lockedColor = coral, passiveColor = mint,
		resize = function(size: Vector2, touch: boolean)
			local stacked = size.X / math.max(1, size.Y) < 1
			if stacked then
				lobby.Size = UDim2.fromOffset(408, 936)
				home.Position = UDim2.fromOffset(12, -74)
				roster.Position = UDim2.fromOffset(12, -50)
				profile.Position = UDim2.fromOffset(7, 406)
				lobbyScale.Scale = math.min(1, (size.X - 24) / 408, (size.Y - 36) / 936)
				title.TextSize = 47
			else
				lobby.Size = UDim2.fromOffset(930, 530)
				home.Position = UDim2.fromOffset(0, 0)
				roster.Position = UDim2.fromOffset(0, 0)
				profile.Position = UDim2.fromOffset(535, 0)
				lobbyScale.Scale = math.min(1, (size.X - 56) / 930, (size.Y - 72) / 530)
				title.TextSize = 59
			end
			hudScale.Scale = math.clamp((size.X - (if touch and not stacked then 124 else 24)) / 538, 0.38, 1)
			field.Position = UDim2.new(0.5, 0, 1, if touch then -12 else -21)
		end,
	}
end

return Interface
