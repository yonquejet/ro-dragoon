--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))
local CombatTypes = require(Shared:WaitForChild("CombatTypes"))

local DamageCalculator = {}

function DamageCalculator.computeDamage(
	attacker: CombatTypes.UnitSnapshot,
	defender: CombatTypes.UnitSnapshot,
	multiplier: number
): number
	local raw = (attacker.atk * multiplier) - (defender.def * CombatConfig.DEF_MITIGATION_FACTOR)
	if defender.isGuarding then
		raw *= CombatConfig.GUARD_DAMAGE_MULT
	end
	return math.max(1, math.floor(raw + 0.5))
end

function DamageCalculator.clampSp(currentSp: number, gain: number, maxSp: number): number
	return math.clamp(currentSp + gain, 0, maxSp)
end

return DamageCalculator
