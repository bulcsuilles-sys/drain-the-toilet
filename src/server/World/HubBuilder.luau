--!strict
-- The hub: the giant tiled restroom every player loads into first.
--
--   back wall    six flush pipes (the portals), each with a pad in front
--   middle       the Royal Flush fountain: a giant toilet spraying water
--   left side    the Plunge Shop booth and the VIP stage
--   right side   the Plunger Booth (Robux plungers) and the leaderboard
--   front        the spawn, under the "DRAIN THE TOILET" sign, and the
--                FREE PLUNGER kiosk (join the group) facing new arrivals
--
-- Everything is built from parts at runtime, like the rest of the world.
-- On a live hub server only this is built; in Studio it sits next to the
-- toilet (Config.Hub.Origin) so both can be tested in one play session.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Build = require(script.Parent.Build)

local C = Style.Colors

local HubBuilder = {}

export type Portal = {
	Index: number,
	Pad: BasePart,
	Status: TextLabel,
	Color: Color3,
}
export type Built = {
	Model: Model,
	SpawnCFrame: CFrame,
	Portals: { Portal },
	ShopBooth: BasePart,
	PlungerBooth: BasePart,
	SupportBooth: BasePart,
	VIPStand: BasePart,
	BoardRows: { TextLabel },
	BoardNote: TextLabel,
}

local W, D, H = 192, 160, 46 -- room width (X), depth (Z), wall height
local CELL = 16

local TILE_BLUE = Color3.fromRGB(130, 212, 238)
local TILE_DARK = Color3.fromRGB(46, 112, 160)
local FLOOR_A = Color3.fromRGB(246, 248, 250)
local FLOOR_B = Color3.fromRGB(150, 214, 232)
local GOLD = Color3.fromRGB(255, 200, 60)
local NAVY = Color3.fromRGB(22, 40, 78)
local PORTAL_COLORS = {
	Color3.fromRGB(60, 170, 255),
	Color3.fromRGB(70, 220, 120),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(255, 140, 50),
	Color3.fromRGB(255, 90, 160),
	Color3.fromRGB(170, 100, 255),
}

local root: Model
local O: Vector3

local function at(x: number, y: number, z: number): Vector3
	return O + Vector3.new(x, y, z)
end

local function part(props: Build.PartProps): Part
	props.Parent = props.Parent or root
	return Build.Part(props)
end

local function tiles(p: BasePart, color: Color3)
	p.Material = Enum.Material.CeramicTiles
	p.MaterialVariant = Style.PackVariants.HubWallTile.Name
	p.Color = color
	p:SetAttribute("NoDress", true)
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number, shadows: boolean?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows == true
	l.Parent = parent
end

local function surfaceText(p: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?, strokeColor: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Parent = gui
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = strokeColor or NAVY
	s.Parent = label
	return label
end

---------------------------------------------------------------------------
-- Props
---------------------------------------------------------------------------

-- A rubber duck. `s` is its size (1 = about knee high).
local function duck(cf: CFrame, s: number, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = "RubberDuck"
	local function ball(name: string, size: number, off: Vector3, color: Color3)
		part({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.one * size * s, CFrame = cf * CFrame.new(off * s), Color = color, Material = Enum.Material.SmoothPlastic, Reflectance = 0.05, Parent = m })
	end
	ball("Body", 3, Vector3.new(0, 1.4, 0), C.Duck)
	ball("Tail", 1.4, Vector3.new(0, 2.1, 1.4), C.DuckShade)
	ball("Head", 2, Vector3.new(0, 3.2, -0.9), C.Duck)
	ball("EyeL", 0.38, Vector3.new(-0.5, 3.5, -1.75), C.Eye)
	ball("EyeR", 0.38, Vector3.new(0.5, 3.5, -1.75), C.Eye)
	ball("CheekL", 0.5, Vector3.new(-0.8, 3.0, -1.5), C.DuckCheek)
	ball("CheekR", 0.5, Vector3.new(0.8, 3.0, -1.5), C.DuckCheek)
	part({ Name = "Beak", Size = Vector3.new(1.1, 0.4, 0.9) * s, CFrame = cf * CFrame.new(Vector3.new(0, 3.05, -2.1) * s), Color = C.DuckBeak, Parent = m })
	m.Parent = parent or root
	return m
end

-- A toilet prop facing `cf`'s LookVector. `s` = scale (1 = normal size).
local function toilet(cf: CFrame, s: number, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = "ToiletProp"
	local function cyl(name: string, r: number, h: number, off: Vector3, color: Color3)
		part({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h * s, r * 2 * s, r * 2 * s), CFrame = cf * CFrame.new(off * s) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = Enum.Material.SmoothPlastic, Reflectance = 0.12, Parent = m })
	end
	cyl("Pedestal", 0.9, 1.2, Vector3.new(0, 0.6, 0), C.Porcelain)
	part({ Name = "BowlRound", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.0 * s, CFrame = cf * CFrame.new(Vector3.new(0, 0.95, -0.2) * s), Color = C.Porcelain, Reflectance = 0.12, Parent = m })
	cyl("Bowl", 1.5, 0.55, Vector3.new(0, 2.25, -0.2), C.Porcelain)
	cyl("Water", 1.25, 0.12, Vector3.new(0, 2.5, -0.2), C.Water)
	local seat = Build.Torus("Seat", Vector3.zero, 1.32 * s, 0.24 * s, 18, C.Seat, m, Enum.Material.SmoothPlastic, 0.1)
	seat:PivotTo(cf * CFrame.new(Vector3.new(0, 2.62, -0.2) * s))
	part({ Name = "Tank", Size = Vector3.new(2.8, 2.2, 1.0) * s, CFrame = cf * CFrame.new(Vector3.new(0, 3.0, 1.6) * s), Color = C.Porcelain, Reflectance = 0.12, Parent = m })
	part({ Name = "Lid", Size = Vector3.new(3.0, 0.25, 1.2) * s, CFrame = cf * CFrame.new(Vector3.new(0, 4.2, 1.6) * s), Color = C.PorcelainShade, Parent = m })
	part({ Name = "Handle", Size = Vector3.new(0.6, 0.15, 0.2) * s, CFrame = cf * CFrame.new(Vector3.new(-1.0, 3.6, 1.0) * s), Color = C.Chrome, Material = Enum.Material.Metal, Parent = m })
	m.Parent = parent or root
	return m
end

-- A toilet roll (upright).
local function roll(pos: Vector3, s: number, parent: Instance?): Part
	local r = Build.UprightCylinder("Roll", pos + Vector3.new(0, 1.1 * s, 0), 1.2 * s, 2.2 * s, C.PaperRoll, parent or root, Enum.Material.Fabric)
	local core = Build.UprightCylinder("Core", pos + Vector3.new(0, 1.1 * s, 0), 0.45 * s, 2.24 * s, C.Wood, parent or root, Enum.Material.Cardboard)
	core.CanCollide = false
	return r
end

-- A plunger stuck in the floor.
local function plunger(pos: Vector3, s: number, tilt: number, parent: Instance?)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.random() * 6, 0) * CFrame.Angles(tilt, 0, 0)
	local p = parent or root
	part({ Name = "Cup", Shape = Enum.PartType.Ball, Size = Vector3.one * 4 * s, CFrame = cf * CFrame.new(0, 0.2 * s, 0), Color = C.PlungerRed, Reflectance = 0.1, Parent = p })
	part({ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3 * s, 4.4 * s, 4.4 * s), CFrame = cf * CFrame.new(0, 0.15 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 30, 26), Parent = p })
	part({ Name = "Stick", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10 * s, 0.7 * s, 0.7 * s), CFrame = cf * CFrame.new(0, 6.5 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Wood, Material = Enum.Material.Wood, Parent = p })
	part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1 * s, CFrame = cf * CFrame.new(0, 11.6 * s, 0), Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.Wood, Parent = p })
