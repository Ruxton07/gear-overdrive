--!strict

export type FighterId = "Ben" | "Beatrix"
export type Phase = "Loading" | "Lobby" | "Deploying" | "Arena" | "Returning" | "Unavailable"
export type MoveKind = "ray" | "arc" | "rail" | "pulse"
export type AttackStyle = MoveKind | "arrow" | "laser"
export type Move = {
	id: string,
	name: string,
	description: string,
	kind: MoveKind,
	damage: number,
	range: number,
	width: number?,
	cooldown: number,
	unlockLevel: number?,
	charge: { duration: number, rays: number, spread: number, minimumPower: number }?,
	color: Color3?,
}
export type Outfit = {
	hair: number,
	shirt: number,
	pants: number,
	faceAccessory: number?,
	backAccessory: number?,
}
export type Passive = {
	id: string,
	name: string,
	description: string,
	style: "roll" | "glide",
	distance: number,
	duration: number,
	cooldown: number,
}
export type Fighter = {
	description: string,
	health: number,
	speed: number,
	accent: Color3,
	armor: Color3,
	suit: Color3,
	skin: Color3,
	outfit: Outfit,
	weapon: Move,
	weaponModel: "dualLaser" | "litBow",
	abilities: { [number]: Move },
	passive: Passive,
}
export type Request =
	{ action: "Select", fighter: FighterId }
	| { action: "Upgrade", fighter: FighterId, level: number }
	| { action: "Ready", move: string }
	| { action: "ShiftLock", enabled: boolean }
	| { action: "Fire", aim: Vector3 }
	| { action: "Deploy" | "Lobby" | "BeginCharge" | "CancelCharge" | "Passive" }

export type Effect =
	{ kind: "Notice", text: string }
	| { kind: "Hit", damage: number }
	| {
		kind: "Attack", style: AttackStyle, origin: Vector3, impact: Vector3, color: Color3, range: number,
		showImpact: boolean?, stickDirection: Vector3?,
	}
	| { kind: "Glide", character: Model, duration: number, color: Color3 }

export type SavedData = { version: number, knockouts: { [string]: number }, gold: number, lastPlayedAt: number }

return {}
