--!strict

local TweenService = game:GetService("TweenService")
local shared = script.Parent.Parent
local Types = require(shared.Types)
local Roster = require(shared.Roster)
local Config = require(shared.Config)
local GearModels = require(shared.GearModels)

local Interface = {}
local background = Color3.fromRGB(16, 23, 35)
local panel = Color3.fromRGB(26, 37, 53)
local black = Color3.new(0, 0, 0)
local ink = Color3.fromRGB(241, 246, 252)
local muted = Color3.fromRGB(177, 194, 214)
local saffron = Color3.fromRGB(255, 181, 87)
local mint = Color3.fromRGB(156, 255, 222)
local cloud = Color3.fromRGB(191, 231, 255)
local lemon = Color3.fromRGB(255, 200, 62)
local coral = Color3.fromRGB(255, 179, 165)
local lobbyShadow = Color3.fromRGB(18, 40, 63)
local heavy = Enum.Font.GothamBlack
local normal = Enum.Font.GothamMedium
local mono = Enum.Font.RobotoMono
local lockedSlotImage = "rbxassetid://72164724739762"
local lobbyLogoImage = "rbxassetid://75342455768272"
local deployPalette = {
	top = Color3.fromRGB(0, 132, 75),
	bottom = Color3.fromRGB(0, 82, 48),
	accent = Color3.fromRGB(45, 241, 126),
}
local rosterPalette = {
	top = Color3.fromRGB(16, 95, 211),
	bottom = Color3.fromRGB(10, 52, 148),
	accent = Color3.fromRGB(67, 170, 255),
}
local hoverIn = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local hoverOut = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type MenuPalette = typeof(deployPalette)

function Interface.shade(color: Color3, brightness: number): Color3
	local hue, saturation = color:ToHSV()
	if saturation < 0.025 then return Color3.fromHSV(hue, 0, brightness) end
	return Color3.fromHSV(hue, math.clamp(saturation + 0.17, 0, 1), brightness)
end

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

local function scale(parent: Instance): UIScale
	local result = Instance.new("UIScale")
	result.Parent = parent
	return result
end

local function addHover(control: GuiButton)
	local motion = scale(control)
	motion.Name = "HoverScale"
	local hovered = false
	local focused = false
	local target = 1
	local tween: Tween? = nil

	local function refresh()
		local enlarged = control.Active and control.Visible and (hovered or focused)
		local nextScale = if enlarged then 1.045 else 1
		if nextScale == target then return end
		target = nextScale
		if tween then tween:Cancel() end
		local animation = TweenService:Create(motion, if enlarged then hoverIn else hoverOut, { Scale = target })
		tween = animation
		animation:Play()
	end

	control.MouseEnter:Connect(function()
		hovered = true
		refresh()
	end)
	control.MouseLeave:Connect(function()
		hovered = false
		refresh()
	end)
	control.SelectionGained:Connect(function()
		focused = true
		refresh()
	end)
	control.SelectionLost:Connect(function()
		focused = false
		refresh()
	end)
	control:GetPropertyChangedSignal("Active"):Connect(refresh)
	control:GetPropertyChangedSignal("Visible"):Connect(refresh)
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
	control.AutoButtonColor = false
	control.AnchorPoint = Vector2.new(0.5, 0.5)
	control.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	control.Size = UDim2.fromOffset(w, h)
	control.Parent = parent
	addHover(control)
	return control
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

local function menuButton(parent: GuiObject, name: string, value: string, x: number, y: number,
	width: number, height: number, palette: MenuPalette, arrow: string): (TextButton, TextLabel)
	local control = button(parent, name, "", x, y, width, height, Color3.new(1, 1, 1))
	round(control, 16)
	gradient(control, palette.top, palette.bottom)
	local caption = label(control, "Label", value, 17, 0, width - 70, height, 20, ink, heavy)
	local badge = box(control, "Arrow", width - height + 10, 9, height - 18, height - 18, palette.accent)
	round(badge, 9)
	local symbol = label(badge, "Icon", arrow, 0, 0, height - 18, height - 18, 23, lobbyShadow, heavy)
	symbol.TextXAlignment = Enum.TextXAlignment.Center

	local function updateEnabled()
		control.BackgroundColor3 = if control.Active then Color3.new(1, 1, 1) else Color3.new(0.7, 0.7, 0.7)
	end
	updateEnabled()
	control:GetPropertyChangedSignal("Active"):Connect(updateEnabled)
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

