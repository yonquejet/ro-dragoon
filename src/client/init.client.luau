--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))
local CombatTypes = require(Shared:WaitForChild("CombatTypes"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local CombatHUD = require(script.CombatHUD)
local InputController = require(script.InputController)

local remotes = Remotes.getClient()
local currentSnapshot: CombatTypes.BattleSnapshot? = nil

local function requestStartBattle()
	remotes.RequestStartBattle:FireServer({
		enemyId = CombatConfig.DEFAULT_ENEMY_ID,
	})
end

local function requestAction(action: CombatTypes.ActionType)
	if not currentSnapshot or currentSnapshot.phase ~= "PlayerTurn" then
		return
	end
	remotes.RequestBattleAction:FireServer({
		battleId = currentSnapshot.battleId,
		action = action,
		additionId = CombatConfig.DEFAULT_ADDITION_ID,
		targetId = CombatConfig.DEFAULT_ENEMY_ID,
	})
end

local function handleConfirmPressed()
	if not currentSnapshot or currentSnapshot.phase == "Idle" then
		requestStartBattle()
	elseif currentSnapshot.phase == "PlayerTurn" then
		requestAction("Attack")
	elseif currentSnapshot.phase == "Victory" or currentSnapshot.phase == "Defeat" then
		requestStartBattle()
	end
end

CombatHUD.init({
	onStartBattle = requestStartBattle,
	onAction = requestAction,
})

InputController.init(handleConfirmPressed, function(label: string)
	CombatHUD.setPromptLabel(label)
end)

remotes.BattleStateChanged.OnClientEvent:Connect(function(snapshot: CombatTypes.BattleSnapshot)
	currentSnapshot = snapshot
	CombatHUD.render(snapshot)

	local inActiveBattle = snapshot.phase ~= "Idle" and snapshot.phase ~= "Victory" and snapshot.phase ~= "Defeat"
	InputController.setCombatSinkEnabled(inActiveBattle)
end)

remotes.CombatFeedbackEvent.OnClientEvent:Connect(function(payload: CombatTypes.CombatFeedbackPayload)
	if payload.message and payload.message ~= "" then
		CombatHUD.showLog(payload.message)
	end
end)

-- Reserved for Milestone 2 (converging Addition timing reticle)
remotes.AdditionStepEvent.OnClientEvent:Connect(function(_payload: CombatTypes.AdditionStepPayload)
	-- No-op in Milestone 1
end)

-- Initial sync in case a battle already exists
local ok, initial = pcall(function()
	return remotes.GetBattleSnapshot:InvokeServer()
end)
if ok and initial then
	currentSnapshot = initial :: CombatTypes.BattleSnapshot
	CombatHUD.render(currentSnapshot)
else
	CombatHUD.render(nil)
end

print("[Client] Combat client initialized (Milestone 1 — SPACE to act)")
