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

function Icons.Get(name: string): string
	return (Icons.UI :: any)[name] or ""
end

return Icons
