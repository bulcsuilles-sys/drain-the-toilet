--!strict
-- Lobbies: every player has their own giant toilet on a private (reserved)
-- server, for 1-4 players, with its own saved progress.
--
-- How a server knows what it is:
--   Hub     a normal public server. Nobody stays here: each player is sent
--           to their own toilet after a few seconds, or to a friend's if
--           they came from an invite or followed a friend.
--   Lobby   a reserved server for one owner. Loads and saves that owner's
--           lobby progress (stage, water, round) and shows their lobby
--           customisation. Friends can join until it holds 4 players.
--   Studio  testing in Studio (teleports don't work there): a solo lobby
--           owned by the first player.
--
-- Saved in the "Lobbies_v1" DataStore:
--   l_<ownerId>   { AccessCode, ServerId, Stage, Work, Round, Drained, Style }
--   s_<serverId>  ownerId (which owner a reserved server belongs to)
-- Where people are right now is kept for a few minutes in MemoryStore
-- ("Presence": userId -> lobby owner), so friends can find each other.

local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local PartyService = {}

export type Mode = "Hub" | "Lobby" | "Studio"

local mode: Mode = "Hub"
local ownerId = 0
local ownerName = ""
local lobbyStore: DataStore? = nil
local presence: MemoryStoreSortedMap? = nil
local lobbyLoaded = false
local savedStyle: { [string]: string } = {}
local ownerListeners: { (ownerId: number) -> () } = {}
local teleporting: { [Player]: boolean } = {}

local function log(...)
	if Config.Debug.Verbose then
		print("[Party]", ...)
	end
end

local function notify(player: Player, title: string, text: string)
	Remotes.Get("Notify"):FireClient(player, "Lobby", title, text)
end

---------------------------------------------------------------------------
-- Storage helpers (all wrapped in pcall: DataStores can fail)
---------------------------------------------------------------------------

local function storeGet(key: string): any
	if not lobbyStore then
		return nil
	end
	local s = lobbyStore :: DataStore
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return s:GetAsync(key)
		end)
		if ok then
			return result
		end
		warn(`[Party] Read {key} failed: {result}`)
		task.wait(attempt)
	end
	return nil
end

local function storeUpdate(key: string, transform: (old: any) -> any): boolean
	if not lobbyStore then
		return false
	end
	local s = lobbyStore :: DataStore
	local ok, err = pcall(function()
		s:UpdateAsync(key, transform)
	end)
	if not ok then
		warn(`[Party] Write {key} failed: {err}`)
	end
	return ok
end

-- The reserved server code for an owner's lobby, made the first time.
local function accessCodeFor(owner: number): string?
	local record = storeGet("l_" .. owner)
	if type(record) == "table" and type(record.AccessCode) == "string" then
		return record.AccessCode
	end
	local ok, code, serverId = pcall(function()
		return TeleportService:ReserveServer(game.PlaceId)
	end)
	if not ok or type(code) ~= "string" then
		warn(`[Party] ReserveServer failed: {code}`)
		return nil
	end
	local final = code
	storeUpdate("l_" .. owner, function(old: any)
		old = if type(old) == "table" then old else {}
		if type(old.AccessCode) == "string" then
			final = old.AccessCode -- someone beat us to it; use theirs
			return nil
		end
		old.AccessCode = code
		old.ServerId = serverId
		return old
	end)
	if final == code then
		storeUpdate("s_" .. tostring(serverId), function()
			return owner
		end)
	end
	return final
end

local function setPresence(player: Player, owner: number)
	if not presence then
		return
	end
	local map = presence :: MemoryStoreSortedMap
	task.spawn(pcall, function()
		map:SetAsync(tostring(player.UserId), owner, 300)
	end)
end

local function getPresence(userId: number): number?
	if not presence then
		return nil
	end
	local map = presence :: MemoryStoreSortedMap
	local ok, value = pcall(function()
		return map:GetAsync(tostring(userId))
	end)
	if ok and type(value) == "number" then
		return value
	end
	return nil