local function crossedLasers(parent: GuiObject): ViewportFrame
	local art = Instance.new("ViewportFrame")
	art.Name = "CrossedLasers"
	art.BackgroundTransparency = 1
	art.Size = UDim2.new(1, 0, 0, 55)
	art.Ambient = Color3.fromRGB(205, 205, 205)
	art.LightColor = Color3.fromRGB(245, 249, 255)
	art.LightDirection = Vector3.new(-1, -1, -1)
	art.Visible = false
	art.Parent = parent

	local camera = Instance.new("Camera")
	camera.FieldOfView = 25
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.08, 5.7), Vector3.new(0, 0.08, 0))
	camera.Parent = art
	art.CurrentCamera = camera

	for _, side in { -1, 1 } do
		local gun = GearModels.create("laser", if side == 1 then "RightLaser" else "LeftLaser")
		gun.Anchored = true
		gun.CFrame = CFrame.new(0, 0, side * 0.34)
			* CFrame.Angles(0, 0, math.rad(side * 43))
			* CFrame.Angles(0, math.rad(-side * 102), 0)
		gun.Parent = art
	end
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

	local mapHeader = frame(surface, "MapHeader", UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(244, 46), background)
	mapHeader.AnchorPoint = Vector2.new(0.5, 0)
	mapHeader.BackgroundTransparency = 1
	local mapName = label(mapHeader, "Map", string.upper(Config.arena.name), 0, 0, 244, 24, 20, ink, heavy)
	mapName.TextXAlignment = Enum.TextXAlignment.Center
	local modeName = label(mapHeader, "Mode", string.upper(Config.arena.mode), 0, 25, 244, 19, 13, cloud, Enum.Font.GothamBold)
	modeName.TextXAlignment = Enum.TextXAlignment.Center

	local lobby = frame(surface, "Layout", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(930, 530), background)
	lobby.BackgroundTransparency = 1
	lobby.AnchorPoint = Vector2.new(0.5, 0.5)
	local lobbyScale = scale(lobby)

	local home = box(lobby, "Home", 0, 0, 505, 530, background)
	home.BackgroundTransparency = 1
	local title = label(home, "Title", "GEAR\nOVERDRIVE!", 0, 80, 505, 150, 59, ink, heavy)
	title.LineHeight = 0.9
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.Position = UDim2.fromOffset(0, 74)
	logo.Size = UDim2.fromOffset(480, 160)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = lobbyLogoImage
	logo.Parent = home
	local deploy, deployCaption = menuButton(home, "Deploy", "DEPLOY", 0, 266, 297, 64, deployPalette, "›")
	deploy.Activated:Connect(function() send({ action = "Deploy" }) end)
	local openRoster = menuButton(home, "OpenRoster", "SELECT CHARACTER", 0, 344, 297, 51, rosterPalette, "›")
	local status = label(home, "Status", "Your profile could not be opened. Rejoin to try again.", 0, 405, 367, 43, 17, ink, Enum.Font.GothamBold)
	status.TextWrapped = true
	status.Visible = false

	local roster = box(lobby, "CharacterSelection", 0, 0, 504, 530, background)
	roster.BackgroundTransparency = 1
	roster.Visible = false
	local homeButton = menuButton(roster, "Back", "HOME", 0, 439, 145, 43, rosterPalette, "‹")
	label(roster, "Title", "Select character", 0, 106, 480, 53, 39, ink, heavy)
	local cards: { [string]: { button: TextButton, badge: TextLabel } } = {}
	for i, id in Roster.order do
		local fighter = Roster.fighters[id]
		local card = button(roster, id, "", (i - 1) * 185, 180, 171, 228, Color3.new(1, 1, 1))
		round(card, 14)
		local tint = gradient(card, Interface.shade(fighter.accent, 0.64), Interface.shade(fighter.accent, 0.31))
		tint.Transparency = NumberSequence.new(0.16, 0.04)
		preview(card, id, 1, 10, 169, 157)
		label(card, "Name", id, 14, 164, 143, 29, 23, fighter.accent:Lerp(ink, 0.25), heavy)
		local badge = label(card, "Selection", "", 14, 195, 143, 23, 15, fighter.accent, Enum.Font.GothamBold)
		card.Activated:Connect(function() send({ action = "Select", fighter = id }) end)
		cards[id] = { button = card, badge = badge }
	end

	local profile = box(lobby, "SelectedCharacter", 535, 0, 395, 530, background)
	profile.BackgroundTransparency = 1
	local heroName = label(profile, "Name", "", 0, 7, 164, 44, 34, ink, heavy)
	local heroHealth = label(profile, "Health", "", 0, 63, 164, 32, 22, deployPalette.accent, heavy)
	local heroSpeed = label(profile, "Speed", "", 0, 109, 164, 32, 22, lemon, heavy)
	local heroLevel = label(profile, "Level", "", 0, 148, 164, 33, 25, rosterPalette.accent, heavy)
	local upgrade = button(profile, "Upgrade", "", 0, 187, 154, 54, deployPalette.bottom, deployPalette.accent)
	upgrade.TextSize = 17
	round(upgrade, 9)
	local upgradeEdge = outline(upgrade, deployPalette.accent)
	upgradeEdge.Thickness = 2

	local portrait = box(profile, "Portrait", 167, 2, 227, 239, background)
	portrait.BackgroundTransparency = 1
	round(portrait, 16)
	local portraitEdge = outline(portrait, black)
	portraitEdge.Thickness = 2
	local heroPreviews: { [string]: ViewportFrame } = {}
	for _, id in Roster.order do
		heroPreviews[id] = preview(portrait, id, 0, 1, 227, 235)
	end
	local description = label(profile, "Description", "", 0, 257, 394, 68, 17, ink, Enum.Font.GothamBold)
	description.TextWrapped = true
	description.TextYAlignment = Enum.TextYAlignment.Top

	label(profile, "Loadout", "LOADOUT", 0, 335, 121, 26, 18, cloud, heavy)
	local gold = label(profile, "Gold", "", 180, 332, 214, 31, 23, lemon, heavy)
	gold.TextXAlignment = Enum.TextXAlignment.Right
	local details: { { name: TextLabel, status: TextLabel } } = {}
	for index = 1, 5 do
		local row = box(profile, "Slot" .. index, 0, 368 + (index - 1) * 32, 394, 30, panel)
		row.BackgroundTransparency = 1
		label(row, "Key", if index == 5 then "F" else tostring(index), 0, 0, 24, 30, 17, cloud, heavy)
		local state = label(row, "Unlock", "", 232, 0, 162, 30, 17, cloud, Enum.Font.GothamBold)
		state.TextXAlignment = Enum.TextXAlignment.Right
		details[index] = { name = label(row, "Move", "", 31, 0, 199, 30, 18, ink, heavy), status = state }
	end

	local hud = frame(screen, "CombatHUD", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), background)
	hud.BackgroundTransparency = 1
	hud.Visible = false
	local top = frame(hud, "Scoreboard", UDim2.new(0.5, 0, 0, 15), UDim2.fromOffset(244, 62), background)
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.BackgroundTransparency = 1
	local white = Color3.new(1, 1, 1)
	local scoreTitle = label(top, "Arena", string.upper(Config.arena.name), 0, 4, 244, 29, 24, white, heavy)
	scoreTitle.TextXAlignment = Enum.TextXAlignment.Center
	local score = label(top, "Score", "", 0, 35, 244, 23, 15, white, Enum.Font.GothamBold)
	score.TextXAlignment = Enum.TextXAlignment.Center

	local hudWidth = 458
	local field = frame(hud, "Loadout", UDim2.new(0.5, 0, 1, -21), UDim2.fromOffset(hudWidth, 177), background)
	field.AnchorPoint = Vector2.new(0.5, 1)
	field.BackgroundTransparency = 1
	local hudScale = scale(field)

	local health = box(field, "Health", 94, 119, 270, 32, Color3.fromRGB(23, 55, 35))
	health.ClipsDescendants = true
	local fill = box(health, "Fill", 0, 0, 270, 32, Color3.fromRGB(13, 139, 44))
	local healthyText = Color3.fromRGB(231, 255, 236)
	local healthName = label(health, "Fighter", "", 11, 0, 159, 32, 16, healthyText, heavy)
	local healthValue = label(health, "Value", "", 169, 0, 90, 32, 16, healthyText, heavy)
	healthValue.TextXAlignment = Enum.TextXAlignment.Right

	local slots: { {
		button: TextButton, key: TextLabel, name: TextLabel, status: TextLabel,
		gearArt: ViewportFrame?, lockedArt: ImageLabel?,
		setCooldown: (number, number) -> (),
	} } = {}
	for index = 1, 5 do
		local x = (index - 1) * 96
		local tile = button(field, if index == 5 then "Passive" else "Slot" .. index, "",
			x, 30, 74, 74, background)
		tile.BackgroundTransparency = 1
		round(tile, 5)
		outline(tile, black).Thickness = 2
		local gearArt = if index == 1 then crossedLasers(tile) else nil
		local lockedArt: ImageLabel? = nil
		if index >= 2 and index <= 4 then
			local art = Instance.new("ImageLabel")
			art.Name = "LockedArt"
			art.BackgroundTransparency = 1
			art.Position = UDim2.fromOffset(0, 3)
			art.Size = UDim2.new(1, 0, 0, 49)
			art.ScaleType = Enum.ScaleType.Fit
			art.Image = lockedSlotImage
			art.Visible = false
			art.Parent = tile
			lockedArt = art
		end
		local cooldown = frame(tile, "Cooldown", UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Color3.fromRGB(23, 36, 47))
		cooldown.AnchorPoint = Vector2.new(0, 1)
		cooldown.BackgroundTransparency = 0.44
		cooldown.ZIndex = 2
		round(cooldown, 5)
		local cooldownEnd = 0
		local cooldownTween: Tween? = nil
		local function setCooldown(readyAt: number, now: number)
			if readyAt == cooldownEnd then return end
			cooldownEnd = readyAt
			if cooldownTween then cooldownTween:Cancel() end
			cooldownTween = nil
			local remaining = readyAt - now
			if remaining <= 0 then
				cooldown.Size = UDim2.fromScale(1, 0)
				return
			end
			cooldown.Size = UDim2.fromScale(1, 1)
			local drain = TweenService:Create(cooldown, TweenInfo.new(remaining, Enum.EasingStyle.Linear), {
				Size = UDim2.fromScale(1, 0),
			})
			cooldownTween = drain
			drain:Play()
		end
		local key = label(field, "Key" .. index, "", x, 0, 74, 23, 19, white, heavy)
		key.TextXAlignment = Enum.TextXAlignment.Center
		local name = label(tile, "Move", "", 5, 8, 64, 39, 14, white, heavy)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextWrapped = true
		name.ZIndex = 3
		local status = label(tile, "State", "", 4, 51, 66, 18, 11, ink, Enum.Font.GothamBold)
		status.TextXAlignment = Enum.TextXAlignment.Center
		status.ZIndex = 3
		slots[index] = {
			button = tile, key = key, name = name, status = status, gearArt = gearArt, lockedArt = lockedArt,
			setCooldown = setCooldown,
		}
	end

	local infoButton = button(field, "InfoButton", "E  /  MOVE INFO", 140, 154, 178, 23, background, white)
	infoButton.TextSize = 13
	infoButton.BackgroundTransparency = 1
	local info = box(field, "MoveInfo", 0, -143, hudWidth, 130, background)
	info.BackgroundTransparency = 1
	info.Visible = false
	local infoHeading = label(info, "Title", "", 4, 0, 450, 28, 20, white, heavy)
	local infoDescription = label(info, "Description", "", 4, 31, 450, 61, 15, white, Enum.Font.GothamBold)
	infoDescription.TextWrapped = true
	infoDescription.TextYAlignment = Enum.TextYAlignment.Top
	local infoStats = label(info, "Stats", "", 4, 92, 450, 34, 13, white, Enum.Font.GothamBold)
	infoStats.TextWrapped = true

	local charge = box(field, "Charge", 51, -43, 356, 32, background)
	charge.BackgroundTransparency = 1
	local chargeFill = box(charge, "Fill", 0, 29, 356, 3, saffron)
	local chargeText = label(charge, "Status", "", 9, 0, 338, 28, 15, white, Enum.Font.GothamBold)
	chargeText.TextXAlignment = Enum.TextXAlignment.Center
	charge.Visible = false

	local reticle = frame(hud, "Reticle", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(2, 2), ink)
	reticle.AnchorPoint = Vector2.new(0.5, 0.5)
	box(reticle, "Top", 0, -11, 2, 7, ink)
	box(reticle, "Bottom", 0, 6, 2, 7, ink)
	box(reticle, "Left", -11, 0, 7, 2, ink)
	box(reticle, "Right", 6, 0, 7, 2, ink)

	local fire = button(hud, "Fire", "FIRE", 0, 0, 86, 56, background, white)
	fire.AnchorPoint = Vector2.new(1, 1)
	fire.Position = UDim2.new(1, -21, 1, -146)
	fire.Visible = false
	fire.BackgroundTransparency = 1
	local leave = button(hud, "Lobby", "M  /  LOBBY", 0, 0, 129, 34, background, white)
	leave.AnchorPoint = Vector2.new(1, 0)
	leave.Position = UDim2.new(1, -16, 0, 17)
	leave.BackgroundTransparency = 1
	leave.Activated:Connect(function() send({ action = "Lobby" }) end)
	local lockHint = label(hud, "ShiftLockHint", "", 0, 0, 186, 23, 13, white, Enum.Font.GothamBold)
	lockHint.AnchorPoint = Vector2.new(1, 0)
	lockHint.Position = UDim2.new(1, -22, 0, 51)
	lockHint.TextXAlignment = Enum.TextXAlignment.Right

	local death = frame(hud, "Death", UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(310, 93), background)
	death.AnchorPoint = Vector2.new(0.5, 0.5)
	death.BackgroundTransparency = 1
	local deathTitle = label(death, "Title", "KNOCKED OUT", 14, 14, 282, 30, 23, ink, heavy)
	deathTitle.TextXAlignment = Enum.TextXAlignment.Center
	local deathStatus = label(death, "Status", "Returning to lobby…", 14, 49, 282, 24, 17, cloud, Enum.Font.GothamBold)
	deathStatus.TextXAlignment = Enum.TextXAlignment.Center

	local toast = label(screen, "Notice", "", 0, 0, 430, 37, 17, white, heavy)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 80)
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.BackgroundColor3 = Interface.shade(white, 0.18)
	toast.BackgroundTransparency = 0.22
	round(toast, 9)
	toast.Visible = false

	return {
		screen = screen, surface = surface, home = home, roster = roster, cards = cards, status = status,
		heroName = heroName, heroHealth = heroHealth, heroSpeed = heroSpeed, heroLevel = heroLevel, heroPreviews = heroPreviews,
		deployCaption = deployCaption,
		description = description, gold = gold, upgrade = upgrade, details = details, deploy = deploy,
		openRoster = openRoster, homeButton = homeButton, hud = hud, slots = slots, fill = fill,
		healthName = healthName, healthValue = healthValue, score = score, reticle = reticle, fire = fire, leave = leave,
		lockHint = lockHint,
		info = info, infoButton = infoButton, infoHeading = infoHeading, infoDescription = infoDescription,
		infoStats = infoStats, charge = charge, chargeFill = chargeFill, chargeText = chargeText,
		death = death, field = field, toast = toast, accent = saffron,
		upgradeColor = deployPalette.accent,
		availableColor = cloud, lockedColor = coral, passiveColor = mint, gearColor = white,
		resize = function(size: Vector2, touch: boolean)
			title.Visible = not logo.IsLoaded
			local stacked = size.X / math.max(1, size.Y) < 1
			mapHeader.Position = UDim2.new(0.5, 0, 0, if size.X < 640 then 51 else 14)
			if stacked then
				lobby.Position = UDim2.new(0.5, 0, 0.5, 17)
				lobby.Size = UDim2.fromOffset(408, 963)
				home.Position = UDim2.fromOffset(12, -22)
				roster.Position = UDim2.fromOffset(12, -49)
				profile.Position = UDim2.fromOffset(7, 433)
				lobbyScale.Scale = math.min(1, (size.X - 24) / 408, (size.Y - 82) / 963)
				title.TextSize = 47
				logo.Size = UDim2.fromOffset(384, 129)
			else
				lobby.Position = UDim2.fromScale(0.5, 0.5)
				lobby.Size = UDim2.fromOffset(930, 530)
				home.Position = UDim2.fromOffset(0, 0)
				roster.Position = UDim2.fromOffset(0, 0)
				profile.Position = UDim2.fromOffset(535, 0)
				lobbyScale.Scale = math.min(1, (size.X - 56) / 930, (size.Y - 72) / 530)
				title.TextSize = 59
				logo.Size = UDim2.fromOffset(480, 160)
			end
			local availableWidth = size.X - (if touch and not stacked then 124 else 24)
			hudScale.Scale = math.clamp(availableWidth / hudWidth * 0.9, 0.38, 0.9)
			field.Position = UDim2.new(0.5, 0, 1, if touch then -12 else -21)
		end,
	}
end

return Interface
