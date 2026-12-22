--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))
local CombatTypes = require(Shared:WaitForChild("CombatTypes"))

export type HUDCallbacks = {
	onStartBattle: () -> (),
	onAction: (action: CombatTypes.ActionType) -> (),
}

type HUDRefs = {
	screenGui: ScreenGui,
	startPanel: Frame,
	startButton: TextButton,
	enemyPanel: Frame,
	enemyNameLabel: TextLabel,
	enemyHpFill: Frame,
	enemyHpText: TextLabel,
	turnBanner: Frame,
	turnLabel: TextLabel,
	bottomBar: Frame,
	playerNameLabel: TextLabel,
	playerHpFill: Frame,
	playerHpText: TextLabel,
	playerMpText: TextLabel,
	spBars: { Frame },
	actionPanel: Frame,
	attackButton: TextButton,
	guardButton: TextButton,
	runButton: TextButton,
	logLabel: TextLabel,
	resultPanel: Frame,
	resultTitle: TextLabel,
	rematchButton: TextButton,
}

local CombatHUD = {}

local refs: HUDRefs? = nil
local currentPromptLabel = "SPACE"

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = parent
end

local function makeButton(name: string, text: string, bgColor: Color3, parent: Instance): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.BackgroundColor3 = bgColor
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 16
	btn.TextColor3 = Color3.fromRGB(250, 245, 232)
	btn.AutoButtonColor = true
	btn.Text = text
	btn.Parent = parent
	addCorner(btn, 8)
	addStroke(btn, Color3.fromRGB(214, 184, 120), 1.5, 0.25)
	return btn
end

local function updateButtonLabels()
	if not refs then
		return
	end
	refs.startButton.Text = string.format("Start 1v1 Battle [%s]", currentPromptLabel)
	refs.attackButton.Text = string.format("ATTACK [%s]", currentPromptLabel)
	refs.rematchButton.Text = string.format("Rematch [%s]", currentPromptLabel)
end

