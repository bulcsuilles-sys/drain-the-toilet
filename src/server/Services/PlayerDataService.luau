--!strict
-- Everything we keep about a player, saved with DataStoreService so it
-- follows them into every lobby and back next time they play: coins,
-- plungers, upgrades, gear, finds, treasures, quests, achievements, daily
-- streak, Robux purchases, boosts and cosmetics.
--
-- Saving
--   * one DataStore key per player ("p_<UserId>")
--   * a session lock stops two servers writing the same player at once
--     (for example while teleporting between lobbies): the new server
--     waits for the old one to let go
--   * saved every Config.Save.Interval seconds, when the player leaves,
--     and when the server shuts down
--   * in Studio without "Enable Studio Access to API Services", data
--     simply isn't saved (a warning says so)
--
-- The client sees a copy: a few attributes on the Player (Coins, Plunges,
-- EquippedPlunger, Treasures...) and the full profile through the
-- "Profile" remote whenever something changes.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)

export type Quest = { Kind: string, Target: number, Reward: number, Text: string, Progress: number }
export type PlayerData = {
	Version: number,
	Coins: number,
	TotalCoins: number, -- earned all time
	Plunges: number,
	EquippedPlunger: string,
	Plungers: { [string]: boolean }, -- owned (Basic is always owned)
	Upgrades: { [string]: number },
	Gear: { [string]: boolean }, -- owned
	EquippedGear: { string },
	Treasures: { [string]: boolean },
	Discovered: { [string]: number }, -- finds: how many of each ever found
	BagCount: number, -- finds in the bag
	BagValue: number, -- what the whole bag (water + finds) sells for
	BagWater: number, -- litres of water in the bag
	Quests: { Quest },
	Achievements: { [string]: boolean }, -- claimed
	Stats: { [string]: number },
	Daily: { Day: number, Streak: number },
	Passes: { [string]: boolean }, -- cached gamepass ownership
	Purchases: { string }, -- recent receipt ids (so none is granted twice)
	Boosts: { [string]: number }, -- boost key -> os.time() it ends
	Charges: { [string]: number }, -- SuperPlunge / EmergencyDrain stock
	Unlocks: { [string]: boolean }, -- cosmetics and lobby items owned
	Equipped: { [string]: string }, -- slot -> cosmetic key
	AutoPlunge: boolean,
	Title: string,
	Titles: { [string]: boolean },
	Flags: { [string]: boolean },
	RunId: string, -- which game (toilet owner + round) the coins/upgrades below belong to
	KingRun: string, -- the game the King Plunger was last claimed in (once per game)
	DailyBank: number, -- daily and playtime gift coins not spent yet: they carry into the next game
	Playtime: { Day: number, Seconds: number, Claimed: number }, -- today's playtime gifts
	Lock: { Job: string, Time: number }?,
}

local PlayerDataService = {}

local DATA_VERSION = 1
local MAX_RECEIPTS = 60

local store: DataStore? = nil
local saving = true
local data: { [Player]: PlayerData } = {}
-- Treasures that exist now (old saves may list ones that were taken out).
local treasureIds: { [string]: boolean } = {}
for _, def in Config.Treasures do
	treasureIds[def.Id] = true
end
local loaded: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}
local loadedListeners: { (player: Player, d: PlayerData) -> () } = {}
local rng = Random.new()

local function log(...)
	if Config.Debug.Verbose then
		print("[PlayerData]", ...)
	end
end

