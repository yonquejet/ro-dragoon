--!strict

local CombatTypes = require(script.Parent.CombatTypes)

local Additions: { [string]: CombatTypes.AdditionDef } = {
	DoubleSlash = {
		id = "DoubleSlash",
		displayName = "Double Slash",
		unlockLevel = 1,
		hits = {
			{ windupSec = 0.70, windowSec = 0.24, damageMult = 0.65, spGain = 15 },
			{ windupSec = 0.55, windowSec = 0.22, damageMult = 0.85, spGain = 20 },
		},
	},
	Volcano = {
		id = "Volcano",
		displayName = "Volcano",
		unlockLevel = 2,
		hits = {
			{ windupSec = 0.65, windowSec = 0.22, damageMult = 0.50, spGain = 12 },
			{ windupSec = 0.50, windowSec = 0.20, damageMult = 0.55, spGain = 14 },
			{ windupSec = 0.55, windowSec = 0.20, damageMult = 0.90, spGain = 24 },
		},
	},
}

return table.freeze(Additions)
