--!strict
-- The game's look in one place: colours, materials and fonts.
-- Change a colour here and the whole game follows.
--
-- Direction: bright, soft and toy-like. Clean white porcelain, candy-coloured
-- accents, clear aqua water, warm sunlight. Chunky rounded UI with thick
-- outlines. Never grey-on-grey.

local Style = {}

Style.Colors = {
	-- Slightly off-white so sunlight doesn't blow it out to pure white.
	Porcelain = Color3.fromRGB(240, 240, 237),
	PorcelainShade = Color3.fromRGB(204, 206, 208),
	PorcelainStain = Color3.fromRGB(214, 206, 170), -- old waterline ring
	FlushHole = Color3.fromRGB(70, 84, 104),
	Seat = Color3.fromRGB(240, 240, 237), -- white, like the bowl
	Chrome = Color3.fromRGB(206, 212, 222),
	DrainDark = Color3.fromRGB(26, 32, 44),

	Water = Color3.fromRGB(40, 158, 206),
	WaterDeep = Color3.fromRGB(18, 82, 140),
	WaterVortex = Color3.fromRGB(10, 46, 92),
	Foam = Color3.fromRGB(242, 253, 255),

	FloorA = Color3.fromRGB(252, 243, 226), -- cream
	FloorB = Color3.fromRGB(150, 216, 196), -- mint
	Grout = Color3.fromRGB(196, 200, 206),
	WallTile = Color3.fromRGB(246, 246, 244), -- white subway tile
	WallTileAlt = Color3.fromRGB(236, 236, 234),
	WallPaint = Color3.fromRGB(236, 226, 206), -- warm beige
	Skirting = Color3.fromRGB(255, 255, 255),
	BathMat = Color3.fromRGB(150, 150, 146),
	PaperRoll = Color3.fromRGB(250, 250, 246),

	-- The realistic bathroom (level 1): white subway tile, warm beige floor
	-- tiles, warm white paint, chrome, a red plunger, grey steel scaffolding.
	BathFloor = Color3.fromRGB(222, 208, 186),
	FloorGrout = Color3.fromRGB(170, 160, 146),
	WallGrout = Color3.fromRGB(208, 208, 204),
	Ceiling = Color3.fromRGB(244, 240, 232),
	LightWarm = Color3.fromRGB(255, 246, 226),
	Daylight = Color3.fromRGB(236, 244, 255),
	Sunbeam = Color3.fromRGB(255, 244, 214),
	Blind = Color3.fromRGB(238, 234, 224),
	DoorPanel = Color3.fromRGB(246, 246, 244),
	Hall = Color3.fromRGB(150, 140, 126),
	Soap = Color3.fromRGB(214, 140, 60),
	Cup = Color3.fromRGB(226, 220, 206),
	BrushA = Color3.fromRGB(80, 170, 230),
	BrushB = Color3.fromRGB(240, 110, 120),
	Mirror = Color3.fromRGB(190, 206, 214),
	Towel = Color3.fromRGB(190, 182, 168),
	Curtain = Color3.fromRGB(236, 236, 232),
	PlungerRed = Color3.fromRGB(176, 40, 34),
	Wood = Color3.fromRGB(196, 150, 100),
	Scaffold = Color3.fromRGB(96, 100, 106),
	ScaffoldDeck = Color3.fromRGB(120, 124, 128),

	Duck = Color3.fromRGB(255, 204, 40),
	DuckShade = Color3.fromRGB(250, 176, 30),
	DuckBeak = Color3.fromRGB(255, 118, 30),
	DuckCheek = Color3.fromRGB(255, 150, 120),
	Eye = Color3.fromRGB(20, 22, 30),

	-- Underground: moodier than the bathroom. Weathered teal concrete,
	-- thick blue-teal metal pipes, cool dim work lights, and warm amber
	-- light spilling through grates as the contrast. Treasures stay bright
	-- and shiny so they pop against it.
	PipeInside = Color3.fromRGB(58, 76, 86),
	PipeInsideAlt = Color3.fromRGB(70, 90, 100),
	PipeBlue = Color3.fromRGB(104, 124, 136),
	PipeBlueDark = Color3.fromRGB(86, 104, 116),
	PipeBand = Color3.fromRGB(70, 62, 56),
	-- Older names still used by the sewer.
	PipeOrange = Color3.fromRGB(124, 70, 50),
	PipeTeal = Color3.fromRGB(112, 72, 54),
	PipeYellow = Color3.fromRGB(196, 160, 70),
	PipePurple = Color3.fromRGB(42, 86, 102),
	PipeRed = Color3.fromRGB(150, 62, 52),
	Rust = Color3.fromRGB(150, 70, 52),
	Bolt = Color3.fromRGB(150, 164, 170),
	Rail = Color3.fromRGB(38, 50, 58),
	ConcreteWall = Color3.fromRGB(206, 208, 202),
	ConcreteWallAlt = Color3.fromRGB(196, 198, 192),
	ConcreteDark = Color3.fromRGB(168, 170, 162),
	ConcreteLedge = Color3.fromRGB(214, 214, 208),
	JunctionFloor = Color3.fromRGB(186, 188, 182),
	JunctionFloorAlt = Color3.fromRGB(170, 172, 166),
	Concrete = Color3.fromRGB(100, 128, 136),
	PortalGlow = Color3.fromRGB(255, 184, 104),
	PortalRoom = Color3.fromRGB(214, 160, 104),
	PortalBack = Color3.fromRGB(240, 186, 120),
	WorkLight = Color3.fromRGB(255, 240, 214),
	Tyre = Color3.fromRGB(34, 36, 40),
	BarrelRust = Color3.fromRGB(150, 84, 72),
	BarrelBlue = Color3.fromRGB(60, 110, 170),
	BarrelBand = Color3.fromRGB(226, 222, 210),
	Cardboard = Color3.fromRGB(206, 196, 176),
	Catwalk = Color3.fromRGB(196, 160, 70),
	Brick = Color3.fromRGB(118, 108, 96),
	BrickAlt = Color3.fromRGB(104, 96, 86),
	BrickArch = Color3.fromRGB(112, 104, 94),
	Walkway = Color3.fromRGB(120, 118, 108),
	SafetyStripe = Color3.fromRGB(226, 186, 50),
	Moss = Color3.fromRGB(86, 130, 70),
	ChannelBed = Color3.fromRGB(60, 62, 48),
	LampGlow = Color3.fromRGB(255, 200, 130),
	LampCage = Color3.fromRGB(38, 50, 58),
	Vault = Color3.fromRGB(90, 84, 78),
	Hazard = Color3.fromRGB(226, 180, 40),
	SignBack = Color3.fromRGB(40, 70, 80),
	SignText = Color3.fromRGB(255, 255, 255),

	-- Water colours per area: surface, deep. Clear in the bowl, murky
	-- brown underground.
	PipeWater = Color3.fromRGB(64, 170, 168),
	PipeWaterDeep = Color3.fromRGB(22, 98, 108),
	SewerWater = Color3.fromRGB(86, 92, 58),
	SewerWaterDeep = Color3.fromRGB(40, 44, 26),
	PourWater = Color3.fromRGB(196, 232, 232),
	JunctionTile = Color3.fromRGB(104, 138, 146),
	JunctionTileAlt = Color3.fromRGB(94, 128, 138),
	JunctionStripe = Color3.fromRGB(132, 160, 164),
	EyeShine = Color3.fromRGB(255, 255, 255),

	-- Stage 4, Underground Caverns: dark blue-violet rock lit by glowing
	-- crystals and mushrooms, deep teal water.
	-- Rock is a soft violet-grey (the lighting adds the blue), so the
	-- glowing crystals are what pop.
	CaveRock = Color3.fromRGB(106, 101, 110),
	CaveRockAlt = Color3.fromRGB(94, 89, 97),
	CaveRockLight = Color3.fromRGB(135, 129, 140),
	CaveFloor = Color3.fromRGB(92, 87, 94),
	CrystalCyan = Color3.fromRGB(90, 236, 255),
	CrystalViolet = Color3.fromRGB(196, 120, 255),
	CrystalPink = Color3.fromRGB(255, 120, 200),
	MushroomStem = Color3.fromRGB(214, 220, 200),
	MushroomCap = Color3.fromRGB(80, 255, 200),
	CaveWater = Color3.fromRGB(30, 120, 130),
	CaveWaterDeep = Color3.fromRGB(12, 50, 64),
	CaveFoam = Color3.fromRGB(170, 236, 240),
	Waterfall = Color3.fromRGB(150, 220, 236),
	-- Caverns art pass: ancient ruins, ferns, vines, rope bridge, portal.
	RuinStone = Color3.fromRGB(158, 150, 132),
	RuinStoneAlt = Color3.fromRGB(140, 133, 118),
	RuinStoneDark = Color3.fromRGB(110, 104, 94),
	RuinMoss = Color3.fromRGB(74, 116, 66),
	Fern = Color3.fromRGB(62, 122, 66),
	FernLight = Color3.fromRGB(104, 164, 92),
	Vine = Color3.fromRGB(52, 96, 62),
	VineGlow = Color3.fromRGB(120, 255, 190),
	Rope = Color3.fromRGB(170, 140, 98),
	Plank = Color3.fromRGB(122, 90, 62),
	PlankDark = Color3.fromRGB(92, 68, 48),
	PortalVoid = Color3.fromRGB(26, 18, 44),
	PortalRune = Color3.fromRGB(190, 140, 255),
	CaveMist = Color3.fromRGB(176, 196, 220),

	-- Stage 5, Deep Drainage: riveted dark steel, huge green-grey pipes,
	-- red warning lights, cold blue work lamps.
	Steel = Color3.fromRGB(64, 62, 60),
	SteelAlt = Color3.fromRGB(54, 52, 50),
	SteelRib = Color3.fromRGB(36, 34, 34),
	GiantPipe = Color3.fromRGB(96, 72, 58),
	GiantPipeAlt = Color3.fromRGB(74, 76, 72),
	Warning = Color3.fromRGB(255, 70, 50),
	ColdLight = Color3.fromRGB(170, 210, 255),
	-- Deep Drainage art pass: grim industrial (rust and oil, no gore).
	SodiumLight = Color3.fromRGB(255, 168, 92),
	LampShade = Color3.fromRGB(46, 44, 42),
	ChainIron = Color3.fromRGB(60, 56, 52),
	OilStain = Color3.fromRGB(20, 18, 16),
	RustStreak = Color3.fromRGB(112, 56, 34),
	Tyre = Color3.fromRGB(28, 28, 30),
	BarrelYellow = Color3.fromRGB(176, 140, 40),
	BarrelBlue = Color3.fromRGB(48, 70, 96),
	Spark = Color3.fromRGB(255, 190, 90),
	DeepWater = Color3.fromRGB(78, 92, 64),
	DeepWaterDeep = Color3.fromRGB(34, 40, 28),

	-- Stage 6, The Bottom: an ancient porcelain temple, glowing gold runes,
	-- the Great Clog, and the Golden Throne.
	Ancient = Color3.fromRGB(214, 190, 146),
	AncientAlt = Color3.fromRGB(196, 170, 128),
	AncientDark = Color3.fromRGB(138, 110, 76),
	Rune = Color3.fromRGB(255, 200, 90),
	ClogDark = Color3.fromRGB(70, 56, 42),
	ClogHair = Color3.fromRGB(104, 90, 70),
	ClogWipe = Color3.fromRGB(220, 214, 196),
	Throne = Color3.fromRGB(255, 196, 60),
	BottomWater = Color3.fromRGB(176, 138, 58),
	BottomWaterDeep = Color3.fromRGB(96, 68, 26),
	BottomFoam = Color3.fromRGB(255, 232, 160),
	-- The Bottom art pass: a golden vault.
	VaultGold = Color3.fromRGB(232, 178, 66),
	VaultGoldDark = Color3.fromRGB(170, 116, 34),
	RoseGlass = Color3.fromRGB(255, 196, 110),
	RoseGlassAlt = Color3.fromRGB(255, 150, 70),
	Candle = Color3.fromRGB(255, 214, 140),
	GoldPour = Color3.fromRGB(255, 210, 120),
}