end

---------------------------------------------------------------------------
-- Teleports
---------------------------------------------------------------------------

-- Send a player to an owner's lobby. Returns (ok, message).
function PartyService.SendTo(player: Player, owner: number): (boolean, string?)
	if mode == "Studio" then
		return false, "Teleports don't work in Studio"
	end
	if mode == "Lobby" and owner == ownerId then
		return false, "You're already here"
	end
	if teleporting[player] then
		return false, "Already on the way"
	end
	teleporting[player] = true
	local code = accessCodeFor(owner)
	if not code then
		teleporting[player] = nil
		return false, "Couldn't open that toilet. Try again in a moment."
	end
	-- Save first so their coins are there when they arrive.
	PlayerDataService.SaveNow(player)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = code
	options:SetTeleportData({ Owner = owner })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		teleporting[player] = nil
		warn(`[Party] Teleport failed for {player.Name}: {err}`)
		return false, "Teleport failed. Try again in a moment."
	end
	log("Sending", player.Name, "to lobby of", owner)
	return true, nil
end

-- Send a group from a hub portal to the leader's toilet, together.
function PartyService.SendGroup(players: { Player }, owner: number): (boolean, string?)
	if mode ~= "Hub" then
		return false, "Teleports only start from the hub"
	end
	local going = {}
	for _, p in players do
		if p.Parent and not teleporting[p] then
			teleporting[p] = true
			table.insert(going, p)
		end
	end
	if #going == 0 then
		return false, "Nobody to send"
	end
	local function undo()
		for _, p in going do
			teleporting[p] = nil
		end
	end
	local code = accessCodeFor(owner)
	if not code then
		undo()
		return false, "Couldn't open that toilet. Try again in a moment."
	end
	for _, p in going do
		PlayerDataService.SaveNow(p)
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = code
	options:SetTeleportData({ Owner = owner })
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, going, options)
	end)
	if not ok then
		undo()
		warn(`[Party] Group teleport failed: {err}`)
		return false, "Teleport failed. Try again in a moment."
	end
	log("Sending a group of", #going, "to lobby of", owner)
	return true, nil
end

TeleportService.TeleportInitFailed:Connect(function(player, result, message)
	teleporting[player] = nil
	warn(`[Party] Teleport of {player.Name} failed: {result} {message}`)
	notify(player, "Teleport failed", "Roblox couldn't move you. Use the lobby menu to try again.")
	Remotes.Get("LobbyInfo"):FireClient(player, { Mode = mode, Failed = true })
end)

---------------------------------------------------------------------------
-- Lobby progress
---------------------------------------------------------------------------

local function saveLobby()
	if mode == "Hub" or not lobbyLoaded or ownerId == 0 then
		return
	end
	local snapshot = LobbyService.Serialize()
	local style = table.clone(savedStyle)
	storeUpdate("l_" .. ownerId, function(old: any)
		old = if type(old) == "table" then old else {}
		for k, v in snapshot do
			old[k] = v
		end
		old.Style = style
		return old
	end)
	log("Saved lobby of", ownerId, "stage", snapshot.Stage)
end

local function loadLobby(owner: number)
	ownerId = owner
	local state = Remotes.GetStateFolder()
	state:SetAttribute("Owner", owner)
	task.spawn(function()
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(owner)
		end)
		ownerName = if ok and type(name) == "string" then name else "?"
		state:SetAttribute("OwnerName", ownerName)
	end)
	local record = storeGet("l_" .. owner)
	if type(record) == "table" then
		LobbyService.Load(record)
		if type(record.Style) == "table" then
			savedStyle = record.Style
		end
		log("Loaded lobby of", owner, "stage", record.Stage)
	end
	-- Arriving at a toilet that was already fully drained starts a new game.
	if LobbyService.GetPhase() == "Drained" then
		LobbyService.FlushAgain()
	end
	lobbyLoaded = true
	for _, callback in ownerListeners do
		task.spawn(callback, owner)
	end
end

