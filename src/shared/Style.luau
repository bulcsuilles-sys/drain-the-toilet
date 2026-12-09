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
	BathFloor = Color3.fromRGB(214, 200, 178),
	Ceiling = Color3.fromRGB(244, 240, 232),
	LightWarm = Color3.fromRGB(255, 246, 226),
	Daylight = Color3.fromRGB(236, 244, 255),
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
	PipeBlue = Color3.fromRGB(56, 110, 128),
	PipeBlueDark = Color3.fromRGB(42, 86, 102),
	PipeBand = Color3.fromRGB(30, 54, 66),
	-- Older names still used by the sewer.
	PipeOrange = Color3.fromRGB(56, 110, 128),
	PipeTeal = Color3.fromRGB(56, 110, 128),
	PipeYellow = Color3.fromRGB(196, 160, 70),
	PipePurple = Color3.fromRGB(42, 86, 102),
	PipeRed = Color3.fromRGB(150, 62, 52),
	Rust = Color3.fromRGB(150, 70, 52),
	Bolt = Color3.fromRGB(150, 164, 170),
	Rail = Color3.fromRGB(38, 50, 58),
	ConcreteWall = Color3.fromRGB(104, 138, 146),
	ConcreteWallAlt = Color3.fromRGB(94, 128, 138),
	ConcreteDark = Color3.fromRGB(70, 96, 104),
	ConcreteLedge = Color3.fromRGB(132, 160, 164),
	JunctionFloor = Color3.fromRGB(112, 134, 136),
	JunctionFloorAlt = Color3.fromRGB(92, 114, 118),
	Concrete = Color3.fromRGB(100, 128, 136),
	PortalGlow = Color3.fromRGB(255, 184, 104),
	PortalRoom = Color3.fromRGB(214, 160, 104),
	PortalBack = Color3.fromRGB(240, 186, 120),
	WorkLight = Color3.fromRGB(196, 232, 240),
	Tyre = Color3.fromRGB(34, 36, 40),
	BarrelRust = Color3.fromRGB(150, 84, 72),
	BarrelBlue = Color3.fromRGB(60, 110, 170),
	BarrelBand = Color3.fromRGB(226, 222, 210),
	Cardboard = Color3.fromRGB(206, 196, 176),
	Catwalk = Color3.fromRGB(196, 160, 70),
	Brick = Color3.fromRGB(96, 132, 134),
	BrickAlt = Color3.fromRGB(88, 122, 124),
	BrickArch = Color3.fromRGB(120, 150, 150),
	Walkway = Color3.fromRGB(150, 160, 160),
	SafetyStripe = Color3.fromRGB(226, 186, 50),
	Moss = Color3.fromRGB(86, 130, 70),
	ChannelBed = Color3.fromRGB(64, 84, 70),
	LampGlow = Color3.fromRGB(255, 206, 140),
	LampCage = Color3.fromRGB(38, 50, 58),
	Vault = Color3.fromRGB(120, 136, 144),
	Hazard = Color3.fromRGB(226, 180, 40),
	SignBack = Color3.fromRGB(40, 70, 80),
	SignText = Color3.fromRGB(255, 255, 255),

	-- Water colours per area: surface, deep. Clear in the bowl, murky
	-- brown underground.
	PipeWater = Color3.fromRGB(118, 100, 76),
	PipeWaterDeep = Color3.fromRGB(62, 50, 38),
	SewerWater = Color3.fromRGB(104, 106, 70),
	SewerWaterDeep = Color3.fromRGB(52, 52, 34),
	PourWater = Color3.fromRGB(170, 160, 130),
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

	-- Stage 5, Deep Drainage: riveted dark steel, huge green-grey pipes,
	-- red warning lights, cold blue work lamps.
	Steel = Color3.fromRGB(70, 84, 90),
	SteelAlt = Color3.fromRGB(58, 70, 76),
	SteelRib = Color3.fromRGB(40, 48, 54),
	GiantPipe = Color3.fromRGB(86, 120, 104),
	GiantPipeAlt = Color3.fromRGB(110, 96, 72),
	Warning = Color3.fromRGB(255, 70, 50),
	ColdLight = Color3.fromRGB(170, 210, 255),
	DeepWater = Color3.fromRGB(78, 92, 64),
	DeepWaterDeep = Color3.fromRGB(34, 40, 28),

	-- Stage 6, The Bottom: an ancient porcelain temple, glowing gold runes,
	-- the Great Clog, and the Golden Throne.
	Ancient = Color3.fromRGB(214, 204, 182),
	AncientAlt = Color3.fromRGB(190, 180, 160),
	AncientDark = Color3.fromRGB(140, 130, 112),
	Rune = Color3.fromRGB(255, 200, 90),
	ClogDark = Color3.fromRGB(70, 56, 42),
	ClogHair = Color3.fromRGB(104, 90, 70),
	ClogWipe = Color3.fromRGB(220, 214, 196),
	Throne = Color3.fromRGB(255, 196, 60),
	BottomWater = Color3.fromRGB(96, 84, 60),
	BottomWaterDeep = Color3.fromRGB(44, 36, 24),
	BottomFoam = Color3.fromRGB(220, 200, 150),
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
	SubwayTile = {
		Name = "DTT_SubwayTile",
		Base = Enum.Material.CeramicTiles,
		StudsPerTile = 40,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://118119295563900",
		Normal = "rbxassetid://96284942263837",
		Roughness = "rbxassetid://134225287489237",
		Metalness = "rbxassetid://110289903796809",
	},
	BathFloor = {
		Name = "DTT_BathFloor",
		Base = Enum.Material.Slate,
		StudsPerTile = 120,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://134593189927366",
		Normal = "rbxassetid://118603856494518",
		Roughness = "rbxassetid://133862049783425",
		Metalness = "rbxassetid://107528414362277",
	},
	Grating = {
		Name = "DTT_Grating",
		Base = Enum.Material.DiamondPlate,
		StudsPerTile = 4,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://72893502369875",
		Normal = "rbxassetid://124328586071848",
		Roughness = "rbxassetid://73596393333017",
		Metalness = "rbxassetid://90949974801812",
	},
	PaleConcrete = {
		Name = "DTT_PaleConcrete",
		Base = Enum.Material.Limestone,
		StudsPerTile = 40,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://83945873394223",
		Normal = "rbxassetid://84225690581027",
		Roughness = "rbxassetid://116369604416610",
		Metalness = "rbxassetid://114396177708408",
	},
	OldBrick = {
		Name = "DTT_OldBrick",
		Base = Enum.Material.Cobblestone,
		StudsPerTile = 16,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://125361030941194",
		Normal = "rbxassetid://74443055850624",
		Roughness = "rbxassetid://111718803509119",
		Metalness = "rbxassetid://122871040650004",
	},
	RuinStone = {
		Name = "DTT_RuinStone",
		Base = Enum.Material.Slate,
		StudsPerTile = 30,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://79367129594540",
		Normal = "rbxassetid://125561016607463",
		Roughness = "rbxassetid://90130078480681",
		Metalness = "rbxassetid://77279441607882",
	},
	OldPlanks = {
		Name = "DTT_OldPlanks",
		Base = Enum.Material.WoodPlanks,
		StudsPerTile = 10,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://88285622270144",
		Normal = "rbxassetid://111279233752515",
		Roughness = "rbxassetid://70488959412183",
		Metalness = "rbxassetid://87498233851460",
	},
	GoldOrnate = {
		Name = "DTT_GoldOrnate",
		Base = Enum.Material.Foil,
		StudsPerTile = 12,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://138456514719468",
		Normal = "rbxassetid://119270963023567",
		Roughness = "rbxassetid://71610422745943",
		Metalness = "rbxassetid://110573633982089",
	},
	SandBlock = {
		Name = "DTT_SandBlock",
		Base = Enum.Material.Sandstone,
		StudsPerTile = 24,
		Pattern = Enum.MaterialPattern.Regular,
		Color = "rbxassetid://137422166139432",
		Normal = "rbxassetid://133073668117518",
		Roughness = "rbxassetid://124864956963388",
		Metalness = "rbxassetid://112229867564031",
	},
	GrimeConcrete = {
		Name = "DTT_GrimeConcrete",
		Base = Enum.Material.Basalt,
		StudsPerTile = 30,
		Pattern = Enum.MaterialPattern.Organic,
		Color = "rbxassetid://133155545367971",
		Normal = "rbxassetid://132358563457472",
		Roughness = "rbxassetid://95661610861901",
		Metalness = "rbxassetid://134633801411585",
	},
} :: { [string]: VariantDef }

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
