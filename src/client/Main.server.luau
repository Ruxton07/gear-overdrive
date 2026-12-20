--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then return end
local shared = script.Parent.Parent
local Config = require(shared.Config)
local Upgrades = require(shared.Upgrades)
local Effects = require(script.Parent.Effects)
local Facing = require(shared.Facing)
local Interface = require(script.Parent.Interface)
local Roster = require(shared.Roster)
local Shoulder = require(script.Parent.Camera)
local Types = require(shared.Types)
local request = shared.Request :: RemoteEvent
local effects = shared.Effects :: RemoteEvent

local function send(payload: Types.Request)
	request:FireServer(payload)
end

local controls = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("Combat") :: InputContext
local setCamera = Shoulder.start(player)
Facing.start()
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local ui = Interface.build(playerGui, send)
local phase = ""
local fighterId: Types.FighterId = "Ben"
local fighter = Roster.fighters[fighterId]
local rosterOpen = false
local infoOpen = false
local infoSlot = 1
local charging = false
local toastUntil = 0
local hitUntil = 0
local keyLabels = { "1", "2", "3", "4", "F" }
local gamepadKeys = { "◀", "▲", "▶", "▼", "LB" }

local function count(key: string): number
	local value = player:GetAttribute(key)
	return if type(value) == "number" then value else 0
end

local function level(): number
	return math.max(Config.economy.startingLevel, count("Level_" .. fighterId))
end

