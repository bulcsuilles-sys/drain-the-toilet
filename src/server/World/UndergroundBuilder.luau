--!strict
-- Builds everything under the bathroom floor, top to bottom:
--
--   Drain pipe     straight down from the hole in the bowl
--   Pipe Junction  a big round tiled chamber full of candy-coloured pipes,
--                  a catwalk and a walk-in pipe (secret!)
--   Shaft          from the Junction's floor grate into the Sewer roof
--   Sewer          a long brick tunnel with an arched roof, walkways on
--                  both sides, lamps, ladders, and a sealed vault door
--
-- Every size comes from Config.Underground, so the water maths in
-- DrainMath and the walls here always line up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Build = require(script.Parent.Build)

local UndergroundBuilder = {}

local W = Config.World
local U = Config.Underground
local J = U.Junction
local S = U.Sewer
local C = Style.Colors
local M = Style.Materials

local CX, CZ = W.BowlCenter.X, W.BowlCenter.Z
-- Turns a CFrame so its UpVector runs along world +X (for tunnel pieces).
local ALONG_X = CFrame.Angles(0, 0, -math.pi / 2)

local function log(...)
	if Config.Debug.Verbose then
		print("[UndergroundBuilder]", ...)
	end
end

local function folder(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Point on the Junction wall circle.
local function onCircle(angleDeg: number, radius: number, y: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(CX + math.cos(a) * radius, y, CZ + math.sin(a) * radius)
end

-- CFrame whose UpVector points along `dir` (for tubes along any direction).
local function axisCFrame(position: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(position, position + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- A dripping water effect (falling drops) from a part's bottom face.
local function addDrips(part: BasePart, rate: number)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, -part.Size.Y / 2, 0)
	attachment.Parent = part
	local drips = Instance.new("ParticleEmitter")
	drips.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drips.Color = ColorSequence.new(Color3.fromRGB(190, 240, 255))
	drips.LightEmission = 0.3
	drips.Size = NumberSequence.new(0.6)
	drips.Transparency = NumberSequence.new(0.2)
	drips.Lifetime = NumberRange.new(1.4, 2)
	drips.Rate = rate
	drips.Speed = NumberRange.new(0)
	drips.Acceleration = Vector3.new(0, -60, 0)
	drips.EmissionDirection = Enum.NormalId.Bottom
	drips.SpreadAngle = Vector2.new(10, 10)
	drips.Parent = attachment
end

---------------------------------------------------------------------------
-- Drain pipe: bowl -> Junction ceiling
---------------------------------------------------------------------------

local function buildDrainPipe(parent: Instance)
	local model = folder("DrainPipe", parent)
	local top = U.DrainPipeTopY - 2.5
	local bottom = J.CeilingY
	-- Alternating stripes, so falling down it feels fast.
	local stripes = 8
	local stripe = (top - bottom) / stripes
	for i = 0, stripes - 1 do
		local y = bottom + (i + 0.5) * stripe
		Build.Tube("Stripe", CFrame.new(CX, y, CZ), U.DrainPipeRadius, stripe + 0.05, 2, 24, if i % 2 == 0 then C.PipeInside else C.PipeInsideAlt, model, { CastShadow = false })
	end
end

---------------------------------------------------------------------------
-- Pipe Junction
---------------------------------------------------------------------------

-- The walk-in secret pipe on the Junction wall.
local SECRET_PIPE_ANGLE = 290
local SECRET_PIPE_Y = -92
local SECRET_PIPE_RADIUS = 8

-- A pipe coming radially out of the Junction wall.
type PipeSpec = {
	Angle: number,
	Y: number,
	Radius: number,
	Jut: number, -- how far it sticks out into the room
	Color: Color3,
	Behind: number?, -- how far it continues behind the wall (walk-in pipes)
	Pour: boolean?, -- water pouring out of it
}

local function buildWallPipe(parent: Instance, spec: PipeSpec)
	local model = folder("Pipe", parent)
	local a = math.rad(spec.Angle)
	local outward = Vector3.new(math.cos(a), 0, math.sin(a))
	local mouthR = J.Radius - spec.Jut
	local backR = J.Radius + (spec.Behind or 4)
	local mid = (mouthR + backR) / 2
	local center = Vector3.new(CX, spec.Y, CZ) + outward * mid
	local cf = axisCFrame(center, outward)
	local length = backR - mouthR
	Build.Tube("Body", cf, spec.Radius, length, 1.6, 20, spec.Color, model, { Reflectance = 0.05 })

	-- Chunky flange at the mouth, and one where it meets the wall.
	local mouthCF = axisCFrame(Vector3.new(CX, spec.Y, CZ) + outward * (mouthR + 1.2), outward)
	Build.Tube("MouthFlange", mouthCF, spec.Radius + 1.4, 2.4, 2.4, 20, spec.Color:Lerp(Color3.new(1, 1, 1), 0.18), model)
	Build.BoltRing(mouthCF * CFrame.new(0, -1.3, 0), spec.Radius + 2.6, 8, 1.4, C.Bolt, model)
	if spec.Jut > 3 then
		local wallCF = axisCFrame(Vector3.new(CX, spec.Y, CZ) + outward * (J.Radius - 1.6), outward)
		Build.Tube("WallFlange", wallCF, spec.Radius + 1.4, 3, 3, 20, spec.Color:Lerp(Color3.new(0, 0, 0), 0.15), model)
	end

	-- Dark inside, so the open end reads as a deep pipe.
	local plug = Build.Part({
		Name = "Darkness",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, spec.Radius * 2 + 1, spec.Radius * 2 + 1),
		CFrame = CFrame.lookAt(Vector3.new(CX, spec.Y, CZ) + outward * (backR - 0.5), Vector3.new(CX, spec.Y, CZ) + outward * (backR + 10)) * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.DrainDark,
		CastShadow = false,
		Parent = model,
	})
	if not spec.Behind then
		plug.CFrame = CFrame.lookAt(Vector3.new(CX, spec.Y, CZ) + outward * (mouthR + 5), Vector3.new(CX, spec.Y, CZ) + outward * 1000) * CFrame.Angles(0, math.pi / 2, 0)
	end

	if spec.Pour then
		-- A sheet of water spilling from the mouth down to the floor.
		local lip = Vector3.new(CX, spec.Y - spec.Radius + 0.5, CZ) + outward * (mouthR - 1.5)
		local fall = lip.Y - J.FloorY
		local stream = Build.Part({
			Name = "Pour",
			Size = Vector3.new(spec.Radius * 1.1, fall, 2.2),
			CFrame = CFrame.lookAt(lip - Vector3.new(0, fall / 2, 0), lip - Vector3.new(0, fall / 2, 0) + outward),
			Color = Color3.fromRGB(150, 232, 240),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
		stream.CanQuery = false
		local texture = Instance.new("Texture")
		texture.Texture = "rbxasset://textures/particles/smoke_main.dds"
		texture.StudsPerTileU = 8
		texture.StudsPerTileV = 16
		texture.Transparency = 0.5
		texture.Face = Enum.NormalId.Back
		texture.Parent = stream
		stream:SetAttribute("ScrollTexture", 30)
	end
end

local function buildCatwalk(parent: Instance)
	local model = folder("Catwalk", parent)
	local fromDeg, toDeg = 252, 330
	local inner, outer = J.Radius - 15, J.Radius
	local topY = SECRET_PIPE_Y - SECRET_PIPE_RADIUS
	local steps = 14
	local stepDeg = (toDeg - fromDeg) / steps
	for i = 0, steps - 1 do
		local deg = fromDeg + (i + 0.5) * stepDeg
		local p = onCircle(deg, (inner + outer) / 2, topY - 0.6)
		local chord = 2 * math.pi * outer * (stepDeg / 360) * 1.04
		Build.Part({
			Name = "Deck",
			Size = Vector3.new(chord, 1.2, outer - inner),
			CFrame = CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)),
			Color = C.Catwalk,
			Material = M.Grate,
			Parent = model,
		})
		-- Brackets underneath, every other step.
		if i % 2 == 0 then
			local b = onCircle(deg, outer - 3, topY - 4)
			Build.Part({
				Name = "Bracket",
				Size = Vector3.new(1.2, 6, 5),
				CFrame = CFrame.lookAt(b, Vector3.new(CX, b.Y, CZ)) * CFrame.Angles(math.rad(35), 0, 0),
				Color = C.LampCage,
				Material = Enum.Material.Metal,
				Parent = model,
			})
		end
		-- Railing posts along the inside edge.
		local post = onCircle(deg, inner + 0.8, topY + 2.4)
		Build.Part({
			Name = "Post",
			Size = Vector3.new(0.8, 4.8, 0.8),
			CFrame = CFrame.new(post),
			Color = C.PipeRed,
			Material = Enum.Material.Metal,
			Parent = model,
		})
		local r0 = onCircle(fromDeg + i * stepDeg, inner + 0.8, topY + 4.6)
		local r1 = onCircle(fromDeg + (i + 1) * stepDeg, inner + 0.8, topY + 4.6)
		Build.Part({
			Name = "Rail",
			Size = Vector3.new(0.9, 0.9, (r1 - r0).Magnitude + 0.6),
			CFrame = CFrame.lookAt((r0 + r1) / 2, r1),
			Color = C.PipeRed,
			Material = Enum.Material.Metal,
			Parent = model,
		})
	end
	-- A ladder up from the floor at the near end.
	local ladderPos = onCircle(fromDeg - 2.5, J.Radius - 1.4, J.FloorY + (topY - J.FloorY) / 2)
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, math.floor((topY - J.FloorY) / 2 + 0.5) * 2, 2)
	ladder.CFrame = CFrame.lookAt(ladderPos, Vector3.new(CX, ladderPos.Y, CZ))
	ladder.Color = C.Catwalk
	ladder.Material = Enum.Material.Metal
	ladder.Parent = model
end

local function buildJunction(parent: Instance): Model
	local model = folder("PipeJunction", parent)
	local height = J.CeilingY - J.FloorY

	-- Tiled wall in bands, with a gap for the walk-in pipe.
	local bands = 8
	local band = height / bands
	local bandColors = { C.JunctionTileAlt, C.JunctionTile, C.JunctionTile, C.JunctionTileAlt, C.JunctionTile, C.JunctionTile, C.JunctionTileAlt, C.JunctionTile }
	local secretA = math.rad(SECRET_PIPE_ANGLE)
	for i = 0, bands - 1 do
		local y0 = J.FloorY + i * band
		local y1 = y0 + band
		local hitsSecret = y1 > SECRET_PIPE_Y - SECRET_PIPE_RADIUS + 0.5 and y0 < SECRET_PIPE_Y + SECRET_PIPE_RADIUS + 1.6
		Build.Tube("WallBand", CFrame.new(CX, (y0 + y1) / 2, CZ), J.Radius, band + 0.05, 4, 72, bandColors[i + 1], model, {
			Skip = if hitsSecret
				then function(a: number): boolean
					local d = math.abs(((a - secretA + math.pi) % (math.pi * 2)) - math.pi)
					return d < math.rad(6)
				end
				else nil,
			CastShadow = false,
		})
	end
	-- Orange trim stripes.
	for _, y in { J.FloorY + 30, J.FloorY + 60 } do
		Build.Tube("Trim", CFrame.new(CX, y, CZ), J.Radius - 0.7, 1.4, 0.8, 72, C.JunctionStripe, model, {
			Skip = function(a: number): boolean
				local d = math.abs(((a - secretA + math.pi) % (math.pi * 2)) - math.pi)
				return d < math.rad(8) and math.abs(y - SECRET_PIPE_Y) < 12
			end,
			CastShadow = false,
			CanCollide = false,
		})
	end
	-- Skirting where the wall meets the floor.
	Build.Tube("Skirting", CFrame.new(CX, J.FloorY + 1, CZ), J.Radius - 1.2, 2, 1.2, 72, C.JunctionStripe, model, { CastShadow = false })

	-- Floor: concentric rings like a giant drain, grate in the middle.
	local floorCF = CFrame.new(CX, J.FloorY - 3, CZ)
	Build.Annulus("FloorInner", floorCF, U.ShaftRadius, 30, 6, 28, C.JunctionFloorAlt, model, M.Concrete)
	Build.Annulus("FloorMiddle", floorCF, 30, 56, 6, 44, C.JunctionFloor, model, M.Concrete)
	Build.Annulus("FloorOuter", floorCF, 56, J.Radius + 4, 6, 60, C.JunctionFloorAlt, model, M.Concrete)
	Build.Torus("GrateCollar", Vector3.new(CX, J.FloorY + 0.2, CZ), U.ShaftRadius + 2.2, 2, 32, C.JunctionStripe, model)
	Build.Grate("JunctionGrate", Vector3.new(CX, J.FloorY + 0.9, CZ), U.ShaftRadius, C.Chrome, model)

	-- Ceiling with the drain pipe coming through.
	Build.Annulus("Ceiling", CFrame.new(CX, J.CeilingY + 2, CZ), U.DrainPipeRadius, J.Radius + 4, 4, 60, C.Concrete, model, M.Concrete)
	local flangeY = J.CeilingY - 1.6
	Build.Tube("CeilingFlange", CFrame.new(CX, flangeY, CZ), U.DrainPipeRadius, 3.2, 3, 24, C.PipeOrange, model)
	Build.BoltRing(CFrame.new(CX, flangeY - 1.7, CZ), U.DrainPipeRadius + 1.5, 10, 1.5, C.Bolt, model)
	local drip = Build.Part({
		Name = "DripPoint",
		Size = Vector3.new(1, 0.2, 1),
		CFrame = CFrame.new(CX + 20, J.CeilingY - 0.2, CZ - 34),
		Color = C.Concrete,
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	addDrips(drip, 2)

	-- Candy-coloured pipes coming out of the walls.
	local pipes = folder("Pipes", model)
	buildWallPipe(pipes, { Angle = 25, Y = -66, Radius = 9, Jut = 16, Color = C.PipeOrange, Pour = true })
	buildWallPipe(pipes, { Angle = 128, Y = -108, Radius = 7, Jut = 12, Color = C.PipeTeal })
	buildWallPipe(pipes, { Angle = 200, Y = -76, Radius = 10, Jut = 20, Color = C.PipeYellow })
	buildWallPipe(pipes, { Angle = 160, Y = -52, Radius = 6, Jut = 10, Color = C.PipeRed })
	buildWallPipe(pipes, { Angle = SECRET_PIPE_ANGLE, Y = SECRET_PIPE_Y, Radius = SECRET_PIPE_RADIUS, Jut = 3, Color = C.PipePurple, Behind = 34 })

	-- A big red valve wheel on top of the yellow pipe.
	do
		local base = onCircle(200, J.Radius - 12, -76 + 10)
		Build.UprightCylinder("ValveStem", base + Vector3.new(0, 4, 0), 1.4, 8, C.Bolt, pipes, Enum.Material.Metal)
		local wheelCenter = base + Vector3.new(0, 8.5, 0)
		Build.Torus("ValveWheel", wheelCenter, 6, 1.1, 20, C.PipeRed, pipes, Enum.Material.SmoothPlastic, 0.05)
		for k = 0, 2 do
			Build.Part({
				Name = "Spoke",
				Size = Vector3.new(12, 0.9, 0.9),
				CFrame = CFrame.new(wheelCenter) * CFrame.Angles(0, k * math.pi / 3, 0),
				Color = C.PipeRed,
				Parent = pipes,
			})
		end
		Build.Part({ Name = "Hub", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = CFrame.new(wheelCenter), Color = C.Bolt, Material = Enum.Material.Metal, Parent = pipes })
	end

	-- Vertical service pipes up the wall, with brackets.
	for _, spec in { { 68, C.PipeTeal, 3 }, { 150, C.PipeOrange, 2.4 }, { 242, C.PipeRed, 3 }, { 345, C.PipeYellow, 2.4 } } do
		local deg, color, r = spec[1] :: number, spec[2] :: Color3, spec[3] :: number
		local p = onCircle(deg, J.Radius - r - 1.6, (J.FloorY + J.CeilingY) / 2)
		Build.UprightCylinder("ServicePipe", p, r, height, color, pipes)
		for y = J.FloorY + 12, J.CeilingY - 6, 20 do
			local b = onCircle(deg, J.Radius - r - 1.6, y)
			Build.Part({
				Name = "Clamp",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2, r * 2 + 1.2, r * 2 + 1.2),
				CFrame = CFrame.new(b) * CFrame.Angles(0, 0, math.pi / 2),
				Color = C.LampCage,
				Material = Enum.Material.Metal,
				Parent = pipes,
			})
		end
	end

	-- Pressure gauge.
	do
		local p = onCircle(176, J.Radius - 0.8, -62)
		local face = CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ))
		Build.Part({ Name = "GaugeRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 10, 10), CFrame = face * CFrame.Angles(0, math.pi / 2, 0), Color = C.PipeRed, Parent = pipes })
		Build.Part({ Name = "GaugeFace", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 8.4, 8.4), CFrame = face * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(250, 250, 244), Parent = pipes })
		Build.Part({ Name = "GaugeNeedle", Size = Vector3.new(0.5, 3.6, 0.3), CFrame = face * CFrame.new(0, 0, -1.1) * CFrame.Angles(0, 0, math.rad(-50)) * CFrame.new(0, 1.4, 0), Color = C.Eye, CanCollide = false, Parent = pipes })
	end

	buildCatwalk(model)

	-- Lamps: a ring up high and a ring down low.
	local lamps = folder("Lamps", model)
	for i = 0, 7 do
		local deg = i * 45 + 8
		local p = onCircle(deg, J.Radius - 0.4, J.CeilingY - 14)
		Build.Lamp(CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), C.LampGlow, C.LampCage, 40, lamps)
	end
	for _, deg in { 15, 75, 105, 170, 225, 355 } do
		local p = onCircle(deg, J.Radius - 0.4, J.FloorY + 16)
		Build.Lamp(CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), C.LampGlow, C.LampCage, 34, lamps)
	end

	-- Signs.
	do
		local p = onCircle(96, J.Radius - 0.6, J.CeilingY - 26)
		Build.Sign("PIPE JUNCTION", CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), Vector2.new(40, 8), C.SignBack, C.SignText, model)
		local q = onCircle(316, J.Radius - 0.6, J.FloorY + 9)
		Build.Sign("SEWER  \u{25BC}", CFrame.lookAt(q, Vector3.new(CX, q.Y, CZ)), Vector2.new(20, 5), C.PipeRed, C.SignText, model)
	end

	return model
