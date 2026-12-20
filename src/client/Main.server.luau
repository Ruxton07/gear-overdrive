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
local fighterId: Types.FighterId = Config.defaultFighter :: Types.FighterId
local fighter = Roster.fighters[fighterId]
local toastUntil = 0
local hitUntil = 0

local function fire(ability: boolean)
	if phase ~= "Arena" or UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then return end
	local aim = Shoulder.aim(player)
	if aim then send({ action = if ability then "Ability" else "Fire", aim = aim }) end
end

local function bind(name: string, callback: () -> (), touchButton: GuiButton?)
	local action = controls:WaitForChild(name) :: InputAction
	local touch = action:FindFirstChild("Touch")
	if touchButton and touch and touch:IsA("InputBinding") then touch.UIButton = touchButton end
	action.Pressed:Connect(callback)
end

for index = 1, 3 do
	bind("Gear" .. index, function()
		if phase == "Arena" and not UserInputService:GetFocusedTextBox() then
			local gear = fighter.gear[index]
			send({ action = "Equip", gear = gear.id })
		end
	end, ui.slots[index].button)
end
bind("Fire", function() fire(false) end, ui.fire)
bind("Ability", function() fire(true) end, ui.slots[4].button)
bind("Lobby", function()
	if not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen then send({ action = "Lobby" }) end
end)

local function count(key: string): number
	local value = player:GetAttribute(key)
	return if type(value) == "number" then value else 0
end

local function render()
	local state = player:GetAttribute("OverdrivePhase")
	phase = if type(state) == "string" then state else "Loading"
	local selected = player:GetAttribute("Fighter")
	fighterId = if selected == "Beatrix" then "Beatrix" else "Ben"
	fighter = Roster.fighters[fighterId]
	local currentGear = player:GetAttribute("Gear")
	local progression = count("KOs" .. fighterId)
	local now = workspace:GetServerTimeNow()
	local playing = phase == "Arena"
	local respawning = phase == "Respawning"
	local lobby = phase == "Lobby"
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	controls.Enabled = playing
	ui.surface.Visible = not (playing or respawning)
	ui.hud.Visible = playing or respawning
	ui.reticle.Visible = playing
	ui.fire.Visible = playing and touch
	ui.leave.Visible = playing
	ui.leave.Text = if touch then "LOBBY" elseif gamepad then "Y  /  LOBBY" else "M  /  LOBBY"
	ui.death.Visible = respawning
	ui.toast.Visible = now < toastUntil
	ui.reticle.BackgroundColor3 = if now < hitUntil then ui.accent else Color3.fromRGB(241, 246, 252)
	setCamera(phase)
	local camera = workspace.CurrentCamera
	if camera then ui.resize(camera.ViewportSize, touch) end

	if ui.surface.Visible then
		ui.status.Text = if lobby then "READY" elseif phase == "Deploying" then "DEPLOYING"
			elseif phase == "Unavailable" then "PROFILE UNAVAILABLE" else "LOADING PROFILE"
		ui.deploy.Active = lobby
		ui.deploy.Selectable = lobby
		ui.deploy.AutoButtonColor = lobby
		ui.deploy.Text = if lobby then "DEPLOY" elseif phase == "Unavailable" then "REJOIN TO PLAY" else "PLEASE WAIT"
		ui.footer.Text = if phase == "Unavailable" then "Your profile could not be opened. Rejoin to try again."
			elseif touch then "Drag to aim. Tap FIRE or the ability tile."
			elseif gamepad then "RT fires. D-pad selects gear. LB uses your ability."
			else "Click to fire. 1–3 select gear. F uses your ability."
		ui.description.Text = fighter.description
		ui.progress.Text = tostring(progression) .. " LIFETIME KOs"
		for _, id in Roster.order do
			local card = ui.cards[id]
			card.badge.Text = if id == fighterId then "SELECTED" else ""
			card.edge.Color = if id == fighterId then Roster.fighters[id].accent else ui.neutral
			card.edge.Thickness = if id == fighterId then 2 else 1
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
		ui.healthText.Text = string.format("%s  /  %d HP", fighterId, math.ceil(health))
	end

	for i, tile in ui.slots do
		local move = if i == 4 then fighter.ability else fighter.gear[i]
		local goal = move.kos or 0
		local locked = progression < goal
		local remaining = math.max(0, count("Ready_" .. move.id) - now)
		local selectedSlot = currentGear == move.id
		if ui.surface.Visible then
			ui.details[i].name.Text = move.name
			ui.details[i].status.Text = if i == 4 then "SIGNATURE ABILITY" elseif locked then "UNLOCK · " .. goal .. " KOs" else "AVAILABLE"
		end
		if ui.hud.Visible then
			local key = if touch then "" elseif gamepad then ({ "◀", "▲", "▶", "LB" })[i]
				elseif i == 4 then "F" else tostring(i)
			tile.name.Text = move.name
			tile.status.Text = if locked then string.format("%d/%d KOs", progression, goal)
				elseif remaining > 0 then string.format("%.1fs", remaining)
				elseif selectedSlot then "EQUIPPED" else key
			tile.edge.Color = if selectedSlot or i == 4 then fighter.accent else ui.neutral
			tile.name.TextTransparency = if locked then 0.35 else 0
		end
	end
end

effects.OnClientEvent:Connect(function(effect: Types.Effect)
	if effect.kind == "Attack" then
		Effects.attack(effect.style, effect.origin, effect.impact, effect.color, effect.range)
	elseif effect.kind == "Hit" then
		hitUntil = workspace:GetServerTimeNow() + 0.2
		render()
	elseif effect.kind == "Notice" then
		ui.toast.Text = effect.text
		toastUntil = workspace:GetServerTimeNow() + 2.5
		render()
	end
end)

for _, attribute in { "OverdrivePhase", "Fighter", "KOs", "Falls", "KOsBen", "KOsBeatrix", "Gear", "RespawnAt" } do
	player:GetAttributeChangedSignal(attribute):Connect(render)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
render()
while ui.screen.Parent do
	task.wait(0.10)
	render()
end
