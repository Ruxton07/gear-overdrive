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

	local surface = frame(screen, "Lobby", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), background)
	surface.BackgroundTransparency = 0.44
	local wash = Instance.new("UIGradient")
	wash.Color = ColorSequence.new(Color3.fromRGB(93, 106, 124), Color3.fromRGB(14, 23, 36))
	wash.Rotation = 18
	wash.Parent = surface

	local lobby = frame(surface, "Layout", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(938, 534), background)
	lobby.BackgroundTransparency = 1
	lobby.AnchorPoint = Vector2.new(0.5, 0.5)
	local lobbyScale = scale(lobby)

	local home = box(lobby, "Home", 0, 0, 520, 534, background)
	home.BackgroundTransparency = 1
	box(home, "Accent", 0, 80, 49, 4, saffron)
	label(home, "Mode", string.upper(Config.arena.name) .. "  /  FREE-FOR-ALL", 0, 97, 490, 20, 13, saffron, mono)
	local title = label(home, "Title", "GEAR\nOVERDRIVE!", 0, 128, 520, 140, 59, ink, heavy)
	title.LineHeight = 0.9
	local deploy = button(home, "Deploy", "DEPLOY", 0, 298, 285, 58, saffron, background)
	deploy.Activated:Connect(function() send({ action = "Deploy" }) end)
	local openRoster = button(home, "OpenRoster", "SELECT CHARACTER", 0, 370, 285, 48, panel)
	outline(openRoster, borderColor)
	local status = label(home, "Status", "", 0, 435, 468, 48, 14, muted)
	status.TextWrapped = true

	local roster = box(lobby, "CharacterSelection", 0, 0, 548, 534, background)
	roster.BackgroundTransparency = 1
	roster.Visible = false
	local homeButton = button(roster, "Back", "‹  HOME", 0, 414, 119, 39, panel)
	outline(homeButton, borderColor)
	label(roster, "Title", "Select character", 0, 100, 506, 55, 40, ink, heavy)
	local cards: { [string]: { edge: UIStroke, badge: TextLabel } } = {}
	for i, id in Roster.order do
		local fighter = Roster.fighters[id]
		local card = button(roster, id, "", (i - 1) * 200, 186, 183, 208, panel)
		local edge = outline(card, borderColor)
		preview(card, id, 2, 4, 179, 157)
		box(card, "FighterColor", 0, 0, 183, 3, fighter.accent)
		label(card, "Name", id, 12, 159, 166, 28, 20, ink, heavy)
		local badge = label(card, "Selection", "", 12, 186, 166, 15, 10, fighter.accent, mono)
		card.Activated:Connect(function() send({ action = "Select", fighter = id }) end)
		cards[id] = { edge = edge, badge = badge }
	end

	local profile = box(lobby, "SelectedCharacter", 575, 0, 363, 534, background)
	profile.BackgroundTransparency = 0.07
	outline(profile, borderColor)
	local accentBar = box(profile, "Accent", 0, 0, 363, 3, saffron)
	local heroPreviews: { [string]: ViewportFrame } = {}
	local heroBackdrop = box(profile, "Preview", 13, 13, 337, 199, panel)
	heroBackdrop.BackgroundTransparency = 0.20
	for _, id in Roster.order do
		heroPreviews[id] = preview(heroBackdrop, id, 0, 0, 337, 199)
	end
	local heroName = label(profile, "Name", "", 17, 215, 330, 41, 30, ink, heavy)
	local heroStats = label(profile, "Stats", "", 18, 262, 327, 22, 13, muted, mono)
	local description = label(profile, "Description", "", 18, 288, 327, 53, 14, ink)
	description.TextWrapped = true
	description.TextYAlignment = Enum.TextYAlignment.Top

	label(profile, "Loadout", "LOADOUT", 18, 354, 123, 16, 12, saffron, mono)
	local progress = label(profile, "Progress", "", 188, 354, 156, 16, 11, muted, mono)
	progress.TextXAlignment = Enum.TextXAlignment.Right
	local details: { { name: TextLabel, status: TextLabel } } = {}
	for index = 1, 5 do
		local row = box(profile, "Slot" .. index, 13, 379 + (index - 1) * 27, 337, 25, panel)
		row.BackgroundTransparency = 0.14
		label(row, "Key", if index == 5 then "F" else tostring(index), 7, 0, 18, 25, 13, saffron, mono)
		local state = label(row, "Unlock", "", 207, 0, 122, 25, 11, muted, mono)
		state.TextXAlignment = Enum.TextXAlignment.Right
		details[index] = { name = label(row, "Move", "", 28, 0, 179, 25, 13, ink, heavy), status = state }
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
		screen = screen, surface = surface, home = home, roster = roster, cards = cards, status = status,
		heroName = heroName, heroStats = heroStats, heroPreviews = heroPreviews, accentBar = accentBar,
		description = description, progress = progress, details = details, deploy = deploy,
		openRoster = openRoster, homeButton = homeButton, hud = hud, slots = slots, fill = fill,
		healthText = healthText, score = score, reticle = reticle, fire = fire, leave = leave,
		info = info, infoButton = infoButton, infoHeading = infoHeading, infoDescription = infoDescription,
		infoStats = infoStats, charge = charge, chargeFill = chargeFill, chargeText = chargeText,
		death = death, redeploy = redeploy, toast = toast, neutral = borderColor, accent = saffron,
		resize = function(size: Vector2, touch: boolean)
			local stacked = size.X / math.max(1, size.Y) < 1
			if stacked then
				lobby.Size = UDim2.fromOffset(400, 964)
				home.Position = UDim2.fromOffset(18, -60)
				roster.Position = UDim2.fromOffset(9, -26)
				profile.Position = UDim2.fromOffset(18, 428)
				lobbyScale.Scale = math.min(1, (size.X - 20) / 400, (size.Y - 32) / 964)
				title.TextSize = 47
			else
				lobby.Size = UDim2.fromOffset(938, 534)
				home.Position = UDim2.fromOffset(0, 0)
				roster.Position = UDim2.fromOffset(0, 0)
				profile.Position = UDim2.fromOffset(575, 0)
				lobbyScale.Scale = math.min(1, (size.X - 42) / 938, (size.Y - 64) / 534)
				title.TextSize = 59
			end
			hudScale.Scale = math.clamp((size.X - (if touch and not stacked then 124 else 24)) / 538, 0.38, 1)
			field.Position = UDim2.new(0.5, 0, 1, if touch then -12 else -21)
		end,
	}
end

return Interface
