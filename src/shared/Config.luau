--!strict
-- Every tunable number for the game lives here, so balancing never means
-- hunting through scripts. Lives in ReplicatedStorage > Shared > Config.
--
-- Units are Roblox studs. A default character is about 5 studs tall.

local Config = {}

Config.GameName = "Drain the Toilet"

-- Developer switches. Leave these on while building in Studio.
Config.Debug = {
	-- Remove the default "Baseplate" and "SpawnLocation" from the place at
	-- runtime, so they don't poke through the bathroom floor.
	RemoveDefaultBaseplate = true,
	-- Print what the server is doing to the Output window.
	Verbose = true,
	-- Multiplies plunge power, but only when playing in Studio. Set it to
	-- something like 10 to race through the stages while testing.
	StudioPowerMultiplier = 1,
}

-- Saving player and lobby progress (DataStoreService).
Config.Save = {
	StoreName = "PlayerData_v1",
	LobbyStoreName = "Lobbies_v1",
	Interval = 90, -- seconds between autosaves
	-- A save locked by another server longer ago than this is taken over
	-- (that server probably crashed).
	LockTimeout = 60,
	-- Try to save while testing in Studio. Needs Game Settings > Security >
	-- Enable Studio Access to API Services; without it nothing is saved.
	InStudio = true,
}

-- Lobbies. Every player has their own toilet on a private (reserved)
-- server, with its own saved progress. Friends join by invite.
-- Also set Max Players to 4 in Game Settings > Places so Roblox never
-- puts more people in one server.
-- The hub everyone loads into: a giant restroom with flush-pipe portals.
-- In Studio it is built next to the toilet (both in one play session).
Config.Hub = {
	Origin = Vector3.new(0, 0, 4000), -- floor centre of the hub room
	Portals = 6,
	PadRadius = 7.5, -- stand within this of a portal pad's centre
	QueueSeconds = 20, -- how long a portal waits for more players
	FullCountdown = 3, -- seconds before leaving once the group is full
}

-- Timed runs and the global "fastest full drain" leaderboard.
Config.Runs = {
	StoreName = "FastestRuns_v1", -- OrderedDataStore: userId -> best seconds
	BoardSize = 10,
	MinSeconds = 120, -- anything faster is ignored (exploit guard; not in Studio)
	RefreshSeconds = 60, -- how often hubs reload the board
}

Config.Lobby = {
	MaxPlayers = 4,
	SaveInterval = 60, -- seconds between lobby progress saves
	-- Seconds a player waits on a public server before being sent to their
	-- own toilet (gives the "Join friend" buttons a moment).
	HubDelay = 4,
}

-- The giant bathroom and toilet. Everything is built from code at runtime,
-- so you only see it after pressing Play.
Config.World = {
	FloorY = 0, -- top of the bathroom floor

	-- The bowl is a hemisphere. Its centre sits at rim height.
	BowlCenter = Vector3.new(0, 150, 0),
	BowlRadius = 90, -- inside radius of the bowl
	BowlThickness = 8,
	DrainRadius = 14, -- hole at the very bottom (the way down in Phase 2)

	RimTubeRadius = 6, -- the rounded porcelain lip
	SeatThickness = 6,
	SeatInnerRadius = 86, -- overhangs the bowl a little, like a real seat
	SeatOuterRadius = 120,

	TankWidth = 250,
	TankHeight = 210,
	TankDepth = 80,

	-- Falling below this height outside the bowl sends you back to the seat.
	ReturnBelowY = 25,
	-- Anything that falls below this is lost in the void: back to the seat.
	VoidY = -900,
}