local function newQuest(exclude: { [string]: boolean }?): Quest
	local pool = {}
	for _, t in Economy.QuestTemplates do
		if not exclude or not exclude[t.Kind] then
			table.insert(pool, t)
		end
	end
	if #pool == 0 then
		pool = Economy.QuestTemplates
	end
	local t = pool[rng:NextInteger(1, #pool)]
	return { Kind = t.Kind, Target = t.Target, Reward = t.Reward, Text = string.format(t.Text, t.Target), Progress = 0 }
end

local function defaultData(): PlayerData
	return {
		Version = DATA_VERSION,
		Coins = 0,
		TotalCoins = 0,
		Plunges = 0,
		EquippedPlunger = Config.DefaultPlunger,
		Plungers = { [Config.DefaultPlunger] = true },
		Upgrades = {},
		Gear = {},
		EquippedGear = {},
		Treasures = {},
		Discovered = {},
		BagCount = 0,
		BagValue = 0,
		BagWater = 0,
		Quests = {},
		Achievements = {},
		Stats = {},
		Daily = { Day = 0, Streak = 0 },
		Passes = {},
		Purchases = {},
		Boosts = {},
		Charges = {},
		Unlocks = {},
		Equipped = {},
		AutoPlunge = true,
		Title = "",
		Titles = {},
		Flags = {},
		RunId = "",
		KingRun = "",
		DailyBank = 0,
		Playtime = { Day = 0, Seconds = 0, Claimed = 0 },
	}
end

-- Fill in anything an older save is missing.
local function reconcile(d: any): PlayerData
	local fresh = defaultData()
	if type(d) ~= "table" then
		-- A brand-new player still needs the fixes below (their first quests).
		d = defaultData()
	end
	for k, v in fresh :: any do
		if d[k] == nil or type(d[k]) ~= type(v) then
			d[k] = v
		end
	end
	d.Plungers[Config.DefaultPlunger] = true
	-- The VIP Velvet look is now the VIP plunger in its own slot, not a skin.
	if d.Equipped.Skin == "SkinVIP" then
		d.Equipped.Skin = nil
	end
	-- The King Plunger used to be given on the first claim; now it takes
	-- 3 finished games and 3 claims. Count an old claim as one.
	if d.Flags.Finale and (d.Stats.KingPickups or 0) < 1 then
		d.Stats.KingPickups = 1
	end
	local king = Config.King
	if d.Plungers[king.Plunger] and ((d.Stats.KingPickups or 0) < king.Pickups or (d.Stats.Drains or 0) < king.Finishes) then
		d.Plungers[king.Plunger] = nil
	end
	-- The King lives in its own slot, never as the main plunger.
	if not Config.Plungers[d.EquippedPlunger] or d.EquippedPlunger == king.Plunger then
		d.EquippedPlunger = Config.DefaultPlunger
	end
	-- Keep three quests going.
	local kinds = {}
	for _, q in d.Quests do
		kinds[q.Kind] = true
	end
	while #d.Quests < Economy.QuestSlots do
		local q = newQuest(kinds)
		kinds[q.Kind] = true
		table.insert(d.Quests, q)
	end
	return d :: PlayerData
end

---------------------------------------------------------------------------
-- Sending to the client
---------------------------------------------------------------------------

local function publicProfile(d: PlayerData): { [string]: any }
	-- Everything except the lock and receipt history.
	local copy = table.clone(d) :: any
	copy.Lock = nil
	copy.Purchases = nil
	return copy
end

local function sync(player: Player)
	local d = data[player]
	if not d then
		return
	end
	dirty[player] = true
	player:SetAttribute("Coins", d.Coins)
	player:SetAttribute("Plunges", d.Plunges)
	player:SetAttribute("EquippedPlunger", d.EquippedPlunger)
	player:SetAttribute("BagCount", d.BagCount)
	player:SetAttribute("BagWater", math.floor(d.BagWater + 0.5))
	player:SetAttribute("Title", d.Title)
	player:SetAttribute("HasKing", d.Plungers[Config.King.Plunger] == true)
	local found = {}
	for id in d.Treasures do
		if treasureIds[id] then -- only treasures that still exist
			table.insert(found, id)
		end
	end
	table.sort(found)
	player:SetAttribute("Treasures", table.concat(found, ","))
	player:SetAttribute("TreasureCount", #found)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local coins = stats:FindFirstChild("Coins") :: IntValue?
		local plunges = stats:FindFirstChild("Plunges") :: IntValue?
		if coins then
			coins.Value = math.min(d.Coins, 2 ^ 53)
		end
		if plunges then
			plunges.Value = d.Plunges
		end
	end
end

-- Profile pushes are batched: at most one every 0.25 s per player.
local pushQueued: { [Player]: boolean } = {}
local function pushProfile(player: Player)
	if pushQueued[player] then
		return
	end
	pushQueued[player] = true
	task.delay(0.25, function()
		pushQueued[player] = nil
		local d = data[player]
		if d and player.Parent then
			Remotes.Get("Profile"):FireClient(player, publicProfile(d))
		end
	end)
end

-- Call after changing a player's data directly.
function PlayerDataService.Changed(player: Player)
	sync(player)
	pushProfile(player)
end

---------------------------------------------------------------------------
-- Loading and saving
---------------------------------------------------------------------------

local function keyFor(player: Player): string
	return "p_" .. player.UserId
end

local function loadFromStore(player: Player): PlayerData
	if not store or not saving then
		return reconcile(nil)
	end
	local s = store :: DataStore
	local result: any = nil
	local lockWait = Config.Save.LockTimeout
	for attempt = 1, 8 do
		local locked = false
		local ok, err = pcall(function()
			s:UpdateAsync(keyFor(player), function(old: any)
				local lock = type(old) == "table" and old.Lock
				if lock and lock.Job ~= game.JobId and os.time() - (lock.Time or 0) < lockWait and attempt < 8 then
					locked = true
					return nil -- someone else has it; leave it alone
				end
				local d = reconcile(old)
				d.Lock = { Job = game.JobId, Time = os.time() }
				result = d
				return d
			end)
		end)
		if ok and not locked and result then
			return result
		end
		if not ok then
			warn(`[PlayerData] Load failed for {player.Name} (try {attempt}): {err}`)
		else
			log(player.Name, "is still saved by another server, waiting...")
		end
		if not player.Parent then
			break
		end
		task.wait(if locked then 4 else 2 * attempt)
	end
	return result or reconcile(nil)
end

local function saveToStore(player: Player, release: boolean)
	local d = data[player]
	if not d or not store or not saving or not loaded[player] then
		return
	end
	local s = store :: DataStore
	dirty[player] = nil
	local ok, err = pcall(function()
		s:UpdateAsync(keyFor(player), function(old: any)
			local lock = type(old) == "table" and old.Lock
			if lock and lock.Job ~= game.JobId then
				return nil -- another server took over; don't clobber it
			end
			local copy = table.clone(d) :: any
			copy.Lock = if release then nil else { Job = game.JobId, Time = os.time() }
			return copy
		end)
	end)
	if not ok then
		dirty[player] = true
		warn(`[PlayerData] Save failed for {player.Name}: {err}`)
	end
end

function PlayerDataService.Save(player: Player)
	saveToStore(player, false)
end

local function onPlayerAdded(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local plunges = Instance.new("IntValue")
	plunges.Name = "Plunges"
	plunges.Parent = stats
	stats.Parent = player

	local d = loadFromStore(player)
	if not player.Parent then
		return
	end
	data[player] = d
	loaded[player] = true
	sync(player)
	player:SetAttribute("DataLoaded", true)
	Remotes.Get("Profile"):FireClient(player, publicProfile(d))
	log("Loaded", player.Name, "coins", d.Coins)
	for _, callback in loadedListeners do
		task.spawn(callback, player, d)
	end
end

function PlayerDataService.Init()
	if RunService:IsStudio() and not Config.Save.InStudio then
		saving = false
	end
	if saving then
		local ok, result = pcall(function()
			-- Studio test data lives in its own store, so free Studio test
			-- purchases never leak into the real game.
			local name = Config.Save.StoreName .. (if RunService:IsStudio() then "_Studio" else "")
			return DataStoreService:GetDataStore(name)
		end)
		if ok then
			store = result
			-- In Studio, check API access once; without it every call errors.
			if RunService:IsStudio() then
				local probe = pcall(function()
					(result :: DataStore):GetAsync("probe")
				end)
				if not probe then
					store = nil
					warn("[PlayerData] Studio can't reach DataStores, so progress won't be saved while testing. To test saving: Game Settings > Security > Enable Studio Access to API Services.")
				end
			end
		else
			warn("[PlayerData] DataStores unavailable, progress won't be saved:", result)
		end
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		saveToStore(player, true)
		data[player] = nil
		loaded[player] = nil
		dirty[player] = nil
	end)
	game:BindToClose(function()
		local pending = 0
		for player in data do
			pending += 1
			task.spawn(function()
				saveToStore(player, true)
				pending -= 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.2)
		end
	end)
	-- Autosave.
	task.spawn(function()
		while true do
			task.wait(Config.Save.Interval)
			for player in data do
				if dirty[player] then
					task.spawn(saveToStore, player, false)
				end
			end
		end
	end)
	-- The client can ask for its profile again (e.g. after the UI loads).
	Remotes.Get("Profile").OnServerEvent:Connect(function(player)
		local d = data[player]
		if d then
			Remotes.Get("Profile"):FireClient(player, publicProfile(d))
		end
	end)
end

-- Every game starts fresh: coins, coin plungers, upgrades, gear and the
-- bag go back to the start. Kept: Robux purchases (the Plunger Booth's
-- starting plunger and everything below it, passes, cosmetics, charges,
-- boosts), plungers you earned (no coin price), treasures, quests,
-- achievements, titles and stats.
function PlayerDataService.StartRun(player: Player, runId: string): boolean
	local d = data[player]
	if not d or d.RunId == runId then
		return false
	end
	d.RunId = runId
	local start = Economy.StartOrder(d.Unlocks, Shop.StartPlungers)
	for id in table.clone(d.Plungers) do
		local def = Config.Plungers[id]
		if def and def.Order and def.Order > start then
			d.Plungers[id] = nil
		end
	end
	local best, bestOrder = Config.DefaultPlunger, 0
	for id, def in Config.Plungers do
		if def.Order and def.Order <= start then
			d.Plungers[id] = true
			if def.Order > bestOrder then
				best, bestOrder = id, def.Order
			end
		end
	end
	local equipped = Config.Plungers[d.EquippedPlunger]
	if not d.Plungers[d.EquippedPlunger] or (equipped and equipped.Order and equipped.Order < bestOrder) then
		d.EquippedPlunger = best
	end
	-- Daily reward coins are kept between games, as long as they weren't spent.
	local kept = math.clamp(d.DailyBank or 0, 0, math.max(d.Coins, 0))
	d.DailyBank = kept
	d.Coins = kept + (if d.Unlocks[Config.Supporter.Unlock] then Config.Supporter.StartCoins else 0)
	-- The Starter Pack is permanent: its coins at the start of every game.
	if d.Unlocks.StarterPack then
		d.Coins += Shop.StarterPack.StartCoins
	end
	-- Boosts, Super Plunges and Emergency Drains are for one game only.
	d.Boosts = {}
	d.Charges = {}
	-- Group supporters start on the Supporter Plunger if nothing better.
	if d.Plungers[Config.Supporter.Plunger] and d.EquippedPlunger == Config.DefaultPlunger then
		d.EquippedPlunger = Config.Supporter.Plunger
	end
	d.Upgrades = {}
	d.Gear = {}
	d.EquippedGear = {}
	d.BagCount = 0
	d.BagValue = 0
	d.BagWater = 0
	PlayerDataService.Changed(player)
	return true
end

function PlayerDataService.OnLoaded(callback: (player: Player, d: PlayerData) -> ())
	table.insert(loadedListeners, callback)
	for player, d in data do
		task.spawn(callback, player, d)
	end
end

function PlayerDataService.Get(player: Player): PlayerData?
	return data[player]
end

-- Waits (up to timeout seconds) for a player's data to load.
function PlayerDataService.WaitFor(player: Player, timeout: number?): PlayerData?
	local start = os.clock()
	while not data[player] and player.Parent and os.clock() - start < (timeout or 30) do
		task.wait(0.1)
	end
	return data[player]
end

---------------------------------------------------------------------------
-- Small helpers used everywhere
---------------------------------------------------------------------------

-- The plunger a player is plunging with right now: the one in their hand
-- (the King Plunger has its own slot), else their main plunger.
function PlayerDataService.ActivePlunger(player: Player): string
	local d = data[player]
	if not d then
		return Config.DefaultPlunger
	end
	local character = player.Character
	local tool = character and character:FindFirstChild("Plunger")
	local held = tool and tool:GetAttribute("PlungerId")
	if type(held) == "string" and d.Plungers[held] and Config.Plungers[held] then
		return held
	end
	return d.EquippedPlunger
end

function PlayerDataService.GetPlunger(player: Player): Config.PlungerDef
	return Config.Plungers[PlayerDataService.ActivePlunger(player)] or Config.Plungers[Config.DefaultPlunger]
end

-- The main plunger (hotbar slot 1), whatever is in their hand.
function PlayerDataService.MainPlunger(player: Player): Config.PlungerDef
	local d = data[player]
	local id = if d then d.EquippedPlunger else Config.DefaultPlunger
	return Config.Plungers[id] or Config.Plungers[Config.DefaultPlunger]
end

-- Adds coins exactly as given (callers apply multipliers).
function PlayerDataService.AddCoins(player: Player, amount: number)
	local d = data[player]
	if not d or amount <= 0 or amount ~= amount then
		return
	end
	local n = math.floor(amount + 0.5)
	d.Coins += n
	d.TotalCoins += n
	PlayerDataService.Changed(player)
end

-- Takes coins if they have enough. Returns true if paid.
function PlayerDataService.SpendCoins(player: Player, amount: number): boolean
	local d = data[player]
	if not d or amount < 0 or d.Coins < amount then
		return false
	end
	d.Coins -= amount
	d.DailyBank = math.min(d.DailyBank or 0, d.Coins)
	PlayerDataService.Changed(player)
	return true
end

function PlayerDataService.AddStat(player: Player, stat: string, amount: number?)
	local d = data[player]
	if not d then
		return
	end
	d.Stats[stat] = (d.Stats[stat] or 0) + (amount or 1)
	dirty[player] = true
end

-- Sets a stat to at least this value (for "deepest stage" and the like).
function PlayerDataService.MaxStat(player: Player, stat: string, value: number)
	local d = data[player]
	if not d then
		return
	end
	if (d.Stats[stat] or 0) < value then
		d.Stats[stat] = value
		dirty[player] = true
	end
end

function PlayerDataService.AddPlunge(player: Player)
	local d = data[player]
	if not d then
		return
	end
	d.Plunges += 1
	d.Stats.Plunges = d.Plunges
	sync(player)
end

-- Marks a treasure as found. Returns false if they already had it.
function PlayerDataService.AddTreasure(player: Player, id: string): boolean
	local d = data[player]
	if not d or d.Treasures[id] then
		return false
	end
	d.Treasures[id] = true
	local count = 0
	for found in d.Treasures do
		if treasureIds[found] then
			count += 1
		end
	end
	d.Stats.Treasures = count
	PlayerDataService.Changed(player)
	return true
end

-- Sets a one-off flag. Returns false if it was already set.
function PlayerDataService.SetFlag(player: Player, name: string): boolean
	local d = data[player]
	if not d or d.Flags[name] then
		return false
	end
	d.Flags[name] = true
	PlayerDataService.Changed(player)
	return true
end

-- Gives a plunger and equips it.
function PlayerDataService.GrantPlunger(player: Player, id: string)
	local d = data[player]
	if not d or not Config.Plungers[id] then
		return
	end
	d.Plungers[id] = true
	if id ~= Config.King.Plunger then
		d.EquippedPlunger = id
		-- Show the new plunger as it is: take any skin off (it can be put
		-- back on from the shop's Plungers tab).
		d.Equipped.Skin = nil
	end
	PlayerDataService.Changed(player)
end

function PlayerDataService.HasPass(player: Player, key: string): boolean
	local d = data[player]
	return d ~= nil and d.Passes[key] == true
end

function PlayerDataService.BoostActive(player: Player, key: string): boolean
	local d = data[player]
	return d ~= nil and (d.Boosts[key] or 0) > os.time()
end

-- Adds time to a boost (stacks with time already left).
function PlayerDataService.AddBoost(player: Player, key: string, seconds: number)
	local d = data[player]
	if not d then
		return
	end
	local now = os.time()
	d.Boosts[key] = math.max(d.Boosts[key] or 0, now) + seconds
	PlayerDataService.Changed(player)
end

-- Remembers a receipt id. Returns false if it was already granted.
function PlayerDataService.RecordPurchase(player: Player, purchaseId: string): boolean
	local d = data[player]
	if not d then
		return false
	end
	if table.find(d.Purchases, purchaseId) then
		return false
	end
	table.insert(d.Purchases, purchaseId)
	while #d.Purchases > MAX_RECEIPTS do
		table.remove(d.Purchases, 1)
	end
	return true
end

function PlayerDataService.HasPurchase(player: Player, purchaseId: string): boolean
	local d = data[player]
	return d ~= nil and table.find(d.Purchases, purchaseId) ~= nil
end

-- Saves now and reports whether it worked (used right after a purchase).
function PlayerDataService.SaveNow(player: Player): boolean
	if not store or not saving then
		return true -- nothing to save to (Studio without API access)
	end
	saveToStore(player, false)
	return not dirty[player]
end

return PlayerDataService
