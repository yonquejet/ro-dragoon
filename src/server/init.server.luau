--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local CombatService = require(script.CombatService)

local remotes = Remotes.initServer()
CombatService.init(remotes)

print("[Server] CombatService initialized (Milestone 1)")