end

---------------------------------------------------------------------------
-- Shaft: Junction floor -> Sewer roof
---------------------------------------------------------------------------

local function buildShaft(parent: Instance)
	local model = folder("Shaft", parent)
	local roof = S.WallTopY + S.HalfWidth
	local top = J.FloorY - 6
	local bottom = roof - 2
	Build.Tube("Pipe", CFrame.new(CX, (top + bottom) / 2, CZ), U.ShaftRadius, top - bottom, 2, 24, C.PipeInside, model, { CastShadow = false })
	-- Square orange collar where it breaks through the sewer roof.
	local half = U.ShaftRadius + 2.5
	local y0, y1 = roof - 6, roof + 4
	for _, side in { -1, 1 } do
		Build.Part({ Name = "Collar", Size = Vector3.new(1.5, y1 - y0, half * 2 + 1.5), CFrame = CFrame.new(CX + side * half, (y0 + y1) / 2, CZ), Color = C.PipeOrange, CastShadow = false, Parent = model })
		Build.Part({ Name = "Collar", Size = Vector3.new(half * 2 + 1.5, y1 - y0, 1.5), CFrame = CFrame.new(CX, (y0 + y1) / 2, CZ + side * half), Color = C.PipeOrange, CastShadow = false, Parent = model })
	end