function CombatHUD.init(callbacks: HUDCallbacks)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local existing = playerGui:FindFirstChild("CombatHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CombatHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Idle start panel
	local startPanel = Instance.new("Frame")
	startPanel.Name = "StartPanel"
	startPanel.AnchorPoint = Vector2.new(0.5, 1)
	startPanel.Position = UDim2.new(0.5, 0, 1, -28)
	startPanel.Size = UDim2.fromOffset(320, 96)
	startPanel.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	startPanel.BackgroundTransparency = 0.12
	startPanel.Parent = screenGui
	addCorner(startPanel, 12)
	addStroke(startPanel, Color3.fromRGB(214, 184, 120), 2, 0.15)

	local startTitle = Instance.new("TextLabel")
	startTitle.Size = UDim2.new(1, -24, 0, 26)
	startTitle.Position = UDim2.fromOffset(12, 10)
	startTitle.BackgroundTransparency = 1
	startTitle.Font = Enum.Font.GothamBold
	startTitle.TextSize = 15
	startTitle.TextColor3 = Color3.fromRGB(235, 224, 198)
	startTitle.Text = "RPG BATTLE PROTOTYPE — MILESTONE 1"
	startTitle.Parent = startPanel

	local startButton = makeButton("StartButton", "Start 1v1 Battle [SPACE]", Color3.fromRGB(58, 92, 168), startPanel)
	startButton.Size = UDim2.new(1, -24, 0, 42)
	startButton.Position = UDim2.fromOffset(12, 42)
	startButton.Activated:Connect(callbacks.onStartBattle)

	-- Enemy HP panel (top-center)
	local enemyPanel = Instance.new("Frame")
	enemyPanel.Name = "EnemyPanel"
	enemyPanel.AnchorPoint = Vector2.new(0.5, 0)
	enemyPanel.Position = UDim2.new(0.5, 0, 0, 16)
	enemyPanel.Size = UDim2.fromOffset(360, 62)
	enemyPanel.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	enemyPanel.BackgroundTransparency = 0.12
	enemyPanel.Visible = false
	enemyPanel.Parent = screenGui
	addCorner(enemyPanel, 10)
	addStroke(enemyPanel, Color3.fromRGB(210, 90, 90), 2, 0.2)

	local enemyNameLabel = Instance.new("TextLabel")
	enemyNameLabel.Size = UDim2.new(0.55, 0, 0, 24)
	enemyNameLabel.Position = UDim2.fromOffset(14, 6)
	enemyNameLabel.BackgroundTransparency = 1
	enemyNameLabel.Font = Enum.Font.GothamBold
	enemyNameLabel.TextSize = 16
	enemyNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	enemyNameLabel.TextColor3 = Color3.fromRGB(255, 232, 220)
	enemyNameLabel.Text = "Training Dummy"
	enemyNameLabel.Parent = enemyPanel

	local enemyHpText = Instance.new("TextLabel")
	enemyHpText.Size = UDim2.new(0.4, 0, 0, 24)
	enemyHpText.Position = UDim2.new(0.56, 0, 0, 6)
	enemyHpText.BackgroundTransparency = 1
	enemyHpText.Font = Enum.Font.GothamMedium
	enemyHpText.TextSize = 14
	enemyHpText.TextXAlignment = Enum.TextXAlignment.Right
	enemyHpText.TextColor3 = Color3.fromRGB(255, 220, 210)
	enemyHpText.Text = "100 / 100"
	enemyHpText.Parent = enemyPanel

	local enemyHpBg = Instance.new("Frame")
	enemyHpBg.Size = UDim2.new(1, -28, 0, 18)
	enemyHpBg.Position = UDim2.fromOffset(14, 34)
	enemyHpBg.BackgroundColor3 = Color3.fromRGB(48, 22, 26)
	enemyHpBg.BorderSizePixel = 0
	enemyHpBg.Parent = enemyPanel
	addCorner(enemyHpBg, 5)

	local enemyHpFill = Instance.new("Frame")
	enemyHpFill.Name = "Fill"
	enemyHpFill.Size = UDim2.fromScale(1, 1)
	enemyHpFill.BackgroundColor3 = Color3.fromRGB(220, 68, 68)
	enemyHpFill.BorderSizePixel = 0
	enemyHpFill.Parent = enemyHpBg
	addCorner(enemyHpFill, 5)

	-- Turn banner
	local turnBanner = Instance.new("Frame")
	turnBanner.Name = "TurnBanner"
	turnBanner.AnchorPoint = Vector2.new(0.5, 0)
	turnBanner.Position = UDim2.new(0.5, 0, 0, 86)
	turnBanner.Size = UDim2.fromOffset(250, 32)
	turnBanner.BackgroundColor3 = Color3.fromRGB(24, 32, 54)
	turnBanner.BackgroundTransparency = 0.2
	turnBanner.Visible = false
	turnBanner.Parent = screenGui
	addCorner(turnBanner, 8)
	addStroke(turnBanner, Color3.fromRGB(160, 190, 255), 1, 0.35)

	local turnLabel = Instance.new("TextLabel")
	turnLabel.Size = UDim2.fromScale(1, 1)
	turnLabel.BackgroundTransparency = 1
	turnLabel.Font = Enum.Font.GothamBold
	turnLabel.TextSize = 14
	turnLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
	turnLabel.Text = "YOUR TURN"
	turnLabel.Parent = turnBanner

	-- Slim combat log line
	local logLabel = Instance.new("TextLabel")
	logLabel.Name = "CombatLog"
	logLabel.AnchorPoint = Vector2.new(0.5, 1)
	logLabel.Position = UDim2.new(0.5, 0, 1, -124)
	logLabel.Size = UDim2.fromOffset(520, 28)
	logLabel.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	logLabel.BackgroundTransparency = 0.3
	logLabel.Font = Enum.Font.GothamMedium
	logLabel.TextSize = 15
	logLabel.TextColor3 = Color3.fromRGB(255, 232, 150)
	logLabel.Text = ""
	logLabel.Visible = false
	logLabel.Parent = screenGui
	addCorner(logLabel, 6)

	-- Bottom party status bar (LoD-inspired)
	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "BottomBar"
	bottomBar.AnchorPoint = Vector2.new(0, 1)
	bottomBar.Position = UDim2.new(0.5, -310, 1, -18)
	bottomBar.Size = UDim2.fromOffset(360, 96)
	bottomBar.BackgroundColor3 = Color3.fromRGB(16, 22, 38)
	bottomBar.BackgroundTransparency = 0.08
	bottomBar.Visible = false
	bottomBar.Parent = screenGui
	addCorner(bottomBar, 10)
	addStroke(bottomBar, Color3.fromRGB(214, 184, 120), 2, 0.2)

	local playerNameLabel = Instance.new("TextLabel")
	playerNameLabel.Size = UDim2.new(0.5, 0, 0, 22)
	playerNameLabel.Position = UDim2.fromOffset(14, 8)
	playerNameLabel.BackgroundTransparency = 1
	playerNameLabel.Font = Enum.Font.GothamBold
	playerNameLabel.TextSize = 16
	playerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	playerNameLabel.TextColor3 = Color3.fromRGB(255, 248, 226)
	playerNameLabel.Text = "Hero"
	playerNameLabel.Parent = bottomBar

	local playerMpText = Instance.new("TextLabel")
	playerMpText.Size = UDim2.new(0.45, 0, 0, 22)
	playerMpText.Position = UDim2.new(0.52, 0, 0, 8)
	playerMpText.BackgroundTransparency = 1
	playerMpText.Font = Enum.Font.GothamMedium
	playerMpText.TextSize = 14
	playerMpText.TextXAlignment = Enum.TextXAlignment.Right
	playerMpText.TextColor3 = Color3.fromRGB(130, 200, 255)
	playerMpText.Text = "MP 40/40"
	playerMpText.Parent = bottomBar

	local playerHpBg = Instance.new("Frame")
	playerHpBg.Size = UDim2.new(1, -28, 0, 20)
	playerHpBg.Position = UDim2.fromOffset(14, 34)
	playerHpBg.BackgroundColor3 = Color3.fromRGB(26, 46, 34)
	playerHpBg.BorderSizePixel = 0
	playerHpBg.Parent = bottomBar
	addCorner(playerHpBg, 5)

	local playerHpFill = Instance.new("Frame")
	playerHpFill.Size = UDim2.fromScale(1, 1)
	playerHpFill.BackgroundColor3 = Color3.fromRGB(72, 198, 112)
	playerHpFill.BorderSizePixel = 0
	playerHpFill.Parent = playerHpBg
	addCorner(playerHpFill, 5)

	local playerHpText = Instance.new("TextLabel")
	playerHpText.Size = UDim2.fromScale(1, 1)
	playerHpText.BackgroundTransparency = 1
	playerHpText.Font = Enum.Font.GothamBold
	playerHpText.TextSize = 13
	playerHpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	playerHpText.TextStrokeTransparency = 0.4
	playerHpText.Text = "HP 120 / 120"
	playerHpText.Parent = playerHpBg

	local spLabel = Instance.new("TextLabel")
	spLabel.Size = UDim2.fromOffset(28, 18)
	spLabel.Position = UDim2.fromOffset(14, 64)
	spLabel.BackgroundTransparency = 1
	spLabel.Font = Enum.Font.GothamBold
	spLabel.TextSize = 13
	spLabel.TextXAlignment = Enum.TextXAlignment.Left
	spLabel.TextColor3 = Color3.fromRGB(255, 224, 128)
	spLabel.Text = "SP"
	spLabel.Parent = bottomBar

	local spBars: { Frame } = {}
	local numSpBars = math.floor(CombatConfig.MAX_SP / CombatConfig.SP_BAR_SIZE)
	for i = 1, numSpBars do
		local barBg = Instance.new("Frame")
		barBg.Name = "SPBarBg_" .. tostring(i)
		barBg.Size = UDim2.fromOffset(54, 14)
		barBg.Position = UDim2.fromOffset(44 + (i - 1) * 60, 66)
		barBg.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
		barBg.BorderSizePixel = 0
		barBg.Parent = bottomBar
		addCorner(barBg, 4)

		local barFill = Instance.new("Frame")
		barFill.Name = "Fill"
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = Color3.fromRGB(255, 198, 64)
		barFill.BorderSizePixel = 0
		barFill.Parent = barBg
		addCorner(barFill, 4)

		table.insert(spBars, barFill)
	end

	-- Action buttons panel (bottom-right)
	local actionPanel = Instance.new("Frame")
	actionPanel.Name = "ActionPanel"
	actionPanel.AnchorPoint = Vector2.new(0, 1)
	actionPanel.Position = UDim2.new(0.5, 66, 1, -18)
	actionPanel.Size = UDim2.fromOffset(244, 96)
	actionPanel.BackgroundColor3 = Color3.fromRGB(16, 22, 38)
	actionPanel.BackgroundTransparency = 0.08
	actionPanel.Visible = false
	actionPanel.Parent = screenGui
	addCorner(actionPanel, 10)
	addStroke(actionPanel, Color3.fromRGB(214, 184, 120), 2, 0.2)

	local attackButton = makeButton("AttackButton", "ATTACK [SPACE]", Color3.fromRGB(186, 72, 48), actionPanel)
	attackButton.Size = UDim2.new(1, -20, 0, 40)
	attackButton.Position = UDim2.fromOffset(10, 10)
	attackButton.Activated:Connect(function()
		callbacks.onAction("Attack")
	end)

	local guardButton = makeButton("GuardButton", "GUARD", Color3.fromRGB(56, 98, 152), actionPanel)
	guardButton.Size = UDim2.fromOffset(108, 30)
	guardButton.Position = UDim2.fromOffset(10, 56)
	guardButton.TextSize = 14
	guardButton.Activated:Connect(function()
		callbacks.onAction("Guard")
	end)

	local runButton = makeButton("RunButton", "RUN", Color3.fromRGB(78, 78, 92), actionPanel)
	runButton.Size = UDim2.fromOffset(108, 30)
	runButton.Position = UDim2.fromOffset(126, 56)
	runButton.TextSize = 14
	runButton.Activated:Connect(function()
		callbacks.onAction("Run")
	end)

	-- Result panel (Victory / Defeat)
	local resultPanel = Instance.new("Frame")
	resultPanel.Name = "ResultPanel"
	resultPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	resultPanel.Position = UDim2.fromScale(0.5, 0.45)
	resultPanel.Size = UDim2.fromOffset(300, 126)
	resultPanel.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
	resultPanel.BackgroundTransparency = 0.08
	resultPanel.Visible = false
	resultPanel.Parent = screenGui
	addCorner(resultPanel, 12)
	addStroke(resultPanel, Color3.fromRGB(240, 204, 112), 2.5, 0.1)

	local resultTitle = Instance.new("TextLabel")
	resultTitle.Size = UDim2.new(1, -24, 0, 44)
	resultTitle.Position = UDim2.fromOffset(12, 14)
	resultTitle.BackgroundTransparency = 1
	resultTitle.Font = Enum.Font.GothamBlack
	resultTitle.TextSize = 26
	resultTitle.TextColor3 = Color3.fromRGB(255, 224, 108)
	resultTitle.Text = "VICTORY!"
	resultTitle.Parent = resultPanel

	local rematchButton = makeButton("RematchButton", "Rematch [SPACE]", Color3.fromRGB(58, 122, 92), resultPanel)
	rematchButton.Size = UDim2.new(1, -40, 0, 42)
	rematchButton.Position = UDim2.fromOffset(20, 68)
	rematchButton.Activated:Connect(callbacks.onStartBattle)

	refs = {
		screenGui = screenGui,
		startPanel = startPanel,
		startButton = startButton,
		enemyPanel = enemyPanel,
		enemyNameLabel = enemyNameLabel,
		enemyHpFill = enemyHpFill,
		enemyHpText = enemyHpText,
		turnBanner = turnBanner,
		turnLabel = turnLabel,
		bottomBar = bottomBar,
		playerNameLabel = playerNameLabel,
		playerHpFill = playerHpFill,
		playerHpText = playerHpText,
		playerMpText = playerMpText,
		spBars = spBars,
		actionPanel = actionPanel,
		attackButton = attackButton,
		guardButton = guardButton,
		runButton = runButton,
		logLabel = logLabel,
		resultPanel = resultPanel,
		resultTitle = resultTitle,
		rematchButton = rematchButton,
	}

	updateButtonLabels()
end

function CombatHUD.setPromptLabel(label: string)
	currentPromptLabel = label
	updateButtonLabels()
end

function CombatHUD.showLog(message: string)
	if not refs then
		return
	end
	refs.logLabel.Text = message
	refs.logLabel.Visible = message ~= ""
end

local function setActionEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.AutoButtonColor = enabled
	button.BackgroundTransparency = if enabled then 0 else 0.45
end

function CombatHUD.render(snapshot: CombatTypes.BattleSnapshot?)
	if not refs then
		return
	end

	if not snapshot or snapshot.phase == "Idle" then
		refs.startPanel.Visible = true
		refs.enemyPanel.Visible = false
		refs.turnBanner.Visible = false
		refs.bottomBar.Visible = false
		refs.actionPanel.Visible = false
		refs.resultPanel.Visible = false
		refs.logLabel.Visible = false
		return
	end

	refs.startPanel.Visible = false
	refs.enemyPanel.Visible = true
	refs.turnBanner.Visible = true
	refs.bottomBar.Visible = true
	refs.actionPanel.Visible = true
	if snapshot.phase == "Intro" then
		refs.logLabel.Text = ""
		refs.logLabel.Visible = false
	end

	local playerUnit: CombatTypes.UnitSnapshot? = nil
	local enemyUnit: CombatTypes.UnitSnapshot? = nil
	for _, unit in snapshot.units do
		if unit.isPlayer then
			playerUnit = unit
		else
			enemyUnit = unit
		end
	end

	if playerUnit then
		refs.playerNameLabel.Text = playerUnit.name
		local hpRatio = math.clamp(playerUnit.hp / math.max(1, playerUnit.maxHp), 0, 1)
		refs.playerHpFill.Size = UDim2.fromScale(hpRatio, 1)
		refs.playerHpText.Text = string.format("HP %d / %d", playerUnit.hp, playerUnit.maxHp)
		refs.playerMpText.Text = string.format("MP %d/%d", playerUnit.mp, playerUnit.maxMp)

		for i, fill in refs.spBars do
			local barStart = (i - 1) * CombatConfig.SP_BAR_SIZE
			local barRatio = math.clamp((playerUnit.sp - barStart) / CombatConfig.SP_BAR_SIZE, 0, 1)
			fill.Size = UDim2.fromScale(barRatio, 1)
		end
	end

	if enemyUnit then
		refs.enemyNameLabel.Text = enemyUnit.name
		local hpRatio = math.clamp(enemyUnit.hp / math.max(1, enemyUnit.maxHp), 0, 1)
		refs.enemyHpFill.Size = UDim2.fromScale(hpRatio, 1)
		refs.enemyHpText.Text = string.format("%d / %d", enemyUnit.hp, enemyUnit.maxHp)
	end

	local isPlayerTurn = snapshot.phase == "PlayerTurn"
	setActionEnabled(refs.attackButton, isPlayerTurn)
	setActionEnabled(refs.guardButton, isPlayerTurn)
	setActionEnabled(refs.runButton, isPlayerTurn)

	if snapshot.phase == "Intro" then
		refs.turnLabel.Text = "BATTLE START!"
		refs.resultPanel.Visible = false
	elseif snapshot.phase == "PlayerTurn" then
		refs.turnLabel.Text = string.format("TURN %d — YOUR TURN", snapshot.turnNumber)
		refs.resultPanel.Visible = false
	elseif snapshot.phase == "PlayerAttack" then
		refs.turnLabel.Text = "ATTACKING..."
		refs.resultPanel.Visible = false
	elseif snapshot.phase == "EnemyTurn" then
		refs.turnLabel.Text = string.format("%s'S TURN", string.upper(if enemyUnit then enemyUnit.name else "ENEMY"))
		refs.resultPanel.Visible = false
	elseif snapshot.phase == "Victory" then
		refs.turnLabel.Text = "BATTLE OVER"
		refs.resultTitle.Text = "VICTORY!"
		refs.resultTitle.TextColor3 = Color3.fromRGB(255, 224, 108)
		refs.resultPanel.Visible = true
	elseif snapshot.phase == "Defeat" then
		refs.turnLabel.Text = "BATTLE OVER"
		refs.resultTitle.Text = "DEFEAT"
		refs.resultTitle.TextColor3 = Color3.fromRGB(240, 96, 96)
		refs.resultPanel.Visible = true
	end
end

return CombatHUD
