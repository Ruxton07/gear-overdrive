--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then return end
local shared = script.Parent.Parent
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
local look = controls:WaitForChild("Look") :: InputAction
local setCamera = Shoulder.start(player, look)
Facing.start()
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local ui = Interface.build(player:WaitForChild("PlayerGui") :: PlayerGui, send)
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
	local progression = count("KOs" .. fighterId)
	local now = workspace:GetServerTimeNow()
	local playing = phase == "Arena"
	local respawning = phase == "Respawning"
	local lobby = phase == "Lobby"
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	controls.Enabled = playing
	ui.surface.Visible = not (playing or respawning)
	ui.home.Visible = not rosterOpen
	ui.roster.Visible = rosterOpen
	ui.hud.Visible = playing or respawning
	ui.info.Visible = playing and infoOpen
	ui.infoButton.Visible = playing
	ui.infoButton.Text = (if touch then "" elseif gamepad then "X  /  " else "E  /  ")
		.. (if infoOpen then "CLOSE INFO" else "MOVE INFO")
	ui.reticle.Visible = playing and not infoOpen
	ui.fire.Visible = playing and touch and not infoOpen
	ui.leave.Visible = playing
	ui.leave.Text = if touch then "LOBBY" elseif gamepad then "Y  /  LOBBY" else "M  /  LOBBY"
	ui.death.Visible = respawning
	ui.toast.Visible = now < toastUntil
	ui.reticle.BackgroundColor3 = if now < hitUntil then ui.accent else Color3.fromRGB(241, 246, 252)
	setCamera(phase, infoOpen)
	local camera = workspace.CurrentCamera
	if camera then ui.resize(camera.ViewportSize, touch) end

	if ui.surface.Visible then
		ui.deploy.Active = lobby
		ui.deploy.Selectable = lobby
		ui.deploy.AutoButtonColor = lobby
		ui.openRoster.Visible = lobby
		ui.deploy.Text = if lobby then "DEPLOY" elseif phase == "Deploying" then "DEPLOYING"
			elseif phase == "Unavailable" then "REJOIN TO PLAY" else "LOADING PROFILE"
		ui.status.Text = if phase == "Unavailable" then "Your profile could not be opened. Rejoin to try again." else ""
		ui.heroName.Text = fighterId
		ui.heroStats.Text = string.format("%d HEALTH   /   %d SPEED", fighter.health, fighter.speed)
		ui.description.Text = fighter.description
		ui.progress.Text = tostring(progression) .. " LIFETIME KOs"
		ui.accentBar.BackgroundColor3 = fighter.accent
		for _, id in Roster.order do
			local active = id == fighterId
			local card = ui.cards[id]
			card.badge.Text = if active then "SELECTED" else ""
			card.edge.Color = if active then Roster.fighters[id].accent else ui.neutral
			card.edge.Thickness = if active then 2 else 1
			ui.heroPreviews[id].Visible = active
		end
	end

	if respawning then
		local remaining = math.max(0, count("RespawnAt") - now)
		ui.redeploy.Text = if remaining > 0 then "REDEPLOY IN " .. math.ceil(remaining) else "REDEPLOY"
		ui.redeploy.Active = remaining == 0
		ui.redeploy.AutoButtonColor = remaining == 0
	end

	if ui.hud.Visible then
		ui.score.Text = string.format("%d KOs   /   %d FALLS", count("KOs"), count("Falls"))
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local health = if humanoid then humanoid.Health else 0
		local maxHealth = if humanoid then humanoid.MaxHealth else fighter.health
		ui.fill.Size = UDim2.new(math.clamp(health / math.max(maxHealth, 1), 0, 1), 0, 0, 3)
		ui.fill.BackgroundColor3 = fighter.accent
		ui.healthText.Text = string.format("%s  /  %g HP", fighterId, health)
	end

	for i, tile in ui.slots do
		local move = moveAt(i)
		local entry = if i == 5 then fighter.passive else move
		local goal = if move then move.kos or 0 else 0
		local locked = entry == nil or progression < goal
		local remaining = if entry then math.max(0, count("Ready_" .. entry.id) - now) else 0
		local selected = (if infoOpen then infoSlot else selectedSlot) == i
		local name = if entry then entry.name else "—"
		if ui.surface.Visible then
			ui.details[i].name.Text = name
			ui.details[i].status.Text = if not entry then "LOCKED" elseif locked then "UNLOCK · " .. goal .. " KOs"
				elseif i == 1 then "GEAR" elseif i == 5 then "PASSIVE" else "ABILITY"
		end
		if ui.hud.Visible then
			tile.key.Text = if gamepad then gamepadKeys[i] else keyLabels[i]
			tile.name.Text = if entry then name else "?"
			tile.status.Text = if not entry then "LOCKED" elseif locked then string.format("%d/%d KOs", progression, goal)
				elseif remaining > 0 then string.format("%.1fs", remaining)
				elseif i == 5 then "PASSIVE" elseif selectedSlot == i then "READY" else ""
			tile.edge.Color = if selected or i == 5 then fighter.accent else ui.neutral
			tile.name.TextTransparency = if locked then 0.30 else 0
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
		local requirement = if move then move.kos or 0 else 0
		if requirement > progression then ui.infoStats.Text ..= string.format("   /   UNLOCK AT %d KOs", requirement) end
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
		if move and count("KOs" .. fighterId) >= (move.kos or 0) and readiedSlot() ~= index then
			cancelCharge()
			send({ action = "Ready", move = move.id })
		end
	end
end

local function fireAim()
	local aim = Shoulder.aim(player)
	if aim then send({ action = "Fire", aim = aim }) else send({ action = "CancelCharge" }) end
end

local function firePressed()
	if not available() or infoOpen then return end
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
	if not available() or infoOpen then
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
		if infoOpen and input.UserInputType == Enum.UserInputType.MouseButton1 then pickSlot(index) end
	end)
end
ui.openRoster.Activated:Connect(function()
	if phase ~= "Lobby" then return end
	rosterOpen = true
	render()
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
		Effects.attack(effect.style, effect.origin, effect.impact, effect.color, effect.range)
	elseif effect.kind == "Passive" then
		Effects.passive(effect.character, effect.style, effect.duration, effect.color)
	elseif effect.kind == "Hit" then
		hitUntil = workspace:GetServerTimeNow() + 0.2
		render()
	elseif effect.kind == "Notice" then
		ui.toast.Text = effect.text
		toastUntil = workspace:GetServerTimeNow() + 2.5
		render()
	end
end)

for _, attribute in { "OverdrivePhase", "Fighter", "KOs", "Falls", "KOsBen", "KOsBeatrix", "ReadyMove", "RespawnAt", "ChargeAt" } do
	player:GetAttributeChangedSignal(attribute):Connect(render)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
render()
while ui.screen.Parent do
	task.wait(0.075)
	render()
end
