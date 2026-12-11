--!strict
-- Everything sold for Robux, in one place.
--
-- HOW TO PUT AN ITEM ON SALE
--   1. On the Creator Dashboard (create.roblox.com > your experience >
--      Monetization), make a Pass (for "Pass" items) or a Developer
--      Product (for everything else) with the same name and price.
--   2. Paste its id into Id below. Items with Id = 0 show in the shop as
--      "Coming soon" and can't be bought (in Studio you can test them with
--      the free "Test" button instead).
--   3. Price here is only what the shop shows until Roblox tells it the
--      real price; the real price is always the one on the dashboard.
--
-- Kinds:
--   Pass        permanent gamepass (owned forever, checked with Roblox)
--   Product     repeatable developer product (boosts, coin packs...)
--   Unlock      developer product bought once and kept forever (saved in
--               the player's data): cosmetics and lobby customisation
--
-- Fair-play rules from the design brief: a free player can finish the
-- whole game; cosmetics never change power; boosts follow you between
-- lobbies; lobby customisation only shows in your own lobby.

local Shop = {}

export type Category = "Featured" | "Gamepasses" | "Boosts" | "Coins" | "Plungers" | "Cosmetics" | "Lobby" | "Booth"
export type ItemDef = {
	Key: string,
	Name: string,
	Description: string,
	Category: Category,
	Kind: "Pass" | "Product" | "Unlock",
	Id: number,
	Price: number,
	Icon: string, -- emoji on the card
	Color: Color3, -- card colour
	Duration: number?, -- seconds, for timed boosts
	Slot: string?, -- for cosmetics/lobby: which slot it equips into
	Requires: string?, -- only for owners of this pass key
}

local GOLD = Color3.fromRGB(255, 196, 60)
local PINK = Color3.fromRGB(255, 110, 170)
local BLUE = Color3.fromRGB(80, 170, 255)
local GREEN = Color3.fromRGB(90, 220, 130)
local PURPLE = Color3.fromRGB(170, 110, 255)
local ORANGE = Color3.fromRGB(255, 150, 60)
local TEAL = Color3.fromRGB(60, 210, 200)

Shop.Items = {
	-- Starter Pack: once per player, offered once you've cleared a stage
	-- (never on join), hidden once owned. What's inside: Shop.StarterPack.
	{ Key = "StarterPack", Name = "Starter Pack", Description = "A head start: a pile of coins, 15 min of 2x Coins, a Super Plunge and the Sparkle Trail. Once per player!", Category = "Featured", Kind = "Unlock", Id = 0, Price = 49, Icon = "\u{1F381}", Color = PINK },

	-- A. Permanent gamepasses
	{ Key = "VIP", Name = "VIP", Description = "+50% bag space, VIP name tag and chat colour, the VIP Velvet plunger skin and VIP trail, +50% daily rewards, and the VIP area on the tank.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 199, Icon = "\u{1F451}", Color = GOLD },
	{ Key = "Power2x", Name = "2x Plunging Power", Description = "Every plunge drains twice as much. Works with every plunger, forever.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 249, Icon = "\u{1F4AA}", Color = ORANGE },
	{ Key = "Coins2x", Name = "2x Coins", Description = "Your water and finds sell for twice as much, forever.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 149, Icon = "\u{1F4B0}", Color = GOLD },
	{ Key = "UnlimitedBag", Name = "Mega Tank", Description = "Triple bag space: carry 3x the water, so you sell less often.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 99, Icon = "\u{1F392}", Color = GREEN },
	{ Key = "AutoPlunge", Name = "Auto Plunge", Description = "Plunges for you while you stand in the water (at 60% of your normal speed), so you can look around. Toggle it on the HUD.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 299, Icon = "\u{1F916}", Color = BLUE },
	{ Key = "PremiumPlungers", Name = "Premium Plunger Collection", Description = "Three exclusive plunger skins with their own effects: Toxic, Lava and Frost. Looks only, no extra power.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 199, Icon = "\u{2728}", Color = PURPLE },
	{ Key = "ExtraSlot", Name = "Extra Gear Slot", Description = "Equip a second piece of gear at the same time.", Category = "Gamepasses", Kind = "Pass", Id = 0, Price = 149, Icon = "\u{2795}", Color = TEAL },

	-- B. Boosts (repeatable). Timed boosts stack: buying again adds time.
	{ Key = "CoinsBoost", Name = "2x Coins Boost", Description = "Water and finds sell for double for 15 minutes, in the game you are in.", Category = "Boosts", Kind = "Product", Id = 0, Price = 49, Icon = "\u{1F4B0}", Color = GOLD, Duration = 15 * 60 },
	{ Key = "PowerBoost", Name = "2x Power Boost", Description = "Double plunging power for 15 minutes, in the game you are in.", Category = "Boosts", Kind = "Product", Id = 0, Price = 79, Icon = "\u{1F4AA}", Color = ORANGE, Duration = 15 * 60 },
	{ Key = "LuckyBoost", Name = "Lucky Discovery", Description = "For 15 minutes: twice as many finds, and rare ones are 3x as likely.", Category = "Boosts", Kind = "Product", Id = 0, Price = 39, Icon = "\u{1F340}", Color = GREEN, Duration = 15 * 60 },
	{ Key = "SuperPlunge", Name = "Super Plunge", Description = "A giant golden plunger SLAM that drains 3% of the current stage at once. Saved until you use it.", Category = "Boosts", Kind = "Product", Id = 0, Price = 99, Icon = "\u{1F4A5}", Color = GOLD },
	{ Key = "EmergencyDrain", Name = "Emergency Drain", Description = "Instantly clears 10% of what's left of the current blockage. Saved until you use it.", Category = "Boosts", Kind = "Product", Id = 0, Price = 149, Icon = "\u{1F6A8}", Color = Color3.fromRGB(255, 80, 80) },

	-- Coin packs (repeatable). The amount grows with the deepest stage
	-- you've reached, so a pack is always worth about the same playtime.
	{ Key = "CoinsSmall", Name = "Small Coin Pack", Description = "A handful of coins.", Category = "Coins", Kind = "Product", Id = 0, Price = 49, Icon = "\u{1F4B0}", Color = GOLD },
	{ Key = "CoinsMedium", Name = "Medium Coin Pack", Description = "A bucket of coins.", Category = "Coins", Kind = "Product", Id = 0, Price = 199, Icon = "\u{1F4B0}", Color = GOLD },
	{ Key = "CoinsLarge", Name = "Large Coin Pack", Description = "A whole treasure chest.", Category = "Coins", Kind = "Product", Id = 0, Price = 499, Icon = "\u{1F48E}", Color = GOLD },
	{ Key = "CoinsHuge", Name = "Huge Coin Vault", Description = "A vault overflowing with coins.", Category = "Coins", Kind = "Product", Id = 0, Price = 999, Icon = "\u{1F3E6}", Color = GOLD },

	-- C. Exclusive cosmetics (Unlock = bought once, kept forever). Skins
	-- change how your plunger looks, never how strong it is.
	{ Key = "SkinGold", Name = "24K Gold Skin", Description = "Make any plunger solid shining gold.", Category = "Plungers", Kind = "Unlock", Id = 0, Price = 149, Icon = "\u{1F7E1}", Color = GOLD, Slot = "Skin" },
	{ Key = "SkinDiamond", Name = "Crystal Diamond Skin", Description = "Sparkling see-through diamond.", Category = "Plungers", Kind = "Unlock", Id = 0, Price = 199, Icon = "\u{1F48E}", Color = BLUE, Slot = "Skin" },
	{ Key = "SkinRainbow", Name = "Rainbow Skin", Description = "Cycles through every colour as you plunge.", Category = "Plungers", Kind = "Unlock", Id = 0, Price = 249, Icon = "\u{1F308}", Color = PINK, Slot = "Skin" },
	{ Key = "SkinGalaxy", Name = "Galaxy Skin", Description = "Deep space swirling with stars.", Category = "Plungers", Kind = "Unlock", Id = 0, Price = 299, Icon = "\u{1F30C}", Color = PURPLE, Slot = "Skin" },

	{ Key = "TrailBubbles", Name = "Bubble Trail", Description = "Leave a stream of soap bubbles behind you.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F4A6}", Color = BLUE, Slot = "Trail" },
	{ Key = "TrailRainbow", Name = "Rainbow Trail", Description = "A bright rainbow follows you everywhere.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 129, Icon = "\u{1F308}", Color = PINK, Slot = "Trail" },
	{ Key = "TrailSparkle", Name = "Sparkle Trail", Description = "Golden sparkles with every step.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{2728}", Color = GOLD, Slot = "Trail" },
	{ Key = "AuraGolden", Name = "Golden Aura", Description = "A warm golden glow surrounds you.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 149, Icon = "\u{1F31F}", Color = GOLD, Slot = "Aura" },
	{ Key = "AuraToxic", Name = "Toxic Aura", Description = "Bubbling green fumes. Lovely.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 149, Icon = "\u{2623}", Color = GREEN, Slot = "Aura" },
	{ Key = "TagPlungeKing", Name = "Name Tag: Plunge King", Description = "Show off the title PLUNGE KING over your head.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 49, Icon = "\u{1F3F7}", Color = ORANGE, Slot = "Tag" },
	{ Key = "TagRoyalty", Name = "Name Tag: Sewer Royalty", Description = "Show off the title SEWER ROYALTY over your head.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F3F7}", Color = PURPLE, Slot = "Tag" },
	{ Key = "HatCrown", Name = "Toilet Paper Crown", Description = "A regal crown made of toilet roll.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F9FB}", Color = Color3.fromRGB(240, 240, 240), Slot = "Hat" },
	{ Key = "HatDuck", Name = "Rubber Duck Hat", Description = "A rubber duck sits on your head. Squeak.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F986}", Color = GOLD, Slot = "Hat" },
	{ Key = "HatPlunger", Name = "Plunger Hat", Description = "A plunger stuck to your head. Fashion.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 59, Icon = "\u{1F6BD}", Color = Color3.fromRGB(236, 48, 64), Slot = "Hat" },
	{ Key = "AnimSpin", Name = "Spin Slam Animation", Description = "Spin round before every plunge.", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F300}", Color = TEAL, Slot = "Animation" },
	{ Key = "AnimDouble", Name = "Double Pump Animation", Description = "Two quick pumps per plunge (same power, more style).", Category = "Cosmetics", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{23EB}", Color = ORANGE, Slot = "Animation" },

	-- D. Lobby customisation (only shows in your own lobby).
	{ Key = "ToiletGold", Name = "Golden Toilet", Description = "Your lobby's giant toilet, in gold.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 199, Icon = "\u{1F6BD}", Color = GOLD, Slot = "Toilet" },
	{ Key = "ToiletMidnight", Name = "Midnight Toilet", Description = "Glossy black porcelain with silver trim.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F6BD}", Color = Color3.fromRGB(60, 60, 80), Slot = "Toilet" },
	{ Key = "ToiletBubblegum", Name = "Bubblegum Toilet", Description = "Pink! Very pink.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F6BD}", Color = PINK, Slot = "Toilet" },
	{ Key = "WaterGlitter", Name = "Glitter Water", Description = "Sparkles swirl through your lobby's water.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{2728}", Color = BLUE, Slot = "Water" },
	{ Key = "WaterNeon", Name = "Neon Water", Description = "Glowing neon water in every level.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 129, Icon = "\u{1F4A1}", Color = TEAL, Slot = "Water" },
	{ Key = "PipesGolden", Name = "Golden Pipes", Description = "Decorative golden pipes around your bathroom.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F527}", Color = GOLD, Slot = "Pipes" },
	{ Key = "ThemeNight", Name = "Night Theme", Description = "Your bathroom at midnight under the moon.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 149, Icon = "\u{1F319}", Color = Color3.fromRGB(70, 80, 160), Slot = "Theme" },
	{ Key = "ThemeSunset", Name = "Sunset Lighting", Description = "Warm golden-hour light in your bathroom.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F305}", Color = ORANGE, Slot = "Theme" },
	{ Key = "ThemeParty", Name = "Party Lighting", Description = "Colourful disco lights in your bathroom.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 99, Icon = "\u{1F389}", Color = PINK, Slot = "Theme" },
	{ Key = "MusicChill", Name = "Lobby Music: Chill", Description = "Relaxed tunes play in your lobby.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 49, Icon = "\u{1F3B5}", Color = TEAL, Slot = "Music" },
	{ Key = "MusicAdventure", Name = "Lobby Music: Adventure", Description = "Epic music for epic plunging.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 49, Icon = "\u{1F3BA}", Color = ORANGE, Slot = "Music" },
	{ Key = "EntranceFlush", Name = "Flush Entrance", Description = "Players arrive in your lobby with a swirl and a flush.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F300}", Color = BLUE, Slot = "Entrance" },
	{ Key = "EntranceConfetti", Name = "Confetti Entrance", Description = "Players arrive in your lobby in a burst of confetti.", Category = "Lobby", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F389}", Color = PINK, Slot = "Entrance" },

	-- The hub's Plunger Booth: start every game with a better plunger.
	-- Only sold there (Booth isn't a shop tab). Each one also owns every
	-- plunger below it, and coin prices above it slide down (see
	-- Economy.PlungerCost). Priced so each step costs about what a
	-- player would happily skip of the coin grind, and the top one is
	-- still a big ask (vault: not pay-to-win, the drain is still teamwork).
	{ Key = "StartWooden", Name = "Wooden Plunger", Description = "Start every game with the Wooden Plunger.", Category = "Booth", Kind = "Unlock", Id = 0, Price = 29, Icon = "\u{1FAB5}", Color = Color3.fromRGB(176, 120, 70) },
	{ Key = "StartProfessional", Name = "Professional Plunger", Description = "Start every game with the Professional Plunger.", Category = "Booth", Kind = "Unlock", Id = 0, Price = 79, Icon = "\u{1F6E0}", Color = BLUE },
	{ Key = "StartGolden", Name = "Golden Plunger", Description = "Start every game with the Golden Plunger.", Category = "Booth", Kind = "Unlock", Id = 0, Price = 199, Icon = "\u{1F7E1}", Color = GOLD },
	{ Key = "StartDiamond", Name = "Diamond Plunger", Description = "Start every game with the Diamond Plunger.", Category = "Booth", Kind = "Unlock", Id = 0, Price = 449, Icon = "\u{1F48E}", Color = TEAL },
	{ Key = "StartLegendary", Name = "Legendary Plunger", Description = "Start every game with the Legendary Plunger.", Category = "Booth", Kind = "Unlock", Id = 0, Price = 899, Icon = "\u{1F525}", Color = PURPLE },
} :: { ItemDef }

-- Booth item -> the plunger it starts you with.
Shop.StartPlungers = {
	StartWooden = "Wooden",
	StartProfessional = "Professional",
	StartGolden = "Golden",
	StartDiamond = "Diamond",
	StartLegendary = "Legendary",
} :: { [string]: string }

-- Free cosmetics that come with something else (not sold on their own).
--   Source: the pass key that gives it, or "Achievement".
Shop.Bonus = {
	{ Key = "TrailVIP", Name = "VIP Trail", Slot = "Trail", Source = "VIP" },
	{ Key = "SkinToxic", Name = "Toxic Skin", Slot = "Skin", Source = "PremiumPlungers" },
	{ Key = "SkinLava", Name = "Lava Skin", Slot = "Skin", Source = "PremiumPlungers" },
	{ Key = "SkinFrost", Name = "Frost Skin", Slot = "Skin", Source = "PremiumPlungers" },
}

-- How each plunger skin looks. Skins only change looks, never power.
--   Effect: "Rainbow" (colour cycles), "Sparkle", "Bubbles", "Fire", "Snow"
export type SkinDef = { Stick: Color3, Cup: Color3, StickMaterial: Enum.Material, CupMaterial: Enum.Material, Effect: string?, EffectColor: Color3? }
Shop.Skins = {
	SkinGold = { Stick = Color3.fromRGB(255, 200, 60), Cup = Color3.fromRGB(255, 176, 40), StickMaterial = Enum.Material.Foil, CupMaterial = Enum.Material.Foil, Effect = "Sparkle", EffectColor = Color3.fromRGB(255, 230, 140) },
	SkinDiamond = { Stick = Color3.fromRGB(210, 245, 255), Cup = Color3.fromRGB(150, 230, 255), StickMaterial = Enum.Material.Glass, CupMaterial = Enum.Material.Glass, Effect = "Sparkle", EffectColor = Color3.fromRGB(200, 250, 255) },
	SkinRainbow = { Stick = Color3.fromRGB(255, 255, 255), Cup = Color3.fromRGB(255, 80, 80), StickMaterial = Enum.Material.SmoothPlastic, CupMaterial = Enum.Material.Neon, Effect = "Rainbow" },
	SkinGalaxy = { Stick = Color3.fromRGB(30, 20, 60), Cup = Color3.fromRGB(90, 50, 180), StickMaterial = Enum.Material.Neon, CupMaterial = Enum.Material.Neon, Effect = "Sparkle", EffectColor = Color3.fromRGB(220, 200, 255) },
	-- Royal purple velvet cup on a gold stick (not to be mixed up with the
	-- all-gold 24K skin), with pink-violet sparkles.
	SkinVIP = { Stick = Color3.fromRGB(255, 196, 60), Cup = Color3.fromRGB(110, 24, 120), StickMaterial = Enum.Material.Foil, CupMaterial = Enum.Material.Fabric, Effect = "Sparkle", EffectColor = Color3.fromRGB(230, 140, 255) },
	SkinToxic = { Stick = Color3.fromRGB(40, 50, 40), Cup = Color3.fromRGB(120, 255, 60), StickMaterial = Enum.Material.Metal, CupMaterial = Enum.Material.Neon, Effect = "Bubbles", EffectColor = Color3.fromRGB(150, 255, 90) },
	SkinLava = { Stick = Color3.fromRGB(50, 30, 30), Cup = Color3.fromRGB(255, 110, 30), StickMaterial = Enum.Material.Basalt, CupMaterial = Enum.Material.Neon, Effect = "Fire" },
	SkinFrost = { Stick = Color3.fromRGB(200, 236, 255), Cup = Color3.fromRGB(140, 210, 255), StickMaterial = Enum.Material.Ice, CupMaterial = Enum.Material.Glass, Effect = "Snow", EffectColor = Color3.fromRGB(240, 250, 255) },
} :: { [string]: SkinDef }

-- Trails and auras: colours.
Shop.Trails = {
	TrailBubbles = ColorSequence.new(Color3.fromRGB(180, 230, 255), Color3.fromRGB(255, 255, 255)),
	TrailRainbow = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 230, 120)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
	}),
	TrailSparkle = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 180, 40)),
	TrailVIP = ColorSequence.new(Color3.fromRGB(255, 210, 80), Color3.fromRGB(150, 40, 200)),
}
Shop.Auras = {
	AuraGolden = Color3.fromRGB(255, 210, 90),
	AuraToxic = Color3.fromRGB(130, 255, 80),
}
Shop.Tags = {
	TagPlungeKing = { Text = "PLUNGE KING", Color = Color3.fromRGB(255, 150, 60) },
	TagRoyalty = { Text = "SEWER ROYALTY", Color = Color3.fromRGB(190, 130, 255) },
}
Shop.VIPColor = Color3.fromRGB(255, 206, 64)

-- Coin packs: coins = Base x the stage multiplier of your deepest stage.
-- Each rung must give more coins per Robux than the one below it (checked
-- by Shop.CheckLadder when the server starts); the "+X% bonus" and
-- "BEST VALUE" labels are worked out from these numbers, never typed.
-- Fixed amounts (they no longer grow with depth). The Huge vault is 120%
-- of the Legendary Plunger's price; the others keep the same ladder.
Shop.CoinPacks = { CoinsSmall = 80000, CoinsMedium = 400000, CoinsLarge = 1350000, CoinsHuge = 3360000 }
Shop.CoinLadder = { "CoinsSmall", "CoinsMedium", "CoinsLarge", "CoinsHuge" }

-- What's in the Starter Pack (coins grow with your deepest stage, like
-- the coin packs).
-- It's permanent: after buying it you also start every game with
-- StartCoins.
Shop.StarterPack = {
	Coins = 6000,
	StartCoins = 6000,
	Boost = "CoinsBoost",
	BoostSeconds = 15 * 60,
	SuperPlunges = 1,
	Trail = "TrailSparkle",
}

-- Unprompted offers (only the Starter Pack for now). Shown a few seconds
-- after you clear a stage, at most once per server, at most MaxShows times
-- ever, with at least GapHours between shows. Always dismissible.
Shop.Offer = { Key = "StarterPack", MaxShows = 3, GapHours = 20, DelayAfterClear = 9 }
-- Super Plunge drains this share of the current stage's total work.
Shop.SuperPlungeShare = 0.03
-- Emergency Drain clears this share of the work left in the current stage.
Shop.EmergencyDrainShare = 0.1
-- Auto Plunge runs at this fraction of your normal plunge speed.
Shop.AutoPlungeRate = 0.6

-- Music for the lobby music items (any audio id you're allowed to use).
Shop.Music = {
	MusicChill = "rbxassetid://9046862941", -- "Sunset Chill" (APM, free Creator Store audio)
	MusicAdventure = "rbxassetid://113554213644551", -- "Fantastic Race" (APM, free Creator Store audio)
}

Shop.Categories = { "Featured", "Gamepasses", "Boosts", "Coins", "Plungers", "Cosmetics", "Lobby" }
Shop.CategoryNames = {
	Featured = "Featured",
	Gamepasses = "Gamepasses",
	Boosts = "Boosts",
	Coins = "Coins",
	Plungers = "Plungers",
	Cosmetics = "Cosmetics",
	Lobby = "Lobby",
}

local byKey: { [string]: ItemDef } = {}
for _, item in Shop.Items do
	byKey[item.Key] = item
end

-- Coins per Robux for a coin pack at a price (live price if known).
local function rate(key: string, price: number): number
	return (Shop.CoinPacks[key] or 0) / math.max(price, 1)
end

-- "+X%" more coins per Robux than the smallest pack, worked out from the
-- real numbers. prices: live prices by key (missing ones use Price).
function Shop.CoinBonus(key: string, prices: { [string]: number }?): number
	local first = Shop.CoinLadder[1]
	local function priceOf(k: string): number
		local item = byKey[k]
		return (prices and prices[k]) or (if item then item.Price else 1)
	end
	local base = rate(first, priceOf(first))
	if base <= 0 or not Shop.CoinPacks[key] then
		return 0
	end
	return math.floor((rate(key, priceOf(key)) / base - 1) * 100 + 0.5)
end

-- The coin pack with the most coins per Robux.
function Shop.BestValue(prices: { [string]: number }?): string
	local best, bestBonus = Shop.CoinLadder[1], -1
	for _, k in Shop.CoinLadder do
		local b = Shop.CoinBonus(k, prices)
		if b > bestBonus then
			best, bestBonus = k, b
		end
	end
	return best
end

-- Problems with the coin ladder (empty when every rung is better value
-- than the one below). Vault: "Robux Price Points and Offer Design".
function Shop.CheckLadder(prices: { [string]: number }?): { string }
	local problems = {}
	local last = -math.huge
	for _, k in Shop.CoinLadder do
		local b = Shop.CoinBonus(k, prices)
		if b <= last then
			table.insert(problems, `{k} is not better value than the pack below it`)
		end
		last = b
	end
	return problems
end

-- Coin packs (and the Starter Pack, which has coins in it) are only sold
-- during a game: every game starts with 0 coins, so coins bought in the hub
-- would be gone before they could be spent.
function Shop.GameOnly(key: string): boolean
	local item = byKey[key]
	return Shop.CoinPacks[key] ~= nil or key == "StarterPack" or (item ~= nil and item.Kind == "Product")
end

-- Permanent (passes, cosmetics, lobby items, the Starter Pack, the
-- Plunger Booth) or only for the game you're in (boosts, Super Plunges,
-- Emergency Drains and coin packs: every game starts fresh).
function Shop.Permanent(key: string): boolean
	local item = byKey[key]
	return item ~= nil and item.Kind ~= "Product"
end

function Shop.Get(key: string): ItemDef?
	return byKey[key]
end

-- Finds the item for a pass or product id (0 never matches).
function Shop.FindById(kind: "Pass" | "Product", id: number): ItemDef?
	if id == 0 then
		return nil
	end
	for _, item in Shop.Items do
		local isPass = item.Kind == "Pass"
		if (kind == "Pass") == isPass and item.Id == id then
			return item
		end
	end
	return nil
end

-- Every cosmetic for a slot (sold and bonus), for the wardrobe.
function Shop.ForSlot(slot: string): { { Key: string, Name: string } }
	local list = {}
	for _, item in Shop.Items do
		if item.Slot == slot then
			table.insert(list, { Key = item.Key, Name = item.Name })
		end
	end
	for _, b in Shop.Bonus do
		if b.Slot == slot then
			table.insert(list, { Key = b.Key, Name = b.Name })
		end
	end
	return list
end

function Shop.SlotOf(key: string): string?
	local item = byKey[key]
	if item then
		return item.Slot
	end
	for _, b in Shop.Bonus do
		if b.Key == key then
			return b.Slot
		end
	end
	return nil
end

return Shop
