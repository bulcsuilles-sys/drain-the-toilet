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
}

-- How the water level maps to progress. Depth is measured down from the rim.
Config.Water = {
	StartDepth = 10, -- full toilet: water 10 studs below the rim
	EndDepth = 84, -- drained: a small puddle above the sealed drain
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
	RefillDelay = 45, -- seconds the toilet stays drained before it refills
	-- Phase 2 will replace the refill with opening the drain.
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
		CupColor = Color3.fromRGB(228, 62, 74),
		StickMaterial = Enum.Material.Wood,
	},
} :: { [string]: PlungerDef }

Config.Rewards = {
	CoinsPerPlunge = 1,
	MilestoneBonus = 25, -- to everyone in the lobby
	DrainedBonus = 250, -- to everyone in the lobby
}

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
	StrokeLength = 1.4,
	-- Plunger tilt: 0 = straight down, 1 = 45 degrees forward.
	ForwardLean = 0.7,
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
} :: { [string]: SoundDef }

return Config
