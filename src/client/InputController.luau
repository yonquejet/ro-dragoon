--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))

type ConfirmCallback = () -> ()
type PromptCallback = (label: string) -> ()

local InputController = {}

local inputContext: InputContext? = nil
local confirmAction: InputAction? = nil
local confirmCallback: ConfirmCallback? = nil
local promptCallback: PromptCallback? = nil
local isInitialized = false

local function getPromptLabel(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.KeyboardAndMouse then
		local keyText = UserInputService:GetStringForKeyCode(CombatConfig.CONFIRM_KEY)
		-- Space returns " " (whitespace) from GetStringForKeyCode, so fall back to KeyCode.Name.
		if not keyText:match("%S") then
			keyText = CombatConfig.CONFIRM_KEY.Name
		end
		return string.upper(keyText)
	elseif preferred == Enum.PreferredInput.Gamepad then
		return "A"
	elseif preferred == Enum.PreferredInput.Touch then
		return "TAP"
	else
		return string.upper(CombatConfig.CONFIRM_KEY.Name)
	end
end

local function notifyPromptChanged()
	if promptCallback then
		promptCallback(getPromptLabel())
	end
end

function InputController.init(onConfirm: ConfirmCallback, onPromptChanged: PromptCallback?)
	confirmCallback = onConfirm
	promptCallback = onPromptChanged

	if isInitialized then
		notifyPromptChanged()
		return
	end
	isInitialized = true

	-- Create InputContext hierarchy using the Input Action System.
	-- Placed in ReplicatedStorage.Inputs per Roblox best practices so it's
	-- ready for future Gamepad/Touch InputBindings without rewriting handlers.
	local inputsFolder = ReplicatedStorage:FindFirstChild("Inputs")
	if not inputsFolder then
		inputsFolder = Instance.new("Folder")
		inputsFolder.Name = "Inputs"
		inputsFolder.Parent = ReplicatedStorage
	end

	local context = Instance.new("InputContext")
	context.Name = CombatConfig.INPUT_CONTEXT_NAME
	context.Priority = CombatConfig.INPUT_CONTEXT_PRIORITY
	context.Sink = true
	context.Enabled = true
	context.Parent = inputsFolder
	inputContext = context

	local action = Instance.new("InputAction")
	action.Name = CombatConfig.INPUT_ACTION_CONFIRM
	action.Type = Enum.InputActionType.Bool
	action.Parent = context
	confirmAction = action

	local keyboardBinding = Instance.new("InputBinding")
	keyboardBinding.Name = "KeyboardBinding"
	keyboardBinding.KeyCode = CombatConfig.CONFIRM_KEY
	keyboardBinding.Parent = action

	action.Pressed:Connect(function()
		if confirmCallback then
			confirmCallback()
		end
	end)

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(notifyPromptChanged)
	notifyPromptChanged()
end

-- Controls whether Spacebar is sunk by CombatContext (enable during battle,
-- disable outside battle when exploration movement/jumping should be free).
function InputController.setCombatSinkEnabled(sinkEnabled: boolean)
	if inputContext then
		inputContext.Sink = sinkEnabled
	end
end

function InputController.getPromptLabel(): string
	return getPromptLabel()
end

-- Helper reserved for Milestone 2 when adding a mobile Touch UIButton binding.
function InputController.bindTouchButton(uiButton: GuiButton)
	if not confirmAction then
		return
	end
	local existing = confirmAction:FindFirstChild("TouchBinding")
	if existing and existing:IsA("InputBinding") then
		existing.UIButton = uiButton
		return
	end
	local touchBinding = Instance.new("InputBinding")
	touchBinding.Name = "TouchBinding"
	touchBinding.UIButton = uiButton
	touchBinding.Parent = confirmAction
end

return InputController