end

-- A yellow "wet floor" A-frame sign.
local function wetSign(cf: CFrame, text: string)
	local m = Instance.new("Model")
	m.Name = "WetFloorSign"
	for side = -1, 1, 2 do
		local board = part({ Name = "Board", Size = Vector3.new(3.4, 5.6, 0.25), CFrame = cf * CFrame.new(0, 2.7, side * 0.75) * CFrame.Angles(side * 0.27, 0, 0), Color = Color3.fromRGB(255, 214, 40), Parent = m })
		local label = surfaceText(board, if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back, text, NAVY, Enum.Font.FredokaOne, Color3.fromRGB(255, 240, 160))
		label.Parent:SetAttribute("Sign", true)
	end
	m.Parent = root
end

-- A shallow puddle with ducks bobbing in it.
local function puddle(pos: Vector3, r: number, ducks: number)
	local p = part({ Name = "Puddle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, r * 2, r * 2.6), CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, math.random() * 3, math.pi / 2), Color = C.Water, Material = Enum.Material.Glass, Transparency = 0.35, Reflectance = 0.3, CanCollide = false })
	p.CastShadow = false
	for i = 1, ducks do
		local a = i / ducks * math.pi * 2
		duck(CFrame.new(pos + Vector3.new(math.cos(a) * r * 0.5, 0, math.sin(a) * r * 0.5)) * CFrame.Angles(0, a + 1, 0), 0.7)
	end
end

-- Bubbles drifting up from a part.
local function bubbles(p: BasePart, rate: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(220, 246, 255))
	e.LightEmission = 0.6
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(size)
	e.Lifetime = NumberRange.new(5, 9)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(25, 25)
	e.Acceleration = Vector3.new(0, 1.5, 0)
	e.Rate = rate
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = p
end

---------------------------------------------------------------------------
-- The room
---------------------------------------------------------------------------

local function buildRoom()
	-- Checkered floor: one part per cell, so nothing overlaps.
	local floor = Instance.new("Model")
	floor.Name = "Floor"
	floor.Parent = root
	local nx, nz = W // CELL, D // CELL
	-- Grout: a grey slab just below the tiles shows as thin lines between
	-- them, so each cell reads as a real polished tile.
	local grout = part({ Name = "Grout", Size = Vector3.new(W, 1.8, D), CFrame = CFrame.new(at(0, -1.12, 0)), Color = Color3.fromRGB(150, 162, 172), Material = Enum.Material.Concrete, Parent = floor })
	grout:SetAttribute("NoDress", true)
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			local x = -W / 2 + (ix + 0.5) * CELL
			local z = -D / 2 + (iz + 0.5) * CELL
			local cell = part({ Name = "Tile", Size = Vector3.new(CELL - 0.3, 2, CELL - 0.3), CFrame = CFrame.new(at(x, -1, z)), Color = if (ix + iz) % 2 == 0 then FLOOR_A else FLOOR_B, Material = Enum.Material.Marble, Reflectance = 0.1, Parent = floor })
			cell.MaterialVariant = Style.PackVariants.HubMarble.Name
			cell:SetAttribute("NoDress", true)
		end
	end

	-- Walls: blue tiles with a dark band at the bottom.
	local walls = { { 0, D / 2, W, 0 }, { 0, -D / 2, W, 0 }, { W / 2, 0, D, math.pi / 2 }, { -W / 2, 0, D, math.pi / 2 } }
	for _, w in walls do
		local cf = CFrame.new(at(w[1], 0, w[2])) * CFrame.Angles(0, w[4], 0)
		local upper = part({ Name = "Wall", Size = Vector3.new(w[3] + 4, H - 8, 2), CFrame = cf * CFrame.new(0, 8 + (H - 8) / 2, 0), Color = TILE_BLUE })
		tiles(upper, TILE_BLUE)
		local band = part({ Name = "WallBand", Size = Vector3.new(w[3] + 4, 8, 2.4), CFrame = cf * CFrame.new(0, 4, 0), Color = TILE_DARK })
		tiles(band, TILE_DARK)
		part({ Name = "Trim", Size = Vector3.new(w[3] + 4, 0.8, 2.8), CFrame = cf * CFrame.new(0, 8.4, 0), Color = Color3.fromRGB(240, 250, 255) })
	end
	-- Ceiling with a big skylight in the middle.
	local ceilY = H + 1
	part({ Name = "Ceiling", Size = Vector3.new(W + 4, 2, (D - 70) / 2), CFrame = CFrame.new(at(0, ceilY, D / 2 - (D - 70) / 4)), Color = Color3.fromRGB(232, 244, 250) })
	part({ Name = "Ceiling", Size = Vector3.new(W + 4, 2, (D - 70) / 2), CFrame = CFrame.new(at(0, ceilY, -D / 2 + (D - 70) / 4)), Color = Color3.fromRGB(232, 244, 250) })
	part({ Name = "Ceiling", Size = Vector3.new((W - 110) / 2, 2, 70), CFrame = CFrame.new(at(W / 2 - (W - 110) / 4, ceilY, 0)), Color = Color3.fromRGB(232, 244, 250) })
	part({ Name = "Ceiling", Size = Vector3.new((W - 110) / 2, 2, 70), CFrame = CFrame.new(at(-W / 2 + (W - 110) / 4, ceilY, 0)), Color = Color3.fromRGB(232, 244, 250) })
	part({ Name = "Skylight", Size = Vector3.new(110, 0.4, 70), CFrame = CFrame.new(at(0, ceilY, 0)), Color = Color3.fromRGB(200, 236, 255), Material = Enum.Material.Glass, Transparency = 0.7, CastShadow = false })
	for x = -55, 55, 22 do
		part({ Name = "SkylightBeam", Size = Vector3.new(1.2, 1.6, 70), CFrame = CFrame.new(at(x, ceilY - 0.4, 0)), Color = Color3.fromRGB(240, 250, 255) })
	end

	-- Ceiling lamps: a metal shade with a glowing disc under it, throwing
	-- a warm pool of light (with real shadows) straight down.
	for _, x in { -70, -35, 35, 70 } do
		for _, z in { -55, 55 } do
			part({ Name = "LampShade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 10, 10), CFrame = CFrame.new(at(x, ceilY - 1.6, z)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(235, 240, 245), Material = Enum.Material.Metal, Reflectance = 0.1 })
			local lamp = part({ Name = "CeilingLamp", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8.4, 8.4), CFrame = CFrame.new(at(x, ceilY - 2.75, z)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(255, 246, 226), Material = Enum.Material.Neon, CastShadow = false })
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Left -- the cylinder's flat face points down
			spot.Angle = 110
			spot.Range = 52
			spot.Brightness = 2.4
			spot.Color = Color3.fromRGB(255, 226, 186)
			spot.Shadows = true
			spot.Parent = lamp
		end
	end
	-- Warm wall lights along the side walls, so the walls aren't flat.
	for _, side in { -1, 1 } do
		for _, z in { -48, -16, 16, 48 } do
			local cf = CFrame.new(at(side * (W / 2 - 1.2), 16, z)) * CFrame.Angles(0, if side > 0 then math.pi / 2 else -math.pi / 2, 0)
			part({ Name = "SconcePlate", Size = Vector3.new(3, 4.5, 0.4), CFrame = cf, Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2 })
			local bulb = part({ Name = "SconceBulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = cf * CFrame.new(0, 1.2, -1.1), Color = Color3.fromRGB(255, 236, 200), Material = Enum.Material.Neon, CastShadow = false })
			light(bulb, Color3.fromRGB(255, 210, 160), 22, 1.4, true)
		end
	end

	-- Pipes running along the back wall above the portals.
	local pipeY = H - 6
	part({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(W - 4, 3.2, 3.2), CFrame = CFrame.new(at(0, pipeY, D / 2 - 3)), Color = Color3.fromRGB(150, 190, 200), Material = Enum.Material.Metal })
	for _, x in { -90, 90 } do
		part({ Name = "PipeDown", Shape = Enum.PartType.Cylinder, Size = Vector3.new(pipeY, 3.2, 3.2), CFrame = CFrame.new(at(x, pipeY / 2, D / 2 - 3)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 190, 200), Material = Enum.Material.Metal })
	end
	for x = -80, 80, 32 do
		part({ Name = "PipeClamp", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 4, 4), CFrame = CFrame.new(at(x, pipeY, D / 2 - 3)), Color = Color3.fromRGB(110, 140, 150), Material = Enum.Material.Metal })
	end
end

---------------------------------------------------------------------------
-- Title sign (front wall, over the spawn, facing into the room)
---------------------------------------------------------------------------

local function buildTitle()
	-- Hangs from the skylight over the fountain, facing the spawn.
	local cf = CFrame.new(at(0, 36, 12))
	local board = part({ Name = "TitleBoard", Size = Vector3.new(46, 15, 1.6), CFrame = cf, Color = NAVY, Material = Enum.Material.SmoothPlastic })
	local frame = part({ Name = "TitleGlow", Size = Vector3.new(48, 17, 1), CFrame = cf * CFrame.new(0, 0, 0.6), Color = Color3.fromRGB(80, 220, 255), Material = Enum.Material.Neon, CastShadow = false })
	light(frame, Color3.fromRGB(80, 220, 255), 30, 1.5)
	for _, sx in { -18, 18 } do
		part({ Name = "Chain", Size = Vector3.new(0.5, 4.6, 0.5), CFrame = cf * CFrame.new(sx, 9.8, 0.3), Color = Color3.fromRGB(150, 160, 170), Material = Enum.Material.Metal })
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 9 -- low, so TextScaled (max 100 px) fills the board
	gui.LightInfluence = 0
	gui.Parent = board
	local top = Instance.new("TextLabel")
	top.BackgroundTransparency = 1
	top.Size = UDim2.fromScale(1, 0.32)
	top.Position = UDim2.fromScale(0, 0.06)
	top.Font = Enum.Font.FredokaOne
	top.TextScaled = true
	top.Text = "DRAIN THE"
	top.TextColor3 = Color3.new(1, 1, 1)
	top.Parent = gui
	local big = top:Clone()
	big.Size = UDim2.fromScale(1, 0.58)
	big.Position = UDim2.fromScale(0, 0.36)
	big.Text = "TOILET"
	big.TextColor3 = GOLD
	big.Parent = gui
	for _, l in { top, big } do
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.fromRGB(10, 20, 50)
		s.Parent = l
	end
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 240, 140), Color3.fromRGB(255, 170, 30))
	grad.Parent = big
	bubbles(frame, 3, 1.4)
end

---------------------------------------------------------------------------
-- The Royal Flush fountain (centre)
---------------------------------------------------------------------------

local function buildFountain()
	local c = at(0, 0, 4)
	local m = Instance.new("Model")
	m.Name = "Fountain"
	m.Parent = root
	-- Stepped round plinth and a pool.
	Build.UprightCylinder("Step1", c + Vector3.new(0, 0.6, 0), 30, 1.2, Color3.fromRGB(120, 150, 180), m, Enum.Material.Marble)
	Build.UprightCylinder("Step2", c + Vector3.new(0, 1.8, 0), 26, 1.2, Color3.fromRGB(170, 196, 220), m, Enum.Material.Marble)
	local glow = Build.UprightCylinder("PoolGlow", c + Vector3.new(0, 2.5, 0), 24.6, 0.2, Color3.fromRGB(90, 230, 255), m, Enum.Material.Neon)
	glow.CanCollide = false
	Build.Tube("PoolWall", CFrame.new(c + Vector3.new(0, 3.6, 0)), 22, 2.2, 2.2, 36, Color3.fromRGB(236, 244, 250), m, { Material = Enum.Material.Marble })
	local water = Build.UprightCylinder("PoolWater", c + Vector3.new(0, 3.4, 0), 22.2, 1.4, C.Water, m, Enum.Material.Glass)
	water.Transparency = 0.3
	water.Reflectance = 0.25
	water.CanCollide = false
	water.CastShadow = false
	local floorIn = Build.UprightCylinder("PoolFloor", c + Vector3.new(0, 2.5, 0), 22.2, 0.6, Color3.fromRGB(40, 140, 200), m, Enum.Material.SmoothPlastic)
	floorIn.Name = "PoolFloor"
	-- The giant toilet on a pedestal in the middle, facing the spawn.
	Build.UprightCylinder("Pedestal", c + Vector3.new(0, 5.5, 0), 8, 5, Color3.fromRGB(236, 244, 250), m, Enum.Material.Marble)
	local t = toilet(CFrame.new(c + Vector3.new(0, 8, 0)), 3.4, m)
	t.Name = "FountainToilet"
	-- Water spraying up out of the bowl.
	local spout = part({ Name = "Spout", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(0, 15.5, -0.7)), Transparency = 1, CanCollide = false, Color = C.Water, Parent = m })
	local jet = Instance.new("ParticleEmitter")
	jet.Texture = "rbxasset://textures/particles/smoke_main.dds"
	jet.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255), Color3.fromRGB(110, 200, 240))
	jet.LightEmission = 0.3
	jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
	jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	jet.Lifetime = NumberRange.new(1.4, 1.8)
	jet.Speed = NumberRange.new(24, 30)
	jet.SpreadAngle = Vector2.new(12, 12)
	jet.Acceleration = Vector3.new(0, -30, 0)
	jet.Rate = 60
	jet.EmissionDirection = Enum.NormalId.Top
	jet.Parent = spout
	bubbles(water, 6, 1.2)
	light(spout, Color3.fromRGB(140, 220, 255), 34, 1.2)
	-- Ducks floating in the pool, and one VIP duck on the tank.
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + 0.3
		local d = duck(CFrame.new(c + Vector3.new(math.cos(a) * 15, 3.4, math.sin(a) * 15)) * CFrame.Angles(0, -a, 0), 0.9, m)
		d.Name = "PoolDuck"
		for _, p in d:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
			end
		end
	end
	duck(CFrame.new(c + Vector3.new(0, 22.6, 5.4)), 1.3, m)
	-- A little plaque on its own stand, out on the floor in front of the
	-- steps so nothing cuts through it.
	local signAt = c + Vector3.new(0, 0, -33)
	part({ Name = "PlaqueStand", Size = Vector3.new(4, 2.6, 1.2), CFrame = CFrame.new(signAt + Vector3.new(0, 1.3, 0.4)), Color = Color3.fromRGB(236, 244, 250), Material = Enum.Material.Marble, Parent = m })
	local plaque = part({ Name = "Plaque", Size = Vector3.new(14, 3.6, 0.5), CFrame = CFrame.new(signAt + Vector3.new(0, 4.2, 0)) * CFrame.Angles(-0.25, 0, 0), Color = GOLD, Material = Enum.Material.Metal, Parent = m })
	part({ Name = "PlaqueBack", Size = Vector3.new(14.8, 4.4, 0.3), CFrame = plaque.CFrame * CFrame.new(0, 0, 0.35), Color = NAVY, Parent = m })
	local plaqueText = surfaceText(plaque, Enum.NormalId.Front, "PLEASE DON'T DRINK THE FOUNTAIN", NAVY, Enum.Font.FredokaOne, Color3.fromRGB(255, 240, 180))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = plaqueText