-- Everything under the bathroom floor, top to bottom. It is all one
-- connected space: bowl -> drain pipe -> Pipe Junction -> shaft -> Sewer.
-- The drain pipe and shaft are centred under the bowl (X/Z of BowlCenter).
Config.Underground = {
	DrainPipeRadius = 14, -- inside radius; matches World.DrainRadius
	DrainPipeTopY = 62, -- just under the bottom of the bowl

	Junction = {
		Radius = 76, -- inside radius of the round chamber
		CeilingY = -40, -- underside of the ceiling
		FloorY = -120, -- top of the floor
	},

	ShaftRadius = 14, -- from the Junction floor down into the Sewer roof

	Sewer = {
		-- The tunnel runs along X. The shaft drops in at X = 0.
		MinX = -48,
		MaxX = 336,
		HalfWidth = 36, -- wall to wall is 72 studs
		WallTopY = -180, -- straight walls up to here, then a round arch
		WalkwayY = -208, -- top of the raised walkways along both walls
		ChannelHalfWidth = 22, -- the sunken middle channel
		FloorY = -226, -- bottom of the channel
		-- The drain in the channel floor near the east end: the way down
		-- into the Caverns once the Sewer is cleared.
		DrainX = 300,
	},

	-- Everything below the Sewer is stacked straight down under its drain
	-- (X = Sewer.DrainX, Z = BowlCenter.Z), joined by short round shafts.
	--   Shaft2: Sewer channel  -> Caverns roof
	--   Shaft3: Caverns floor  -> Deep Drainage roof
	--   Shaft4: Deep floor     -> The Bottom's roof
	Caverns = {
		Radius = 132, -- a huge round cave
		CeilingY = -300,
		FloorY = -410,
	},
	Deep = {
		Radius = 96, -- the riveted steel cistern full of giant pipes
		CeilingY = -480,
		FloorY = -590,
	},
	Bottom = {
		Radius = 110, -- the ancient chamber at the very bottom
		CeilingY = -660,
		FloorY = -740,
	},
}

-- The stages, top to bottom. The shared water level drops through each one
-- in turn. When a stage is cleared its gate (a grate over the hole in its
-- floor) bursts open and the water rushes down into the next stage.
--   TopY / EndY: water height when the stage starts / is fully drained.
--   Work:        plunges (times plunger power) needed to drain it.
export type StageDef = {
	Name: string,
	TopY: number,
	EndY: number,
	Work: number,
	Gate: string?, -- name of the gate model that opens when cleared
}
Config.Stages = {
	{ Name = "The Bowl", TopY = 140, EndY = 66, Work = 800, Gate = "BowlGrate" },
	{ Name = "Pipe Junction", TopY = -45, EndY = -118, Work = 9000, Gate = "JunctionGrate" },
	{ Name = "The Sewer", TopY = -151, EndY = -224, Work = 56000, Gate = "SewerGrate" },
	{ Name = "Underground Caverns", TopY = -306, EndY = -408, Work = 300000, Gate = "CavernGrate" },
	{ Name = "Deep Drainage", TopY = -486, EndY = -588, Work = 1430000, Gate = "DeepGrate" },
	{ Name = "The Bottom", TopY = -666, EndY = -736, Work = 7500000 },
} :: { StageDef }

-- How the water looks and moves. Where it is comes from Config.Stages.
Config.Water = {
	-- Players stand on an invisible floor this far below the surface,
	-- so they wade waist-deep.
	WadeDepth = 3.3,
	-- Rippling pool-light texture on the water and the floor under it
	-- (UnderwaterController). Empty = none.
	CausticsId = "rbxassetid://108493181757890",
	-- How quickly the visible water catches up with the real level.
	-- Higher is snappier, lower is smoother.
	FollowSpeed = 1.2,
	RefillFollowSpeed = 0.45,

	-- Swirl speed in radians per second.
	SwirlBase = 0.12,
	SwirlPerPlunge = 0.05,
	SwirlMilestone = 2.2,
	SwirlMax = 3,
	SwirlDecay = 0.6, -- how fast extra swirl fades (per second)
}

-- How the blockages break up. (How much work each stage takes is in
-- Config.Stages; see docs/pacing.md for how those numbers were chosen.)
Config.Drain = {
	MilestoneEvery = 0.1, -- a clog chunk breaks loose every 10%
	-- After a stage is cleared: seconds until its gate bursts open, and
	-- until the water starts dropping into the next stage.
	GateOpenDelay = 1.5,
	NextStageDelay = 3,
}

-- Plungers. Buy them with coins in the Plunger shop (Order is the order
-- they unlock in: you need the one before to buy the next). Cost = 0 and
-- no Order means it can't be bought (you win it or get it another way).
--   Power           work per plunge (before upgrades)
--   Cooldown        seconds between plunges
--   CoinMultiplier  coins per plunge
--   CritChance / CritPower   special ability: a chance for a plunge to hit
--                   CritPower times as hard ("MEGA PLUNGE!")
--   Luck            special ability: extra chance of dredging up finds
export type PlungerDef = {
	DisplayName: string,
	Description: string,
	Power: number,
	Cooldown: number,
	CoinMultiplier: number,
	Cost: number,
	Order: number?,
	CritChance: number?,
	CritPower: number?,
	Luck: number?,
	StickColor: Color3,
	CupColor: Color3,
	StickMaterial: Enum.Material,
	CupMaterial: Enum.Material?,
	Glow: Color3?, -- sparkles on the cup
}

