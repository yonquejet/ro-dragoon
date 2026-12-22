--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Additions = require(Shared:WaitForChild("Additions"))
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))
local CombatTypes = require(Shared:WaitForChild("CombatTypes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UnitTemplates = require(Shared:WaitForChild("UnitTemplates"))

local DamageCalculator = require(script.Parent.DamageCalculator)

type BattleSession = {
	battleId: string,
	player: Player,
	phase: CombatTypes.BattlePhase,
	activeUnitId: string,
	playerUnit: CombatTypes.UnitSnapshot,
	enemyUnit: CombatTypes.UnitSnapshot,
	turnOrder: { string },
	turnNumber: number,
	enemyModel: Model?,
	closed: boolean,
}

local CombatService = {}

local sessionsByPlayer: { [Player]: BattleSession } = {}
local remotesRef: Remotes.RemotesMap? = nil
local enemiesFolder: Folder? = nil

local function getOrCreateEnemiesFolder(): Folder
	if enemiesFolder and enemiesFolder.Parent then
		return enemiesFolder
	end
	local existing = Workspace:FindFirstChild("BattleEnemies")
	if existing and existing:IsA("Folder") then
		enemiesFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "BattleEnemies"
	folder.Parent = Workspace
	enemiesFolder = folder
	return folder
end

local function cloneUnitFromTemplate(
	template: CombatTypes.UnitTemplate,
	overrideId: string?,
	overrideName: string?,
	isPlayer: boolean
): CombatTypes.UnitSnapshot
	return {
		id = overrideId or template.id,
		name = overrideName or template.name,
		isPlayer = isPlayer,
		hp = template.maxHp,
		maxHp = template.maxHp,
		mp = template.maxMp,
		maxMp = template.maxMp,
		sp = 0,
		maxSp = template.maxSp,
		atk = template.atk,
		def = template.def,
		speed = template.speed,
		isGuarding = false,
	}
end

local function spawnDummyModel(player: Player, enemyName: string): Model?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local baseCFrame = CFrame.new(0, 3, -CombatConfig.DUMMY_DISTANCE_STUDS)
	if root and root:IsA("BasePart") then
		local forward = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if forward.Magnitude < 0.01 then
			forward = Vector3.new(0, 0, -1)
		else
			forward = forward.Unit
		end
		local pos = root.Position + forward * CombatConfig.DUMMY_DISTANCE_STUDS
		baseCFrame = CFrame.lookAt(Vector3.new(pos.X, root.Position.Y, pos.Z), root.Position)
	end

	local model = Instance.new("Model")
	model.Name = "TrainingDummy_" .. tostring(player.UserId)

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(3, 3.6, 2)
	torso.Color = Color3.fromRGB(168, 122, 74)
	torso.Material = Enum.Material.WoodPlanks
	torso.Anchored = true
	torso.CanCollide = false
	torso.CFrame = baseCFrame
	torso.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.8, 1.8, 1.8)
	head.Shape = Enum.PartType.Ball
	head.Color = Color3.fromRGB(205, 166, 120)
	head.Material = Enum.Material.Wood
	head.Anchored = true
	head.CanCollide = false
	head.CFrame = baseCFrame * CFrame.new(0, 2.8, 0)
	head.Parent = model

	local post = Instance.new("Part")
	post.Name = "Post"
	post.Size = Vector3.new(0.8, 2.4, 0.8)
	post.Color = Color3.fromRGB(110, 78, 48)
	post.Material = Enum.Material.Wood
	post.Anchored = true
	post.CanCollide = false
	post.CFrame = baseCFrame * CFrame.new(0, -2.5, 0)
	post.Parent = model

	local targetMark = Instance.new("Part")
	targetMark.Name = "TargetMark"
	targetMark.Size = Vector3.new(1.4, 1.4, 0.15)
	targetMark.Color = Color3.fromRGB(220, 60, 60)
	targetMark.Material = Enum.Material.Neon
	targetMark.Anchored = true
	targetMark.CanCollide = false
	targetMark.CFrame = baseCFrame * CFrame.new(0, 0.2, -1.02)
	targetMark.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NameTag"
	billboard.Size = UDim2.fromOffset(180, 32)
	billboard.StudsOffset = Vector3.new(0, 2.0, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 240, 200)
	label.TextStrokeTransparency = 0.2
	label.Text = enemyName
	label.Parent = billboard

	model.PrimaryPart = torso
	model.Parent = getOrCreateEnemiesFolder()
	return model
end

local function destroyEnemyModel(session: BattleSession)
	if session.enemyModel then
		session.enemyModel:Destroy()
		session.enemyModel = nil
	end
end

local function copyUnitSnapshot(unit: CombatTypes.UnitSnapshot): CombatTypes.UnitSnapshot
	return {
		id = unit.id,
		name = unit.name,
		isPlayer = unit.isPlayer,
		hp = unit.hp,
		maxHp = unit.maxHp,
		mp = unit.mp,
		maxMp = unit.maxMp,
		sp = unit.sp,
		maxSp = unit.maxSp,
		atk = unit.atk,
		def = unit.def,
		speed = unit.speed,
		isGuarding = unit.isGuarding,
	}
end

local function buildSnapshot(session: BattleSession): CombatTypes.BattleSnapshot
	return {
		battleId = session.battleId,
		phase = session.phase,
		activeUnitId = session.activeUnitId,
		units = {
			copyUnitSnapshot(session.playerUnit),
			copyUnitSnapshot(session.enemyUnit),
		},
		turnOrder = table.clone(session.turnOrder),
		turnNumber = session.turnNumber,
	}
end

local function emitState(session: BattleSession)
	if not remotesRef or session.closed then
		return
	end
	remotesRef.BattleStateChanged:FireClient(session.player, buildSnapshot(session))
end

local function emitFeedback(session: BattleSession, payload: CombatTypes.CombatFeedbackPayload)
	if not remotesRef or session.closed then
		return
	end
	remotesRef.CombatFeedbackEvent:FireClient(session.player, payload)
end

local function isSessionValid(session: BattleSession): boolean
	return not session.closed and sessionsByPlayer[session.player] == session
end

local function cleanupSession(player: Player)
	local session = sessionsByPlayer[player]
	if not session then
		return
	end
	session.closed = true
	destroyEnemyModel(session)
	sessionsByPlayer[player] = nil
end

local function runEnemyTurn(session: BattleSession)
	if not isSessionValid(session) then
		return
	end

	session.phase = "EnemyTurn"
	session.activeUnitId = session.enemyUnit.id
	session.enemyUnit.isGuarding = false
	emitState(session)

	task.delay(CombatConfig.ENEMY_TELEGRAPH_DELAY, function()
		if not isSessionValid(session) or session.phase ~= "EnemyTurn" then
			return
		end

		local dmg = DamageCalculator.computeDamage(session.enemyUnit, session.playerUnit, 1.0)
		session.playerUnit.hp = math.max(0, session.playerUnit.hp - dmg)

		emitFeedback(session, {
			battleId = session.battleId,
			kind = "EnemyHit",
			targetId = session.playerUnit.id,
			damage = dmg,
			spGain = 0,
			message = string.format("%s strikes you for %d dmg!", session.enemyUnit.name, dmg),
		})

		if session.playerUnit.hp <= 0 then
			session.phase = "Defeat"
			emitState(session)
			destroyEnemyModel(session)
			return
		end

		emitState(session)

		task.delay(CombatConfig.ENEMY_ATTACK_RECOVERY, function()
			if not isSessionValid(session) or session.phase ~= "EnemyTurn" then
				return
			end
			session.turnNumber += 1
			session.phase = "PlayerTurn"
			session.activeUnitId = session.playerUnit.id
			session.playerUnit.isGuarding = false
			emitState(session)
		end)
	end)
end

local function handleStartBattle(player: Player, payload: unknown)
	-- Validate player loaded/connected before starting battle
	local okPresence, isConnected = pcall(function()
		return player.Presence == Enum.PlayerPresence.Connected
	end)
	if okPresence and not isConnected then
		return
	end

	local enemyId = CombatConfig.DEFAULT_ENEMY_ID
	if typeof(payload) == "table" then
		local requested = (payload :: { enemyId: unknown }).enemyId
		if typeof(requested) == "string" and UnitTemplates[requested] and requested ~= "Player" then
			enemyId = requested
		end
	end

	local existing = sessionsByPlayer[player]
	if existing and existing.phase ~= "Victory" and existing.phase ~= "Defeat" and existing.phase ~= "Idle" then
		-- Reject starting a second active battle; send current snapshot to resync
		emitState(existing)
		return
	end

	cleanupSession(player)

	local playerTemplate = UnitTemplates.Player
	local enemyTemplate = UnitTemplates[enemyId]
	if not playerTemplate or not enemyTemplate then
		return
	end

	local playerUnit = cloneUnitFromTemplate(playerTemplate, "player_" .. tostring(player.UserId), player.DisplayName, true)
	local enemyUnit = cloneUnitFromTemplate(enemyTemplate, enemyTemplate.id, enemyTemplate.name, false)

	local turnOrder: { string }
	if playerUnit.speed >= enemyUnit.speed then
		turnOrder = { playerUnit.id, enemyUnit.id }
	else
		turnOrder = { enemyUnit.id, playerUnit.id }
	end

	local session: BattleSession = {
		battleId = HttpService:GenerateGUID(false),
		player = player,
		phase = "Intro",
		activeUnitId = playerUnit.id,
		playerUnit = playerUnit,
		enemyUnit = enemyUnit,
		turnOrder = turnOrder,
		turnNumber = 1,
		enemyModel = spawnDummyModel(player, enemyUnit.name),
		closed = false,
	}

	sessionsByPlayer[player] = session
	emitState(session)

	task.delay(CombatConfig.INTRO_DELAY, function()
		if not isSessionValid(session) or session.phase ~= "Intro" then
			return
		end
		if turnOrder[1] == playerUnit.id then
			session.phase = "PlayerTurn"
			session.activeUnitId = playerUnit.id
			emitState(session)
		else
			runEnemyTurn(session)
		end
	end)
end

local function handleBattleAction(player: Player, payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local req = payload :: { battleId: unknown, action: unknown, additionId: unknown, targetId: unknown }
	if typeof(req.battleId) ~= "string" or typeof(req.action) ~= "string" then
		return
	end

	local session = sessionsByPlayer[player]
	if not session or not isSessionValid(session) then
		return
	end
	if session.battleId ~= req.battleId then
		return
	end
	if session.phase ~= "PlayerTurn" or session.activeUnitId ~= session.playerUnit.id then
		return
	end

	local action = req.action :: string
	if action == "Run" then
		emitFeedback(session, {
			battleId = session.battleId,
			kind = "Status",
			targetId = session.playerUnit.id,
			damage = 0,
			spGain = 0,
			message = "You fled from battle.",
		})
		session.phase = "Idle"
		emitState(session)
		cleanupSession(player)
		return
	end

	if action == "Guard" then
		session.playerUnit.isGuarding = true
		emitFeedback(session, {
			battleId = session.battleId,
			kind = "Status",
			targetId = session.playerUnit.id,
			damage = 0,
			spGain = 0,
			message = "You brace for the next attack!",
		})
		runEnemyTurn(session)
		return
	end

	if action ~= "Attack" then
		return
	end

	-- Milestone 1: single basic attack using default Addition base total (timed hits in Milestone 2)
	local additionId = CombatConfig.DEFAULT_ADDITION_ID
	if typeof(req.additionId) == "string" and Additions[req.additionId] then
		additionId = req.additionId
	end
	local addition = Additions[additionId]
	if not addition then
		return
	end

	session.phase = "PlayerAttack"
	emitState(session)

	local totalMult = 0
	local totalSp = 0
	for _, hit in addition.hits do
		totalMult += hit.damageMult
		totalSp += hit.spGain
	end

	-- Milestone 1 executes 1 base swing (reduced to first hit multiplier until M2 QTE lands full combo)
	local baseDamage = DamageCalculator.computeDamage(session.playerUnit, session.enemyUnit, 1.0)
	local spGain = math.floor(totalSp * 0.5)

	session.enemyUnit.hp = math.max(0, session.enemyUnit.hp - baseDamage)
	session.playerUnit.sp = DamageCalculator.clampSp(session.playerUnit.sp, spGain, session.playerUnit.maxSp)

	emitFeedback(session, {
		battleId = session.battleId,
		kind = "Hit",
		targetId = session.enemyUnit.id,
		damage = baseDamage,
		spGain = spGain,
		additionName = addition.displayName,
		points = math.floor(totalMult * 100),
		message = string.format("%s hits %s for %d dmg! (+%d SP)", addition.displayName, session.enemyUnit.name, baseDamage, spGain),
	})

	emitState(session)

	task.delay(CombatConfig.PLAYER_ATTACK_DELAY, function()
		if not isSessionValid(session) or session.phase ~= "PlayerAttack" then
			return
		end
		if session.enemyUnit.hp <= 0 then
			session.phase = "Victory"
			emitFeedback(session, {
				battleId = session.battleId,
				kind = "Status",
				targetId = session.enemyUnit.id,
				damage = 0,
				spGain = 0,
				message = string.format("Victory! Defeated %s.", session.enemyUnit.name),
			})
			emitState(session)
			destroyEnemyModel(session)
			return
		end

		runEnemyTurn(session)
	end)
end

function CombatService.init(remotes: Remotes.RemotesMap)
	remotesRef = remotes

	remotes.RequestStartBattle.OnServerEvent:Connect(handleStartBattle)
	remotes.RequestBattleAction.OnServerEvent:Connect(handleBattleAction)

	-- Reserved for Milestone 2 (timed-hit Addition input validation)
	remotes.SubmitAdditionHit.OnServerEvent:Connect(function(_player: Player, _payload: unknown)
		-- No-op in Milestone 1
	end)

	remotes.GetBattleSnapshot.OnServerInvoke = function(player: Player): CombatTypes.BattleSnapshot?
		local session = sessionsByPlayer[player]
		if not session or session.closed then
			return nil
		end
		return buildSnapshot(session)
	end

	Players.PlayerRemoving:Connect(cleanupSession)
end

return CombatService
