--!strict

return {
	defaultFighter = "Ben",
	arena = {
		name = "Sky Relay",
		floor = 46,
		fallDepth = 22,
		spawnHeight = 4,
		spawns = {
			Vector2.new(-38, -32), Vector2.new(43, 33),
			Vector2.new(42, -29), Vector2.new(-44, 34),
			Vector2.new(5, -35), Vector2.new(-8, 36),
		},
	},
	combat = {
		lobbyReturnDelay = 2,
		spawnProtection = 1.25,
		globalCooldown = 0.20,
		creditWindow = 8,
		fallCheckInterval = 0.25,
		originHeight = 0.9,
		aimTolerance = 0.01,
		minCameraAlignment = 0.50,
		arcAlignment = 0.50,
		minPlanarAim = 0.01,
		passiveBounds = Vector3.new(2.4, 2.6, 1.5),
		passiveClearance = 0.12,
	},
	requestIntervals = {
		Fire = 0.055, Passive = 0.10, Select = 0.10,
		Ready = 0.10, BeginCharge = 0.10, CancelCharge = 0.10, Deploy = 0.30, Lobby = 0.30,
	} :: { [string]: number },
	profile = {
		storeName = "GearOverdrivePlayer",
		keyPrefix = "Player_",
		version = 1,
		maxKnockouts = 1_000_000_000,
	},
	camera = {
		offset = Vector3.new(1.65, 0.6, 0),
		mouseSensitivity = 0.0018,
		minPitch = -1.15,
		maxPitch = 0.95,
		focusHeight = 1.2,
		distance = 10,
		wallClearance = 0.25,
		aimDistance = 250,
		zoomMin = 7,
		zoomMax = 15,
		lobbyPosition = Vector3.new(72, 87, 96),
		lobbyFocus = Vector3.new(12, 61, 0),
	},
}
