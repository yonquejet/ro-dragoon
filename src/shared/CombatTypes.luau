--!strict

export type BattlePhase =
	"Idle"
	| "Intro"
	| "PlayerTurn"
	| "PlayerAttack"
	| "EnemyTurn"
	| "Victory"
	| "Defeat"

export type ActionType = "Attack" | "Guard" | "Item" | "Run"

export type HitGrade = "Perfect" | "Good" | "Miss"

export type UnitSnapshot = {
	id: string,
	name: string,
	isPlayer: boolean,
	hp: number,
	maxHp: number,
	mp: number,
	maxMp: number,
	sp: number,
	maxSp: number,
	atk: number,
	def: number,
	speed: number,
	isGuarding: boolean,
}

export type AdditionHit = {
	windupSec: number,
	windowSec: number,
	damageMult: number,
	spGain: number,
}

export type AdditionDef = {
	id: string,
	displayName: string,
	unlockLevel: number,
	hits: { AdditionHit },
}

export type UnitTemplate = {
	id: string,
	name: string,
	maxHp: number,
	maxMp: number,
	maxSp: number,
	atk: number,
	def: number,
	speed: number,
	xpReward: number,
	goldReward: number,
}

export type BattleSnapshot = {
	battleId: string,
	phase: BattlePhase,
	activeUnitId: string,
	units: { UnitSnapshot },
	turnOrder: { string },
	turnNumber: number,
}

export type AdditionStepPayload = {
	battleId: string,
	additionId: string,
	hitIndex: number,
	totalHits: number,
	durationSec: number,
	windowSec: number,
}

export type CombatFeedbackPayload = {
	battleId: string,
	kind: "Hit" | "Miss" | "EnemyHit" | "ComboEnd" | "Status",
	targetId: string,
	damage: number,
	spGain: number,
	grade: HitGrade?,
	additionName: string?,
	points: number?,
	message: string?,
}

return nil