Style.Materials = {
	Porcelain = Enum.Material.SmoothPlastic,
	Chrome = Enum.Material.Metal,
	Floor = Enum.Material.SmoothPlastic,
	Wall = Enum.Material.SmoothPlastic,
	Fabric = Enum.Material.Fabric,
	Pipe = Enum.Material.SmoothPlastic,
	Brick = Enum.Material.Brick,
	Concrete = Enum.Material.Concrete,
	Grate = Enum.Material.DiamondPlate,
}

Style.PorcelainReflectance = 0.1

-- Textured materials for the underground (AI-generated in Studio, stored as
-- MaterialVariants in MaterialService). Each entry: the variant's name, the
-- base material it sits on, and its texture ids, so the game can recreate
-- the variant if the place file doesn't have it.
export type VariantDef = {
	Name: string,
	Base: Enum.Material,
	StudsPerTile: number,
	Pattern: Enum.MaterialPattern,
	Color: string,
	Normal: string,
	Roughness: string,
	Metalness: string,
}
Style.Variants = {
	WetConcrete = {
		Name = "DTT_WetConcrete",
		Base = Enum.Material.Concrete,
		StudsPerTile = 24,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://88125907328852",
		Normal = "rbxassetid://71769241793950",
		Roughness = "rbxassetid://104186677678850",
		Metalness = "rbxassetid://120509532160127",
	},
	GrimyFloor = {
		Name = "DTT_GrimyFloor",
		Base = Enum.Material.Pavement,
		StudsPerTile = 20,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://99128352237714",
		Normal = "rbxassetid://89109551568688",
		Roughness = "rbxassetid://137341123857291",
		Metalness = "rbxassetid://132588470240613",
	},
	SewerBrick = {
		Name = "DTT_SewerBrick",
		Base = Enum.Material.Brick,
		StudsPerTile = 14,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://82303592665966",
		Normal = "rbxassetid://100852166063914",
		Roughness = "rbxassetid://112703949494034",
		Metalness = "rbxassetid://107011087576412",
	},
	PaintedPipe = {
		Name = "DTT_PaintedPipe",
		Base = Enum.Material.Metal,
		StudsPerTile = 12,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://105894708664768",
		Normal = "rbxassetid://70817893281036",
		Roughness = "rbxassetid://100360478962896",
		Metalness = "rbxassetid://88357504129395",
	},
	RustySteel = {
		Name = "DTT_RustySteel",
		Base = Enum.Material.CorrodedMetal,
		StudsPerTile = 8,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://136370290758535",
		Normal = "rbxassetid://117678335070451",
		Roughness = "rbxassetid://96061886329622",
		Metalness = "rbxassetid://106769782378130",
	},
} :: { [string]: VariantDef }

