--!strict

local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Config = require(script.Parent.Parent.Config)

local Camera = {}

function Camera.start(player: Player)
	local active = false
	local gameplayCamera = false
	local phase = ""
	local browsing = false
	local yaw, pitch = 0, -0.14
	local desktopSubject: Model? = nil
	local shoulderActive = false
	local savedMin, savedMax = player.CameraMinZoomDistance, player.CameraMaxZoomDistance

	local function updateMode()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local desktop = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local lockEnabled = player:GetAttribute("ShiftLocked") ~= false
		shoulderActive = active and desktop and lockEnabled

		if not gameplayCamera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(Config.camera.lobbyPosition, Config.camera.lobbyFocus)
			camera.Focus = CFrame.new(Config.camera.lobbyFocus)
			player.CameraMinZoomDistance = savedMin
			player.CameraMaxZoomDistance = savedMax
		elseif humanoid then
			player.CameraMinZoomDistance = Config.camera.zoomMin
			player.CameraMaxZoomDistance = Config.camera.zoomMax
			humanoid.CameraOffset = if lockEnabled and not desktop then Config.camera.offset else Vector3.zero
			camera.CameraSubject = humanoid
			camera.CameraType = if shoulderActive then Enum.CameraType.Scriptable else Enum.CameraType.Custom
		end

		if not shoulderActive then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
	end

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateMode)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateMode)
	player:GetAttributeChangedSignal("ShiftLocked"):Connect(updateMode)
	player.CharacterAdded:Connect(function() task.defer(updateMode) end)
	local rayParams = RaycastParams.new()
	local filterCharacter: Model? = nil
	local wasShoulderActive = false
	local wasCaptured = false

	RunService:BindToRenderStep("OverdriveShoulder", Enum.RenderPriority.Camera.Value + 1, function()
		if not shoulderActive then
			wasShoulderActive = false
			wasCaptured = false
			local camera = workspace.CurrentCamera
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if gameplayCamera and camera and humanoid
				and (camera.CameraType ~= Enum.CameraType.Custom or camera.CameraSubject ~= humanoid) then
				updateMode()
			end
			return
		end
		local camera = workspace.CurrentCamera
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera or not character or not root or not root:IsA("BasePart") then return end
		if desktopSubject ~= character then
			local heading = character:GetAttribute("SpawnHeading")
			if typeof(heading) ~= "Vector3" then return end
			desktopSubject = character
			yaw = math.atan2(-heading.X, -heading.Z)
			pitch = -0.14
			updateMode()
		elseif not wasShoulderActive then
			local direction = camera.CFrame.LookVector
			yaw = math.atan2(-direction.X, -direction.Z)
			pitch = math.clamp(math.asin(math.clamp(direction.Y, -1, 1)), Config.camera.minPitch, Config.camera.maxPitch)
		end
		wasShoulderActive = true

		local captured = not browsing and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()
		UserInputService.MouseBehavior = if captured then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = not captured
		if captured and wasCaptured then
			-- Roblox already applies the player's sensitivity to this frame's mouse delta.
			local delta = UserInputService:GetMouseDelta() * Config.camera.radiansPerMousePixel
			yaw -= delta.X
			pitch = math.clamp(pitch - delta.Y, Config.camera.minPitch, Config.camera.maxPitch)
		end
		wasCaptured = captured

		local rotation = CFrame.fromOrientation(pitch, yaw, 0)
		local shoulder = CFrame.fromOrientation(0, yaw, 0):VectorToWorldSpace(Config.camera.offset)
		local focus = root.Position + Vector3.new(0, Config.camera.focusHeight, 0) + shoulder
		local offset = -rotation.LookVector * Config.camera.distance
		if character ~= filterCharacter then
			rayParams.FilterDescendantsInstances = { character }
			filterCharacter = character
		end
		local hit = workspace:Raycast(focus, offset, rayParams)
		local cameraPosition = if hit then focus + offset.Unit * math.max(Config.camera.wallClearance, hit.Distance - Config.camera.wallClearance)
			else focus + offset
		camera.CFrame = CFrame.lookAlong(cameraPosition, rotation.LookVector)
		camera.Focus = CFrame.new(focus)
	end)

	return function(nextPhase: string, inspecting: boolean)
		browsing = inspecting
		if phase == nextPhase then return end
		phase = nextPhase
		active = phase == "Arena"
		gameplayCamera = active or phase == "Returning"
		updateMode()
	end
end

function Camera.aim(player: Player, freeCursor: boolean): Vector3?
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not character or not root or not root:IsA("BasePart") then return nil end
	local ray = Ray.new(camera.CFrame.Position, camera.CFrame.LookVector)
	if freeCursor then
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	end
	local direction = ray.Direction * Config.camera.aimDistance
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(ray.Origin, direction, params)
	local endpoint = if hit then hit.Position else ray.Origin + direction
	local aim = endpoint - (root.Position + Vector3.new(0, Config.combat.originHeight, 0))
	if aim.Magnitude <= 0.01 then return nil end
	-- Nearby cover between the camera and the shoulder still stops the server trace.
	local unit = aim.Unit
	return if unit:Dot(camera.CFrame.LookVector) >= Config.combat.minCameraAlignment then unit else ray.Direction
end

return Camera
