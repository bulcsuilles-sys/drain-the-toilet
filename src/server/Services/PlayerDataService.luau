--!strict
-- Per-player numbers: coins and plunge count.
-- Shown on the Roblox player list (leaderstats) and as attributes on the
-- Player so the HUD can read them.
--
-- Phase 3/4 hook: load and save this table with DataStoreService in
-- OnPlayerAdded / OnPlayerRemoving. Nothing else needs to change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type PlayerData = {
	Coins: number,
	Plunges: number,
	EquippedPlunger: string,
	Treasures: { [string]: boolean }, -- ids of lost treasures found
	Plungers: { [string]: boolean }, -- plungers owned (besides the default)
	Flags: { [string]: boolean }, -- one-off things (like the final reward)
}

local PlayerDataService = {}

local data: { [Player]: PlayerData } = {}

local function defaultData(): PlayerData
	return { Coins = 0, Plunges = 0, EquippedPlunger = Config.DefaultPlunger, Treasures = {}, Plungers = {}, Flags = {} }
end

local function sync(player: Player)
	local d = data[player]
	if not d then
		return
	end
	player:SetAttribute("Coins", d.Coins)
	player:SetAttribute("Plunges", d.Plunges)
	player:SetAttribute("EquippedPlunger", d.EquippedPlunger)
	-- Found treasures as "Ring,Sock,..." so the client can read them.
	local found = {}
	for id in d.Treasures do
		table.insert(found, id)
	end
	table.sort(found)
	player:SetAttribute("Treasures", table.concat(found, ","))
	player:SetAttribute("TreasureCount", #found)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins = stats:FindFirstChild("Coins") :: IntValue?
		local plunges = stats:FindFirstChild("Plunges") :: IntValue?
		if coins then
			coins.Value = d.Coins
		end
		if plunges then
			plunges.Value = d.Plunges
		end
	end
end

local function onPlayerAdded(player: Player)
	data[player] = defaultData()
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local plunges = Instance.new("IntValue")
	plunges.Name = "Plunges"
	plunges.Parent = stats
	stats.Parent = player
	sync(player)
end

function PlayerDataService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		data[player] = nil
	end)
end

function PlayerDataService.Get(player: Player): PlayerData?
	return data[player]
end

function PlayerDataService.GetPlunger(player: Player): Config.PlungerDef
	local d = data[player]
	local id = if d then d.EquippedPlunger else Config.DefaultPlunger
	return Config.Plungers[id] or Config.Plungers[Config.DefaultPlunger]
end

function PlayerDataService.AddCoins(player: Player, amount: number)
	local d = data[player]
	if not d or amount <= 0 then
		return
	end
	d.Coins += math.floor(amount)
	sync(player)
end

function PlayerDataService.AddPlunge(player: Player)
	local d = data[player]
	if not d then
		return
	end
	d.Plunges += 1
	sync(player)
end

-- Marks a treasure as found. Returns false if they already had it.
function PlayerDataService.AddTreasure(player: Player, id: string): boolean
	local d = data[player]
	if not d or d.Treasures[id] then
		return false
	end
	d.Treasures[id] = true
	sync(player)
	return true
end

-- Sets a one-off flag. Returns false if it was already set.
function PlayerDataService.SetFlag(player: Player, name: string): boolean
	local d = data[player]
	if not d or d.Flags[name] then
		return false
	end
	d.Flags[name] = true
	return true
end

-- Gives a plunger and equips it.
function PlayerDataService.GrantPlunger(player: Player, id: string)
	local d = data[player]
	if not d or not Config.Plungers[id] then
		return
	end
	d.Plungers[id] = true
	d.EquippedPlunger = id
	sync(player)
end

return PlayerDataService
