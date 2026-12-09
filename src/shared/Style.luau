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
	Porcelain = Color3.fromRGB(232, 237, 245),
	PorcelainShade = Color3.fromRGB(196, 206, 222),
	PorcelainStain = Color3.fromRGB(214, 206, 170), -- old waterline ring
	FlushHole = Color3.fromRGB(70, 84, 104),
	Seat = Color3.fromRGB(255, 186, 152), -- warm peach
	Chrome = Color3.fromRGB(206, 212, 222),
	DrainDark = Color3.fromRGB(26, 32, 44),

	Water = Color3.fromRGB(40, 158, 206),
	WaterDeep = Color3.fromRGB(18, 82, 140),
	WaterVortex = Color3.fromRGB(10, 46, 92),
	Foam = Color3.fromRGB(242, 253, 255),

	FloorA = Color3.fromRGB(252, 243, 226), -- cream
	FloorB = Color3.fromRGB(150, 216, 196), -- mint
	Grout = Color3.fromRGB(196, 200, 206),
	WallTile = Color3.fromRGB(176, 220, 244), -- sky tile
	WallTileAlt = Color3.fromRGB(160, 208, 238),
	WallPaint = Color3.fromRGB(255, 238, 206), -- warm cream
	Skirting = Color3.fromRGB(255, 255, 255),
	BathMat = Color3.fromRGB(255, 150, 178),
	PaperRoll = Color3.fromRGB(250, 250, 246),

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