-- The 3D throne in the Throne Vault (a private Model asset; 0 = use the
-- simple part-built throne). Height in studs; yaw turns it to face the hall.
Config.ThroneModelId = 94980166687732
Config.ThroneModelHeight = 28
Config.ThroneModelYaw = 0

Config.DefaultPlunger = "Basic"

-- The free Supporter reward (hub booth + the FREE button): join the group
-- and get the Supporter Plunger plus coins at the start of every game
-- (enough for 2-3 first upgrades). GroupId 0 = the group isn't made yet;
-- set it here once it exists. Roblox doesn't let games like themselves or
-- reward likes/favourites, so those buttons only ask nicely.
Config.Supporter = {
	GroupId = 0,
	Plunger = "Supporter",
	StartCoins = 150,
	Unlock = "GroupSupporter", -- the Unlocks key that marks it claimed
}
Config.Plungers = {
	Basic = {
		DisplayName = "Basic Plunger",
		Description = "Trusty red rubber. Everyone starts somewhere.",
		Power = 1, Cooldown = 0.8, CoinMultiplier = 1, Cost = 0, Order = 1,
		StickColor = Color3.fromRGB(176, 120, 74), CupColor = Color3.fromRGB(236, 48, 64), StickMaterial = Enum.Material.Wood,
	},
	Wooden = {
		DisplayName = "Wooden Plunger",
		Description = "A sturdy oak handle and a thicker cup.",
		Power = 2.5, Cooldown = 0.68, CoinMultiplier = 1.1, Cost = 1500, Order = 2,
		StickColor = Color3.fromRGB(140, 96, 60), CupColor = Color3.fromRGB(120, 80, 50), StickMaterial = Enum.Material.WoodPlanks, CupMaterial = Enum.Material.Wood,
	},
	Professional = {
		DisplayName = "Professional Plunger",
		Description = "What real plumbers use. Steel shaft, industrial cup.",
		Power = 6, Cooldown = 0.58, CoinMultiplier = 1.25, Cost = 12000, Order = 3,
		StickColor = Color3.fromRGB(170, 180, 190), CupColor = Color3.fromRGB(40, 40, 46), StickMaterial = Enum.Material.Metal,
	},
	Golden = {
		DisplayName = "Golden Plunger",
		Description = "Solid gold. Every plunge pays a little extra.",
		Power = 15, Cooldown = 0.5, CoinMultiplier = 1.5, Cost = 90000, Order = 4,
		StickColor = Color3.fromRGB(255, 200, 60), CupColor = Color3.fromRGB(255, 176, 40), StickMaterial = Enum.Material.Foil, CupMaterial = Enum.Material.Foil,
		Glow = Color3.fromRGB(255, 220, 120),
	},
	Diamond = {
		DisplayName = "Diamond Plunger",
		Description = "Diamond-hard. 5% of plunges are MEGA plunges (x4).",
		Power = 40, Cooldown = 0.43, CoinMultiplier = 1.75, Cost = 600000, Order = 5,
		CritChance = 0.05, CritPower = 4,
		StickColor = Color3.fromRGB(200, 240, 255), CupColor = Color3.fromRGB(120, 220, 255), StickMaterial = Enum.Material.Glass, CupMaterial = Enum.Material.Glass,
		Glow = Color3.fromRGB(170, 240, 255),
	},
	Legendary = {
		DisplayName = "Legendary Plunger",
		Description = "Forged in the deep. 8% MEGA plunges (x5) and lucky finds.",
		Power = 100, Cooldown = 0.37, CoinMultiplier = 2, Cost = 3500000, Order = 6,
		CritChance = 0.08, CritPower = 5, Luck = 0.25,
		StickColor = Color3.fromRGB(60, 30, 90), CupColor = Color3.fromRGB(255, 80, 200), StickMaterial = Enum.Material.Neon, CupMaterial = Enum.Material.SmoothPlastic,
		Glow = Color3.fromRGB(255, 120, 230),
	},
	Duck = {
		DisplayName = "Rubber Duck Plunger",
		Description = "Special: earned by completing the Finds collection. +50% find luck. Squeak!",
		Power = 15, Cooldown = 0.5, CoinMultiplier = 1.5, Cost = 0,
		Luck = 0.5,
		StickColor = Color3.fromRGB(255, 204, 40), CupColor = Color3.fromRGB(255, 120, 30), StickMaterial = Enum.Material.SmoothPlastic,
		Glow = Color3.fromRGB(255, 230, 120),
	},
	Supporter = {
		DisplayName = "Supporter Plunger",
		Description = "Special: free for members of the Drain the Toilet group. A bit stronger and faster than the Basic one.",
		Power = 1.6, Cooldown = 0.72, CoinMultiplier = 1.05, Cost = 0,
		StickColor = Color3.fromRGB(255, 255, 255), CupColor = Color3.fromRGB(255, 70, 160), StickMaterial = Enum.Material.SmoothPlastic,
		Glow = Color3.fromRGB(255, 140, 210),
	},
	-- The King Plunger: claim it at the Throne in 3 finished games and it's
	-- yours forever, in its own hotbar slot (see Config.King). A free
	-- player's best plunger in one game is the Legendary (Power 100,
	-- 0.37 s, x2 coins, 8% MEGA x5), so the King is only a bit better.
	Royal = {
		DisplayName = "King Plunger",
		Description = "Special: claimed at the Throne in 3 finished games. Yours forever, in its own slot. 9% MEGA plunges (x5).",
		Power = 110, Cooldown = 0.35, CoinMultiplier = 2.2, Cost = 0,
		CritChance = 0.09, CritPower = 5, Luck = 0.3,
		StickColor = Color3.fromRGB(255, 196, 60), CupColor = Color3.fromRGB(150, 40, 200), StickMaterial = Enum.Material.Foil,
		Glow = Color3.fromRGB(255, 210, 100),
	},
} :: { [string]: PlungerDef }

