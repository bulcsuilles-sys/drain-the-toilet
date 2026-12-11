--!strict
-- The coin economy on the server: what a player's plunges are worth, the
-- plunger / upgrade / gear shops, finds and selling them at Scrap Bins,
-- quests, achievements and daily rewards.
--
-- The client asks for things through the "Action" RemoteFunction and gets
-- (ok, message) back. The server checks everything; the client only asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local EconomyService = {}

local rng = Random.new()
local actions: { [string]: (player: Player, ...any) -> (boolean, string?) } = {}

local function notify(player: Player, kind: string, title: string, text: string)
	Remotes.Get("Notify"):FireClient(player, kind, title, text)
end

local function maxStage(d: PlayerDataService.PlayerData): number
	return math.max(d.Stats.MaxStage or 1, LobbyService.GetStage())
end

-- The player's numbers right now (plunger, upgrades, gear, passes, boosts).
function EconomyService.Stats(player: Player): Economy.Stats
	local d = PlayerDataService.Get(player)
	if not d then
		return Economy.Stats({ Plunger = Config.DefaultPlunger, Upgrades = {}, Gear = {}, HasPower2x = false, HasCoins2x = false, HasUnlimitedBag = false, PowerBoost = false, CoinsBoost = false, LuckyBoost = false, Round = 1 })
	end
	-- The bag follows the strongest plunger in their hotbar.
	local bag = d.EquippedPlunger
	local king = Config.King.Plunger
	local main = Config.Plungers[bag]
	if d.Plungers[king] and main and Config.Plungers[king].Power > main.Power then
		bag = king
	end
	return Economy.Stats({
		Plunger = PlayerDataService.ActivePlunger(player),
		BagPlunger = bag,
		Upgrades = d.Upgrades,
		Gear = d.EquippedGear,
		HasPower2x = d.Passes.Power2x == true,
		HasCoins2x = d.Passes.Coins2x == true,
		HasUnlimitedBag = d.Passes.UnlimitedBag == true,
		HasVIP = d.Passes.VIP == true,
		PowerBoost = PlayerDataService.BoostActive(player, "PowerBoost"),
		CoinsBoost = PlayerDataService.BoostActive(player, "CoinsBoost"),
		LuckyBoost = PlayerDataService.BoostActive(player, "LuckyBoost"),
		Round = LobbyService.GetRound(),
	})
end

-- Coins for things that grow with depth (milestones, quests, daily...).
function EconomyService.StageScale(player: Player): number
	local d = PlayerDataService.Get(player)
	return Economy.StageScale(if d then maxStage(d) else 1)
end

---------------------------------------------------------------------------
-- Achievements and quests
---------------------------------------------------------------------------

local function plungerOrder(d: PlayerDataService.PlayerData): number
	local best = 0
	for id in d.Plungers do
		local def = Config.Plungers[id]
		if def and def.Order and def.Order > best then
			best = def.Order
		end
	end
	return best
end

local function statValue(d: PlayerDataService.PlayerData, stat: string): number
	if stat == "Discovered" then
		local n = 0
		for _ in d.Discovered do
			n += 1
		end
		return n
	elseif stat == "PlungerOrder" then
		return plungerOrder(d)
	elseif stat == "Plunges" then
		return d.Plunges
	end
	return d.Stats[stat] or 0
end

-- Hands out any achievements the player has just earned.
function EconomyService.CheckAchievements(player: Player)
	local d = PlayerDataService.Get(player)
	if not d then
		return
	end
	local changed = false
	for _, a in Economy.Achievements do
		if not d.Achievements[a.Id] and statValue(d, a.Stat) >= a.Target then
			d.Achievements[a.Id] = true
			changed = true
			PlayerDataService.AddCoins(player, a.Coins)
			if a.Title then
				d.Titles[a.Title] = true
			end
			notify(player, "Achievement", a.Name, `{a.Description}   +{Economy.Short(a.Coins)} coins` .. (if a.Title then `   Title: {a.Title}` else ""))
			if a.Id == "CollectAll" and not d.Plungers[Economy.CollectionPlunger] then
				d.Plungers[Economy.CollectionPlunger] = true
				local def = Config.Plungers[Economy.CollectionPlunger]
				notify(player, "Unlock", "New plunger!", `{def.DisplayName} is yours. Equip it in the Plungers shop.`)
			end
		end
	end
	if changed then
		PlayerDataService.Changed(player)
	end
end