end

---------------------------------------------------------------------------
-- Sewer
---------------------------------------------------------------------------

local SECTION = 16
local ALCOVE_X0, ALCOVE_X1 = 272, 288
local ALCOVE_TOP = S.WalkwayY + 12
local ALCOVE_DEPTH = 16

local function buildSewer(parent: Instance): Model
	local model = folder("Sewer", parent)
	local length = S.MaxX - S.MinX
	local midX = (S.MinX + S.MaxX) / 2
	local wallH = S.WallTopY - S.FloorY

	-- Side walls, section by section (one section on the south wall has
	-- the secret alcove cut into it).
	local walls = folder("Walls", model)
	local sections = math.floor(length / SECTION + 0.5)
	for i = 0, sections - 1 do
		local x0 = S.MinX + i * SECTION
		local x1 = x0 + SECTION
		local color = if i % 2 == 0 then C.Brick else C.BrickAlt
		for _, side in { -1, 1 } do
			local z = CZ + side * (S.HalfWidth + 2)
			if side == -1 and x0 == ALCOVE_X0 then
				-- Below, above, and around the alcove opening.
				Build.Part({ Name = "Wall", Size = Vector3.new(SECTION, S.WalkwayY - S.FloorY, 4), CFrame = CFrame.new((x0 + x1) / 2, (S.FloorY + S.WalkwayY) / 2, z), Color = color, Material = M.Brick, Parent = walls })
				Build.Part({ Name = "Wall", Size = Vector3.new(SECTION, S.WallTopY - ALCOVE_TOP, 4), CFrame = CFrame.new((x0 + x1) / 2, (ALCOVE_TOP + S.WallTopY) / 2, z), Color = color, Material = M.Brick, Parent = walls })
				continue
			end
			Build.Part({ Name = "Wall", Size = Vector3.new(SECTION, wallH, 4), CFrame = CFrame.new((x0 + x1) / 2, (S.FloorY + S.WallTopY) / 2, z), Color = color, Material = M.Brick, Parent = walls })
		end
	end

	-- The secret alcove: a little brick room behind the south wall.
	do
		local alcove = folder("SecretAlcove", model)
		local zIn = CZ - S.HalfWidth
		local zBack = zIn - ALCOVE_DEPTH
		local xm = (ALCOVE_X0 + ALCOVE_X1) / 2
		local h = ALCOVE_TOP - S.WalkwayY
		Build.Part({ Name = "Floor", Size = Vector3.new(SECTION, 2, ALCOVE_DEPTH + 4), CFrame = CFrame.new(xm, S.WalkwayY - 1, (zIn + zBack) / 2 - 2), Color = C.Walkway, Material = M.Concrete, Parent = alcove })
		Build.Part({ Name = "Roof", Size = Vector3.new(SECTION + 4, 2, ALCOVE_DEPTH + 4), CFrame = CFrame.new(xm, ALCOVE_TOP + 1, (zIn + zBack) / 2 - 2), Color = C.BrickAlt, Material = M.Brick, Parent = alcove })
		Build.Part({ Name = "Back", Size = Vector3.new(SECTION + 4, h, 2), CFrame = CFrame.new(xm, S.WalkwayY + h / 2, zBack - 1), Color = C.BrickAlt, Material = M.Brick, Parent = alcove })
		for _, x in { ALCOVE_X0 - 1, ALCOVE_X1 + 1 } do
			Build.Part({ Name = "Side", Size = Vector3.new(2, h, ALCOVE_DEPTH + 4), CFrame = CFrame.new(x, S.WalkwayY + h / 2, (zIn + zBack) / 2 - 2), Color = C.BrickAlt, Material = M.Brick, Parent = alcove })
		end
		-- A couple of old crates half hiding the opening.
		Build.Part({ Name = "Crate", Size = Vector3.new(8, 8, 8), CFrame = CFrame.new(xm - 6.5, S.WalkwayY + 4, zIn + 6) * CFrame.Angles(0, math.rad(12), 0), Color = Color3.fromRGB(176, 124, 76), Material = Enum.Material.WoodPlanks, Parent = alcove })
		Build.Part({ Name = "Crate", Size = Vector3.new(6, 6, 6), CFrame = CFrame.new(xm - 6, S.WalkwayY + 11, zIn + 6) * CFrame.Angles(0, math.rad(-8), 0), Color = Color3.fromRGB(196, 144, 90), Material = Enum.Material.WoodPlanks, Parent = alcove })
	end

	-- Arched brick roof, with a hole where the shaft comes in.
	local roof = folder("Roof", model)
	for i = 0, sections - 1 do
		local x0 = S.MinX + i * SECTION
		local nearShaft = x0 < CX + U.ShaftRadius and x0 + SECTION > CX - U.ShaftRadius
		Build.Tube("Arch", CFrame.new(x0 + SECTION / 2, S.WallTopY, CZ) * ALONG_X, S.HalfWidth, SECTION + 0.05, 4, 18, C.BrickArch, roof, {
			FromAngle = math.pi / 2,
			ToAngle = math.pi * 1.5,
			Material = M.Brick,
			CastShadow = false,
			Skip = if nearShaft then function(a: number): boolean
				return math.abs(a - math.pi) < 0.46
			end else nil,
		})
	end
	-- Darker ribs every few sections, running down the walls as pilasters.
	for x = S.MinX + SECTION * 2, S.MaxX - SECTION, SECTION * 4 do
		if math.abs(x - CX) < U.ShaftRadius + 4 then
			continue
		end
		Build.Tube("Rib", CFrame.new(x, S.WallTopY, CZ) * ALONG_X, S.HalfWidth - 2.4, 3.2, 2.6, 18, C.BrickAlt, roof, {
			FromAngle = math.pi / 2,
			ToAngle = math.pi * 1.5,
			Material = M.Brick,
			CastShadow = false,
		})
		for _, side in { -1, 1 } do
			Build.Part({ Name = "Pilaster", Size = Vector3.new(3.2, S.WallTopY - S.WalkwayY, 2.6), CFrame = CFrame.new(x, (S.WalkwayY + S.WallTopY) / 2, CZ + side * (S.HalfWidth - 1.2)), Color = C.BrickAlt, Material = M.Brick, Parent = roof })
		end
	end

	-- Walkways, the channel between them, safety stripes and moss.
	local floor = folder("Floor", model)
	local walkW = S.HalfWidth - S.ChannelHalfWidth
	local walkH = S.WalkwayY - S.FloorY
	for _, side in { -1, 1 } do
		local z = CZ + side * (S.ChannelHalfWidth + walkW / 2)
		Build.Part({ Name = "Walkway", Size = Vector3.new(length, walkH, walkW), CFrame = CFrame.new(midX, S.FloorY + walkH / 2, z), Color = C.Walkway, Material = M.Concrete, Parent = floor })
		Build.Part({ Name = "Stripe", Size = Vector3.new(length, 0.3, 1.6), CFrame = CFrame.new(midX, S.WalkwayY + 0.1, CZ + side * (S.ChannelHalfWidth + 0.8)), Color = C.SafetyStripe, CanCollide = false, CastShadow = false, Parent = floor })
		Build.Part({ Name = "Moss", Size = Vector3.new(length, 5, 0.4), CFrame = CFrame.new(midX, S.FloorY + 2.5, CZ + side * (S.ChannelHalfWidth - 0.15)), Color = C.Moss, Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, Parent = floor })
	end
	Build.Part({ Name = "Channel", Size = Vector3.new(length, 4, S.ChannelHalfWidth * 2), CFrame = CFrame.new(midX, S.FloorY - 2, CZ), Color = C.ChannelBed, Material = Enum.Material.Slate, Parent = floor })

	-- Ladders from the channel up to the walkways.
	for i, x in { 40, 152, 264 } do
		local side = if i % 2 == 0 then -1 else 1
		local ladder = Instance.new("TrussPart")
		ladder.Name = "Ladder"
		ladder.Anchored = true
		ladder.Size = Vector3.new(2, walkH, 2)
		ladder.CFrame = CFrame.new(x, S.FloorY + walkH / 2, CZ + side * (S.ChannelHalfWidth - 1))
		ladder.Color = C.Catwalk
		ladder.Material = Enum.Material.Metal
		ladder.Parent = floor
	end

	-- End walls.
	local ends = folder("Ends", model)
	local endH = (S.WallTopY + S.HalfWidth + 6) - (S.FloorY - 4)
	local endY = (S.FloorY - 4) + endH / 2
	Build.Part({ Name = "WestWall", Size = Vector3.new(4, endH, S.HalfWidth * 2 + 8), CFrame = CFrame.new(S.MinX - 2, endY, CZ), Color = C.BrickAlt, Material = M.Brick, Parent = ends })
	Build.Part({ Name = "EastWall", Size = Vector3.new(4, endH, S.HalfWidth * 2 + 8), CFrame = CFrame.new(S.MaxX + 2, endY, CZ), Color = C.BrickAlt, Material = M.Brick, Parent = ends })

	-- West: a giant outlet pipe high on the wall.
	do
		local r = 11
		local mouth = Vector3.new(S.MinX + 6, S.WallTopY + 4, CZ)
		Build.Tube("Outlet", axisCFrame(mouth - Vector3.new(3, 0, 0), Vector3.new(1, 0, 0)), r, 6, 2, 22, C.PipeTeal, ends)
		Build.Tube("OutletFlange", axisCFrame(mouth + Vector3.new(0.6, 0, 0), Vector3.new(1, 0, 0)), r + 1.2, 2.4, 2.6, 22, C.PipeTeal:Lerp(Color3.new(1, 1, 1), 0.2), ends)
		Build.BoltRing(axisCFrame(mouth + Vector3.new(2, 0, 0), Vector3.new(1, 0, 0)), r + 2.4, 10, 1.4, C.Bolt, ends)
		Build.Part({ Name = "Darkness", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2, r * 2), CFrame = CFrame.new(S.MinX + 0.6, mouth.Y, CZ), Color = C.DrainDark, CastShadow = false, Parent = ends })
	end

	-- East: the sealed vault door to the deeper sewers (a later update).
	do
		local doorR = 17
		local center = Vector3.new(S.MaxX - 1, S.FloorY + doorR + 3, CZ)
		Build.Part({ Name = "Door", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, doorR * 2, doorR * 2), CFrame = CFrame.new(center), Color = C.Vault, Material = Enum.Material.Metal, Reflectance = 0.15, Parent = ends })
		Build.Tube("DoorRim", axisCFrame(center - Vector3.new(0.8, 0, 0), Vector3.new(1, 0, 0)), doorR, 3.6, 3, 28, C.Hazard, ends)
		Build.BoltRing(axisCFrame(center - Vector3.new(2, 0, 0), Vector3.new(1, 0, 0)), doorR - 2.6, 14, 1.6, C.Bolt, ends)
		local hub = center - Vector3.new(3.4, 0, 0)
		for k = 0, 2 do
			Build.Part({ Name = "Spoke", Size = Vector3.new(1, 18, 1.2), CFrame = CFrame.new(hub) * CFrame.Angles(k * math.pi / 3, 0, 0), Color = C.PipeRed, Parent = ends })
		end
		Build.Part({ Name = "Hub", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = CFrame.new(hub), Color = C.PipeRed, Parent = ends })
		Build.Sign("DEEPER SEWERS \u{2022} SEALED", CFrame.lookAt(Vector3.new(S.MaxX - 0.6, S.WallTopY + 2, CZ), Vector3.new(S.MinX, S.WallTopY + 2, CZ)), Vector2.new(44, 7), C.PipeRed, C.SignText, ends)
	end

	-- Lamps along both walls (none near the secret alcove: keep it dim).
	local lamps = folder("Lamps", model)
	for x = S.MinX + 16, S.MaxX - 16, 32 do
		for _, side in { -1, 1 } do
			if side == -1 and x > ALCOVE_X0 - 14 and x < ALCOVE_X1 + 14 then
				continue
			end
			local p = Vector3.new(x, S.WalkwayY + 18, CZ + side * (S.HalfWidth - 0.2))
			Build.Lamp(CFrame.lookAt(p, Vector3.new(x, p.Y, CZ)), C.LampGlow, C.LampCage, 36, lamps)
		end
	end

	-- A long pipe along the north wall, and little outflow pipes dripping.
	local pipes = folder("Pipes", model)
	do
		local r = 2.6
		local z = CZ + S.HalfWidth - r - 1.2
		Build.Part({ Name = "LongPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(length, r * 2, r * 2), CFrame = CFrame.new(midX, S.WallTopY - 4, z), Color = C.PipeTeal, Parent = pipes })
		for x = S.MinX + 8, S.MaxX - 8, 32 do
			Build.Part({ Name = "Clamp", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, r * 2 + 1, r * 2 + 1), CFrame = CFrame.new(x, S.WallTopY - 4, z), Color = C.LampCage, Material = Enum.Material.Metal, Parent = pipes })
		end
	end
	for i, x in { 72, 136, 200, 248, 312 } do
		local side = if i % 2 == 0 then -1 else 1
		local r = 3.2
		local wallZ = CZ + side * S.HalfWidth
		local p = Vector3.new(x, S.WalkwayY + 10, wallZ - side * 2.5)
		local dir = Vector3.new(0, 0, -side)
		Build.Tube("Outflow", axisCFrame(p, dir), r, 5, 1.2, 14, C.PipeOrange, pipes)
		local lip = Build.Part({ Name = "Lip", Size = Vector3.new(r, 0.4, 1), CFrame = CFrame.new(p + dir * 2.4 - Vector3.new(0, r, 0)), Color = C.PipeOrange, CanCollide = false, Parent = pipes })
		addDrips(lip, 4)
	end

	-- Big friendly sign where you drop in (high up, so it shows early).
	Build.Sign("SEWER \u{2022} LEVEL 1", CFrame.lookAt(Vector3.new(CX + 16, S.WallTopY - 4, CZ - S.HalfWidth + 0.6), Vector3.new(CX + 16, S.WallTopY - 4, CZ)), Vector2.new(26, 5.5), C.SignBack, C.SignText, model)

	return model
end

function UndergroundBuilder.Build(): Model
	local existing = workspace:FindFirstChild("Underground")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "Underground"

	buildDrainPipe(root)
	buildJunction(root)
	buildShaft(root)
	buildSewer(root)

	root.Parent = workspace
	log("Underground built")
	return root
end

return UndergroundBuilder