-- Which owner a reserved server belongs to.
local function findOwner(player: Player): number?
	local joinData = player:GetJoinData()
	local teleportData = joinData and joinData.TeleportData
	if type(teleportData) == "table" and type(teleportData.Owner) == "number" then
		return teleportData.Owner
	end
	local owner = storeGet("s_" .. game.PrivateServerId)
	if type(owner) == "number" then
		return owner
	end
	return nil
end

---------------------------------------------------------------------------
-- Info for the lobby panel
---------------------------------------------------------------------------

local function broadcastInfo()
	local list = {}
	for _, p in Players:GetPlayers() do
		table.insert(list, { UserId = p.UserId, Name = p.DisplayName, Contribution = LobbyService.GetContribution(p) })
	end
	table.sort(list, function(a, b)
		return a.Contribution > b.Contribution
	end)
	Remotes.Get("LobbyInfo"):FireAllClients({
		Mode = mode,
		Owner = ownerId,
		OwnerName = ownerName,
		Players = list,
		Max = Config.Lobby.MaxPlayers,
		HubDelay = Config.Lobby.HubDelay,
	})
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------

function PartyService.GetMode(): Mode
	return mode
end

function PartyService.GetOwnerId(): number
	return ownerId
end

-- Called once the owner is known (and their saved lobby loaded).
function PartyService.OnOwner(callback: (ownerId: number) -> ())
	table.insert(ownerListeners, callback)
	if ownerId ~= 0 and lobbyLoaded then
		task.spawn(callback, ownerId)
	end
end

-- The lobby customisation to show (kept in the lobby save so it shows
-- even when the owner is away).
function PartyService.GetSavedStyle(): { [string]: string }
	return savedStyle
end
function PartyService.SetSavedStyle(style: { [string]: string })
	savedStyle = style
end

-- Where a hub player should go: a friend who invited them, a friend they
-- followed, or their own toilet.
local function destinationFor(player: Player): number
	local joinData = player:GetJoinData()
	local launch = joinData and joinData.LaunchData
	if type(launch) == "string" then
		local invitedBy = tonumber(string.match(launch, "o=(%d+)"))
		if invitedBy then
			return invitedBy
		end
	end
	if player.FollowUserId ~= 0 then
		local owner = getPresence(player.FollowUserId)
		if owner then
			return owner
		end
	end
	return player.UserId
end

