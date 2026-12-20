--!strict

local Types = require(script.Parent.Types)
local laserGreen = Color3.fromRGB(117, 255, 95)

local fighters: { [string]: Types.Fighter } = {
	Ben = {
		description = "A field mechanic who builds his own laser gear. Keep moving with his forward roll and look for a clear shot with the bow.",
		health = 125,
		speed = 16,
		accent = Color3.fromRGB(255, 166, 75),
		armor = Color3.fromRGB(75, 91, 108),
		suit = Color3.fromRGB(30, 38, 50),
		skin = Color3.fromRGB(215, 161, 115),
		outfit = { shirt = 607785314, pants = 398633812, hair = 376548738, faceAccessory = 376527500 },
		weaponModel = "dualLaser",
		weapon = {
			id = "rivet", name = "Twin Lasers", kind = "ray", damage = 12.5, range = 85, cooldown = 0.55,
			description = "Fire one green beam from each blaster. Landing both beams deals the full damage.",
			color = laserGreen,
		},
		abilities = {
			[2] = {
				id = "laserBow", name = "Tri-Beam Bow", kind = "ray", damage = 40, range = 130, cooldown = 2.5, unlockLevel = 2,
				description = "Hold fire to draw the bow, then release a fan of three green laser shots. A longer draw increases each shot’s damage.",
				charge = { duration = 5, rays = 3, spread = math.rad(2), minimumPower = 0.15 }, color = laserGreen,
			},
		},
		passive = {
			id = "roll", name = "Forward Roll", style = "roll", distance = 11, duration = 0.42, cooldown = 5,
			description = "Tuck and roll in the direction you’re facing. Solid cover stops the roll.",
		},
	},
	Beatrix = {
		description = "A light-footed technician with a crystal-powered arsenal. Fight from the edges and line up opponents for Prism Wave.",
		health = 95,
		speed = 19,
		accent = Color3.fromRGB(107, 236, 220),
		armor = Color3.fromRGB(91, 61, 137),
		suit = Color3.fromRGB(36, 32, 64),
		skin = Color3.fromRGB(156, 104, 75),
		outfit = { shirt = 6780460064, pants = 13988183102, hair = 451220849, backAccessory = 2859524688 },
		weaponModel = "litBow",
		weapon = {
			id = "facet", name = "Facet Bow", kind = "ray", damage = 13, range = 100, cooldown = 0.45,
			description = "Release a glowing arrow in a straight line. It stops at the first fighter or surface it hits.",
		},
		abilities = {
			[2] = {
				id = "talon", name = "Glass Talon", kind = "arc", damage = 25, range = 12, cooldown = 0.95, unlockLevel = 2,
				description = "Sweep a short arc of crystal shards across nearby opponents in front of you.",
			},
			[3] = {
				id = "coil", name = "Spectral Coil", kind = "rail", damage = 34, range = 145, width = 2.8, cooldown = 2.2, unlockLevel = 3,
				description = "Launch a narrow, long-range beam that can strike several opponents in a line.",
			},
			[4] = {
				id = "prism", name = "Prism Wave", kind = "rail", damage = 29, range = 55, width = 5, cooldown = 7, unlockLevel = 4,
				description = "Send a broad crystal wave through opponents in front of you. Walls stop the wave.",
			},
		},
		passive = {
			id = "wingstep", name = "Wingstep", style = "glide", distance = 9, duration = 0.28, cooldown = 5,
			description = "Make a quick wing-assisted step forward. Solid cover stops the step.",
		},
	},
}

return {
	order = { "Ben", "Beatrix" } :: { Types.FighterId },
	fighters = fighters,
}
