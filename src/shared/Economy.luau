--!strict
-- The coin economy: upgrades, gear, finds (things you dredge up while
-- plunging), quests, achievements and daily rewards. Plungers and stage
-- sizes are in Config. How it all adds up to 7-10 hours for a solo player
-- who doesn't spend Robux is explained in docs/pacing.md.
--
-- Shared by server and client, so the shop can show exactly what the
-- server will charge and what you'll get.

local Config = require(script.Parent.Config)

local Economy = {}

---------------------------------------------------------------------------
-- Upgrades (bought with coins, level by level, kept forever)
---------------------------------------------------------------------------
export type UpgradeDef = {
	Id: string,
	Name: string,
	Description: string,
	BaseCost: number,
	Growth: number, -- each level costs this many times the last
	MaxLevel: number,
	PerLevel: number, -- the effect of one level (see Economy.Stats)
	Icon: string, -- emoji shown on the button
}
-- First levels are cheap on purpose: your very first bag of water (about
-- 40 coins) buys an upgrade, so the first minutes have no dead time. The
-- growth is steeper so the top levels cost about what they used to.
Economy.Upgrades = {
	{ Id = "Power", Name = "Plunge Power", Description = "+25% drain from every plunge", BaseCost = 40, Growth = 1.55, MaxLevel = 25, PerLevel = 0.25, Icon = "\u{1F4AA}" },
	{ Id = "Speed", Name = "Plunge Speed", Description = "Plunge 10% faster", BaseCost = 60, Growth = 1.8, MaxLevel = 15, PerLevel = 0.1, Icon = "\u{26A1}" },
	{ Id = "Coins", Name = "Golden Scoops", Description = "+10% coins from every plunge", BaseCost = 50, Growth = 1.6, MaxLevel = 25, PerLevel = 0.1, Icon = "\u{1FAA3}" },
	{ Id = "Luck", Name = "Lucky Hands", Description = "+10% chance to dredge up finds", BaseCost = 1000, Growth = 1.8, MaxLevel = 10, PerLevel = 0.1, Icon = "\u{1F340}" },
	-- The main early buy (like the bucket/jug upgrades in drain-and-sell
	-- games): each level carries 45% more water, so fewer trips to sell.
	{ Id = "Bag", Name = "Bigger Bag", Description = "Carry 45% more water", BaseCost = 30, Growth = 1.9, MaxLevel = 20, PerLevel = 0.45, Icon = "\u{1F392}" },
} :: { UpgradeDef }

-- The best starting plunger a player bought at the hub's Plunger Booth
-- (its Order), from their unlocks. 1 = only the Basic plunger.
function Economy.StartOrder(unlocks: { [string]: boolean }, startPlungers: { [string]: string }): number
	local best = 1
	for key, id in startPlungers do
		local def = Config.Plungers[id]
		if unlocks[key] and def and def.Order and def.Order > best then
			best = def.Order
		end
	end
	return best
end

-- Coin price of a plunger for someone who starts at `startOrder`: every
-- plunger above it costs what the one `startOrder - 1` steps below it would
-- (own the 3rd, and the 4th costs what the 2nd used to).
function Economy.PlungerCost(id: string, startOrder: number): number
	local def = Config.Plungers[id]
	if not def or not def.Order then
		return if def then def.Cost else 0
	end
	local shifted = def.Order - math.max(startOrder - 1, 0)
	if shifted >= def.Order or shifted < 2 then
		return def.Cost
	end
	for _, other in Config.Plungers do
		if other.Order == shifted then
			return other.Cost
		end
	end
	return def.Cost
end

function Economy.GetUpgrade(id: string): UpgradeDef?
	for _, def in Economy.Upgrades do
		if def.Id == id then
			return def
		end
	end
	return nil
end

-- Price of the next level, or nil when maxed.
function Economy.UpgradeCost(id: string, level: number): number?
	local def = Economy.GetUpgrade(id)
	if not def or level >= def.MaxLevel then
		return nil
	end
	return math.floor(def.BaseCost * def.Growth ^ level / 10 + 0.5) * 10
