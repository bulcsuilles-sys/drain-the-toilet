--!strict
-- All RemoteEvents in one place. The server creates them; clients wait for them.
-- Use: local Remotes = require(ReplicatedStorage.Shared.Remotes)
--      Remotes.Get("Plunge"):FireServer()

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

-- Client -> server
--   Plunge()                     "I plunged" (server checks everything)
--   SetGrip(grip: CFrame)        how this client holds its plunger
--   ClimbOut()                   teleport me back up to the seat
-- Server -> client
--   PlungeFx(player, position)   someone else plunged here
--   Reward(amount, reason, pos)  you earned coins
--   Milestone(progress, bonus)   a clog chunk broke loose
--   Drained(bonus, refillIn)     the toilet is fully drained
local NAMES = { "Plunge", "SetGrip", "ClimbOut", "PlungeFx", "Reward", "Milestone", "Drained" }

local FOLDER_NAME = "Remotes"

local function getFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		return folder :: Folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Remotes.Get(name: string): RemoteEvent
	assert(table.find(NAMES, name), `Unknown remote "{name}"`)
	local folder = getFolder()
	if RunService:IsServer() then
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		return remote :: RemoteEvent
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

-- Server only: create every remote up front so clients never wait forever.
function Remotes.CreateAll()
	for _, name in NAMES do
		Remotes.Get(name)
	end
end

-- The lobby's shared state, replicated through attributes on this folder:
--   Work, WorkRequired, Round, Phase ("Draining" | "Drained" | "Refilling")
function Remotes.GetStateFolder(): Folder
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild("LobbyState")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "LobbyState"
			folder.Parent = ReplicatedStorage
		end
		return folder :: Folder
	end
	return ReplicatedStorage:WaitForChild("LobbyState") :: Folder
end

return Remotes
