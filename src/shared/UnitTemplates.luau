--!strict

local CombatTypes = require(script.Parent.CombatTypes)

local UnitTemplates: { [string]: CombatTypes.UnitTemplate } = {
	Player = {
		id = "Player",
		name = "Hero",
		maxHp = 120,
		maxMp = 40,
		maxSp = 500,
		atk = 28,
		def = 10,
		speed = 12,
		xpReward = 0,
		goldReward = 0,
	},
	TrainingDummy = {
		id = "TrainingDummy",
		name = "Training Dummy",
		maxHp = 100,
		maxMp = 0,
		maxSp = 0,
		atk = 18,
		def = 6,
		speed = 8,
		xpReward = 25,
		goldReward = 15,
	},
}

return table.freeze(UnitTemplates)