end

---------------------------------------------------------------------------
-- Gear: useful items you equip in a slot (1 slot, 2 with the Extra
-- Gear Slot pass). Bought once with coins.
---------------------------------------------------------------------------
export type GearDef = {
	Id: string,
	Name: string,
	Description: string,
	Cost: number,
	Icon: string,
	Power: number?, -- multiplier
	Coins: number?, -- multiplier
	Luck: number?, -- added to luck
	WalkSpeed: number?, -- multiplier
	Light: boolean?, -- carries a lamp
}
Economy.Gear = {
	{ Id = "Headlamp", Name = "Headlamp", Description = "A bright lamp so you can see in the dark depths", Cost = 2000, Icon = "\u{1F526}", Light = true },
	{ Id = "Boots", Name = "Rubber Boots", Description = "Walk 20% faster and jump higher", Cost = 8000, Icon = "\u{1F462}", WalkSpeed = 1.2 },
	{ Id = "Sock", Name = "Lucky Sock", Description = "+25% chance to dredge up finds", Cost = 40000, Icon = "\u{1F9E6}", Luck = 0.25 },
	{ Id = "Piggy", Name = "Piggy Bank", Description = "+10% coins from everything you plunge", Cost = 150000, Icon = "\u{1F437}", Coins = 1.1 },
	{ Id = "Gloves", Name = "Turbo Gloves", Description = "+8% plunge power", Cost = 600000, Icon = "\u{1F9E4}", Power = 1.08 },
} :: { GearDef }

function Economy.GetGear(id: string): GearDef?
	for _, def in Economy.Gear do
		if def.Id == id then
			return def
		end
	end
	return nil
end

Economy.GearSlots = 1
Economy.ExtraGearSlots = 1 -- with the Extra Gear Slot pass

---------------------------------------------------------------------------
-- Finds: little things dredged up by plunging. They go in your bag (it
-- can fill up!) until you sell them at a Scrap Bin, and the first of each
-- kind goes in your collection book.
---------------------------------------------------------------------------
export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"
export type FindDef = { Id: string, Name: string, Rarity: Rarity, Value: number }
Economy.Rarities = {
	{ Id = "Common", Weight = 70, Color = Color3.fromRGB(200, 210, 220) },
	{ Id = "Uncommon", Weight = 22, Color = Color3.fromRGB(110, 230, 130) },
	{ Id = "Rare", Weight = 6.5, Color = Color3.fromRGB(90, 170, 255) },
	{ Id = "Epic", Weight = 1.3, Color = Color3.fromRGB(196, 110, 255) },
	{ Id = "Legendary", Weight = 0.2, Color = Color3.fromRGB(255, 196, 60) },
}
Economy.Finds = {
	{ Id = "BottleCap", Name = "Bottle Cap", Rarity = "Common", Value = 5 },
	{ Id = "Button", Name = "Lost Button", Rarity = "Common", Value = 5 },
	{ Id = "Toothbrush", Name = "Soggy Toothbrush", Rarity = "Common", Value = 8 },
	{ Id = "HairClip", Name = "Hair Clip", Rarity = "Common", Value = 6 },
	{ Id = "Duckling", Name = "Rubber Duckling", Rarity = "Uncommon", Value = 20 },
	{ Id = "ToySoldier", Name = "Toy Soldier", Rarity = "Uncommon", Value = 25 },
	{ Id = "OldCoin", Name = "Old Coin", Rarity = "Uncommon", Value = 30 },
	{ Id = "Spoon", Name = "Silver Spoon", Rarity = "Rare", Value = 80 },
	{ Id = "Marble", Name = "Galaxy Marble", Rarity = "Rare", Value = 70 },
	{ Id = "Locket", Name = "Heart Locket", Rarity = "Rare", Value = 100 },
	{ Id = "GoldTooth", Name = "Gold Tooth", Rarity = "Epic", Value = 300 },
	{ Id = "JadeFrog", Name = "Jade Frog", Rarity = "Epic", Value = 350 },
	{ Id = "GoldenDuck", Name = "Golden Duck", Rarity = "Legendary", Value = 1500 },
	{ Id = "AncientCoin", Name = "Ancient Coin", Rarity = "Legendary", Value = 2000 },
	{ Id = "Ruby", Name = "Sewer Ruby", Rarity = "Legendary", Value = 2500 },
} :: { FindDef }