-- Coins from plunging are worth more the deeper you are (index = stage).
Config.StageCoinMultiplier = { 1, 2, 4, 9, 20, 45 }

Config.Rewards = {
	CoinsPerPlunge = 1, -- times plunger, upgrades and the stage multiplier
	MilestoneBonus = 25, -- every 10%, to everyone, times the stage multiplier
	StageBonus = { 250, 600, 1500, 4000, 10000, 0 }, -- to everyone, per stage cleared
	DrainedBonus = 25000, -- extra, for draining the whole toilet
	FinaleCoins = 50000, -- touching the Royal Plunger in the Throne Vault
	-- Each round after the first (the owner chose to flush again) pays
	-- this much more, so replaying is worth it.
	RoundCoinBonus = 0.25,
}

-- The plunger you win at the very bottom.
Config.FinalePlunger = "Royal"

-- The King Plunger quest: finish the game (drain it all) this many times
-- and claim the plunger at the Throne this many times (once per game).
-- Then it's kept forever in its own hotbar slot: slot 2, or 3 for VIPs
-- (the VIP plunger has slot 2).
Config.King = { Plunger = "Royal", Finishes = 3, Pickups = 3 }

-- Lost things that went down the toilet. Touch one to keep it forever
-- (saved per player once saving arrives in Phase 3). Each only becomes
-- reachable once the water has dropped below it.
--   Secret = true: tucked away off the obvious path, no sparkle beam.
export type TreasureDef = {
	Id: string,
	Name: string,
	Stage: number,
	Position: Vector3, -- where it rests (bottom centre)
	Yaw: number, -- degrees
	Coins: number,
	Secret: boolean,
}
Config.Treasures = {
	-- Only a few, so each one feels special. One on every level, plus two
	-- hidden secrets. They pay coins on the spot, but not so much that you
	-- skip the grind: about a minute or two of plunging at that depth,
	-- and deeper ones are worth more.
	{ Id = "Ring", Name = "Lost Wedding Ring", Stage = 1, Position = Vector3.new(-26, 68.9, 29), Yaw = 30, Coins = 75, Secret = false },
	{ Id = "Phone", Name = "Dropped Phone", Stage = 2, Position = Vector3.new(-48, -120, 22), Yaw = -20, Coins = 250, Secret = false },
	{ Id = "Watch", Name = "Gold Watch", Stage = 3, Position = Vector3.new(214, -226, -4), Yaw = 15, Coins = 800, Secret = false },
	{ Id = "Chest", Name = "Pirate Treasure", Stage = 3, Position = Vector3.new(280, -208, -44), Yaw = 0, Coins = 2000, Secret = true },
	{ Id = "Geode", Name = "Glowing Geode", Stage = 4, Position = Vector3.new(206, -338, 76.1), Yaw = 30, Coins = 3500, Secret = false },
	{ Id = "DiverHelmet", Name = "Diver's Helmet", Stage = 5, Position = Vector3.new(221.2, -528, 45.5), Yaw = 60, Coins = 9000, Secret = false },
	{ Id = "AncientPlunger", Name = "Ancient Plunger", Stage = 6, Position = Vector3.new(281.9, -740, -67.6), Yaw = 0, Coins = 22000, Secret = false },
	{ Id = "KingsCrown", Name = "Sewer King's Crown", Stage = 6, Position = Vector3.new(215, -702, -22.8), Yaw = 0, Coins = 50000, Secret = true },
} :: { TreasureDef }

