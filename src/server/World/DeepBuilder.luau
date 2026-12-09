--!strict
-- Builds the deep half of the drainage system, stacked straight down under
-- the Sewer's drain:
--
--   Shaft2         Sewer channel -> Caverns roof
--   Caverns        (stage 4) a huge round cave: rugged rock, stalactites,
--                  glowing crystals and mushrooms, rock ledges, and a
--                  waterfall with a secret grotto behind it
--   Shaft3         Caverns floor -> Deep Drainage roof
--   Deep Drainage  (stage 5) a riveted steel cistern crossed by giant
--                  pipes you can walk on, a catwalk ring, steam vents that
--                  blast you upward, and a walk-in pipe (secret!)
--   Shaft4         Deep floor -> The Bottom's roof
--   The Bottom     (stage 6) an ancient porcelain temple: broken pillars,
--                  glowing runes, the Great Clog on the last drain, and the
--                  sealed Throne Vault that opens when the toilet is drained
--
-- Sizes come from Config.Underground so DrainMath's water shapes line up.
-- Layout that services rely on (by name):
--   CavernGrate, DeepGrate   gates (GateService)
--   GreatClog                the final blockage (FinaleService)
--   ThroneVault.DoorL/DoorR  the vault doors (FinaleService)
--   RoyalPlunger             the final reward pickup (FinaleService)
--   parts with attribute SteamVent   hazards (client HazardController)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local Build = require(script.Parent.Build)
local Dress = require(script.Parent.Dress)
local Fx = require(script.Parent.Fx)

local DeepBuilder = {}

local U = Config.Underground
local S = U.Sewer
local C = Style.Colors
local DC = DrainMath.DeepCenter
local CX, CZ = DC.X, DC.Z
local SHAFT_R = U.ShaftRadius

local ROCK = Enum.Material.Slate
local STONE = Enum.Material.Marble

local function folder(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function onCircle(deg: number, radius: number, y: number): Vector3
	local a = math.rad(deg)
	return Vector3.new(CX + math.cos(a) * radius, y, CZ + math.sin(a) * radius)
end

local function facingCenter(p: Vector3): CFrame
	return CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ))
end

local function angleGap(a: number, b: number): number
	return math.abs(((a - b + math.pi) % (math.pi * 2)) - math.pi)
end