Economy.FindChance = 0.008 -- per plunge, before luck

---------------------------------------------------------------------------
-- Water: every plunge scoops drained water into your bag. When the bag is
-- full you can't plunge until you sell it at a Sell Station (one floats on
-- the water on every level, and there's a Sell Bin on every floor).
-- Deeper water is worth more. See docs/pacing.md for how this was chosen
-- (it pays about what plunging used to pay directly, plus the trips).
---------------------------------------------------------------------------
Economy.LitersPerPlunge = 5 -- times the player's water multiplier
Economy.CoinsPerLiter = 0.25 -- times Config.StageCoinMultiplier[stage]
Economy.BaseBagSize = 150 -- litres, before upgrades
Economy.VIPBagBonus = 1.5 -- VIP carries 50% more
Economy.MegaTankBonus = 3 -- the Mega Tank gamepass triples it

-- Litres a bag holds at a Bigger Bag level, with or without VIP / Mega Tank.
function Economy.BagCapacity(level: number, vip: boolean, megaTank: boolean): number
	local def = Economy.GetUpgrade("Bag")
	local growth = 1 + (if def then def.PerLevel else 0.45)
	local size = Economy.BaseBagSize * growth ^ level
	if vip then
		size *= Economy.VIPBagBonus
	end
	if megaTank then
		size *= Economy.MegaTankBonus
	end
	return math.floor(size / 5 + 0.5) * 5
end