-- Where you have to be to plunge: in the water, inside the bowl.
Config.Plunge = {
	-- How far above / below the water surface your character can be.
	AboveSurface = 9,
	BelowSurface = 8,
	-- Extra room past the water's edge (server is a bit more forgiving
	-- than the client, to allow for lag).
	EdgeSlack = 6,
	ServerSlack = 6,
	-- How far the plunger pushes down when you plunge (studs).
	StrokeLength = 0.9,
	-- Plunger tilt: 0 = straight down, 1 = 45 degrees forward.
	ForwardLean = 0.7,
}

-- Sounds. These use sounds that ship with every Roblox client so they work
-- straight away. Swap in your own uploaded asset ids ("rbxassetid://123")
-- whenever you have better ones.
export type SoundDef = { Id: string, Volume: number, Speed: number }
-- Background song, quiet and looping everywhere (hub and toilets). It
-- steps aside while a bought Lobby Music track plays, and dips under the
-- login greeting.
Config.Music = {
	Id = "rbxassetid://138717381480101", -- "Toy Parade"
	Volume = 0.08,
}

Config.Sounds = {
	-- Plunge = a wet slap into the water plus the rubber cup's suction pop.
	Plunge = { Id = "rbxassetid://9125703162", Volume = 0.6, Speed = 1.1 },
	PlungePop = { Id = "rbxassetid://9119210557", Volume = 0.35, Speed = 1.2 },
	PlungeOther = { Id = "rbxassetid://9125702803", Volume = 0.3, Speed = 1.05 },
	Coin = { Id = "rbxassetid://130378474223829", Volume = 0.35, Speed = 1 },
	Milestone = { Id = "rbxassetid://86074928120719", Volume = 0.8, Speed = 0.9 },
	MilestoneWhoosh = { Id = "rbxasset://sounds/swoosh.wav", Volume = 0.6, Speed = 0.6 },
	Splash = { Id = "rbxassetid://9119481909", Volume = 0.6, Speed = 1 },
	NotInWater = { Id = "rbxassetid://91501650514390", Volume = 0.2, Speed = 1 },
	GateBurst = { Id = "rbxassetid://9120256999", Volume = 1, Speed = 0.6 },
	Rush = { Id = "rbxassetid://9113370956", Volume = 1, Speed = 0.9 },
	Treasure = { Id = "rbxasset://sounds/victory.wav", Volume = 0.6, Speed = 1 },
	-- Free Creator Store sound effects (Pro Sound Effects library).
	Flush = { Id = "rbxassetid://9120106611", Volume = 0.9, Speed = 0.85 },
	Gurgle = { Id = "rbxassetid://9113370956", Volume = 1, Speed = 0.8 },
	MetalCrash = { Id = "rbxassetid://9120256999", Volume = 1, Speed = 0.7 },
	-- Voice greeting when you join the game (hub, or Studio). Not played
	-- again when a flush pipe takes you to your game.
	Login = { Id = "rbxassetid://123061800038906", Volume = 1, Speed = 1 },
} :: { [string]: SoundDef }

-- Looping background sounds underground. They fade in as the camera goes
-- below the bathroom floor (see Client > Controllers > AmbienceController).
Config.Ambience = {
	Drips = { Id = "rbxassetid://9126190860", Volume = 0.55, Speed = 0.9 },
	Flow = { Id = "rbxassetid://9112855439", Volume = 0.3, Speed = 0.8 },
} :: { [string]: SoundDef }

return Config
