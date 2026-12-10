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
--   StageCleared(stage, bonus, gatePos, nextName?)
--                                a stage is drained; its gate is about to burst
--   Drained(bonus)               the last stage is drained: the toilet is empty
--   TreasureFound(id, coins)     you picked up a lost treasure
--   FinalReward(coins, plunger)  you claimed the Royal Plunger at the bottom
--   Profile(profile)             your saved data changed (client may fire it
--                                to ask for a fresh copy)
--   Find(id, bagFull)            you dredged something up while plunging
--   Notify(kind, title, text)    achievement / quest / daily popups
--   SuperPlungeFx(player, pos)   someone used a Super Plunge here
--   LobbyInfo(info)              who's in the lobby, contributions, owner
--   Offer(key)                   show a one-time shop offer (Starter Pack)
local NAMES = {
	"Plunge", "SetGrip", "ClimbOut", "PlungeFx", "Reward", "Milestone", "StageCleared", "Drained", "TreasureFound", "FinalReward",
	"Profile", "Find", "Notify", "SuperPlungeFx", "LobbyInfo", "Offer", "Hub",
}
-- RemoteFunctions (client asks, server answers):
--   Action(name, ...) -> (ok, message)   buy, equip, claim, use...
--   Party(name, ...) -> (ok, message)    lobby menu: play, invite, join...
local FUNCTION_NAMES = { "Action", "Party", "HubAction" }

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

function Remotes.GetFunction(name: string): RemoteFunction
	assert(table.find(FUNCTION_NAMES, name), `Unknown remote function "{name}"`)
	local folder = getFolder()
	if RunService:IsServer() then
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = folder
		end
		return remote :: RemoteFunction
	end
	return folder:WaitForChild(name) :: RemoteFunction
end

-- Server only: create every remote up front so clients never wait forever.
function Remotes.CreateAll()
	for _, name in NAMES do
		Remotes.Get(name)
	end
	for _, name in FUNCTION_NAMES do
		Remotes.GetFunction(name)
	end
end

-- The lobby's shared state, replicated through attributes on this folder:
--   Stage        which stage is draining (index into Config.Stages)
--   Work, WorkRequired   progress through that stage
--   Round        how many times the whole thing has been drained
--   Phase        "Draining" | "Cleared" (gate about to open) |
--                "Drained" (last stage done) | "Refilling"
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