-- An invisible anchor part (for lights and particles).
local function anchor(name: string, position: Vector3, parent: Instance): Part
	local p = Build.Part({ Name = name, Size = Vector3.one, CFrame = CFrame.new(position), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CastShadow = false, Parent = parent })
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function pointLight(part: BasePart, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
end

local function ladder(name: string, bottom: Vector3, height: number, facing: Vector3, color: Color3, parent: Instance)
	local truss = Instance.new("TrussPart")
	truss.Name = name
	truss.Anchored = true
	local h = math.max(2, math.floor(height / 2 + 0.5) * 2)
	truss.Size = Vector3.new(2, h, 2)
	local mid = bottom + Vector3.new(0, h / 2, 0)
	truss.CFrame = CFrame.lookAt(mid, mid + Vector3.new(facing.X, 0, facing.Z))
	truss.Color = color
	truss.Material = Enum.Material.Metal
	truss.Parent = parent
end

-- A ledge (deck of blocks) hugging the round wall between two angles.
local function arcDeck(parent: Instance, name: string, radius: number, fromDeg: number, toDeg: number, depth: number, topY: number, thickness: number, color: Color3, material: Enum.Material, rails: boolean?): Model
	local model = folder(name, parent)
	local inner, outer = radius - depth, radius + 1
	local steps = math.max(3, math.floor((toDeg - fromDeg) / 5))
	local stepDeg = (toDeg - fromDeg) / steps
	for i = 0, steps - 1 do
		local deg = fromDeg + (i + 0.5) * stepDeg
		local p = onCircle(deg, (inner + outer) / 2, topY - thickness / 2)
		local chord = 2 * math.pi * outer * (stepDeg / 360) * 1.06
		Build.Part({ Name = "Deck", Size = Vector3.new(chord, thickness, outer - inner), CFrame = facingCenter(p), Color = color, Material = material, Parent = model })
	end
	if rails then
		for i = 0, steps do
			local deg = fromDeg + i * stepDeg
			local post = onCircle(deg, inner + 0.6, topY + 2.6)
			Build.Part({ Name = "Post", Size = Vector3.new(0.45, 5.2, 0.45), CFrame = CFrame.new(post), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
			if i < steps then
				for _, h in { 5.2, 2.8 } do
					local r0 = onCircle(deg, inner + 0.6, topY + h)
					local r1 = onCircle(deg + stepDeg, inner + 0.6, topY + h)
					Build.Part({ Name = "Rail", Shape = Enum.PartType.Cylinder, Size = Vector3.new((r1 - r0).Magnitude + 0.3, 0.5, 0.5), CFrame = CFrame.lookAt((r0 + r1) / 2, r1) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
				end
			end
		end
	end
	return model
end

-- A round metal shaft between two areas.
local function buildShaft(parent: Instance, name: string, top: number, bottom: number)
	local model = folder(name, parent)
	local stripes = math.max(2, math.floor((top - bottom) / 12))
	local stripe = (top - bottom) / stripes
	for i = 0, stripes - 1 do
		Build.Tube("Stripe", CFrame.new(CX, bottom + (i + 0.5) * stripe, CZ), SHAFT_R, stripe + 0.05, 2, 24, if i % 2 == 0 then C.PipeInside else C.PipeInsideAlt, model, { CastShadow = false, Material = Enum.Material.Metal })
	end
	Build.Torus("Collar", Vector3.new(CX, bottom, CZ), SHAFT_R + 1.5, 1.8, 28, C.PipeBlueDark, model, Enum.Material.Metal)
end

---------------------------------------------------------------------------
-- Glowing things for the Caverns
---------------------------------------------------------------------------

-- A cluster of glowing crystal spikes growing out of `base` (UpVector = out).
local function crystalCluster(parent: Instance, base: CFrame, color: Color3, scale: number, rng: Random, light: boolean)
	local model = folder("Crystals", parent)
	local count = rng:NextInteger(4, 6)
	for i = 1, count do
		local h = rng:NextNumber(4, 11) * scale
		local w = rng:NextNumber(1.2, 2.4) * scale
		local tilt = CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.6, 0.6))
		local cf = base * CFrame.new(rng:NextNumber(-1.5, 1.5) * scale, 0, rng:NextNumber(-1.5, 1.5) * scale) * tilt * CFrame.new(0, h / 2 - 0.5, 0)
		local part = Build.Part({ Name = "Crystal", Size = Vector3.new(w, h, w), CFrame = cf * CFrame.Angles(0, math.rad(45), 0), Color = if i == 1 then color:Lerp(Color3.new(1, 1, 1), 0.35) else color, Material = Enum.Material.Neon, Transparency = 0.1, CastShadow = false, CanCollide = false, Parent = model })
		part:SetAttribute("NoDress", true)
	end
	-- A rock base so it doesn't float.
	Build.Part({ Name = "Base", Size = Vector3.new(4, 1.6, 4) * scale, CFrame = base * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = C.CaveRockAlt, Material = ROCK, Parent = model })
	if light then
		pointLight(anchor("Glow", (base * CFrame.new(0, 5 * scale, 0)).Position, model), color, 30 * math.min(scale, 1.4), 1.3)
	end
end

local function mushroom(parent: Instance, position: Vector3, size: number, rng: Random, light: boolean)
	local model = folder("Mushroom", parent)
	local stemH = size * rng:NextNumber(2.4, 3.6)
	local stemR = size * 0.35
	local lean = CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15))
	local baseCF = CFrame.new(position) * lean
	Build.Part({ Name = "Stem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(stemH, stemR * 2, stemR * 2), CFrame = baseCF * CFrame.new(0, stemH / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.MushroomStem, Material = Enum.Material.SmoothPlastic, Parent = model })
	local cap = Build.Part({ Name = "Cap", Size = Vector3.new(size * 2.4, size * 1.1, size * 2.4), CFrame = baseCF * CFrame.new(0, stemH, 0), Color = C.MushroomCap, Material = Enum.Material.Neon, Transparency = 0.05, CastShadow = false, Parent = model })
	cap:SetAttribute("NoDress", true)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = cap
	-- The caps are bouncy: big ones make good stepping stones.
	cap.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 0.9, 1, 1)
	if light then
		pointLight(cap, C.MushroomCap, 22, 1)
	end
end

-- A hanging (down = true) or standing rock spike made of stacked cylinders.
local function spike(parent: Instance, base: Vector3, length: number, radius: number, down: boolean, color: Color3, tipGlow: Color3?)
	local dir = if down then -1 else 1
	local pieces = 3
	local y = base.Y
	for i = 0, pieces - 1 do
		local h = length / pieces
		local r = radius * (1 - i / pieces * 0.75)
		local mid = Vector3.new(base.X, y + dir * h / 2, base.Z)
		Build.Part({ Name = "Spike", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h + 0.4, r * 2, r * 2), CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = ROCK, CastShadow = false, Parent = parent })
		y += dir * h
	end
	if tipGlow then
		local tip = Build.Part({ Name = "Tip", Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.7, CFrame = CFrame.new(base.X, y, base.Z), Color = tipGlow, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = parent })
		tip:SetAttribute("NoDress", true)
	end
end

---------------------------------------------------------------------------
-- Stage 4: Underground Caverns
---------------------------------------------------------------------------

local GROTTO_DEG = 198.75 -- lines up with a gap between wall panels
local GROTTO_FLOOR = -372
local GROTTO_H = 20
local GROTTO_DEPTH = 24
local GROTTO_HALF = 14

local function buildCaverns(parent: Instance): Model
	local K = U.Caverns
	local R, top, bottom = K.Radius, K.CeilingY, K.FloorY
	local model = folder("Caverns", parent)
	local rng = Random.new(4)
	local grottoA = math.rad(GROTTO_DEG)

	-- Rock wall in rough bands, with a gap for the grotto behind the
	-- waterfall.
	local walls = folder("Walls", model)
	local band = 13.75
	local y0 = bottom
	local i = 0
	while y0 < top do
		local y1 = math.min(y0 + band, top)
		local hitsGrotto = y1 > GROTTO_FLOOR - 8 and y0 < GROTTO_FLOOR + GROTTO_H
		local color = if i % 3 == 0 then C.CaveRockAlt elseif i % 3 == 1 then C.CaveRock else C.CaveRockLight:Lerp(C.CaveRock, 0.5)
		Build.Tube("WallBand", CFrame.new(CX, (y0 + y1) / 2, CZ), R, y1 - y0 + 0.05, 6, 48, color, walls, {
			Material = ROCK,
			CastShadow = false,
			Skip = function(a: number): boolean
				return hitsGrotto and angleGap(a, grottoA) < math.rad(5)
			end,
		})
		y0 = y1
		i += 1
	end

	-- Boulders jutting out of the wall make it look rugged (and give
	-- curious climbers something to scramble up).
	local boulders = folder("Boulders", model)
	for _ = 1, 80 do
		local deg = rng:NextNumber(0, 360)
		local y = rng:NextNumber(bottom, top)
		if angleGap(math.rad(deg), grottoA) < math.rad(14) and y > GROTTO_FLOOR - 40 then
			continue -- keep the waterfall and grotto mouth clear
		end
		local size = Vector3.new(rng:NextNumber(10, 26), rng:NextNumber(8, 20), rng:NextNumber(8, 16))
		local p = onCircle(deg, R - size.Z * 0.2, y)
		local cf = facingCenter(p) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.5, 0.5))
		Build.Part({ Name = "Boulder", Size = size, CFrame = cf, Color = C.CaveRock:Lerp(C.CaveRockLight, rng:NextNumber(0, 0.6)), Material = ROCK, Parent = boulders })
	end

	-- Ceiling with stalactites; some drip glowing mineral from their tips.
	local ceiling = folder("Ceiling", model)
	Build.Annulus("Roof", CFrame.new(CX, top + 3, CZ), SHAFT_R, R + 8, 6, 48, C.CaveRockAlt, ceiling, ROCK)
	for k = 1, 28 do
		local deg = rng:NextNumber(0, 360)
		local r = rng:NextNumber(26, R - 12)
		local glow = if k % 3 == 0 then (if k % 2 == 0 then C.CrystalCyan else C.CrystalViolet) else nil
		spike(ceiling, onCircle(deg, r, top + 0.5), rng:NextNumber(8, 26), rng:NextNumber(2.5, 5), true, C.CaveRock, glow)
	end

	-- Floor, the grate in the middle, and stalagmites.
	local floor = folder("Floor", model)
	Build.Annulus("Floor", CFrame.new(CX, bottom - 3, CZ), SHAFT_R, R + 8, 6, 48, C.CaveFloor, floor, ROCK)
	Build.Torus("GrateCollar", Vector3.new(CX, bottom + 0.2, CZ), SHAFT_R + 2.2, 2, 32, C.CaveRockLight, floor, ROCK)
	Build.Grate("CavernGrate", Vector3.new(CX, bottom + 0.9, CZ), SHAFT_R, C.Rail:Lerp(C.Bolt, 0.4), floor)
	for _ = 1, 16 do
		local deg = rng:NextNumber(0, 360)
		local r = rng:NextNumber(32, R - 18)
		spike(floor, onCircle(deg, r, bottom), rng:NextNumber(6, 18), rng:NextNumber(2.5, 4.5), false, C.CaveRockLight, nil)
	end
	-- Low rock mounds scattered on the floor.
	for _ = 1, 14 do
		local deg = rng:NextNumber(0, 360)
		local r = rng:NextNumber(30, R - 10)
		local size = Vector3.new(rng:NextNumber(8, 18), rng:NextNumber(3, 7), rng:NextNumber(8, 18))
		Build.Part({ Name = "Mound", Size = size, CFrame = CFrame.new(onCircle(deg, r, bottom + size.Y / 2 - 1)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 3), rng:NextNumber(-0.1, 0.1)), Color = C.CaveFloor:Lerp(C.CaveRockLight, 0.3), Material = ROCK, Parent = floor })
	end

	-- Rock ledges around the wall. While the water is high you can wade
	-- straight onto them; once it's gone, boulder steps lead up.
	local ledges = folder("Ledges", model)
	arcDeck(ledges, "CrystalLedge", R, 120, 165, 16, -338, 5, C.CaveRockLight, ROCK)
	arcDeck(ledges, "MushroomLedge", R, 285, 335, 18, -382, 5, C.CaveRockLight, ROCK)
	arcDeck(ledges, "HighLedge", R, 20, 60, 12, -352, 5, C.CaveRockLight, ROCK)
	-- Steps up to each ledge from the floor: a spiral of flat boulders.
	local function steps(fromDeg: number, toY: number, dir: number)
		local count = math.ceil((toY - bottom) / 5)
		for s = 1, count do
			local y = bottom + s * ((toY - bottom) / count)
			local p = onCircle(fromDeg + dir * (count - s) * 3.2, R - 8, y - 1.5)
			Build.Part({ Name = "Step", Size = Vector3.new(10, 3, 10), CFrame = facingCenter(p) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), Color = C.CaveRockLight, Material = ROCK, Parent = ledges })
		end
	end
	steps(118, -338, -1)
	steps(337, -382, 1)
	steps(62, -352, 1)

	-- Crystals: a whole garden on the crystal ledge, more on the floor
	-- and walls.
	local glow = folder("Glow", model)
	local palette = { C.CrystalCyan, C.CrystalViolet, C.CrystalPink }
	for k = 0, 5 do
		local p = onCircle(124 + k * 7, R - 8 + (k % 2) * 4, -338)
		crystalCluster(glow, CFrame.new(p), palette[k % 2 + 1], rng:NextNumber(0.9, 1.4), rng, k % 2 == 0)
	end
	for k = 1, 9 do
		local deg = k * 40 + rng:NextNumber(-8, 8)
		local p = onCircle(deg, rng:NextNumber(40, R - 20), bottom)
		crystalCluster(glow, CFrame.new(p), palette[k % 3 + 1], rng:NextNumber(1, 1.8), rng, k % 2 == 1)
	end
	for k = 1, 6 do
		local deg = k * 60 + 15
		local p = onCircle(deg, R - 4, rng:NextNumber(-390, -320))
		crystalCluster(glow, facingCenter(p) * CFrame.Angles(-math.pi / 2, 0, 0), palette[k % 3 + 1], rng:NextNumber(0.8, 1.2), rng, k % 3 == 0)
	end
	-- Glowing mushrooms on the mushroom ledge and around the floor.
	for k = 0, 7 do
		local p = onCircle(290 + k * 5.5, R - 6 - (k % 3) * 4, -382)
		mushroom(glow, p, rng:NextNumber(1.2, 2.6), rng, k % 3 == 0)
	end
	for k = 1, 10 do
		local p = onCircle(rng:NextNumber(0, 360), rng:NextNumber(30, R - 14), bottom)
		mushroom(glow, p, rng:NextNumber(1, 3.2), rng, k % 4 == 0)
	end
	-- Glow-worms drifting under the roof.
	local worms = anchor("GlowWorms", Vector3.new(CX, top - 20, CZ), glow)
	worms.Size = Vector3.new(R * 1.6, 30, R * 1.6)
	Fx.Dust(worms, C.CrystalCyan, 40)
	-- A pale shaft of light from the hole in the roof.
	Fx.LightShaft(glow, Vector3.new(CX, top, CZ), Vector3.new(CX, bottom + 4, CZ), SHAFT_R * 1.6, SHAFT_R * 3, C.CaveFoam, 0.45)

	-- The waterfall, pouring from a crack high on the wall in front of
	-- the grotto. It hides the grotto mouth like a curtain.
	do
		local wf = folder("Waterfall", model)
		local outward = Vector3.new(math.cos(grottoA), 0, math.sin(grottoA))
		local side = Vector3.new(-outward.Z, 0, outward.X)
		local lipY = top - 14
		local lip = Vector3.new(CX, lipY, CZ) + outward * (R - 5)
		Build.Part({ Name = "Lip", Size = Vector3.new(GROTTO_HALF * 2 + 6, 4, 10), CFrame = CFrame.lookAt(lip + Vector3.new(0, 2, 0), lip + Vector3.new(0, 2, 0) + outward), Color = C.CaveRockLight, Material = ROCK, Parent = wf })
		local fall = lipY - bottom
		local mid = lip - outward * 2 - Vector3.new(0, fall / 2, 0)
		local sheet = Build.Part({ Name = "Pour", Size = Vector3.new(GROTTO_HALF * 2 - 2, fall, 1.2), CFrame = CFrame.lookAt(mid, mid + outward), Color = C.Waterfall, Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CanCollide = false, CastShadow = false, Parent = wf })
		sheet.CanQuery = false
		sheet:SetAttribute("NoDress", true)
		local texture = Instance.new("Texture")
		texture.Texture = "rbxasset://textures/particles/smoke_main.dds"
		texture.StudsPerTileU = 10
		texture.StudsPerTileV = 20
		texture.Transparency = 0.4
		texture.Face = Enum.NormalId.Back
		texture.Parent = sheet
		sheet:SetAttribute("ScrollTexture", 36)
		local splash = anchor("PourSplash", Vector3.new(mid.X, bottom, mid.Z) - outward * 2, wf)
		splash.Size = Vector3.new(GROTTO_HALF * 2, 0.2, 8)
		splash:SetAttribute("FollowWater", true)
		splash:SetAttribute("FloorY", bottom)
		splash:SetAttribute("TopY", lipY)
		Fx.Steam(splash, 10, 6)
		local spray = Instance.new("ParticleEmitter")
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(C.CaveFoam)
		spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
		spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		spray.Lifetime = NumberRange.new(0.6, 1.2)
		spray.Rate = 40
		spray.Speed = NumberRange.new(8, 14)
		spray.SpreadAngle = Vector2.new(50, 50)
		spray.Acceleration = Vector3.new(0, -30, 0)
		spray.EmissionDirection = Enum.NormalId.Top
		spray.Parent = splash
		pointLight(anchor("FallGlow", lip - outward * 6 - Vector3.new(0, 30, 0), wf), C.CrystalCyan, 40, 0.8)

		-- The grotto: a little crystal room behind the falls.
		local grotto = folder("SecretGrotto", model)
		local inner = Vector3.new(CX, 0, CZ) + outward * (R - 2)
		local back = inner + outward * GROTTO_DEPTH
		local midG = (inner + back) / 2
		local function block(name: string, size: Vector3, center: Vector3)
			Build.Part({ Name = name, Size = size, CFrame = CFrame.lookAt(center, center + outward), Color = C.CaveRockAlt, Material = ROCK, Parent = grotto })
		end
		block("Floor", Vector3.new(GROTTO_HALF * 2 + 4, 12, GROTTO_DEPTH + 8), Vector3.new(midG.X, GROTTO_FLOOR - 6, midG.Z))
		block("Roof", Vector3.new(GROTTO_HALF * 2 + 4, 14, GROTTO_DEPTH + 8), Vector3.new(midG.X, GROTTO_FLOOR + GROTTO_H + 7, midG.Z))
		block("Back", Vector3.new(GROTTO_HALF * 2 + 4, GROTTO_H + 4, 4), Vector3.new(back.X, GROTTO_FLOOR + GROTTO_H / 2, back.Z) + outward * 2)
		for _, sgn in { -1, 1 } do
			block("Side", Vector3.new(4, GROTTO_H + 4, GROTTO_DEPTH + 8), Vector3.new(midG.X, GROTTO_FLOOR + GROTTO_H / 2, midG.Z) + side * sgn * (GROTTO_HALF + 2))
		end
		for k, offset in { -8, 9 } do
			crystalCluster(grotto, CFrame.new(Vector3.new(back.X, GROTTO_FLOOR, back.Z) - outward * 4 + side * offset), if k == 1 then C.CrystalPink else C.CrystalViolet, 1.1, rng, k == 1)
		end
		-- Boulder steps from the cave floor up to the grotto mouth, round
		-- the side of the falls.
		local count = 7
		for s = 1, count do
			local y = bottom + s * ((GROTTO_FLOOR - bottom) / count)
			local p = onCircle(GROTTO_DEG + 14 + (count - s) * 3.4, R - 9, y - 1.5)
			Build.Part({ Name = "Step", Size = Vector3.new(10, 3, 10), CFrame = facingCenter(p) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), Color = C.CaveRockLight, Material = ROCK, Parent = grotto })
		end
		-- A ledge in front of the mouth, joining the steps to the grotto.
		arcDeck(grotto, "MouthLedge", R, GROTTO_DEG - 6, GROTTO_DEG + 16, 9, GROTTO_FLOOR, 4, C.CaveRockLight, ROCK)
	end

	-- A sign where you drop in.
	do
		local p = onCircle(0, R - 6, top - 12)
		Build.Sign("THE CAVERNS \u{2022} LEVEL 4", facingCenter(p), Vector2.new(30, 6), C.SignBack, C.SignText, model)
	end

	return model
