--!strict

export type FighterId = "Ben" | "Beatrix"
export type Phase = "Loading" | "Lobby" | "Deploying" | "Arena" | "Respawning" | "Unavailable"
export type MoveKind = "ray" | "arc" | "rail" | "pulse"
export type Move = {
	id: string,
	name: string,
	kind: MoveKind,
	damage: number,
	range: number,
	width: number?,
	cooldown: number,
	kos: number?,
}
export type Outfit = {
	hair: number,
	shirt: number,
	pants: number,
	faceAccessory: number?,
	backAccessory: number?,
}
export type Fighter = {
	role: string,
	description: string,
	health: number,
	speed: number,
	accent: Color3,
	armor: Color3,
	suit: Color3,
	skin: Color3,
	outfit: Outfit,
	gear: { Move },
	ability: Move,
}
export type Request =
	{ action: "Select", fighter: FighterId }
	| { action: "Equip", gear: string }
	| { action: "Fire" | "Ability", aim: Vector3 }
	| { action: "Deploy" | "Lobby" }

export type Effect =
	{ kind: "Notice", text: string }
	| { kind: "Hit", damage: number }
	| { kind: "Attack", style: MoveKind, origin: Vector3, impact: Vector3, color: Color3, range: number }

export type SavedData = { version: number, knockouts: { [string]: number } }

return {}