local function onPlayerAdded(player: Player)
	if mode == "Hub" then
		-- Players stay in the hub and pick a portal. Only someone who came
		-- from an invite or followed a friend is sent on straight away.
		local destination = destinationFor(player)
		if destination ~= player.UserId then
			task.delay(Config.Lobby.HubDelay, function()
				if player.Parent and not teleporting[player] then
					PartyService.SendTo(player, destination)
				end
			end)
		end
	else
		if ownerId == 0 then
			local owner = if mode == "Studio" then player.UserId else findOwner(player)
			if not owner then
				warn("[Party] Couldn't tell whose lobby this is; using the first player's")
				owner = player.UserId
			end
			loadLobby(owner :: number)
		end
		-- Over the limit (shouldn't happen with Max Players = 4): send home.
		if #Players:GetPlayers() > Config.Lobby.MaxPlayers and player.UserId ~= ownerId then
			notify(player, "Lobby full", "That toilet already has 4 plungers. Taking you to yours.")
			task.delay(2, function()
				PartyService.SendTo(player, player.UserId)
			end)
		end
		setPresence(player, ownerId)
	end
	broadcastInfo()
end

-- What this server is (see the top of this file). Safe to call early.
function PartyService.DetectMode(): Mode
	if RunService:IsStudio() then
		-- Studio: hub and toilet together, unless the workspace attribute
		-- DevHubOnly is set (to test a live hub server; teleports fail).
		mode = if workspace:GetAttribute("DevHubOnly") == true then "Hub" else "Studio"
	elseif game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
		mode = "Lobby"
	else
		mode = "Hub"
	end
	Remotes.GetStateFolder():SetAttribute("Mode", mode)
	return mode
end

function PartyService.Init()
	PartyService.DetectMode()
	log("Server mode:", mode)

	local okStore, result = pcall(function()
		local name = Config.Save.LobbyStoreName .. (if RunService:IsStudio() then "_Studio" else "")
		return DataStoreService:GetDataStore(name)
	end)
	if okStore then
		lobbyStore = result
	else
		warn("[Party] No DataStore access, lobby progress won't be saved:", result)
	end
	local okMap, map = pcall(function()
		return MemoryStoreService:GetSortedMap("Presence")
	end)
	if okMap then
		presence = map
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		teleporting[player] = nil
		if #Players:GetPlayers() <= 1 then
			saveLobby() -- last one out
		end
		task.defer(broadcastInfo)
	end)

	-- Autosave, presence and the contribution list.
	task.spawn(function()
		local sinceSave = 0
		while true do
			task.wait(5)
			broadcastInfo()
			sinceSave += 5
			if sinceSave >= Config.Lobby.SaveInterval then
				sinceSave = 0
				saveLobby()
				if mode == "Lobby" then
					for _, p in Players:GetPlayers() do
						setPresence(p, ownerId)
					end
				end
			end
		end
	end)
	-- Big moments are saved straight away.
	LobbyService.OnStageCleared(function()
		task.delay(1, saveLobby)
	end)
	-- A new game starts everyone's coins and coin plungers from scratch.
	-- Rejoining the same game (same toilet, same round) keeps them.
	local function checkRun(player: Player)
		if mode == "Hub" or not lobbyLoaded or ownerId == 0 then
			return
		end
		if PlayerDataService.StartRun(player, `{ownerId}:{LobbyService.GetRound()}`) then
			notify(player, "New game!", "Fresh start: coins and plungers reset. Your Robux plungers stay.")
		end
	end
	PlayerDataService.OnLoaded(function(player)
		checkRun(player)
	end)
	PartyService.OnOwner(function()
		for _, p in Players:GetPlayers() do
			checkRun(p)
		end
	end)
	LobbyService.OnRefill(function()
		for _, p in Players:GetPlayers() do
			checkRun(p)
		end
	end)
	LobbyService.OnDrained(function()
		task.delay(1, saveLobby)
	end)
	game:BindToClose(saveLobby)

	Remotes.GetFunction("Party").OnServerInvoke = function(player: Player, action: any, arg: any)
		if action == "Info" then
			broadcastInfo()
			return true, nil
		elseif action == "ToHub" then
			if mode ~= "Lobby" or teleporting[player] then
				return false, "You're not in a toilet server"
			end
			teleporting[player] = true
			PlayerDataService.SaveNow(player)
			local ok, err = pcall(function()
				TeleportService:TeleportAsync(game.PlaceId, { player })
			end)
			if not ok then
				teleporting[player] = nil
				return false, `Teleport failed: {err}`
			end
			return true, nil
		elseif action == "GoHome" or action == "Play" then
			return PartyService.SendTo(player, player.UserId)
		elseif action == "JoinFriend" then
			local userId = tonumber(arg)
			if not userId then
				return false, "Bad request"
			end
			local okFriend, isFriend = pcall(player.IsFriendsWith, player, userId)
			if not okFriend or not isFriend then
				return false, "You can only join friends"
			end
			local owner = getPresence(userId)
			if not owner then
				return false, "Your friend isn't in a toilet right now"
			end
			return PartyService.SendTo(player, owner)
		elseif action == "Kick" then
			local userId = tonumber(arg)
			local target = userId and Players:GetPlayerByUserId(userId)
			if player.UserId ~= ownerId or not target or target == player then
				return false, "Only the owner can do that"
			end
			notify(target, "Sent home", "The owner sent you back to your own toilet.")
			task.delay(1, function()
				PartyService.SendTo(target :: Player, (target :: Player).UserId)
			end)
			return true, nil
		end
		return false, "Unknown action"
	end
end

return PartyService