end

---------------------------------------------------------------------------
-- Stage 5: Deep Drainage
---------------------------------------------------------------------------

local SECRET_DEG = 303.75
local CATWALK_Y = -528

-- Giant pipes crossing the cistern: direction (deg), sideways offset from
-- the centre, height of the pipe's axis, radius, colour.
local CROSS_PIPES = {
	{ 0, 34, -510, 8, C.GiantPipe },
	{ 62, -22, -545, 9, C.GiantPipeAlt },
	{ 128, 12, -568, 7, C.GiantPipe },
	{ 100, -52, -506, 6, C.GiantPipeAlt },
}

local function buildDeep(parent: Instance): Model
	local K = U.Deep
	local R, top, bottom = K.Radius, K.CeilingY, K.FloorY
	local model = folder("DeepDrainage", parent)
	local rng = Random.new(5)
	local secretA = math.rad(SECRET_DEG)
	local secretR = 7
	local secretY = CATWALK_Y + secretR

	-- Riveted steel walls: rusty low down, painted higher up.
	local walls = folder("Walls", model)
	local bands = 10
	local band = (top - bottom) / bands
	for i = 0, bands - 1 do
		local y0 = bottom + i * band
		local y1 = y0 + band
		local hitsSecret = y1 > secretY - secretR and y0 < secretY + secretR
		Build.Tube("WallBand", CFrame.new(CX, (y0 + y1) / 2, CZ), R, band + 0.05, 4, 48, if i % 2 == 0 then C.Steel else C.SteelAlt, walls, {
			Material = if i < 3 then Enum.Material.CorrodedMetal else Enum.Material.Metal,
			CastShadow = false,
			Skip = function(a: number): boolean
				return hitsSecret and angleGap(a, secretA) < math.rad(5)
			end,
		})
	end
	for y = bottom + 20, top - 10, 22 do
		if math.abs(y - CATWALK_Y) < 8 then
			continue -- keep the catwalk and the secret pipe's mouth clear
		end
		Build.Torus("Rib", Vector3.new(CX, y, CZ), R - 0.8, 1.1, 48, C.SteelRib, walls, Enum.Material.Metal)
	end
	for k = 0, 15 do
		local deg = k * 22.5 + 11.25
		if angleGap(math.rad(deg), secretA) < math.rad(8) then
			continue
		end
		local p = onCircle(deg, R - 1, (top + bottom) / 2)
		Build.Part({ Name = "Upright", Size = Vector3.new(2.4, top - bottom, 2), CFrame = facingCenter(p), Color = C.SteelRib, Material = Enum.Material.Metal, Parent = walls })
	end

	-- Roof and floor.
	Build.Annulus("Roof", CFrame.new(CX, top + 2, CZ), SHAFT_R, R + 6, 4, 48, C.SteelRib, model, Enum.Material.Metal)
	local floor = folder("Floor", model)
	Build.Annulus("Floor", CFrame.new(CX, bottom - 2, CZ), SHAFT_R, R + 6, 4, 48, C.Steel, floor, Enum.Material.DiamondPlate)
	Build.Grate("DeepGrate", Vector3.new(CX, bottom + 0.9, CZ), SHAFT_R, C.Rail:Lerp(C.Bolt, 0.4), floor)
	Build.Torus("GrateCollar", Vector3.new(CX, bottom + 0.2, CZ), SHAFT_R + 2.2, 2, 32, C.Hazard, floor, Enum.Material.Metal)

	-- Catwalk ring with railings, and ladders up from the floor.
	local catwalk = arcDeck(model, "Catwalk", R, 0, 360, 11, CATWALK_Y, 1.2, C.Steel, Enum.Material.DiamondPlate, true)
	for _, deg in { 30, 210 } do
		local p = onCircle(deg, R - 12.5, bottom)
		ladder("Ladder", p, CATWALK_Y - bottom, Vector3.new(CX, 0, CZ) - p, C.Hazard, catwalk)
	end

	-- Giant pipes crossing the room. Walk along the tops, but watch for the
	-- steam vents.
	local pipes = folder("GiantPipes", model)
	for index, spec in CROSS_PIPES do
		local a = math.rad(spec[1] :: number)
		local offset, y, r, color = spec[2] :: number, spec[3] :: number, spec[4] :: number, spec[5] :: Color3
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local n = Vector3.new(-d.Z, 0, d.X)
		local center = Vector3.new(CX, y, CZ) + n * offset
		local half = math.sqrt(R * R - offset * offset)
		local along = CFrame.lookAt(center, center + d) * CFrame.Angles(0, math.pi / 2, 0)
		Build.Part({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(half * 2 + 6, r * 2, r * 2), CFrame = along, Color = color, Material = Enum.Material.Metal, Parent = pipes })
		-- Flanges along it.
		local t = -half + 14
		while t < half - 8 do
			Build.Part({ Name = "Flange", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, r * 2 + 1.6, r * 2 + 1.6), CFrame = along * CFrame.new(t, 0, 0), Color = color:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Metal, Parent = pipes })
			t += 26
		end
		-- Big collars where it goes through the wall.
		for _, sgn in { -1, 1 } do
			Build.Part({ Name = "WallCollar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, r * 2 + 5, r * 2 + 5), CFrame = along * CFrame.new(sgn * (half - 2), 0, 0), Color = C.SteelRib, Material = Enum.Material.Metal, Parent = pipes })
		end
		-- Two steam vents on top.
		for k, frac in { -0.35, 0.3 } do
			local p = center + d * (half * frac) + Vector3.new(0, r, 0)
			local vent = Build.Part({ Name = "SteamVent", Size = Vector3.new(4, 0.6, 4), CFrame = CFrame.lookAt(p, p + d), Color = C.Warning, Material = Enum.Material.DiamondPlate, Parent = pipes })
			vent:SetAttribute("SteamVent", true)
			vent:SetAttribute("Period", 5 + index * 0.7)
			vent:SetAttribute("Offset", k * 2.1 + index)
			vent:SetAttribute("Active", 1.4)
			vent:SetAttribute("NoDress", true)
			Fx.Steam(vent, 2, 2)
		end
		-- A ladder up onto the pipe from below (floor or catwalk).
		local lp = center + d * (half * 0.55) + n * (r + 1.2)
		local from = if y - r > CATWALK_Y + 4 and (Vector3.new(lp.X, 0, lp.Z) - Vector3.new(CX, 0, CZ)).Magnitude > R - 12 then CATWALK_Y else bottom
		ladder("PipeLadder", Vector3.new(lp.X, from, lp.Z), y + r + 1 - from, n, C.Hazard, pipes)
	end

	-- Vertical giant pipes on the walls.
	for _, deg in { 45, 135, 225, 318 } do
		local p = onCircle(deg, R + 2, (top + bottom) / 2)
		Build.Part({ Name = "Riser", Shape = Enum.PartType.Cylinder, Size = Vector3.new(top - bottom, 12, 12), CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), Color = C.GiantPipe, Material = Enum.Material.Metal, Parent = pipes })
		for y = bottom + 12, top - 6, 24 do
			Build.Part({ Name = "Flange", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 13.6, 13.6), CFrame = CFrame.new(p.X, y, p.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = C.SteelRib, Material = Enum.Material.Metal, Parent = pipes })
		end
	end

	-- The walk-in secret pipe off the catwalk, half hidden behind a riser.
	do
		local secret = folder("SecretPipe", model)
		local outward = Vector3.new(math.cos(secretA), 0, math.sin(secretA))
		local length = 36
		local mid = Vector3.new(CX, secretY, CZ) + outward * (R + length / 2 - 2)
		Build.Tube("Body", CFrame.lookAt(mid, mid + outward) * CFrame.Angles(-math.pi / 2, 0, 0), secretR, length, 1.6, 20, C.PipeInside, secret, { Material = Enum.Material.Metal })
		Build.Part({ Name = "End", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, secretR * 2 + 2, secretR * 2 + 2), CFrame = CFrame.lookAt(mid + outward * (length / 2), mid + outward * 100) * CFrame.Angles(0, math.pi / 2, 0), Color = C.DrainDark, Parent = secret })
		local p = anchor("Glow", mid + outward * (length / 2 - 6), secret)
		pointLight(p, C.ColdLight, 14, 0.6)
	end

	-- Cold work lamps and red warning beacons.
	local lamps = folder("Lamps", model)
	for k = 0, 7 do
		local deg = k * 45 + 22.5
		if angleGap(math.rad(deg), secretA) < math.rad(10) then
			continue
		end
		local p = onCircle(deg, R - 0.4, if k % 2 == 0 then -500 else -560)
		Build.Lamp(facingCenter(p) * CFrame.Angles(math.rad(-20), 0, 0), C.ColdLight, C.Rail, 48, lamps)
	end
	for k = 0, 5 do
		local p = onCircle(k * 60, R - 1.2, top - 6)
		local beacon = Build.Part({ Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, CFrame = CFrame.new(p), Color = C.Warning, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = lamps })
		beacon:SetAttribute("NoDress", true)
		pointLight(beacon, C.Warning, 18, 1)
	end
	-- Drips and steam.
	for k = 0, 4 do
		local drip = anchor("DripPoint", onCircle(k * 72 + 20, rng:NextNumber(20, R - 20), top - 0.5), model)
		Fx.Drips(drip, 3)
	end
	local haze = anchor("Haze", Vector3.new(CX, bottom + 30, CZ), model)
	haze.Size = Vector3.new(R * 1.4, 50, R * 1.4)
	Fx.Dust(haze, C.ColdLight, 18)

	do
		local p = onCircle(180, R - 1, top - 14)
		Build.Sign("DEEP DRAINAGE \u{2022} LEVEL 5", facingCenter(p), Vector2.new(32, 6), C.PipeRed, C.SignText, model)
		local q = onCircle(SECRET_DEG + 14, R - 1, CATWALK_Y + 8)
		Build.Sign("DANGER: STEAM", facingCenter(q), Vector2.new(16, 4), C.Hazard, C.SignBack, model)
	end
	return model