-- Moves quests of this kind forward, and pays out finished ones.
function EconomyService.Progress(player: Player, kind: string, amount: number?)
	local d = PlayerDataService.Get(player)
	if not d then
		return
	end
	local changed = false
	for i, q in d.Quests do
		if q.Kind == kind and q.Progress < q.Target then
			q.Progress = math.min(q.Target, q.Progress + (amount or 1))
			changed = true
			if q.Progress >= q.Target then
				local reward = math.floor(q.Reward * Economy.StageScale(maxStage(d)))
				PlayerDataService.AddCoins(player, reward)
				PlayerDataService.AddStat(player, "Quests", 1)
				notify(player, "Quest", "Quest complete!", `{q.Text}   +{Economy.Short(reward)} coins`)
				-- Replace it with a new one, of a different kind if possible.
				local kinds = {}
				for _, other in d.Quests do
					kinds[other.Kind] = true
				end
				local pool = {}
				for _, t in Economy.QuestTemplates do
					if not kinds[t.Kind] then
						table.insert(pool, t)
					end
				end
				if #pool == 0 then
					pool = Economy.QuestTemplates
				end
				local t = pool[rng:NextInteger(1, #pool)]
				d.Quests[i] = { Kind = t.Kind, Target = t.Target, Reward = t.Reward, Text = string.format(t.Text, t.Target), Progress = 0 }
			end
		end
	end
	if changed then
		PlayerDataService.Changed(player)
	end
end

---------------------------------------------------------------------------
-- Plunging
---------------------------------------------------------------------------

-- Is this player's bag too full to scoop any more water?
function EconomyService.BagFull(player: Player, stats: Economy.Stats?): boolean
	local d = PlayerDataService.Get(player)
	if not d then
		return false
	end
	local s = stats or EconomyService.Stats(player)
	return (d.BagWater or 0) >= s.BagSize - 0.01
end

-- Called by PlungeService for every plunge that counted. Scoops water into
-- the bag (worth more the deeper the stage), maybe dredges up a find,
-- moves quests along. Returns the litres scooped and what they'll sell for.
function EconomyService.OnPlunge(player: Player, stats: Economy.Stats, mega: boolean): (number, number)
	local d = PlayerDataService.Get(player)
	if not d then
		return 0, 0
	end
	local stage = LobbyService.GetStage()
	-- Whole litres only, so the "+N L" pop-up and the bag counter always
	-- add up the same (fractions made them drift apart).
	d.BagWater = math.floor((d.BagWater or 0) + 0.5)
	local space = math.max(0, math.floor(stats.BagSize) - d.BagWater)
	local liters = math.min(space, math.max(1, math.floor(stats.Liters * (if mega then stats.CritPower else 1) + 0.5)))
	local value = liters * Economy.LiterValue(stage) * stats.LiterBonus * stats.LiterScale
	d.BagWater = (d.BagWater or 0) + liters
	d.BagValue += value
	PlayerDataService.AddPlunge(player)
	PlayerDataService.Changed(player)
	EconomyService.Progress(player, "Plunge", 1)
	if mega then
		PlayerDataService.AddStat(player, "Megas", 1)
		EconomyService.Progress(player, "Mega", 1)
	end

	-- A find?
	if rng:NextNumber() < stats.FindChance then
		do
			local find = Economy.RollFind(rng, stats.RareBoost)
			local value = math.floor(find.Value * Config.StageCoinMultiplier[stage] * stats.CoinMultiplier + 0.5)
			d.BagCount += 1
			d.BagValue += value
			local first = d.Discovered[find.Id] == nil
			d.Discovered[find.Id] = (d.Discovered[find.Id] or 0) + 1
			PlayerDataService.AddStat(player, "Finds", 1)
			if find.Rarity == "Legendary" then
				PlayerDataService.AddStat(player, "LegendaryFinds", 1)
			end
			EconomyService.Progress(player, "Find", 1)
			Remotes.Get("Find"):FireClient(player, find.Id, false, value, first)
			PlayerDataService.Changed(player)
		end
	end
	if d.Plunges % 25 == 0 then
		EconomyService.CheckAchievements(player)
	end
	return liters, value
end

---------------------------------------------------------------------------
-- Selling finds at Scrap Bins
---------------------------------------------------------------------------

function EconomyService.Sell(player: Player): (boolean, string?)
	local d = PlayerDataService.Get(player)
	if not d then
		return false, "Still loading..."
	end
	local water = d.BagWater or 0
	if d.BagCount <= 0 and water < 0.5 then
		return false, "Your bag is empty. Plunge in the water to fill it!"
	end
	local value = math.floor(d.BagValue + 0.5)
	local count = d.BagCount
	d.BagCount = 0
	d.BagValue = 0
	d.BagWater = 0
	PlayerDataService.AddCoins(player, value)
	PlayerDataService.AddStat(player, "Sold", count)
	EconomyService.Progress(player, "Sell", 1)
	Remotes.Get("Reward"):FireClient(player, value, "Sell", nil)
	local what = `{Economy.Short(water)} L of water`
	if count > 0 then
		what ..= ` and {count} find{if count == 1 then "" else "s"}`
	end
	return true, `Sold {what} for {Economy.Short(value)} coins`
end

-- Every part with the attribute ScrapBin gets a "Sell finds" prompt.
local function hookScrapBin(part: BasePart)
	if part:FindFirstChild("SellPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SellPrompt"
	prompt.ActionText = "Sell water"
	prompt.ObjectText = "Sell Station"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local ok, message = EconomyService.Sell(player)
		notify(player, if ok then "Sell" else "Info", if ok then "Sold!" else "Sell Station", message or "")
	end)
end

---------------------------------------------------------------------------
-- Shop actions (client asks through the "Action" RemoteFunction)
---------------------------------------------------------------------------

actions.BuyPlunger = function(player, id)
	local d = PlayerDataService.Get(player)
	local def = typeof(id) == "string" and Config.Plungers[id]
	if not d or not def then
		return false, "Unknown plunger"
	end
	if d.Plungers[id] then
		return false, "You already own it"
	end
	if def.Cost <= 0 or not def.Order then
		return false, "This plunger can't be bought"
	end
	if plungerOrder(d) < def.Order - 1 then
		return false, "Buy the plunger before it first"
	end
	local cost = Economy.PlungerCost(id, Economy.StartOrder(d.Unlocks, Shop.StartPlungers))
	if not PlayerDataService.SpendCoins(player, cost) then
		return false, "Not enough coins"
	end
	PlayerDataService.GrantPlunger(player, id)
	EconomyService.CheckAchievements(player)
	return true, `{def.DisplayName} unlocked and equipped!`
end

actions.EquipPlunger = function(player, id)
	local d = PlayerDataService.Get(player)
	if not d or typeof(id) ~= "string" or not d.Plungers[id] or not Config.Plungers[id] then
		return false, "You don't own that plunger"
	end
	if id == Config.King.Plunger then
		return false, "The King Plunger has its own slot in your hotbar"
	end
	d.EquippedPlunger = id
	PlayerDataService.Changed(player)
	return true, nil
end

actions.BuyUpgrade = function(player, id)
	local d = PlayerDataService.Get(player)
	if not d or typeof(id) ~= "string" or not Economy.GetUpgrade(id) then
		return false, "Unknown upgrade"
	end
	local level = d.Upgrades[id] or 0
	local cost = Economy.UpgradeCost(id, level)
	if not cost then
		return false, "Already maxed out!"
	end
	if not PlayerDataService.SpendCoins(player, cost) then
		return false, "Not enough coins"
	end
	d.Upgrades[id] = level + 1
	PlayerDataService.Changed(player)
	return true, nil
end

local function gearSlots(d: PlayerDataService.PlayerData): number
	return Economy.GearSlots + (if d.Passes.ExtraSlot then Economy.ExtraGearSlots else 0)
end

actions.BuyGear = function(player, id)
	local d = PlayerDataService.Get(player)
	local def = typeof(id) == "string" and Economy.GetGear(id)
	if not d or not def then
		return false, "Unknown gear"
	end
	if d.Gear[id] then
		return false, "You already own it"
	end
	if not PlayerDataService.SpendCoins(player, def.Cost) then
		return false, "Not enough coins"
	end
	d.Gear[id] = true
	-- Put it on straight away if there's a free slot.
	if #d.EquippedGear < gearSlots(d) then
		table.insert(d.EquippedGear, id)
	end
	PlayerDataService.Changed(player)
	EconomyService.ApplyCharacter(player)
	return true, `{def.Name} bought!`
end

actions.ToggleGear = function(player, id)
	local d = PlayerDataService.Get(player)
	if not d or typeof(id) ~= "string" or not d.Gear[id] then
		return false, "You don't own that"
	end
	local at = table.find(d.EquippedGear, id)
	if at then
		table.remove(d.EquippedGear, at)
	else
		if #d.EquippedGear >= gearSlots(d) then
			-- Swap out the oldest.
			table.remove(d.EquippedGear, 1)
		end
		table.insert(d.EquippedGear, id)
	end
	PlayerDataService.Changed(player)
	EconomyService.ApplyCharacter(player)
	return true, nil
end

actions.SetTitle = function(player, title)
	local d = PlayerDataService.Get(player)
	if not d or typeof(title) ~= "string" then
		return false, nil
	end
	if title ~= "" and not d.Titles[title] then
		return false, "You haven't earned that title"
	end
	d.Title = title
	PlayerDataService.Changed(player)
	return true, nil
end

-- Daily reward: one claim per day (UTC). Coming back the next day grows
-- the streak; missing a day starts it over.
local function today(): number
	return math.floor(os.time() / 86400)
end

actions.ClaimPlaytime = function(player)
	local d = PlayerDataService.Get(player)
	if not d then
		return false, "Still loading..."
	end
	local pt = d.Playtime
	local gift = Economy.PlaytimeRewards[pt.Claimed + 1]
	if not gift then
		return false, "You've opened every gift today. More tomorrow!"
	end
	local left = gift.Minutes * 60 - pt.Seconds
	if left > 0 then
		return false, `Next gift in {math.floor(left / 60)}:{string.format("%02d", math.ceil(left) % 60)}`
	end
	pt.Claimed += 1
	local coins = math.floor(gift.Coins * Economy.StageScale(maxStage(d)))
	PlayerDataService.AddCoins(player, coins)
	d.DailyBank = (d.DailyBank or 0) + coins
	local extra = ""
	if gift.Boost then
		PlayerDataService.AddBoost(player, gift.Boost, gift.BoostMinutes * 60)
		local item = Shop.Get(gift.Boost)
		extra = ` and {gift.BoostMinutes} min of {item and item.Name or gift.Boost}`
	end
	player:SetAttribute("PlayClaimed", pt.Claimed)
	PlayerDataService.Changed(player)
	return true, `Playtime gift: +{Economy.Short(coins)} coins{extra}!`
end

actions.ClaimDaily = function(player)
	local d = PlayerDataService.Get(player)
	if not d then
		return false, "Still loading..."
	end
	local day = today()
	if d.Daily.Day >= day then
		return false, "Come back tomorrow!"
	end
	local streak = if d.Daily.Day == day - 1 then d.Daily.Streak % #Economy.DailyCoins + 1 else 1
	d.Daily = { Day = day, Streak = streak }
	local coins = Economy.DailyCoins[streak] * Economy.StageScale(maxStage(d))
	if d.Passes.VIP then
		coins *= Economy.VIPDailyMultiplier
	end
	PlayerDataService.AddCoins(player, coins)
	d.DailyBank = (d.DailyBank or 0) + coins
	local extra = ""
	if streak == Economy.DailyBoostDay then
		PlayerDataService.AddBoost(player, "LuckyBoost", Economy.DailyBoostMinutes * 60)
		extra = " and a free Lucky Discovery boost"
	end
	PlayerDataService.Changed(player)
	return true, `Day {streak}: +{Economy.Short(coins)} coins{extra}! Daily coins you don't spend carry into your next game.`
end

-- The free Supporter reward: only for members of the game's group, checked
-- with Roblox (the client asks after showing the join prompt). Once claimed
-- it stays: the plunger, and coins at the start of every game.
actions.ClaimSupporter = function(player)
	local d = PlayerDataService.Get(player)
	local S = Config.Supporter
	if not d then
		return false, "Still loading..."
	end
	if d.Unlocks[S.Unlock] then
		return false, "You already have it!"
	end
	if S.GroupId == 0 then
		return false, "The group opens soon. Check back later!"
	end
	local ok, member = pcall(player.IsInGroupAsync, player, S.GroupId)
	if not ok then
		return false, "Roblox didn't answer. Try again in a moment."
	end
	if not member then
		return false, "Join the group first, then claim!"
	end
	d.Unlocks[S.Unlock] = true
	local def = Config.Plungers[d.EquippedPlunger]
	d.Plungers[S.Plunger] = true
	if d.EquippedPlunger == Config.DefaultPlunger or not def then
		d.EquippedPlunger = S.Plunger
	end
	-- In a game right now: the coins straight away (the hub has no coins).
	if Remotes.GetStateFolder():GetAttribute("Mode") ~= "Hub" and player:GetAttribute("InHub") ~= true then
		PlayerDataService.AddCoins(player, S.StartCoins)
	end
	PlayerDataService.Changed(player)
	return true, `Supporter Plunger unlocked! +{S.StartCoins} coins at the start of every game.`
end

function EconomyService.DailyAvailable(player: Player): boolean
	local d = PlayerDataService.Get(player)
	return d ~= nil and d.Daily.Day < today()
end

-- Lets other services add actions (ShopService, PartyService...).
function EconomyService.RegisterAction(name: string, handler: (player: Player, ...any) -> (boolean, string?))
	actions[name] = handler
end

-- Runs an action for a player from the server.
function EconomyService.RunAction(player: Player, name: string, ...: any): (boolean, string?)
	local handler = actions[name]
	if not handler then
		return false, "Unknown action"
	end
	return handler(player, ...)
end

---------------------------------------------------------------------------
-- Gear on the character: faster boots, a headlamp
---------------------------------------------------------------------------

function EconomyService.ApplyCharacter(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local stats = EconomyService.Stats(player)
	humanoid.WalkSpeed = 16 * stats.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 50 * (if stats.WalkSpeed > 1 then 1.15 else 1)
	local head = character:FindFirstChild("Head")
	if head then
		local lamp = head:FindFirstChild("Headlamp")
		if stats.Light and not lamp then
			local light = Instance.new("SpotLight")
			light.Name = "Headlamp"
			light.Range = 60
			light.Angle = 70
			light.Brightness = 2.5
			light.Color = Color3.fromRGB(255, 240, 210)
			light.Face = Enum.NormalId.Front
			light.Parent = head
			local glow = Instance.new("PointLight")
			glow.Name = "HeadlampGlow"
			glow.Range = 16
			glow.Brightness = 0.6
			glow.Parent = head
		elseif not stats.Light and lamp then
			lamp:Destroy()
			local glow = head:FindFirstChild("HeadlampGlow")
			if glow then
				glow:Destroy()
			end
		end
	end
end

function EconomyService.Init()
	-- The bag's size in litres depends on the plunger in hand, upgrades and
	-- boosts, so the server works it out and the HUD reads it.
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.5)
			local now = os.clock()
			local dt = now - last
			last = now
			local day = today()
			for _, player in Players:GetPlayers() do
				local d = PlayerDataService.Get(player)
				if d then
					player:SetAttribute("BagCap", math.floor(EconomyService.Stats(player).BagSize))
					-- Count playtime for the playtime gifts (starts over each day).
					local pt = d.Playtime
					if pt.Day ~= day then
						pt.Day, pt.Seconds, pt.Claimed = day, 0, 0
					end
					pt.Seconds += dt
					player:SetAttribute("PlaySeconds", math.floor(pt.Seconds))
					player:SetAttribute("PlayClaimed", pt.Claimed)
				end
			end
		end
	end)
	Remotes.GetFunction("Action").OnServerInvoke = function(player: Player, name: any, ...: any)
		if typeof(name) ~= "string" then
			return false, "Bad request"
		end
		local handler = actions[name]
		if not handler then
			return false, "Unknown action"
		end
		local ok, result, message = pcall(handler, player, ...)
		if not ok then
			warn(`[EconomyService] Action {name} failed: {result}`)
			return false, "Something went wrong"
		end
		return result, message
	end

	-- Sell Stations in the world (bins on the floors, the floating dock),
	-- including any built later.
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("ScrapBin") then
			hookScrapBin(d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and d:GetAttribute("ScrapBin") then
			hookScrapBin(d)
		end
	end)

	-- Deepest stage reached, for everyone in the lobby.
	local function recordStage(stage: number)
		for _, player in Players:GetPlayers() do
			PlayerDataService.MaxStat(player, "MaxStage", stage)
			EconomyService.CheckAchievements(player)
		end
	end
	LobbyService.OnStageChanged(recordStage)
	LobbyService.OnMilestone(function()
		for _, player in Players:GetPlayers() do
			EconomyService.Progress(player, "Clog", 1)
		end
	end)
	LobbyService.OnStageCleared(function()
		local count = #Players:GetPlayers()
		if count >= 2 then
			for _, player in Players:GetPlayers() do
				PlayerDataService.AddStat(player, "TeamStages", 1)
				EconomyService.CheckAchievements(player)
			end
		end
	end)

	local function onCharacter(player: Player)
		task.wait(0.2)
		EconomyService.ApplyCharacter(player)
	end
	PlayerDataService.OnLoaded(function(player)
		PlayerDataService.MaxStat(player, "MaxStage", LobbyService.GetStage())
		if #Players:GetPlayers() >= 4 then
			for _, p in Players:GetPlayers() do
				PlayerDataService.MaxStat(p, "FullHouse", 1)
			end
		end
		EconomyService.CheckAchievements(player)
		if player.Character then
			task.spawn(onCharacter, player)
		end
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
	end)
end

return EconomyService