end

---------------------------------------------------------------------------
-- Portals: six flush pipes on the back wall
---------------------------------------------------------------------------

local function buildPortal(index: number, x: number): Portal
	local color = PORTAL_COLORS[index]
	local m = Instance.new("Model")
	m.Name = "Portal" .. index
	m.Parent = root
	local z = D / 2 - 6
	local mouth = CFrame.new(at(x, 13, z)) * CFrame.Angles(math.pi / 2, 0, 0) -- tube axis along Z
	-- The pipe sticking out of the wall, with a fat collar.
	Build.Tube("Pipe", mouth, 10, 8, 2.4, 28, Color3.fromRGB(236, 244, 250), m, { Material = Enum.Material.SmoothPlastic, Reflectance = 0.15 })
	local collar = Build.Torus("Collar", at(x, 13, z - 4.4), 11.2, 1.6, 28, color, m, Enum.Material.SmoothPlastic, 0.1)
	-- Turn the collar upright (Torus lies flat by default).
	collar:PivotTo(CFrame.new(at(x, 13, z - 4.4)) * CFrame.Angles(math.pi / 2, 0, 0))
	-- The swirling water inside.
	local swirl = part({ Name = "Swirl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 20, 20), CFrame = CFrame.new(at(x, 13, z - 1)) * CFrame.Angles(0, math.pi / 2, 0), Color = color:Lerp(Color3.new(1, 1, 1), 0.25), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = m })
	swirl.Transparency = 0.15
	swirl:SetAttribute("Spin", 1.6)
	local deco = Instance.new("Decal")
	deco.Texture = "rbxasset://textures/particles/explosion01_core_main.dds"
	deco.Face = Enum.NormalId.Left
	deco.Transparency = 0.4
	deco.Parent = swirl
	local back = part({ Name = "SwirlBack", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 20.4, 20.4), CFrame = CFrame.new(at(x, 13, z + 1)) * CFrame.Angles(0, math.pi / 2, 0), Color = color:Lerp(Color3.new(0, 0, 0), 0.5), Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
	back.CanCollide = true
	light(swirl, color, 26, 2.2)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(1, 1.6)
	sparks.Speed = NumberRange.new(4, 8)
	sparks.SpreadAngle = Vector2.new(40, 40)
	sparks.Rate = 14
	sparks.EmissionDirection = Enum.NormalId.Left
	sparks.Parent = swirl

	-- Number sign above.
	local sign = part({ Name = "PortalSign", Size = Vector3.new(16, 5, 1), CFrame = CFrame.new(at(x, 27.5, z - 2)), Color = color, Parent = m })
	surfaceText(sign, Enum.NormalId.Front, `FLUSH {index}`, Color3.new(1, 1, 1))

	-- The pad you stand on, with a glowing ring.
	local padCenter = at(x, 0, z - 17)
	local pad = Build.UprightCylinder("Pad", padCenter + Vector3.new(0, 0.3, 0), 7, 0.6, color:Lerp(Color3.new(1, 1, 1), 0.55), m, Enum.Material.SmoothPlastic)
	pad.Name = "PortalPad"
	pad:SetAttribute("Portal", index)
	local ring = Build.UprightCylinder("PadRing", padCenter + Vector3.new(0, 0.25, 0), 7.8, 0.5, color, m, Enum.Material.Neon)
	ring.CanCollide = false
	ring.CastShadow = false
	local padTop = Instance.new("SurfaceGui")
	padTop.Face = Enum.NormalId.Right -- the upright cylinder's top
	padTop.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	padTop.PixelsPerStud = 20
	padTop.LightInfluence = 0.3
	padTop.Parent = pad
	local padText = Instance.new("TextLabel")
	padText.BackgroundTransparency = 1
	padText.Size = UDim2.fromScale(0.7, 0.4)
	padText.Position = UDim2.fromScale(0.15, 0.3)
	padText.Rotation = -90
	padText.Font = Enum.Font.FredokaOne
	padText.TextScaled = true
	padText.Text = "STAND HERE"
	padText.TextColor3 = NAVY
	padText.Parent = padTop

	-- Floating status above the pad.
	local holder = part({ Name = "StatusAnchor", Size = Vector3.one, Color = Color3.new(1, 1, 1), CFrame = CFrame.new(padCenter + Vector3.new(0, 9, 0)), Transparency = 1, CanCollide = false, Parent = m })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(16, 4) -- in studs, so far-away signs shrink
	bb.MaxDistance = 140
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = holder
	local status = Instance.new("TextLabel")
	status.BackgroundTransparency = 1
	status.Size = UDim2.fromScale(1, 1)
	status.Font = Enum.Font.FredokaOne
	status.TextScaled = true
	status.TextColor3 = Color3.new(1, 1, 1)
	status.Text = "Step in to play!"
	status.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = color:Lerp(Color3.new(0, 0, 0), 0.6)
	st.Parent = status

	return { Index = index, Pad = pad, Status = status, Color = color }
end

---------------------------------------------------------------------------
-- Booths
---------------------------------------------------------------------------

local function awning(cf: CFrame, width: number, depth: number, a: Color3, b: Color3, parent: Instance)
	local stripes = 8
	for i = 0, stripes - 1 do
		local sx = width / stripes
		part({ Name = "Awning", Size = Vector3.new(sx, 0.4, depth), CFrame = cf * CFrame.new(-width / 2 + (i + 0.5) * sx, 0, 0) * CFrame.Angles(-0.32, 0, 0), Color = if i % 2 == 0 then a else b, Material = Enum.Material.Fabric, Parent = parent })
		part({ Name = "Flap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, sx, sx), CFrame = cf * CFrame.new(-width / 2 + (i + 0.5) * sx, -1.5, -depth / 2 + 0.2) * CFrame.Angles(0, math.pi / 2, 0), Color = if i % 2 == 0 then a else b, Material = Enum.Material.Fabric, Parent = parent })
	end
end

-- A market stall. `cf` is the counter centre on the floor, facing its
-- customers (LookVector). Returns the counter (the prompt goes on it).
local function stall(name: string, cf: CFrame, title: string, color: Color3, stripe: Color3): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = root
	local counter = part({ Name = "Counter", Size = Vector3.new(20, 5, 5), CFrame = cf * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(248, 236, 200), Material = Enum.Material.WoodPlanks, Parent = m })
	for i = -4, 4 do
		part({ Name = "CounterStripe", Size = Vector3.new(1.1, 4.6, 0.3), CFrame = cf * CFrame.new(i * 2.2, 2.4, -2.6), Color = if i % 2 == 0 then stripe else Color3.fromRGB(255, 250, 236), Parent = m })
	end
	part({ Name = "CounterTop", Size = Vector3.new(21, 0.6, 6), CFrame = cf * CFrame.new(0, 5.3, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = m })
	for _, sx in { -9.5, 9.5 } do
		part({ Name = "Post", Size = Vector3.new(0.9, 16, 0.9), CFrame = cf * CFrame.new(sx, 8, -2.4), Color = Color3.fromRGB(110, 130, 150), Material = Enum.Material.Metal, Parent = m })
		part({ Name = "Post", Size = Vector3.new(0.9, 16, 0.9), CFrame = cf * CFrame.new(sx, 8, 6), Color = Color3.fromRGB(110, 130, 150), Material = Enum.Material.Metal, Parent = m })
	end
	part({ Name = "BackWall", Size = Vector3.new(20, 15, 0.6), CFrame = cf * CFrame.new(0, 7.5, 6.3), Color = color, Parent = m })
	for _, sy in { 7.5, 11 } do
		part({ Name = "Shelf", Size = Vector3.new(18, 0.4, 2.4), CFrame = cf * CFrame.new(0, sy, 5), Color = C.Wood, Material = Enum.Material.Wood, Parent = m })
	end
	awning(cf * CFrame.new(0, 16.6, 1.8), 22, 10, Color3.fromRGB(240, 60, 60), Color3.fromRGB(255, 255, 255), m)
	local sign = part({ Name = "StallSign", Size = Vector3.new(16, 4, 0.8), CFrame = cf * CFrame.new(0, 20.5, 0.5), Color = GOLD, Parent = m })
	surfaceText(sign, Enum.NormalId.Front, title, Color3.fromRGB(236, 60, 60), Enum.Font.FredokaOne, Color3.new(1, 1, 1))
	local lamp = part({ Name = "StallLight", Size = Vector3.new(14, 0.3, 0.6), CFrame = cf * CFrame.new(0, 15.6, 0), Color = Color3.fromRGB(255, 244, 210), Material = Enum.Material.Neon, CastShadow = false, Parent = m })
	light(lamp, Color3.fromRGB(255, 236, 200), 22, 1.4, true)
	return m, counter
end

local function buildShopBooth(): BasePart
	local cf = CFrame.lookAt(at(-70, 0, -30), at(0, 0, -30))
	local m, counter = stall("ShopBooth", cf, "PLUNGE SHOP", Color3.fromRGB(80, 200, 210), Color3.fromRGB(255, 214, 60))
	-- Stock on the shelves and counter: rolls, ducks, coins.
	for i = -3, 3 do
		roll((cf * CFrame.new(i * 2.4, 7.7, 5)).Position, 0.75, m)
	end
	for i = -2, 2 do
		duck(cf * CFrame.new(i * 3.4, 11.2, 5) * CFrame.Angles(0, math.pi, 0), 0.55, m)
	end
	for i = 1, 8 do
		part({ Name = "Coin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.6, 1.6), CFrame = cf * CFrame.new(-6 + (i % 4) * 0.4, 5.75 + i * 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2, Parent = m })
	end
	plunger((cf * CFrame.new(5, 5.6, 0)).Position, 0.35, 0.3, m)
	return counter
end

local function buildPlungerBooth(): BasePart
	local cf = CFrame.lookAt(at(70, 0, -30), at(0, 0, -30))
	local m, counter = stall("PlungerBooth", cf, "PLUNGER BOOTH", Color3.fromRGB(150, 110, 230), Color3.fromRGB(170, 120, 255))
	-- Plungers of every tier on display, best at the top.
	local order: { Config.PlungerDef } = {}
	for _, def in Config.Plungers do
		if def.Order and def.Order > 1 then
			table.insert(order, def)
		end
	end
	table.sort(order, function(a, b)
		return (a.Order :: number) < (b.Order :: number)
	end)
	for i, def in order do
		local x = -8 + (i - 1) * 4
		local base = cf * CFrame.new(x, 5.6, 4.4)
		local cup = part({ Name = "DisplayCup", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = base * CFrame.new(0, 0.6, 0), Color = def.CupColor, Material = def.CupMaterial or Enum.Material.SmoothPlastic, Reflectance = 0.15, Parent = m })
		part({ Name = "DisplayStick", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.5, 0.4, 0.4), CFrame = base * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = def.StickColor, Material = def.StickMaterial, Parent = m })
		if def.Glow then
			local s = Instance.new("Sparkles")
			s.SparkleColor = def.Glow
			s.Parent = cup
		end
	end
	local robux = part({ Name = "RobuxSign", Size = Vector3.new(9, 2.2, 0.4), CFrame = cf * CFrame.new(0, 2.6, -2.9), Color = Color3.fromRGB(60, 200, 110), Parent = m })
	surfaceText(robux, Enum.NormalId.Front, "START WITH A BETTER PLUNGER", Color3.new(1, 1, 1))
	return counter
end

-- The FREE PLUNGER kiosk: pink and gold so it stands out from the room's
-- blue tiles, with a giant Supporter Plunger floating over it, a light
-- shaft, a glowing ring on the floor and a big floating "FREE" sign that
-- reads from across the room. Faces the spawn.
local function buildSupportBooth(): BasePart
	local m = Instance.new("Model")
	m.Name = "SupportBooth"
	m.Parent = root
	local PINK = Color3.fromRGB(255, 80, 170)
	local PURPLE = Color3.fromRGB(130, 70, 220)
	local WHITE = Color3.fromRGB(255, 255, 255)
	local c = at(-44, 0, -36)
	local cf = CFrame.lookAt(c, at(0, 0, -60))
	-- Round stage with a glowing rim.
	Build.UprightCylinder("Stage", c + Vector3.new(0, 0.6, 0), 11, 1.2, PURPLE, m, Enum.Material.SmoothPlastic)
	local rim = Build.UprightCylinder("StageGlow", c + Vector3.new(0, 0.35, 0), 11.6, 0.7, PINK, m, Enum.Material.Neon)
	rim.CanCollide = false
	rim.CastShadow = false
	-- Counter (pink with white stripes) and a gold top.
	local counter = part({ Name = "Counter", Size = Vector3.new(14, 4.4, 4), CFrame = cf * CFrame.new(0, 3.4, -3), Color = PINK, Material = Enum.Material.SmoothPlastic, Parent = m })
	for i = -3, 3 do
		part({ Name = "CounterStripe", Size = Vector3.new(0.8, 4, 0.2), CFrame = cf * CFrame.new(i * 2, 3.4, -5.1), Color = WHITE, Parent = m })
	end
	part({ Name = "CounterTop", Size = Vector3.new(15, 0.6, 5), CFrame = cf * CFrame.new(0, 5.9, -3), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2, Parent = m })
	local front = part({ Name = "CounterSign", Size = Vector3.new(11, 2.4, 0.3), CFrame = cf * CFrame.new(0, 3.6, -5.3), Color = Color3.fromRGB(60, 200, 110), Parent = m })
	surfaceText(front, Enum.NormalId.Front, "JOIN THE GROUP!", WHITE)
	-- Big billboard behind, framed in gold neon.
	local board = part({ Name = "Billboard", Size = Vector3.new(20, 13, 0.8), CFrame = cf * CFrame.new(0, 13, 4), Color = PURPLE, Parent = m })
	local bg = Instance.new("SurfaceGui")
	bg.Face = Enum.NormalId.Front
	bg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	bg.PixelsPerStud = 30
	bg.LightInfluence = 0
	bg.Parent = board
	local grad = Instance.new("Frame")
	grad.Size = UDim2.fromScale(1, 1)
	grad.BorderSizePixel = 0
	grad.BackgroundColor3 = WHITE
	grad.Parent = bg
	local gg = Instance.new("UIGradient")
	gg.Rotation = 90
	gg.Color = ColorSequence.new(PINK, PURPLE)
	gg.Parent = grad
	local function line(text: string, y: number, h: number, color: Color3)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(0.92, 0, h, 0)
		l.Position = UDim2.new(0.04, 0, y, 0)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		l.Parent = grad
		local s = Instance.new("UIStroke")
		s.Thickness = 5
		s.Color = NAVY
		s.Parent = l
	end
	line("\u{1F381} FREE PLUNGER!", 0.05, 0.36, GOLD)
	line("Join the group = a better plunger", 0.45, 0.2, WHITE)
	line("+ free coins every game!", 0.68, 0.2, WHITE)
	for _, spec in { { 0, 6.9, 21.4, 0.8 }, { 0, -6.9, 21.4, 0.8 } } do
		part({ Name = "Frame", Size = Vector3.new(spec[3], spec[4], 1), CFrame = cf * CFrame.new(spec[1], 13 + spec[2], 3.9), Color = GOLD, Material = Enum.Material.Neon, CastShadow = false, Parent = m })
	end
	for _, sx in { -10.3, 10.3 } do
		part({ Name = "Frame", Size = Vector3.new(0.8, 14.6, 1), CFrame = cf * CFrame.new(sx, 13, 3.9), Color = GOLD, Material = Enum.Material.Neon, CastShadow = false, Parent = m })
		part({ Name = "Pillar", Size = Vector3.new(1.4, 20, 1.4), CFrame = cf * CFrame.new(sx, 10, 4.8), Color = WHITE, Material = Enum.Material.SmoothPlastic, Parent = m })
	end
	-- A giant Supporter Plunger floating above, spinning and sparkling.
	local top = c + Vector3.new(0, 23, 0) -- the room is 46 high
	local cup = part({ Name = "GiantCup", Shape = Enum.PartType.Ball, Size = Vector3.one * 6.5, CFrame = CFrame.new(top), Color = PINK, Reflectance = 0.15, CanCollide = false, Parent = m })
	local stick = part({ Name = "GiantStick", Shape = Enum.PartType.Cylinder, Size = Vector3.new(12, 1.2, 1.2), CFrame = CFrame.new(top + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = WHITE, CanCollide = false, Parent = m })
	stick:SetAttribute("Spin", 1.2)
	part({ Name = "GiantKnob", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(top + Vector3.new(0, 13.3, 0)), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = Color3.fromRGB(255, 170, 220)
	sp.Parent = cup
	light(cup, PINK, 40, 2.5)
	-- A soft pink light shaft from the plunger to the stage.
	local shaft = part({ Name = "LightShaft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(26, 14, 14), CFrame = CFrame.new(c + Vector3.new(0, 14, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.9, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	shaft:SetAttribute("NoDress", true)
	-- The floating sign, readable from across the room.
	local signAnchor = part({ Name = "FreeSignAnchor", Size = Vector3.one, CFrame = CFrame.new(top + Vector3.new(0, 17.5, 0)), Color = WHITE, Transparency = 1, CanCollide = false, CanQuery = false, Parent = m })
	local bb = Instance.new("BillboardGui")
	bb.Name = "FreeSign"
	bb.Size = UDim2.fromScale(24, 6)
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.Parent = signAnchor
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "\u{1F381} FREE PLUNGER!"
	t.TextColor3 = GOLD
	t.Parent = bb
	local ts = Instance.new("UIStroke")
	ts.Thickness = 6
	ts.Color = Color3.fromRGB(150, 20, 90)
	ts.Parent = t
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("NoDress", true)
		end
	end
	return counter
end

local function buildVIPStand(): BasePart
	local m = Instance.new("Model")
	m.Name = "VIPStand"
	m.Parent = root
	local c = at(-72, 0, 28)
	-- Gold stage with a red carpet and velvet ropes.
	Build.UprightCylinder("Stage", c + Vector3.new(0, 0.8, 0), 13, 1.6, Color3.fromRGB(70, 30, 90), m, Enum.Material.SmoothPlastic)
	local edge = Build.UprightCylinder("StageEdge", c + Vector3.new(0, 0.5, 0), 13.6, 1.0, GOLD, m, Enum.Material.Metal)
	edge.CanCollide = false
	part({ Name = "Carpet", Size = Vector3.new(8, 0.2, 20), CFrame = CFrame.new(at(-58, 0.1, 28)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(200, 30, 50), Material = Enum.Material.Fabric, Parent = m })
	for _, dz in { -5, 5 } do
		for _, dx in { -4, 4, 12 } do
			local post = Build.UprightCylinder("RopePost", at(-58 + dx, 2, 28 + dz), 0.5, 4, GOLD, m, Enum.Material.Metal)
			post.Parent = m
			part({ Name = "PostTop", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, CFrame = CFrame.new(at(-58 + dx, 4.3, 28 + dz)), Color = GOLD, Material = Enum.Material.Metal, Parent = m })
		end
		part({ Name = "Rope", Shape = Enum.PartType.Cylinder, Size = Vector3.new(16, 0.6, 0.6), CFrame = CFrame.new(at(-54, 3.4, 28 + dz)), Color = Color3.fromRGB(170, 20, 40), Material = Enum.Material.Fabric, Parent = m })
	end
	-- A golden throne toilet for VIPs (and photos).
	local t = toilet(CFrame.lookAt(c + Vector3.new(0, 1.6, 0), c + Vector3.new(10, 1.6, 0)), 2.6, m)
	for _, p in t:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Water" then
			p.Color = GOLD
			p.Material = Enum.Material.Metal
			p.Reflectance = 0.25
		end
	end
	-- Big crown floating above, slowly spinning (client spins Spin parts).
	local crown = part({ Name = "Crown", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 7, 7), CFrame = CFrame.new(c + Vector3.new(0, 22, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.3, CanCollide = false, Parent = m })
	crown:SetAttribute("Spin", 0.8)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local tip = part({ Name = "CrownTip", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3, CFrame = CFrame.new(c + Vector3.new(math.cos(a) * 3.1, 24.3, math.sin(a) * 3.1)), Color = Color3.fromRGB(255, 90, 160), Material = Enum.Material.Neon, CanCollide = false, Parent = m })
		tip.CastShadow = false
	end
	light(crown, GOLD, 30, 2)
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = GOLD
	sp.Parent = crown
	local sign = part({ Name = "VIPSign", Size = Vector3.new(14, 4.5, 0.8), CFrame = CFrame.lookAt(c + Vector3.new(-9, 13, 0), c + Vector3.new(20, 13, 0)), Color = Color3.fromRGB(70, 30, 90), Parent = m })
	surfaceText(sign, Enum.NormalId.Front, "\u{1F451} VIP", GOLD, Enum.Font.FredokaOne, Color3.fromRGB(40, 10, 50))
	-- The thing you walk up to: a gold pedestal at the end of the carpet.
	local pedestal = Build.UprightCylinder("VIPPedestal", at(-46, 2.2, 28), 2.2, 4.4, GOLD, m, Enum.Material.Metal)
	pedestal.Reflectance = 0.2
	return pedestal
end

---------------------------------------------------------------------------
-- Leaderboard (right wall)
---------------------------------------------------------------------------

local function buildBoard(): ({ TextLabel }, TextLabel)
	local m = Instance.new("Model")
	m.Name = "Leaderboard"
	m.Parent = root
	local cf = CFrame.lookAt(at(W / 2 - 2.5, 20, 18), at(0, 20, 18))
	local board = part({ Name = "Board", Size = Vector3.new(34, 30, 1.2), CFrame = cf, Color = NAVY, Parent = m })
	local glow = part({ Name = "BoardGlow", Size = Vector3.new(36, 32, 0.6), CFrame = cf * CFrame.new(0, 0, 0.6), Color = GOLD, Material = Enum.Material.Neon, CastShadow = false, Parent = m })
	light(glow, Color3.fromRGB(255, 220, 140), 24, 1)
	for _, sx in { -15, 15 } do
		part({ Name = "BoardPost", Size = Vector3.new(1.4, 20, 1.4), CFrame = cf * CFrame.new(sx, -15, 0.8), Color = Color3.fromRGB(110, 130, 150), Material = Enum.Material.Metal, Parent = m })
		part({ Name = "BoardKnob", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, CFrame = cf * CFrame.new(sx, 15.6, 0), Color = Color3.fromRGB(236, 60, 60), Parent = m })
	end
	duck(cf * CFrame.new(10, 15.2, 0) * CFrame.Angles(0, math.pi, 0), 0.9, m)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 22
	gui.LightInfluence = 0
	gui.Parent = board
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 0.13)
	title.Position = UDim2.fromScale(0, 0.03)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = "\u{23F1} FASTEST FLUSHERS"
	title.TextColor3 = GOLD
	title.Parent = gui
	local ts = Instance.new("UIStroke")
	ts.Thickness = 4
	ts.Parent = title
	local sub = title:Clone()
	sub.Size = UDim2.fromScale(1, 0.05)
	sub.Position = UDim2.fromScale(0, 0.16)
	sub.Text = "QUICKEST FULL DRAINS \u{2022} ALL TIME"
	sub.TextColor3 = Color3.fromRGB(180, 210, 240)
	sub.Parent = gui
	local rows: { TextLabel } = {}
	for i = 1, Config.Runs.BoardSize do
		local row = Instance.new("Frame")
		row.Size = UDim2.fromScale(0.9, 0.066)
		row.Position = UDim2.fromScale(0.05, 0.23 + (i - 1) * 0.073)
		row.BackgroundColor3 = if i == 1 then Color3.fromRGB(255, 200, 60) elseif i == 2 then Color3.fromRGB(200, 214, 230) elseif i == 3 then Color3.fromRGB(220, 150, 90) else Color3.fromRGB(40, 70, 120)
		row.BackgroundTransparency = if i <= 3 then 0.1 else 0.3
		row.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = row
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.94, 0.86)
		label.Position = UDim2.fromScale(0.03, 0.07)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = if i <= 3 then NAVY else Color3.new(1, 1, 1)
		label.Text = `{i}.  ---`
		label.RichText = true
		label.Parent = row
		rows[i] = label
	end
	local note = title:Clone()
	note.Size = UDim2.fromScale(1, 0.04)
	note.Position = UDim2.fromScale(0, 0.95)
	note.Text = "Be the first to drain the whole toilet!"
	note.TextColor3 = Color3.fromRGB(180, 210, 240)
	note.Parent = gui
	return rows, note
end

---------------------------------------------------------------------------
-- Funny stuff everywhere
---------------------------------------------------------------------------

local function buildDecor()
	-- Toilet paper pyramids in the corners.
	local function pyramid(cx: number, cz: number)
		local s = 1.4
		for level = 0, 3 do
			local n = 4 - level
			for i = 0, n - 1 do
				for j = 0, n - 1 do
					roll(at(cx + (i - (n - 1) / 2) * 3.4 * s, level * 2.2 * s * 1.0, cz + (j - (n - 1) / 2) * 3.4 * s), s)
				end
			end
		end
	end
	pyramid(-82, -66)
	pyramid(86, -6)

	-- Giant plungers stuck in the floor.
	plunger(at(-64, 0, -52), 1.3, 0.15)
	plunger(at(32, 0, -42), 1.3, -0.12)
	plunger(at(-88, 0, 50), 1.6, 0.08)

	-- A giant rubber duck watching over the spawn, and a duck family.
	duck(CFrame.lookAt(at(72, 0, -70), at(0, 0, -40)), 4)
	for i = 0, 3 do
		duck(CFrame.lookAt(at(60 - i * 5, 0, -66 + i * 1.5), at(0, 0, -40)), 0.8 - i * 0.1)
	end

	-- Puddles with ducks.
	puddle(at(22, 0, -56), 6, 2)
	puddle(at(-40, 0, -54), 5, 1)
	wetSign(CFrame.lookAt(at(30, 0, -50), at(0, 0, -80)), "CAUTION\nVERY WET")
	wetSign(CFrame.lookAt(at(-16, 0, -44), at(0, 0, -80)), "WET FLOOR\n(SORRY)")

	-- A row of toilets with funny things in them, along the left wall.
	local items = { "Plant", "Duck", "Rolls", "Fish" }
	for i, what in items do
		local cf = CFrame.lookAt(at(-W / 2 + 4, 0, -66 + (i - 1) * 9 - 0 + 46), at(0, 0, -66 + (i - 1) * 9 + 46))
		local t = toilet(cf, 1.6)
		local seat = (cf * CFrame.new(0, 3.6, -0.3)).Position
		if what == "Plant" then
			part({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = CFrame.new(seat + Vector3.new(0, 1.6, 0)), Color = Color3.fromRGB(80, 180, 80), Material = Enum.Material.Grass, Parent = t })
			part({ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.one * 1, CFrame = CFrame.new(seat + Vector3.new(0.8, 3.3, 0)), Color = Color3.fromRGB(255, 100, 160), Parent = t })
		elseif what == "Duck" then
			duck(CFrame.new(seat) * CFrame.Angles(0, math.pi / 2, 0), 0.6, t)
		elseif what == "Rolls" then
			roll(seat, 0.6, t)
			roll(seat + Vector3.new(0, 1.35, 0), 0.6, t)
		elseif what == "Fish" then
			part({ Name = "Fish", Size = Vector3.new(0.6, 1.2, 2.4), CFrame = CFrame.new(seat + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0.6, 0.3), Color = Color3.fromRGB(255, 140, 40), Parent = t })
		end
	end
	-- A row of toilet stalls along the right wall (behind the booth), purely
	-- for looks: cubicles with side panels, a top rail, and doors standing on
	-- the floor with handles, hinges and FREE / OCCUPIED locks.
	local DEPTH = 7
	local DOOR = Color3.fromRGB(96, 176, 214)
	local PANEL = Color3.fromRGB(236, 246, 252)
	local STEEL = Color3.fromRGB(190, 200, 210)
	local wallX = W / 2
	local frontX = wallX - DEPTH
	for i = 0, 4 do
		-- Side panels between the cubicles (one more than the doors).
		local z = -71 + i * 10
		part({ Name = "StallPanel", Size = Vector3.new(DEPTH, 14, 0.5), CFrame = CFrame.new(at(wallX - DEPTH / 2, 7, z)), Color = PANEL, Material = Enum.Material.SmoothPlastic, Parent = root })
		part({ Name = "StallPost", Size = Vector3.new(0.8, 15, 0.8), CFrame = CFrame.new(at(frontX, 7.5, z)), Color = STEEL, Material = Enum.Material.Metal, Parent = root })
		part({ Name = "StallFoot", Size = Vector3.new(1.4, 0.4, 1.4), CFrame = CFrame.new(at(frontX, 0.2, z)), Color = STEEL, Material = Enum.Material.Metal, Parent = root })
	end
	part({ Name = "StallRail", Size = Vector3.new(0.6, 0.6, 41), CFrame = CFrame.new(at(frontX, 15, -51)), Color = STEEL, Material = Enum.Material.Metal, Parent = root })
	for i = 0, 3 do
		local z = -66 + i * 10
		local occupied = i == 2
		local cf = CFrame.lookAt(at(frontX, 0, z), at(0, 0, z))
		-- The door sits on the floor and fills the gap between the posts.
		local door = part({ Name = "StallDoor", Size = Vector3.new(9.1, 13.6, 0.4), CFrame = cf * CFrame.new(0, 6.8, 0), Color = DOOR, Material = Enum.Material.SmoothPlastic, Parent = root })
		part({ Name = "DoorTrim", Size = Vector3.new(7.6, 9.6, 0.1), CFrame = door.CFrame * CFrame.new(0, 0.6, -0.25), Color = DOOR:Lerp(Color3.new(1, 1, 1), 0.2), Material = Enum.Material.SmoothPlastic, Parent = root })
		for _, hy in { 3, 10.6 } do
			part({ Name = "Hinge", Size = Vector3.new(0.3, 1.4, 0.6), CFrame = cf * CFrame.new(4.35, hy, 0), Color = STEEL, Material = Enum.Material.Metal, Parent = root })
		end
		part({ Name = "Handle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.5, 0.5), CFrame = cf * CFrame.new(-3.6, 6.8, -0.5) * CFrame.Angles(0, math.pi / 2, 0), Color = STEEL, Material = Enum.Material.Metal, Parent = root })
		local lock = part({ Name = "StallLock", Size = Vector3.new(2.6, 0.9, 0.15), CFrame = cf * CFrame.new(-3, 8.2, -0.28), Color = if occupied then Color3.fromRGB(236, 60, 60) else Color3.fromRGB(70, 200, 110), Material = Enum.Material.Neon, Parent = root })
		surfaceText(lock, Enum.NormalId.Front, if occupied then "OCCUPIED" else "FREE", Color3.new(1, 1, 1))
		local sign = part({ Name = "StallNumber", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 2, 2), CFrame = cf * CFrame.new(0, 11.4, -0.3) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.new(1, 1, 1), Parent = root })
		surfaceText(sign, Enum.NormalId.Right, `{i + 1}`, NAVY)
	end

	-- A bathtub full of bubbles near the VIP stage.
	local tubCF = CFrame.new(at(60, 0, 34)) * CFrame.Angles(0, 0.3, 0)
	part({ Name = "Tub", Size = Vector3.new(20, 5, 10), CFrame = tubCF * CFrame.new(0, 3, 0), Color = C.Porcelain, Reflectance = 0.1 })
	local foam = part({ Name = "Foam", Size = Vector3.new(18.6, 1, 8.6), CFrame = tubCF * CFrame.new(0, 5.8, 0), Color = C.Foam, Material = Enum.Material.Sand, CanCollide = false })
	for i = 1, 10 do
		part({ Name = "FoamBall", Shape = Enum.PartType.Ball, Size = Vector3.one * (1.5 + math.random() * 2), CFrame = tubCF * CFrame.new(math.random(-8, 8), 6.4, math.random(-3, 3)), Color = C.Foam, Material = Enum.Material.Sand, CanCollide = false })
	end
	bubbles(foam, 5, 1.6)
	duck(tubCF * CFrame.new(3, 6, 0) * CFrame.Angles(0, 1, 0), 0.8)
	for _, sx in { -9, 9 } do
		for _, sz in { -4, 4 } do
			part({ Name = "TubFoot", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4, CFrame = tubCF * CFrame.new(sx, 0.6, sz), Color = GOLD, Material = Enum.Material.Metal })
		end
	end

	-- Bubbles drifting through the whole room.
	local air = part({ Name = "BubbleSource", Color = Color3.new(1, 1, 1), Size = Vector3.new(W - 20, 1, D - 20), CFrame = CFrame.new(at(0, 1, 0)), Transparency = 1, CanCollide = false, CastShadow = false })
	bubbles(air, 10, 1.1)

	-- Welcome mat at the spawn.
	local mat = part({ Name = "WelcomeMat", Size = Vector3.new(10, 0.2, 22), CFrame = CFrame.new(at(0, 0.1, -60)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(70, 160, 220), Material = Enum.Material.Fabric })
	surfaceText(mat, Enum.NormalId.Top, "WELCOME, PLUNGER!", Color3.new(1, 1, 1))
end

---------------------------------------------------------------------------

function HubBuilder.Build(spawnEnabled: boolean): Built
	O = Config.Hub.Origin
	root = Instance.new("Model")
	root.Name = "Hub"
	buildRoom()
	buildTitle()
	buildFountain()
	local portals: { Portal } = {}
	local count = Config.Hub.Portals
	for i = 1, count do
		-- Numbered left to right as you look at them from the spawn.
		local x = 75 - (i - 1) * (150 / (count - 1))
		portals[i] = buildPortal(i, x)
	end
	local shop = buildShopBooth()
	local booth = buildPlungerBooth()
	local support = buildSupportBooth()
	local vip = buildVIPStand()
	local rows, note = buildBoard()
	buildDecor()

	local spawnCF = CFrame.lookAt(at(0, 3, -60), at(0, 3, 0))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(14, 1, 8)
	spawn.CFrame = CFrame.lookAt(at(0, 0.5, -60), at(0, 0.5, 0))
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Enabled = spawnEnabled
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = root

	root.Parent = workspace
	return {
		Model = root,
		SpawnCFrame = spawnCF,
		Portals = portals,
		ShopBooth = shop,
		PlungerBooth = booth,
		SupportBooth = support,
		VIPStand = vip,
		BoardRows = rows,
		BoardNote = note,
	}
end

return HubBuilder
