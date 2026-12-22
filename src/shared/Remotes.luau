--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

Remotes.FOLDER_NAME = "Remotes"

Remotes.Names = table.freeze({
	RequestStartBattle = "RequestStartBattle",
	RequestBattleAction = "RequestBattleAction",
	SubmitAdditionHit = "SubmitAdditionHit",
	BattleStateChanged = "BattleStateChanged",
	AdditionStepEvent = "AdditionStepEvent",
	CombatFeedbackEvent = "CombatFeedbackEvent",
	GetBattleSnapshot = "GetBattleSnapshot",
})

export type RemotesMap = {
	folder: Folder,
	RequestStartBattle: RemoteEvent,
	RequestBattleAction: RemoteEvent,
	SubmitAdditionHit: RemoteEvent,
	BattleStateChanged: RemoteEvent,
	AdditionStepEvent: RemoteEvent,
	CombatFeedbackEvent: RemoteEvent,
	GetBattleSnapshot: RemoteFunction,
}

local function ensureRemoteEvent(parent: Folder, name: string): RemoteEvent
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = parent
	return event
end

local function ensureRemoteFunction(parent: Folder, name: string): RemoteFunction
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	local fn = Instance.new("RemoteFunction")
	fn.Name = name
	fn.Parent = parent
	return fn
end

-- Server-only: creates ReplicatedStorage.Remotes and all required remote instances.
function Remotes.initServer(): RemotesMap
	local existing = ReplicatedStorage:FindFirstChild(Remotes.FOLDER_NAME)
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = Remotes.FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	return {
		folder = folder,
		RequestStartBattle = ensureRemoteEvent(folder, Remotes.Names.RequestStartBattle),
		RequestBattleAction = ensureRemoteEvent(folder, Remotes.Names.RequestBattleAction),
		SubmitAdditionHit = ensureRemoteEvent(folder, Remotes.Names.SubmitAdditionHit),
		BattleStateChanged = ensureRemoteEvent(folder, Remotes.Names.BattleStateChanged),
		AdditionStepEvent = ensureRemoteEvent(folder, Remotes.Names.AdditionStepEvent),
		CombatFeedbackEvent = ensureRemoteEvent(folder, Remotes.Names.CombatFeedbackEvent),
		GetBattleSnapshot = ensureRemoteFunction(folder, Remotes.Names.GetBattleSnapshot),
	}
end

-- Client-only: waits for server-created ReplicatedStorage.Remotes.
function Remotes.getClient(): RemotesMap
	local folder = ReplicatedStorage:WaitForChild(Remotes.FOLDER_NAME) :: Folder

	return {
		folder = folder,
		RequestStartBattle = folder:WaitForChild(Remotes.Names.RequestStartBattle) :: RemoteEvent,
		RequestBattleAction = folder:WaitForChild(Remotes.Names.RequestBattleAction) :: RemoteEvent,
		SubmitAdditionHit = folder:WaitForChild(Remotes.Names.SubmitAdditionHit) :: RemoteEvent,
		BattleStateChanged = folder:WaitForChild(Remotes.Names.BattleStateChanged) :: RemoteEvent,
		AdditionStepEvent = folder:WaitForChild(Remotes.Names.AdditionStepEvent) :: RemoteEvent,
		CombatFeedbackEvent = folder:WaitForChild(Remotes.Names.CombatFeedbackEvent) :: RemoteEvent,
		GetBattleSnapshot = folder:WaitForChild(Remotes.Names.GetBattleSnapshot) :: RemoteFunction,
	}
end

return Remotes
