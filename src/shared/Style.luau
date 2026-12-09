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

	-- Underground: still bright and toy-like, never grim. Candy pipes,
	-- clean tiles, warm lamps. The water gets a little greener each stage.
	PipeInside = Color3.fromRGB(64, 78, 102),
	PipeInsideAlt = Color3.fromRGB(78, 94, 120),
	PipeOrange = Color3.fromRGB(255, 142, 58),
	PipeTeal = Color3.fromRGB(38, 192, 178),
	PipeYellow = Color3.fromRGB(255, 204, 64),
	PipePurple = Color3.fromRGB(150, 104, 236),
	PipeRed = Color3.fromRGB(240, 64, 76),
	Bolt = Color3.fromRGB(210, 216, 228),
	JunctionTile = Color3.fromRGB(236, 232, 214),
	JunctionTileAlt = Color3.fromRGB(86, 190, 186),
	JunctionStripe = Color3.fromRGB(255, 176, 64),
	JunctionFloor = Color3.fromRGB(104, 178, 186),
	JunctionFloorAlt = Color3.fromRGB(136, 204, 206),
	Concrete = Color3.fromRGB(146, 154, 170),
	Catwalk = Color3.fromRGB(255, 196, 52),
	Brick = Color3.fromRGB(198, 112, 86),
	BrickAlt = Color3.fromRGB(176, 94, 72),
	BrickArch = Color3.fromRGB(212, 132, 102),
	Walkway = Color3.fromRGB(196, 190, 176),
	SafetyStripe = Color3.fromRGB(255, 210, 40),
	Moss = Color3.fromRGB(96, 170, 70),
	ChannelBed = Color3.fromRGB(70, 110, 84),
	LampGlow = Color3.fromRGB(255, 220, 150),
	LampCage = Color3.fromRGB(44, 50, 64),
	Vault = Color3.fromRGB(150, 160, 176),
	Hazard = Color3.fromRGB(255, 196, 30),
	SignBack = Color3.fromRGB(30, 110, 90),
	SignText = Color3.fromRGB(255, 255, 255),

	-- Water colours per area: surface, deep.
	PipeWater = Color3.fromRGB(36, 170, 172),
	PipeWaterDeep = Color3.fromRGB(16, 84, 104),
	SewerWater = Color3.fromRGB(88, 170, 96),
	SewerWaterDeep = Color3.fromRGB(34, 86, 60),
	EyeShine = Color3.fromRGB(255, 255, 255),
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
