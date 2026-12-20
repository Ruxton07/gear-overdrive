--!strict

local Types = require(script.Parent.Types)

local fighters: { [string]: Types.Fighter } = {
	Ben = {
		role = "VANGUARD",
		description = "An armored field mechanic who turns salvage into heavy gear. Hold the center and punish anyone who closes in.",
		health = 125,
		speed = 16,
		accent = Color3.fromRGB(255, 166, 75),
		armor = Color3.fromRGB(75, 91, 108),
		suit = Color3.fromRGB(30, 38, 50),
		skin = Color3.fromRGB(215, 161, 115),
		-- ROBLOX Jacket, Black Jeans with White Shoes, Brown Charmer Hair, Orange Shades.
		outfit = { shirt = 607785314, pants = 398633812, hair = 376548738, faceAccessory = 376527500 },
		gear = {
			{ id = "rivet", name = "Rivet Driver", kind = "ray", damage = 16, range = 85, cooldown = 0.55, kos = 0 },
			{ id = "breaker", name = "Breaker Arm", kind = "arc", damage = 30, range = 10, cooldown = 1.25, kos = 2 },
			{ id = "lance", name = "Rail Lance", kind = "rail", damage = 42, range = 125, width = 2.2, cooldown = 2.5, kos = 5 },
		},
		ability = { id = "vent", name = "Pressure Vent", kind = "pulse", damage = 32, range = 15, cooldown = 8 },
	},
	Beatrix = {
		role = "SKIRMISHER",
		description = "A light-footed technician with a crystal-powered arsenal. Fight from the edges and line up opponents for Prism Wave.",
		health = 95,
		speed = 19,
		accent = Color3.fromRGB(107, 236, 220),
		armor = Color3.fromRGB(91, 61, 137),
		suit = Color3.fromRGB(36, 32, 64),
		skin = Color3.fromRGB(156, 104, 75),
		-- LyraB Purple Galactic, Black Pants with Belt, Lavender Updo, Star-Mist Fairy wings.
		outfit = { shirt = 6780460064, pants = 13988183102, hair = 451220849, backAccessory = 2859524688 },
		gear = {
			{ id = "facet", name = "Facet Caster", kind = "ray", damage = 13, range = 100, cooldown = 0.45, kos = 0 },
			{ id = "talon", name = "Glass Talon", kind = "arc", damage = 25, range = 12, cooldown = 0.95, kos = 2 },
			{ id = "coil", name = "Spectral Coil", kind = "rail", damage = 34, range = 145, width = 2.8, cooldown = 2.2, kos = 5 },
		},
		ability = { id = "prism", name = "Prism Wave", kind = "rail", damage = 29, range = 55, width = 5, cooldown = 7 },
	},
}

return {
	order = { "Ben", "Beatrix" } :: { Types.FighterId },
	fighters = fighters,
}
