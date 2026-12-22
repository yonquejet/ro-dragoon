--!strict

local CombatConfig = {
	-- Turn pacing (seconds)
	INTRO_DELAY = 0.5,
	PLAYER_ATTACK_DELAY = 0.65,
	ENEMY_TELEGRAPH_DELAY = 0.55,
	ENEMY_ATTACK_RECOVERY = 0.55,

	-- Input defaults (PC first; Touch binding added in Milestone 2)
	CONFIRM_KEY = Enum.KeyCode.Space,
	INPUT_CONTEXT_NAME = "CombatContext",
	INPUT_ACTION_CONFIRM = "CombatConfirm",
	INPUT_CONTEXT_PRIORITY = 2000,

	-- Resource caps (Legend of Dragoon-style 5 SP bars = 500 max SP)
	MAX_SP = 500,
	SP_BAR_SIZE = 100,

	-- Reserved for Milestone 2 timed-hit windows
	PERFECT_WINDOW_RATIO = 0.35,
	NETWORK_GRACE_SEC = 0.12,

	-- Default starting battle values
	DEFAULT_ENEMY_ID = "TrainingDummy",
	DEFAULT_ADDITION_ID = "DoubleSlash",
	DUMMY_DISTANCE_STUDS = 14,

	-- Defense mitigation factor (damage = atk * mult - def * factor)
	DEF_MITIGATION_FACTOR = 0.5,
	GUARD_DAMAGE_MULT = 0.5,
}

return table.freeze(CombatConfig)