-- Coins one litre of water from this stage sells for.
function Economy.LiterValue(stage: number): number
	return Economy.CoinsPerLiter * Config.StageCoinMultiplier[math.clamp(stage, 1, #Config.StageCoinMultiplier)]
end
-- Lucky Discovery boost: this many times the chance, and rarer finds are
-- this many times more likely.
Economy.LuckyBoostChance = 2
Economy.LuckyBoostRare = 3
-- Completing the collection book (one of every find) gives this plunger.
Economy.CollectionPlunger = "Duck"

function Economy.GetFind(id: string): FindDef?
	for _, def in Economy.Finds do
		if def.Id == id then
			return def
		end
	end
	return nil
end

function Economy.RarityColor(rarity: string): Color3
	for _, r in Economy.Rarities do
		if r.Id == rarity then
			return r.Color
		end
	end
	return Color3.new(1, 1, 1)
end

-- Picks a find (server only uses this). rareBoost > 1 favours rare ones.
function Economy.RollFind(rng: Random, rareBoost: number): FindDef
	local total = 0
	local weights = {}
	for i, r in Economy.Rarities do
		local w = r.Weight * (if i >= 3 then rareBoost else 1)
		weights[r.Id] = w
		total += w
	end
	local roll = rng:NextNumber(0, total)
	local rarity = "Common"
	for _, r in Economy.Rarities do
		roll -= weights[r.Id]
		if roll <= 0 then
			rarity = r.Id
			break
		end
	end
	local pool = {}
	for _, f in Economy.Finds do
		if f.Rarity == rarity then
			table.insert(pool, f)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

---------------------------------------------------------------------------
-- Quests: three at a time. Finish one, claim it, and a new one appears.
-- Rewards grow with the deepest stage you've reached.
---------------------------------------------------------------------------
export type QuestTemplate = { Kind: string, Target: number, Reward: number, Text: string }
Economy.QuestSlots = 3
Economy.QuestTemplates = {
	{ Kind = "Plunge", Target = 200, Reward = 150, Text = "Plunge %d times" },
	{ Kind = "Plunge", Target = 500, Reward = 350, Text = "Plunge %d times" },
	{ Kind = "Plunge", Target = 1000, Reward = 700, Text = "Plunge %d times" },
	{ Kind = "Find", Target = 3, Reward = 200, Text = "Dredge up %d finds" },
	{ Kind = "Find", Target = 8, Reward = 450, Text = "Dredge up %d finds" },
	{ Kind = "Clog", Target = 2, Reward = 250, Text = "Break %d clog chunks" },
	{ Kind = "Clog", Target = 5, Reward = 550, Text = "Break %d clog chunks" },
	{ Kind = "Sell", Target = 2, Reward = 200, Text = "Sell your bag %d times" },
	{ Kind = "Mega", Target = 10, Reward = 400, Text = "Land %d MEGA plunges" },
} :: { QuestTemplate }

---------------------------------------------------------------------------
-- Achievements: one-off goals with a reward. Stat names match the
-- counters in PlayerDataService (Stats.*), plus a few special checks.
---------------------------------------------------------------------------
export type AchievementDef = { Id: string, Name: string, Description: string, Stat: string, Target: number, Coins: number, Title: string? }
Economy.Achievements = {
	{ Id = "Plunge1", Name = "First Plunge", Description = "Plunge for the first time", Stat = "Plunges", Target = 1, Coins = 50 },
	{ Id = "Plunge1k", Name = "Getting the Hang of It", Description = "Plunge 1,000 times", Stat = "Plunges", Target = 1000, Coins = 500 },
	{ Id = "Plunge10k", Name = "Plumber", Description = "Plunge 10,000 times", Stat = "Plunges", Target = 10000, Coins = 5000 },
	{ Id = "Plunge50k", Name = "Master Plumber", Description = "Plunge 50,000 times", Stat = "Plunges", Target = 50000, Coins = 50000, Title = "Master Plumber" },
	{ Id = "Stage2", Name = "Down the Drain", Description = "Reach the Pipe Junction", Stat = "MaxStage", Target = 2, Coins = 300 },
	{ Id = "Stage3", Name = "Sewer Rat", Description = "Reach the Sewer", Stat = "MaxStage", Target = 3, Coins = 1500 },
	{ Id = "Stage4", Name = "Spelunker", Description = "Reach the Underground Caverns", Stat = "MaxStage", Target = 4, Coins = 6000 },
	{ Id = "Stage5", Name = "Deep Diver", Description = "Reach Deep Drainage", Stat = "MaxStage", Target = 5, Coins = 25000 },
	{ Id = "Stage6", Name = "Rock Bottom", Description = "Reach The Bottom", Stat = "MaxStage", Target = 6, Coins = 100000 },
	{ Id = "Finale", Name = "Royal Flush", Description = "Claim the Throne at the very bottom", Stat = "Finales", Target = 1, Coins = 100000, Title = "Toilet Legend" },
	{ Id = "Treasure5", Name = "Treasure Hunter", Description = "Find 5 lost treasures", Stat = "Treasures", Target = 5, Coins = 2000 },
	{ Id = "TreasureAll", Name = "Lost and Found", Description = "Find every lost treasure", Stat = "Treasures", Target = #Config.Treasures, Coins = 200000, Title = "Treasure Hunter" },
	{ Id = "Find50", Name = "Mudlark", Description = "Dredge up 50 finds", Stat = "Finds", Target = 50, Coins = 1000 },
	{ Id = "Collect5", Name = "Collector", Description = "Discover 5 kinds of finds", Stat = "Discovered", Target = 5, Coins = 1500 },
	{ Id = "CollectAll", Name = "Complete Collection", Description = "Discover every kind of find (wins the Rubber Duck Plunger)", Stat = "Discovered", Target = #Economy.Finds, Coins = 50000, Title = "Collector" },
	{ Id = "King", Name = "The King Plunger", Description = "Finish the game 3 times and claim the King Plunger at the Throne 3 times. Then it's yours forever, in its own slot", Stat = "KingPickups", Target = 3, Coins = 0, Title = "Toilet King" },
	{ Id = "Legendary", Name = "Jackpot!", Description = "Dredge up a Legendary find", Stat = "LegendaryFinds", Target = 1, Coins = 5000 },
	{ Id = "Mega100", Name = "MEGA!", Description = "Land 100 MEGA plunges", Stat = "Megas", Target = 100, Coins = 20000 },
	{ Id = "Golden", Name = "Golden Touch", Description = "Own the Golden Plunger", Stat = "PlungerOrder", Target = 4, Coins = 10000 },
	{ Id = "Legend", Name = "Legendary", Description = "Own the Legendary Plunger", Stat = "PlungerOrder", Target = 6, Coins = 250000 },
	-- Group achievements (count while 2+ players are in your lobby).
	{ Id = "Teamwork", Name = "Teamwork", Description = "Clear a stage with friends in your lobby", Stat = "TeamStages", Target = 1, Coins = 2000 },
	{ Id = "Teamwork5", Name = "Dream Team", Description = "Clear 5 stages with friends in your lobby", Stat = "TeamStages", Target = 5, Coins = 30000, Title = "Team Player" },
	{ Id = "FullHouse", Name = "Full House", Description = "Play in a lobby with 4 players", Stat = "FullHouse", Target = 1, Coins = 5000 },
} :: { AchievementDef }

---------------------------------------------------------------------------
-- Daily rewards: come back each day for a bigger one (7-day streak).
-- Miss a day and the streak starts over. Coins grow with your deepest
-- stage. Day 7 also gives a free Lucky Discovery boost.
---------------------------------------------------------------------------
Economy.DailyCoins = { 100, 200, 300, 500, 750, 1000, 2500 }
-- Playtime gifts: one after each of these many minutes played today
-- (counted across every server, starts over each day). Coins grow with your
-- deepest stage like the daily reward, and carry into your next game if
-- you don't spend them.
Economy.PlaytimeRewards = {
	{ Minutes = 5, Coins = 150 },
	{ Minutes = 10, Coins = 300 },
	{ Minutes = 15, Coins = 500 },
	{ Minutes = 20, Coins = 750 },
	{ Minutes = 30, Coins = 1200 },
	{ Minutes = 45, Coins = 2000, Boost = "LuckyBoost", BoostMinutes = 10 },
	{ Minutes = 60, Coins = 3500, Boost = "CoinsBoost", BoostMinutes = 10 },
}

Economy.DailyBoostDay = 7
Economy.DailyBoostMinutes = 15
Economy.VIPDailyMultiplier = 1.5

-- Multiplier for rewards that grow as you go deeper.
function Economy.StageScale(maxStage: number): number
	return Config.StageCoinMultiplier[math.clamp(maxStage, 1, #Config.StageCoinMultiplier)]
end

---------------------------------------------------------------------------
-- Putting it together: what a player's plunges do right now.
---------------------------------------------------------------------------
export type StatsInput = {
	Plunger: string,
	BagPlunger: string?, -- the bag's size follows this plunger (the strongest one they carry), so switching plungers doesn't change it
	Upgrades: { [string]: number },
	Gear: { string }, -- equipped
	HasPower2x: boolean, -- gamepass
	HasCoins2x: boolean, -- gamepass
	HasUnlimitedBag: boolean, -- Mega Tank gamepass (key kept for old saves)
	HasVIP: boolean?, -- VIP gamepass: bigger bag
	PowerBoost: boolean, -- 15-minute boost active
	CoinsBoost: boolean,
	LuckyBoost: boolean,
	Round: number, -- lobby round (1 = first time through)
}
export type Stats = {
	Power: number,
	Cooldown: number,
	CoinMultiplier: number,
	FindChance: number,
	RareBoost: number,
	BagSize: number, -- litres of water
	Liters: number, -- litres drained per plunge (follows the drain power)
	LiterBonus: number, -- multiplier on what each litre sells for (2x Coins, boosts, rounds)
	LiterScale: number, -- coins per litre shrink as litres per plunge grow (see below)
	CritChance: number,
	CritPower: number,
	WalkSpeed: number,
	Light: boolean,
}

-- Seconds between plunges: the plunger's own speed, made quicker by the
-- Plunge Speed upgrade (each level adds 10% more plunges per second).
function Economy.Cooldown(base: number, speedLevel: number): number
	local def = Economy.GetUpgrade("Speed")
	local per = if def then def.PerLevel else 0
	return math.max(base / (1 + per * speedLevel), 0.12)
end

function Economy.Stats(input: StatsInput): Stats
	local plunger = Config.Plungers[input.Plunger] or Config.Plungers[Config.DefaultPlunger]
	local function level(id: string): number
		return input.Upgrades[id] or 0
	end
	local function per(id: string): number
		local def = Economy.GetUpgrade(id)
		return if def then def.PerLevel else 0
	end
	local power = plunger.Power * (1 + per("Power") * level("Power"))
	local coins = plunger.CoinMultiplier * (1 + per("Coins") * level("Coins"))
	-- How much each plunge scoops: the plunger and the Golden Scoops
	-- upgrade. Passes and boosts make the water worth more instead, so
	-- they don't just fill the bag faster.
	local scoop = coins
	local luck = 1 + (plunger.Luck or 0) + per("Luck") * level("Luck")
	local walk = 1
	local light = false
	for _, id in input.Gear do
		local g = Economy.GetGear(id)
		if g then
			power *= g.Power or 1
			coins *= g.Coins or 1
			luck += g.Luck or 0
			walk *= g.WalkSpeed or 1
			light = light or g.Light == true
		end
	end
	if input.HasPower2x then
		power *= 2
	end
	if input.PowerBoost then
		power *= 2
	end
	if input.HasCoins2x then
		coins *= 2
	end
	if input.CoinsBoost then
		coins *= 2
	end
	coins *= 1 + Config.Rewards.RoundCoinBonus * math.max(0, input.Round - 1)
	local chance = Economy.FindChance * luck
	local rare = 1
	if input.LuckyBoost then
		chance *= Economy.LuckyBoostChance
		rare = Economy.LuckyBoostRare
	end
	-- Litres follow the drain power, so a plunger that drops the water 10x
	-- faster also shows 10x the litres (Basic: 5 L a plunge). The bag and
	-- the price per litre scale the other way, so a full bag still takes
	-- the same number of plunges and pays the same as before.
	local litres = Economy.LitersPerPlunge * power
	local scale = scoop / math.max(power, 0.001)
	local bagScale = scale
	local bagPlunger = input.BagPlunger and Config.Plungers[input.BagPlunger]
	if bagPlunger then
		-- Same upgrades, gear and boosts: only the plunger's own numbers differ.
		local ratio = (bagPlunger.Power / plunger.Power) / (bagPlunger.CoinMultiplier / plunger.CoinMultiplier)
		bagScale = scale / ratio
	end
	return {
		Power = power,
		Cooldown = Economy.Cooldown(plunger.Cooldown, level("Speed")),
		CoinMultiplier = coins,
		FindChance = math.min(chance, 0.5),
		RareBoost = rare,
		BagSize = math.floor(Economy.BagCapacity(level("Bag"), input.HasVIP == true, input.HasUnlimitedBag) / bagScale / 5 + 0.5) * 5,
		Liters = litres,
		LiterBonus = coins / math.max(scoop, 0.001),
		LiterScale = scale,
		CritChance = plunger.CritChance or 0,
		CritPower = plunger.CritPower or 1,
		WalkSpeed = walk,
		Light = light,
	}
end

-- Short number for the UI: 1234 -> "1.2K", 3500000 -> "3.5M".
function Economy.Short(n: number): string
	local abs = math.abs(n)
	local function fmt(v: number, suffix: string): string
		local text = if v >= 100 then string.format("%d", math.floor(v)) else string.format("%.1f", math.floor(v * 10) / 10)
		text = string.gsub(text, "%.0$", "")
		return text .. suffix
	end
	if abs >= 1e12 then
		return fmt(n / 1e12, "T")
	elseif abs >= 1e9 then
		return fmt(n / 1e9, "B")
	elseif abs >= 1e6 then
		return fmt(n / 1e6, "M")
	elseif abs >= 1e4 then
		return fmt(n / 1e3, "K")
	end
	return tostring(math.floor(n + 0.5))
end

return Economy