local function freeCursor(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and player:GetAttribute("ShiftLocked") == false
end

local function pointerOverControl(): boolean
	if not freeCursor() then return false end
	local mouse = UserInputService:GetMouseLocation()
	for _, object in playerGui:GetGuiObjectsAtPosition(mouse.X, mouse.Y) do
		local button = if object:IsA("GuiButton") then object else object:FindFirstAncestorWhichIsA("GuiButton")
		if button and button:IsDescendantOf(ui.hud) and button.Active then return true end
	end
	return false
end

local function moveAt(index: number): Types.Move?
	return if index == 1 then fighter.weapon else fighter.abilities[index]
end

local function readiedSlot(): number
	local id = player:GetAttribute("ReadyMove")
	for index, move in fighter.abilities do
		if move.id == id then return index end
	end
	return 1
end

local function render()
	local state = player:GetAttribute("OverdrivePhase")
	local nextPhase = if type(state) == "string" then state else "Loading"
	if nextPhase ~= phase then
		phase = nextPhase
		rosterOpen = false
		infoOpen = false
		charging = false
	end
	fighterId = if player:GetAttribute("Fighter") == "Beatrix" then "Beatrix" else "Ben"
	fighter = Roster.fighters[fighterId]
	local selectedSlot = readiedSlot()
	local fighterLevel = level()
	local gold = count("Gold")
	local now = workspace:GetServerTimeNow()
	local playing = phase == "Arena"
	local returning = phase == "Returning"
	local lobby = phase == "Lobby"
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	controls.Enabled = playing
	ui.surface.Visible = not (playing or returning)
	ui.home.Visible = not rosterOpen
	ui.roster.Visible = rosterOpen
	ui.hud.Visible = playing or returning
	ui.info.Visible = playing and infoOpen
	ui.infoButton.Visible = playing
	ui.infoButton.Text = (if touch then "" elseif gamepad then "X  /  " else "E  /  ")
		.. (if infoOpen then "CLOSE INFO" else "MOVE INFO")
	ui.reticle.Visible = playing and not infoOpen and not freeCursor()
	ui.lockHint.Visible = playing and not touch and not gamepad
	ui.lockHint.Text = if freeCursor() then "CTRL  /  LOCK CAMERA" else "CTRL  /  UNLOCK CAMERA"
	ui.fire.Visible = playing and touch and not infoOpen
	ui.leave.Visible = playing
	ui.leave.Text = if touch then "LOBBY" elseif gamepad then "Y  /  LOBBY" else "M  /  LOBBY"
	ui.death.Visible = returning
	ui.field.Visible = playing
	ui.toast.Visible = now < toastUntil
	ui.toast.BackgroundTransparency = if playing or returning then 1 else 0.22
	ui.reticle.BackgroundColor3 = if now < hitUntil then ui.accent else Color3.fromRGB(241, 246, 252)
	setCamera(phase, infoOpen)
	local camera = workspace.CurrentCamera
	if camera then ui.resize(camera.ViewportSize, touch) end

	if ui.surface.Visible then
		ui.deploy.Active = lobby
		ui.deploy.Selectable = lobby
		ui.openRoster.Visible = lobby
		ui.deployCaption.Text = if lobby then "DEPLOY" elseif phase == "Deploying" then "DEPLOYING"
			elseif phase == "Unavailable" then "REJOIN TO PLAY" else "LOADING PROFILE"
		ui.status.Text = if phase == "Unavailable" then "Your profile could not be opened. Rejoin to try again."
			elseif lobby then string.format("%d Gold per KO", Config.economy.goldPerKnockout) else ""
		ui.heroName.Text = fighterId
		ui.heroHealth.Text = string.format("Health: %g", fighter.health)
		ui.heroSpeed.Text = string.format("Speed: %g", fighter.speed)
		ui.heroLevel.Text = "Level " .. fighterLevel
		ui.description.Text = fighter.description
		ui.gold.Text = gold .. " Gold"
		local price = Upgrades.cost(fighter, fighterLevel)
		ui.upgrade.Text = if price then string.format("Upgrade\n%d Gold", price) else "Max level"
		ui.upgrade.Active = lobby and price ~= nil
		ui.upgrade.Selectable = ui.upgrade.Active
		ui.upgrade.AutoButtonColor = ui.upgrade.Active
		ui.upgrade.BackgroundColor3 = Interface.shade(ui.upgradeColor, if price and gold >= price then 0.44 else 0.31)
		ui.portraitEdge.Color = fighter.accent
		for _, id in Roster.order do
			local active = id == fighterId
			local card = ui.cards[id]
			card.badge.Text = if active then "SELECTED" else ""
			card.button.BackgroundColor3 = if active then Color3.new(1, 1, 1) else Color3.new(0.72, 0.72, 0.72)
			ui.heroPreviews[id].Visible = active
		end
	end

	if ui.hud.Visible then
		ui.score.Text = string.format("%d KOs   /   %d FALLS", count("KOs"), count("Falls"))
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local health = if humanoid then humanoid.Health else 0
		local maxHealth = if humanoid then humanoid.MaxHealth else fighter.health
		ui.fill.Size = UDim2.fromScale(math.clamp(health / math.max(maxHealth, 1), 0, 1), 1)
		ui.healthName.Text = fighterId
		ui.healthValue.Text = string.format("%g HP", health)
	end

	for i, tile in ui.slots do
		local move = moveAt(i)
		local entry = if i == 5 then fighter.passive else move
		local goal = if move then move.unlockLevel or Config.economy.startingLevel else Config.economy.startingLevel
		local locked = entry == nil or fighterLevel < goal
		local readyAt = if entry then count("Ready_" .. entry.id) else 0
		local remaining = math.max(0, readyAt - now)
		tile.setCooldown(if playing and not locked then readyAt else 0, now)
		local selected = (if infoOpen then infoSlot else selectedSlot) == i
		local name = if entry then entry.name else "—"
		if ui.surface.Visible then
			ui.details[i].name.Text = name
			ui.details[i].status.Text = if not entry then "LOCKED" elseif locked then "Level " .. goal
				elseif i == 1 then "GEAR" elseif i == 5 then "PASSIVE" else "ABILITY"
			ui.details[i].status.TextColor3 = if locked then ui.lockedColor elseif i == 5 then ui.passiveColor else ui.availableColor
		end
		if ui.hud.Visible then
			local gearArt = tile.gearArt
			local lockedArt = tile.lockedArt
			local showGearArt = gearArt ~= nil and fighter.weaponModel == "dualLaser"
			local showLockedArt = lockedArt ~= nil and locked and lockedArt.IsLoaded
			if gearArt then gearArt.Visible = showGearArt end
			if lockedArt then lockedArt.Visible = locked end
			tile.name.Visible = not (showGearArt or showLockedArt)
			tile.key.Text = if gamepad then gamepadKeys[i] else keyLabels[i]
			tile.name.Text = if entry then name else "?"
			tile.status.Text = if not entry then "LOCKED" elseif locked then "Level " .. goal
				elseif remaining > 0 then string.format("%.1fs", remaining)
				elseif i == 5 then "PASSIVE" elseif selectedSlot == i then "READY" else ""
			local tint = if i == 1 then ui.gearColor elseif locked then ui.lockedColor elseif i == 5 then ui.passiveColor
				elseif selected then fighter.accent:Lerp(ui.availableColor, 0.15) else ui.availableColor
			tile.name.TextColor3 = tint
			tile.status.TextColor3 = tint
		end
	end

	if ui.info.Visible then
		local move = moveAt(infoSlot)
		local passive = if infoSlot == 5 then fighter.passive else nil
		local entry = passive or move
		ui.infoHeading.Text = keyLabels[infoSlot] .. "  /  " .. (if entry then entry.name else "Locked")
		ui.infoDescription.Text = if entry then entry.description else "This ability slot is unavailable."
		if move and move.charge then
			ui.infoStats.Text = string.format("UP TO %g × %d DAMAGE   /   %g SECOND CHARGE", move.damage, move.charge.rays, move.charge.duration)
		elseif move then
			ui.infoStats.Text = string.format("%g DAMAGE   /   %g SECOND COOLDOWN", move.damage, move.cooldown)
		elseif passive then
			ui.infoStats.Text = string.format("%g SECOND COOLDOWN", passive.cooldown)
		else
			ui.infoStats.Text = ""
		end
		local requirement = if move then move.unlockLevel else nil
		if requirement and requirement > fighterLevel then ui.infoStats.Text ..= string.format("   /   LEVEL %d", requirement) end
	end

	local selectedMove = moveAt(selectedSlot)
	local charge = if selectedMove then selectedMove.charge else nil
	local started = count("ChargeAt")
	ui.charge.Visible = playing and not infoOpen and started > 0 and charge ~= nil
	if ui.charge.Visible and charge then
		local progress = math.clamp((now - started) / charge.duration, 0, 1)
		ui.chargeFill.Size = UDim2.new(progress, 0, 0, 3)
		ui.chargeText.Text = if progress == 1 then "FULL DRAW  /  RELEASE TO FIRE"
			else string.format("DRAWING BOW  /  %d%%", math.floor(progress * 100))
	end
end

local function available(): boolean
	return phase == "Arena" and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen
end

local function cancelCharge()
	if charging then
		charging = false
		send({ action = "CancelCharge" })
	end
end

local function toggleInfo()
	if not available() then return end
	cancelCharge()
	infoOpen = not infoOpen
	if infoOpen then infoSlot = readiedSlot() end
	render()
end

local function pickSlot(index: number)
	if not available() then return end
	if infoOpen then
		infoSlot = index
		render()
	elseif index == 5 then
		send({ action = "Passive" })
	else
		local move = moveAt(index)
		if move and level() >= (move.unlockLevel or Config.economy.startingLevel) and readiedSlot() ~= index then
			cancelCharge()
			send({ action = "Ready", move = move.id })
		end
	end
end

local function fireAim()
	local aim = Shoulder.aim(player, freeCursor())
	if aim then send({ action = "Fire", aim = aim }) else send({ action = "CancelCharge" }) end
end

local function firePressed()
	if not available() or infoOpen or pointerOverControl() then return end
	local move = moveAt(readiedSlot())
	if move and move.charge then
		charging = true
		send({ action = "BeginCharge" })
	else
		fireAim()
	end
end

local function fireReleased()
	if not charging then return end
	if not available() or infoOpen or pointerOverControl() then
		cancelCharge()
		return
	end
	charging = false
	fireAim()
end

local function bind(name: string, callback: () -> (), touchButton: GuiButton?): InputAction
	local action = controls:WaitForChild(name) :: InputAction
	local touch = action:FindFirstChild("Touch")
	if touchButton and touch and touch:IsA("InputBinding") then touch.UIButton = touchButton end
	action.Pressed:Connect(callback)
	return action
end

for index = 1, 4 do
	bind("Gear" .. index, function() pickSlot(index) end, ui.slots[index].button)
end
bind("Passive", function() pickSlot(5) end, ui.slots[5].button)
local primary = bind("Fire", firePressed, ui.fire)
primary.Released:Connect(fireReleased)
bind("Info", toggleInfo)
bind("ShiftLock", function()
	if not available() or UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return end
	cancelCharge()
	send({ action = "ShiftLock", enabled = freeCursor() })
end)
bind("Lobby", function()
	if available() then
		cancelCharge()
		send({ action = "Lobby" })
	end
end)
ui.infoButton.Activated:Connect(toggleInfo)
-- Mouse clicks in the info overlay let players browse without firing.
for index, tile in ui.slots do
	tile.button.Activated:Connect(function(input)
		if (infoOpen or freeCursor()) and input.UserInputType == Enum.UserInputType.MouseButton1 then pickSlot(index) end
	end)
end
ui.openRoster.Activated:Connect(function()
	if phase ~= "Lobby" then return end
	rosterOpen = true
	render()
end)
ui.upgrade.Activated:Connect(function()
	if phase ~= "Lobby" then return end
	local current = level()
	if Upgrades.cost(fighter, current) then
		send({ action = "Upgrade", fighter = fighterId, level = current })
	end
end)
ui.homeButton.Activated:Connect(function()
	rosterOpen = false
	render()
end)
GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(function()
	if GuiService.MenuIsOpen then cancelCharge() end
end)
UserInputService.TextBoxFocused:Connect(cancelCharge)

effects.OnClientEvent:Connect(function(effect: Types.Effect)
	if effect.kind == "Attack" then
		Effects.attack(effect.style, effect.origin, effect.impact, effect.color, effect.range, effect.showImpact, effect.stickDirection)
	elseif effect.kind == "Glide" then
		Effects.glide(effect.character, effect.duration, effect.color)
	elseif effect.kind == "Hit" then
		hitUntil = workspace:GetServerTimeNow() + 0.2
		render()
	elseif effect.kind == "Notice" then
		ui.toast.Text = effect.text
		toastUntil = workspace:GetServerTimeNow() + 2.5
		render()
	end
end)

for _, attribute in { "OverdrivePhase", "Fighter", "KOs", "Falls", "Gold", "Level_Ben", "Level_Beatrix", "ReadyMove", "ChargeAt", "ShiftLocked" } do
	player:GetAttributeChangedSignal(attribute):Connect(render)
end
for _, id in Roster.order do
	local loadout = Roster.fighters[id]
	player:GetAttributeChangedSignal("Ready_" .. loadout.weapon.id):Connect(render)
	player:GetAttributeChangedSignal("Ready_" .. loadout.passive.id):Connect(render)
	for _, ability in loadout.abilities do
		player:GetAttributeChangedSignal("Ready_" .. ability.id):Connect(render)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
render()
while ui.screen.Parent do
	task.wait(0.075)
	render()
end
