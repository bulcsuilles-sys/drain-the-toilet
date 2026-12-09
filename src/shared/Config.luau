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
	VoidY = -400,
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
	{ Name = "The Bowl", TopY = 140, EndY = 66, Work = 1200, Gate = "BowlGrate" },
	{ Name = "Pipe Junction", TopY = -45, EndY = -118, Work = 1600, Gate = "JunctionGrate" },
	{ Name = "The Sewer", TopY = -151, EndY = -224, Work = 2200 },
} :: { StageDef }

-- How the water looks and moves. Where it is comes from Config.Stages.
Config.Water = {
	-- Players stand on an invisible floor this far below the surface,
	-- so they wade waist-deep.
	WadeDepth = 2.6,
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

-- The blockage for Phase 1. "Work" is what plunges add up to.
Config.Drain = {
	WorkRequired = 1200, -- about 8 minutes solo with the Basic plunger
	MilestoneEvery = 0.1, -- a clog chunk breaks loose every 10%
	-- After a stage is cleared: seconds until its gate bursts open, and
	-- until the water starts dropping into the next stage.
	GateOpenDelay = 1.5,
	NextStageDelay = 3,
	-- After the last stage: seconds before everything floods again and
	-- everyone is flushed back up to the seat.
	RefillDelay = 45,
}

-- Plunger definitions. Phase 4 adds more and lets players buy them;
-- for now everyone gets Basic.
export type PlungerDef = {
	DisplayName: string,
	Power: number, -- work per plunge
	Cooldown: number, -- seconds between plunges
	CoinMultiplier: number,
	StickColor: Color3,
	CupColor: Color3,
	StickMaterial: Enum.Material,
}

Config.DefaultPlunger = "Basic"
Config.Plungers = {
	Basic = {
		DisplayName = "Basic Plunger",
		Power = 1,
		Cooldown = 0.38,
		CoinMultiplier = 1,
		StickColor = Color3.fromRGB(176, 120, 74),
		CupColor = Color3.fromRGB(236, 48, 64),
		StickMaterial = Enum.Material.Wood,
	},
} :: { [string]: PlungerDef }

Config.Rewards = {
	CoinsPerPlunge = 1,
	MilestoneBonus = 25, -- to everyone in the lobby
	StageBonus = 250, -- to everyone in the lobby, per stage cleared
	DrainedBonus = 500, -- extra, for clearing the last stage
}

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
	{ Id = "Ring", Name = "Lost Wedding Ring", Stage = 1, Position = Vector3.new(-26, 68.9, 29), Yaw = 30, Coins = 150, Secret = false },
	{ Id = "Sock", Name = "Soggy Sock", Stage = 2, Position = Vector3.new(34, -120, 38), Yaw = 70, Coins = 150, Secret = false },
	{ Id = "Phone", Name = "Dropped Phone", Stage = 2, Position = Vector3.new(-48, -120, 22), Yaw = -20, Coins = 200, Secret = false },
	{ Id = "ToyCar", Name = "Toy Race Car", Stage = 2, Position = Vector3.new(29.4, -100, -80.8), Yaw = 20, Coins = 400, Secret = true },
	{ Id = "Teeth", Name = "Grandpa's Teeth", Stage = 3, Position = Vector3.new(118, -208, 29), Yaw = 200, Coins = 250, Secret = false },
	{ Id = "Watch", Name = "Gold Watch", Stage = 3, Position = Vector3.new(214, -226, -4), Yaw = 15, Coins = 300, Secret = false },
	{ Id = "Chest", Name = "Pirate Treasure", Stage = 3, Position = Vector3.new(280, -208, -44), Yaw = 0, Coins = 600, Secret = true },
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
	StrokeLength = 1.8,
	-- Plunger tilt: 0 = straight down, 1 = 45 degrees forward.
	ForwardLean = 1,
}

-- Sounds. These use sounds that ship with every Roblox client so they work
-- straight away. Swap in your own uploaded asset ids ("rbxassetid://123")
-- whenever you have better ones.
export type SoundDef = { Id: string, Volume: number, Speed: number }
Config.Sounds = {
	Plunge = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.55, Speed = 1.35 },
	PlungeOther = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.3, Speed = 1.25 },
	Coin = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.25, Speed = 1.8 },
	Milestone = { Id = "rbxasset://sounds/action_swim.mp3", Volume = 0.9, Speed = 0.45 },
	MilestoneWhoosh = { Id = "rbxasset://sounds/swoosh.wav", Volume = 0.6, Speed = 0.6 },
	Splash = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.6, Speed = 0.9 },
	NotInWater = { Id = "rbxasset://sounds/button.wav", Volume = 0.35, Speed = 0.8 },
	GateBurst = { Id = "rbxassetid://9120256999", Volume = 1, Speed = 0.6 },
	Rush = { Id = "rbxassetid://9113370956", Volume = 1, Speed = 0.9 },
	Treasure = { Id = "rbxasset://sounds/victory.wav", Volume = 0.6, Speed = 1 },
	-- Free Creator Store sound effects (Pro Sound Effects library).
	Flush = { Id = "rbxassetid://9120106611", Volume = 0.9, Speed = 0.85 },
	Gurgle = { Id = "rbxassetid://9113370956", Volume = 1, Speed = 0.8 },
	MetalCrash = { Id = "rbxassetid://9120256999", Volume = 1, Speed = 0.7 },
} :: { [string]: SoundDef }

-- Looping background sounds underground. They fade in as the camera goes
-- below the bathroom floor (see Client > Controllers > AmbienceController).
Config.Ambience = {
	Drips = { Id = "rbxassetid://9126190860", Volume = 0.55, Speed = 0.9 },
	Flow = { Id = "rbxassetid://9112855439", Volume = 0.3, Speed = 0.8 },
} :: { [string]: SoundDef }

return Config
