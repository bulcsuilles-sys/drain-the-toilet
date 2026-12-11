--!strict
-- Image icons for the UI and the inventory. These are private images on the
-- creator's Roblox account (generated art, not part of this repository).
-- An empty string means "no image yet": the UI then falls back to its emoji.

local Icons = {}

local function id(n: string): string
	return if n == "" then "" else "rbxassetid://" .. n
end

Icons.UI = {
	Shop = id("137292592673350"),
	Upgrades = id("88614692124340"),
	Quests = id("120398987922859"),
	Lobby = id("83377101517425"),
	Dive = id("74067298480779"),
	Auto = id("71903080162011"),
	Super = id("124820518997870"),
	Drain = id("117401373362089"),
	Coin = id("135969889469261"),
	Bag = id("87322061322847"),
	Treasure = id("114109271293278"),
	Settings = id("74003765896553"),
	VIP = id("95655965640445"),
	DailyChest = id("126005903021825"),
	StarterPack = id("93729466568071"),
}

-- Inventory icons, by plunger key in Config.Plungers.
Icons.Plungers = {
	Basic = id("132665874440908"),
	Wooden = id("94665758817771"),
	Professional = id("123554184955080"),
	Golden = id("111377653642828"),
	Diamond = id("106737275775769"),
	Legendary = id("80944395106377"),
	Duck = id("112525540721275"),
	Royal = id("92394887326666"),
	Supporter = id("135419392061564"),
}

-- Shop card pictures, by item key in Shop.Items.
Icons.Shop = {
	StarterPack = id("80945179627341"),
	VIP = id("126420689708356"),
	Power2x = id("124120886719036"),
	Coins2x = id("79398012530025"),
	UnlimitedBag = id("85808427030705"),
	AutoPlunge = id("119668346117099"),
	PremiumPlungers = id("84740527800507"),
	ExtraSlot = id("99791848245977"),
	CoinsBoost = id("91881490464151"),
	PowerBoost = id("81790451401394"),
	LuckyBoost = id("74139035141208"),
	SuperPlunge = id("125598914002246"),
	EmergencyDrain = id("71090686376206"),
	CoinsSmall = id("126259227956453"),
	CoinsMedium = id("130171453333038"),
	CoinsLarge = id("88607050103811"),
	CoinsHuge = id("139269570566724"),
	SkinGold = id("119107274314354"),
	SkinDiamond = id("128258849733894"),
	SkinRainbow = id("140003756068972"),
	SkinGalaxy = id("134992843869067"),
	TrailBubbles = id("129146995148674"),
	TrailRainbow = id("76428463647654"),
	TrailSparkle = id("133682085683239"),
	AuraGolden = id("123728694889666"),
	AuraToxic = id("96464400873316"),
	TagPlungeKing = id("136989349974414"),
	TagRoyalty = id("82953435201828"),
	HatCrown = id("110714758135338"),
	HatDuck = id("71112809201117"),
	HatPlunger = id("135338709063831"),
	AnimSpin = id("80703008333610"),
	AnimDouble = id("72040633144942"),
	ToiletGold = id("124559117517449"),
	ToiletMidnight = id("90823336040864"),
	ToiletBubblegum = id("135758621361501"),
	WaterGlitter = id("109113928192471"),
	WaterNeon = id("97535251584471"),
	PipesGolden = id("136107583916575"),
	ThemeNight = id("123790218269413"),
	ThemeSunset = id("83718828923212"),
	ThemeParty = id("133796347041209"),
	MusicChill = id("117886312861549"),
	MusicAdventure = id("84509262541481"),
	EntranceFlush = id("82966752020876"),
	EntranceConfetti = id("132378665846863"),
	StartWooden = id("77817069809101"),
	StartProfessional = id("111175550341088"),
	StartGolden = id("138292136919747"),
	StartDiamond = id("93743739520304"),
	StartLegendary = id("79732162625362"),
}

-- Upgrade pictures, by upgrade id in Economy.Upgrades.
Icons.Upgrades = {
	Power = id("90844703759202"),
	Speed = id("89608138416373"),
	Coins = id("84019975529370"),
	Luck = id("139683303015591"),
	Bag = id("88259826567769"),
}

-- Gear pictures, by gear id in Economy.Gear. Missing ones show their emoji.
Icons.Gear = {
	Boots = id("75570540001103"),
	Gloves = id("119068389610816"),
}

function Icons.Get(name: string): string
	return (Icons.UI :: any)[name] or ""
end

return Icons
