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
	EyeShine = Color3.fromRGB(255, 255, 255),
}

Style.Materials = {
	Porcelain = Enum.Material.SmoothPlastic,
	Chrome = Enum.Material.Metal,
	Floor = Enum.Material.SmoothPlastic,
	Wall = Enum.Material.SmoothPlastic,
	Fabric = Enum.Material.Fabric,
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