-- Textures from the LihFolk asset pack, uploaded as private images. They
-- use the pack's neutral (greyscale) colour maps, so each part's own colour
-- tints them and every level keeps its palette. Metalness is left blank
-- for stone (the pack's maps are flat black there).
-- Which level uses which: see Style.AreaVariants below.
Style.PackVariants = {
	CaveSlate = {
		Name = "DTT_CaveSlate",
		Base = Enum.Material.Slate,
		StudsPerTile = 16,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://87760903195924",
		Normal = "rbxassetid://112798116290409",
		Roughness = "rbxassetid://93149835164584",
		Metalness = "",
	},
	MossyCobble = {
		Name = "DTT_MossyCobble",
		Base = Enum.Material.Cobblestone,
		StudsPerTile = 10,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://122824396434654",
		Normal = "rbxassetid://120494577464176",
		Roughness = "rbxassetid://127270034051921",
		Metalness = "",
	},
	IronPlates = {
		Name = "DTT_IronPlates",
		Base = Enum.Material.DiamondPlate,
		StudsPerTile = 10,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://89261469210519",
		Normal = "rbxassetid://127561986459395",
		Roughness = "rbxassetid://71416160039361",
		Metalness = "rbxassetid://137468860393456",
	},
	VaultSandstone = {
		Name = "DTT_VaultSandstone",
		Base = Enum.Material.Sandstone,
		StudsPerTile = 14,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://93422182892669",
		Normal = "rbxassetid://98459154975385",
		Roughness = "rbxassetid://139308631007687",
		Metalness = "",
	},
	HammeredGold = {
		Name = "DTT_HammeredGold",
		Base = Enum.Material.Foil,
		StudsPerTile = 8,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://97758729318639",
		Normal = "rbxassetid://75294034961671",
		Roughness = "rbxassetid://116347074258672",
		Metalness = "rbxassetid://78633365049670",
	},
} :: { [string]: VariantDef }

-- Per level: which plain material gets which pack texture.
-- Small parts (under AreaVariantMinSize studs on their longest side) stay
-- plain, so rings, rods and trim don't get a blurry patch of texture.
-- Second round of pack textures (better looks for levels 1, 3, 4 and 6).
local function packVariant(name: string, base: Enum.Material, studs: number, pattern: Enum.MaterialPattern, color: string, normal: string, rough: string)
	return { Name = name, Base = base, StudsPerTile = studs, Pattern = pattern, Color = "rbxassetid://" .. color, Normal = "rbxassetid://" .. normal, Roughness = "rbxassetid://" .. rough, Metalness = "" }
end
-- Level 1: glazed cream bathroom tiles on the walls.
Style.PackVariants.BathTiles = packVariant("DTT_BathTiles", Enum.Material.Marble, 6, Enum.MaterialPattern.Regular, "109343930315499", "131328155911622", "86950015749442")
-- Level 3: real grey sewer bricks (neutral, so the walls keep their colour).
Style.PackVariants.SewerBrickGrey = packVariant("DTT_SewerBrickGrey", Enum.Material.Brick, 8, Enum.MaterialPattern.Regular, "74526716940674", "125561556366413", "105061918694219")
-- Level 4: rough dark basalt for the cave rock.
Style.PackVariants.CaveBasalt = packVariant("DTT_CaveBasalt", Enum.Material.Slate, 18, Enum.MaterialPattern.Organic, "74111190282507", "140575298503533", "112836813037934")
-- Level 4: detailed wet cave rock (made for this game) on the natural rock
-- walls, boulders, ceiling and floor. Neutral grey, so the parts' colours
-- tint it. Empty ids = keep the plain Rock material.
Style.PackVariants.CaveRockHD = { Name = "DTT_CaveRockHD", Base = Enum.Material.Rock, StudsPerTile = 30, Pattern = Enum.MaterialPattern.Regular, Color = "rbxassetid://88759590907432", Normal = "rbxassetid://124153703703843", Roughness = "", Metalness = "" }
-- Hub: polished white marble floor (made for this game). Organic, so
-- each tile's veins run a different way, like real cut stone.
Style.PackVariants.HubMarble = { Name = "DTT_HubMarble", Base = Enum.Material.Marble, StudsPerTile = 24, Pattern = Enum.MaterialPattern.Organic, Color = "rbxassetid://91599228703206", Normal = "rbxassetid://120795487547693", Roughness = "rbxassetid://128472317523636", Metalness = "" }
-- Hub: small glossy bevelled wall tiles (made for this game). White, so
-- each wall's colour tints them.
-- VIP lounge: purple velvet carpet with a gold fleur pattern (made for this game).
Style.PackVariants.VIPCarpet = { Name = "DTT_VIPCarpet", Base = Enum.Material.Fabric, StudsPerTile = 10, Pattern = Enum.MaterialPattern.Regular, Color = "rbxassetid://97372305874363", Normal = "rbxassetid://139510366401515", Roughness = "rbxassetid://108055229282262", Metalness = "" }
Style.PackVariants.HubWallTile = { Name = "DTT_HubWallTile", Base = Enum.Material.CeramicTiles, StudsPerTile = 12, Pattern = Enum.MaterialPattern.Regular, Color = "rbxassetid://107507337674507", Normal = "rbxassetid://130365409686304", Roughness = "rbxassetid://100677165954273", Metalness = "" }
-- Level 6: a mosaic floor for the royal vault.
Style.PackVariants.VaultStoneHD = { Name = "DTT_VaultStoneHD", Base = Enum.Material.Sandstone, StudsPerTile = 16, Pattern = Enum.MaterialPattern.Regular, Color = "rbxassetid://112303314138487", Normal = "rbxassetid://95600331923543", Roughness = "", Metalness = "" }
Style.PackVariants.VaultMosaic = packVariant("DTT_VaultMosaic", Enum.Material.Marble, 10, Enum.MaterialPattern.Regular, "95847551673801", "107585023879834", "106338385813129")

Style.AreaVariants = {
	Sewer = {
		[Enum.Material.Brick] = "SewerBrickGrey",
	},
	Caverns = {
		[Enum.Material.Slate] = "CaveBasalt",
		[Enum.Material.Cobblestone] = "MossyCobble",
		[Enum.Material.Rock] = "CaveRockHD",
	},
	Deep = {
		[Enum.Material.DiamondPlate] = "IronPlates",
	},
	Bottom = {
		[Enum.Material.Sandstone] = "VaultStoneHD",
		[Enum.Material.Cobblestone] = "MossyCobble",
		[Enum.Material.Foil] = "HammeredGold",
	},
} :: { [string]: { [Enum.Material]: string } }
Style.AreaVariantMinSize = 3
-- Parts picked by name (they switch to the variant's base material).
Style.NamedVariants = {
	Bathroom = { Tiles = "BathTiles", TileTrim = "BathTiles" },
	Bottom = { Floor = "VaultMosaic", Carpet = "" },
} :: { [string]: { [string]: string } }

-- The progress bar's glass pipe (HUD). Interior = the see-through part of
-- the picture, in its own pixels as Roblox stores it (uploads are shrunk to
-- at most 1024 wide: this one was 1551x251 and is stored 1020x165, checked
-- with an EditableImage); the water is drawn inside it.
-- Empty Id = the plain rounded bar.
Style.ProgressFrame = {
	Id = "rbxassetid://72607929052593",
	Native = Vector2.new(1020, 165),
	Interior = Rect.new(141, 48, 904, 126),
}

-- UI palette
Style.UI = {
	Panel = Color3.fromRGB(28, 40, 70),
	PanelStroke = Color3.fromRGB(12, 18, 36),
	Text = Color3.fromRGB(255, 255, 255),
	TextStroke = Color3.fromRGB(16, 22, 44),
	BarBack = Color3.fromRGB(16, 26, 52),
	BarFillA = Color3.fromRGB(92, 236, 255),
	BarFillB = Color3.fromRGB(44, 140, 255),
	Gold = Color3.fromRGB(255, 206, 64),
	GoldDark = Color3.fromRGB(214, 140, 20),
	Accent = Color3.fromRGB(255, 120, 150),
	Good = Color3.fromRGB(110, 230, 130),
}

Style.Font = Enum.Font.FredokaOne
Style.FontBody = Enum.Font.GothamBold

return Style