end

---------------------------------------------------------------------------
-- Stage 6: The Bottom
---------------------------------------------------------------------------

local VAULT_DEG = 90
local VAULT_HALF = 16 -- half the doorway's width
local VAULT_H = 40
local HALL_LEN = 72
local HALL_HALF = 28

-- A small golden toilet: the Throne. Built around `base` (its front faces
-- the base's LookVector).
local function goldenThrone(parent: Instance, base: CFrame)
	local model = folder("GoldenThrone", parent)
	local gold = { Material = Enum.Material.Foil, Reflectance = 0.25 }
	local function add(name: string, size: Vector3, cf: CFrame, shape: Enum.PartType?)
		local p = Build.Part({ Name = name, Shape = shape, Size = size, CFrame = base * cf, Color = C.Throne, Material = gold.Material, Reflectance = gold.Reflectance, Parent = model })
		p:SetAttribute("NoDress", true)
		return p
	end
	-- Pedestal steps (stone) under the throne.
	for k = 0, 2 do
		Build.Part({ Name = "Step", Size = Vector3.new(40 - k * 8, 2.5, 34 - k * 8), CFrame = base * CFrame.new(0, 1.25 + k * 2.5, 0), Color = C.Ancient:Lerp(C.AncientAlt, k / 2), Material = STONE, Parent = model })
	end
	local y = 7.5
	add("Foot", Vector3.new(6, 6, 8), CFrame.new(0, y + 3, 1))
	add("Bowl", Vector3.new(7, 13, 13), CFrame.new(0, y + 8.5, -1) * CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
	add("Seat", Vector3.new(1.2, 14, 14), CFrame.new(0, y + 12.4, -1) * CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
	add("Tank", Vector3.new(14, 12, 5), CFrame.new(0, y + 17, 7))
	add("TankLid", Vector3.new(15, 1.2, 6), CFrame.new(0, y + 23.4, 7))
	add("Lid", Vector3.new(13, 14, 1.2), CFrame.new(0, y + 19.5, 4.2) * CFrame.Angles(math.rad(-12), 0, 0))
	add("Handle", Vector3.new(3, 0.8, 0.8), CFrame.new(-5, y + 20.5, 4.2))
	-- Jewels.
	for k, color in { Color3.fromRGB(255, 60, 90), Color3.fromRGB(80, 200, 255), Color3.fromRGB(120, 255, 140) } do
		local j = Build.Part({ Name = "Jewel", Size = Vector3.one * 1.6, CFrame = base * CFrame.new(-4 + (k - 1) * 4, y + 17, 4.4) * CFrame.Angles(0, 0, math.rad(45)), Color = color, Material = Enum.Material.Neon, CanCollide = false, Parent = model })
		j:SetAttribute("NoDress", true)
	end
	local glow = anchor("ThroneGlow", (base * CFrame.new(0, y + 14, -10)).Position, model)
	pointLight(glow, C.Throne, 50, 2)
	return model
end

-- The Royal Plunger floating above the Throne: the final reward.
local function royalPlunger(parent: Instance, position: Vector3)
	local model = folder("RoyalPlunger", parent)
	local function add(name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?)
		local p = Build.Part({ Name = name, Shape = shape, Size = size, CFrame = CFrame.new(position) * cf, Color = color, Material = material or Enum.Material.Foil, Reflectance = 0.2, CanCollide = false, Parent = model })
		p:SetAttribute("NoDress", true)
		return p
	end
	add("Stick", Vector3.new(10, 1, 1), CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2), C.Throne, Enum.PartType.Cylinder)
	add("Knob", Vector3.one * 1.8, CFrame.new(0, 6.4, 0), Color3.fromRGB(255, 60, 90), Enum.PartType.Ball, Enum.Material.Neon)
	add("Cup", Vector3.new(1.6, 5.6, 5.6), CFrame.new(0, -4.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 40, 200), Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	add("Crown", Vector3.new(0.8, 3.4, 3.4), CFrame.new(0, 4.8, 0) * CFrame.Angles(0, 0, math.pi / 2), C.Throne, Enum.PartType.Cylinder)
	local hitbox = Build.Part({ Name = "Hitbox", Size = Vector3.new(8, 16, 8), CFrame = CFrame.new(position), Color = C.Throne, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
	hitbox.CanQuery = false
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(C.Throne)
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.4, 1.4), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Lifetime = NumberRange.new(1, 2)
	sparkles.Rate = 20
	sparkles.Speed = NumberRange.new(2, 4)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = hitbox
	pointLight(hitbox, C.Throne, 24, 2)
	return model
end

local function buildBottom(parent: Instance): Model
	local K = U.Bottom
	local R, top, bottom = K.Radius, K.CeilingY, K.FloorY
	local model = folder("TheBottom", parent)
	local rng = Random.new(6)
	local vaultA = math.rad(VAULT_DEG)
	local outward = Vector3.new(math.cos(vaultA), 0, math.sin(vaultA))
	local side = Vector3.new(-outward.Z, 0, outward.X)
	local gapDeg = math.deg(math.asin(VAULT_HALF / R)) + 1

	-- Pale stone walls in courses, with glowing rune bands.
	local walls = folder("Walls", model)
	local bands = 8
	local band = (top - bottom) / bands
	for i = 0, bands - 1 do
		local y0 = bottom + i * band
		local y1 = y0 + band
		local hitsVault = y0 < bottom + VAULT_H
		Build.Tube("WallBand", CFrame.new(CX, (y0 + y1) / 2, CZ), R, band + 0.05, 5, 60, if i % 2 == 0 then C.Ancient else C.AncientAlt, walls, {
			Material = STONE,
			CastShadow = false,
			Skip = function(a: number): boolean
				return hitsVault and angleGap(a, vaultA) < math.rad(gapDeg)
			end,
		})
	end
	for _, y in { bottom + 10, bottom + 52 } do
		Build.Tube("Runes", CFrame.new(CX, y, CZ), R - 0.6, 1.4, 0.3, 60, C.Rune, walls, {
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
			Skip = function(a: number): boolean
				return y < bottom + VAULT_H and angleGap(a, vaultA) < math.rad(gapDeg + 1)
			end,
		})
	end
	for _, d in walls:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			d:SetAttribute("NoDress", true)
		end
	end

	-- Roof, floor and the rune circle round the last drain.
	Build.Annulus("Roof", CFrame.new(CX, top + 3, CZ), SHAFT_R, R + 8, 6, 60, C.AncientDark, model, STONE)
	local floor = folder("Floor", model)
	Build.Annulus("FloorInner", CFrame.new(CX, bottom - 3, CZ), SHAFT_R, 44, 6, 40, C.AncientAlt, floor, STONE)
	Build.Annulus("FloorOuter", CFrame.new(CX, bottom - 3, CZ), 44, R + 8, 6, 60, C.Ancient, floor, STONE)
	local runeRing = Build.Tube("RuneCircle", CFrame.new(CX, bottom + 0.1, CZ), 44, 0.3, 1, 48, C.Rune, floor, { Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
	for _, d in runeRing:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("NoDress", true)
		end
	end
	Build.Grate("BottomGrate", Vector3.new(CX, bottom + 0.9, CZ), SHAFT_R, C.AncientDark, floor)

	-- Pillars: some whole, some broken with their drums toppled about.
	local pillars = folder("Pillars", model)
	local crownPillarTop = 0
	local crownPillarPos = Vector3.zero
	for k = 0, 11 do
		local deg = 15 + k * 30
		local p = onCircle(deg, R - 22, bottom)
		Build.Part({ Name = "Plinth", Size = Vector3.new(14, 4, 14), CFrame = CFrame.new(p + Vector3.new(0, 2, 0)), Color = C.AncientAlt, Material = STONE, Parent = pillars })
		local broken = k == 2 or k == 6 or k == 9
		local h = if broken then (if k == 6 then 34 else rng:NextNumber(14, 26)) else top - bottom - 6
		Build.Part({ Name = "Shaft", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 10, 10), CFrame = CFrame.new(p + Vector3.new(0, 4 + h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Ancient, Material = STONE, Parent = pillars })
		if broken then
			-- Toppled drums lying around.
			for j = 1, 3 do
				local q = p + Vector3.new(rng:NextNumber(-16, 16), 5, rng:NextNumber(-16, 16))
				if (Vector3.new(q.X, 0, q.Z) - Vector3.new(CX, 0, CZ)).Magnitude < 30 then
					continue
				end
				Build.Part({ Name = "Drum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 10, 10), CFrame = CFrame.new(q) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color = C.AncientAlt, Material = STONE, Parent = pillars })
				local _ = j
			end
			if k == 6 then
				crownPillarTop = bottom + 4 + h
				crownPillarPos = p
			end
		else
			Build.Part({ Name = "Capital", Size = Vector3.new(14, 4, 14), CFrame = CFrame.new(p.X, top - 2, p.Z), Color = C.AncientAlt, Material = STONE, Parent = pillars })
			-- A golden rune glowing on each standing pillar.
			local face = facingCenter(Vector3.new(p.X, bottom + 26, p.Z))
			local rune = Build.Part({ Name = "Rune", Size = Vector3.new(3, 6, 0.4), CFrame = face * CFrame.new(0, 0, -5.1), Color = C.Rune, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = pillars })
			rune:SetAttribute("NoDress", true)
		end
	end
	-- Steps of stacked drums up to the crown on the tallest broken pillar.
	do
		local toCenter = (Vector3.new(CX, 0, CZ) - Vector3.new(crownPillarPos.X, 0, crownPillarPos.Z)).Unit
		local around = Vector3.new(-toCenter.Z, 0, toCenter.X)
		local count = 5
		for s = 1, count do
			local h = s * ((crownPillarTop - bottom) / (count + 1))
			local angle = s * 0.9
			local q = crownPillarPos + (toCenter * math.cos(angle) + around * math.sin(angle)) * 10
			Build.Part({ Name = "Block", Size = Vector3.new(7, 3, 7), CFrame = CFrame.new(q.X, bottom + h - 1.5, q.Z) * CFrame.Angles(0, angle, 0), Color = C.AncientAlt, Material = STONE, Parent = pillars })
		end
	end

	-- The Great Clog, sitting on the last drain. FinaleService shrinks it as
	-- the stage drains and blows it apart at 100%.
	do
		local clog = folder("GreatClog", model)
		local colors = { C.ClogDark, C.ClogHair, C.ClogWipe, C.ClogHair, C.ClogDark }
		for k = 1, 36 do
			local r = rng:NextNumber(0, 18)
			local a = rng:NextNumber(0, math.pi * 2)
			local size = rng:NextNumber(7, 16)
			local h = (1 - r / 22) * 26 + rng:NextNumber(-3, 3)
			local p = Vector3.new(CX + math.cos(a) * r, bottom + math.max(size / 2, h), CZ + math.sin(a) * r)
			local blob = Build.Part({ Name = "Blob", Size = Vector3.new(size, size * rng:NextNumber(0.6, 1), size), CFrame = CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), Color = colors[k % #colors + 1], Material = if k % 5 == 2 then Enum.Material.Fabric else Enum.Material.Sand, CanCollide = false, Parent = clog })
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = blob
		end
		-- Junk stuck in it: a toothbrush, a rubber duck, a toy block, a roll.
		Build.Part({ Name = "Toothbrush", Size = Vector3.new(1.2, 1.2, 16), CFrame = CFrame.new(CX + 6, bottom + 26, CZ - 2) * CFrame.Angles(0.5, 0.6, 0), Color = Color3.fromRGB(90, 200, 255), CanCollide = false, Parent = clog })
		Build.Part({ Name = "Duck", Shape = Enum.PartType.Ball, Size = Vector3.one * 5, CFrame = CFrame.new(CX - 9, bottom + 24, CZ + 5), Color = C.Duck, CanCollide = false, Parent = clog })
		Build.Part({ Name = "ToyBlock", Size = Vector3.one * 4, CFrame = CFrame.new(CX + 2, bottom + 29, CZ + 8) * CFrame.Angles(0.4, 0.3, 0.2), Color = Color3.fromRGB(255, 90, 90), CanCollide = false, Parent = clog })
		Build.Part({ Name = "PaperRoll", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 5, 5), CFrame = CFrame.new(CX - 4, bottom + 28, CZ - 7) * CFrame.Angles(0.3, 0.8, 0), Color = C.PaperRoll, CanCollide = false, Parent = clog })
		for _, d in clog:GetDescendants() do
			if d:IsA("BasePart") then
				d:SetAttribute("NoDress", true)
				d.CanQuery = false
			end
		end
		clog.WorldPivot = CFrame.new(CX, bottom, CZ)
		-- A low creepy glow under it.
		pointLight(anchor("ClogGlow", Vector3.new(CX, bottom + 6, CZ), clog), Color3.fromRGB(150, 255, 120), 34, 0.6)
	end
	Fx.LightShaft(model, Vector3.new(CX, top, CZ), Vector3.new(CX, bottom + 10, CZ), SHAFT_R * 1.8, SHAFT_R * 3.4, C.Rune, 0.55)

	-- The Throne Vault: a round golden door in the wall, sealed until the
	-- toilet is fully drained, and the hall behind it.
	do
		local vault = folder("ThroneVault", model)
		local doorCenter = Vector3.new(CX, bottom + VAULT_H / 2, CZ) + outward * (R + 1)
		-- Two door halves that slide apart sideways.
		for _, sgn in { -1, 1 } do
			local half = Build.Part({ Name = if sgn < 0 then "DoorL" else "DoorR", Size = Vector3.new(VAULT_HALF, VAULT_H, 3), CFrame = CFrame.lookAt(doorCenter + side * sgn * VAULT_HALF / 2, doorCenter + side * sgn * VAULT_HALF / 2 + outward), Color = C.Throne, Material = Enum.Material.Foil, Reflectance = 0.15, Parent = vault })
			half:SetAttribute("NoDress", true)
			local rune = Build.Part({ Name = "DoorRune", Size = Vector3.new(VAULT_HALF * 0.6, VAULT_H * 0.6, 0.4), CFrame = half.CFrame * CFrame.new(0, 0, 1.6), Color = C.Rune, Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Parent = vault })
			rune:SetAttribute("NoDress", true)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = half
			weld.Part1 = rune
			weld.Parent = rune
			rune.Anchored = false
			rune.Name = half.Name .. "Rune"
		end
		-- Frame around the doorway.
		for _, sgn in { -1, 1 } do
			local p = doorCenter + side * sgn * (VAULT_HALF + 2) - outward * 1
			Build.Part({ Name = "Jamb", Size = Vector3.new(4, VAULT_H + 4, 6), CFrame = CFrame.lookAt(p + Vector3.new(0, 2, 0), p + Vector3.new(0, 2, 0) + outward), Color = C.AncientDark, Material = STONE, Parent = vault })
		end
		local lintel = doorCenter + Vector3.new(0, VAULT_H / 2 + 3, 0) - outward
		Build.Part({ Name = "Lintel", Size = Vector3.new(VAULT_HALF * 2 + 8, 6, 6), CFrame = CFrame.lookAt(lintel, lintel + outward), Color = C.AncientDark, Material = STONE, Parent = vault })
		Build.Sign("THE THRONE", CFrame.lookAt(lintel - outward * 3.2, lintel - outward * 10), Vector2.new(26, 5), C.AncientDark, C.Rune, vault)

		-- The hall behind.
		local hall = folder("ThroneHall", vault)
		local hallStart = Vector3.new(CX, 0, CZ) + outward * (R + 3)
		local hallMid = hallStart + outward * (HALL_LEN / 2)
		local hallEnd = hallStart + outward * HALL_LEN
		local function block(name: string, size: Vector3, center: Vector3, color: Color3, material: Enum.Material?)
			Build.Part({ Name = name, Size = size, CFrame = CFrame.lookAt(center, center + outward), Color = color, Material = material or STONE, Parent = hall })
		end
		block("Floor", Vector3.new(HALL_HALF * 2 + 8, 6, HALL_LEN + 4), Vector3.new(hallMid.X, bottom - 3, hallMid.Z), C.AncientAlt)
		block("Roof", Vector3.new(HALL_HALF * 2 + 8, 6, HALL_LEN + 4), Vector3.new(hallMid.X, bottom + VAULT_H + 3, hallMid.Z), C.AncientDark)
		block("Back", Vector3.new(HALL_HALF * 2 + 8, VAULT_H + 6, 4), Vector3.new(hallEnd.X, bottom + VAULT_H / 2, hallEnd.Z) + outward * 2, C.Ancient)
		for _, sgn in { -1, 1 } do
			block("Side", Vector3.new(4, VAULT_H + 6, HALL_LEN + 4), Vector3.new(hallMid.X, bottom + VAULT_H / 2, hallMid.Z) + side * sgn * (HALL_HALF + 2), C.Ancient)
			-- Front wall either side of the doorway.
			local w = HALL_HALF - VAULT_HALF - 2
			block("Front", Vector3.new(w, VAULT_H + 6, 4), Vector3.new(hallStart.X, bottom + VAULT_H / 2, hallStart.Z) + side * sgn * (VAULT_HALF + 2 + w / 2), C.Ancient)
			-- Golden braziers along the hall.
			for j = 0, 2 do
				local p = Vector3.new(hallStart.X, bottom, hallStart.Z) + outward * (14 + j * 20) + side * sgn * (HALL_HALF - 5)
				Build.Part({ Name = "Brazier", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 3, 3), CFrame = CFrame.new(p + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.AncientDark, Material = STONE, Parent = hall })
				local fire = Build.Part({ Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(p + Vector3.new(0, 8, 0)), Color = C.Rune, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = hall })
				fire:SetAttribute("NoDress", true)
				local flame = Instance.new("Fire")
				flame.Color = C.Rune
				flame.SecondaryColor = Color3.fromRGB(255, 120, 40)
				flame.Size = 4
				flame.Heat = 6
				flame.Parent = fire
				if j == 1 then
					pointLight(fire, C.Rune, 30, 1.2)
				end
			end
		end
		-- A golden carpet to the Throne.
		block("Carpet", Vector3.new(10, 0.3, HALL_LEN - 20), Vector3.new(hallMid.X, bottom + 0.15, hallMid.Z) - outward * 6, Color3.fromRGB(170, 30, 60), Enum.Material.Fabric)
		local throneBase = CFrame.lookAt(Vector3.new(hallEnd.X, bottom, hallEnd.Z) - outward * 20, Vector3.new(hallStart.X, bottom, hallStart.Z))
		goldenThrone(hall, throneBase)
		royalPlunger(hall, (throneBase * CFrame.new(0, 28, -1)).Position)
		Fx.LightShaft(hall, (throneBase * CFrame.new(0, VAULT_H, 0)).Position, (throneBase * CFrame.new(0, 8, 0)).Position, 14, 26, C.Throne, 0.8)
	end

	-- Treasure resting spots that TreasureService uses come from Config;
	-- the crown sits on the broken pillar found above.
	model:SetAttribute("CrownPillarTop", crownPillarTop)
	model:SetAttribute("CrownPillar", crownPillarPos)

	do
		local p = onCircle(270, R - 1, top - 14)
		Build.Sign("THE BOTTOM \u{2022} LEVEL 6", facingCenter(p), Vector2.new(30, 6), C.AncientDark, C.Rune, model)
	end
	return model
end

function DeepBuilder.Build(parent: Instance)
	buildShaft(parent, "Shaft2", S.FloorY - 4, U.Caverns.CeilingY)
	buildCaverns(parent)
	buildShaft(parent, "Shaft3", U.Caverns.FloorY - 6, U.Deep.CeilingY)
	buildDeep(parent)
	buildShaft(parent, "Shaft4", U.Deep.FloorY - 4, U.Bottom.CeilingY)
	buildBottom(parent)
end

return DeepBuilder
