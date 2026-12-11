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

local ROCK = Enum.Material.Rock -- natural cave rock (the masonry-looking slate texture read as a castle)
local STONE = Enum.Material.Sandstone -- The Bottom's warm vault stone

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

---------------------------------------------------------------------------
-- Caverns art pass: ancient ruins and a round stone portal, a rope-and-
-- plank bridge between two ledges, more waterfalls, glowing vines, ferns
-- and mist on the water.
---------------------------------------------------------------------------

local PORTAL_DEG = 250
local BRIDGE_FROM, BRIDGE_TO = 58, 122
local EXTRA_FALLS = { 15, 175 }
local RUIN_STONE = Enum.Material.Cobblestone

-- A part laid along a segment from a to b (a cylinder when round).
local function beam(name: string, a: Vector3, b: Vector3, thick: number, color: Color3, material: Enum.Material, parent: Instance, round: boolean?, collide: boolean?): Part
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b)
	local part
	if round then
		part = Build.Part({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, thick, thick), CFrame = cf * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = material, CanCollide = collide == true, CastShadow = false, Parent = parent })
	else
		part = Build.Part({ Name = name, Size = Vector3.new(thick, thick, len), CFrame = cf, Color = color, Material = material, CanCollide = collide == true, CastShadow = false, Parent = parent })
	end
	return part
end

-- A stone column standing on `base`. Broken ones are shorter, with a
-- fallen drum beside them. Returns the top height.
local function column(parent: Instance, base: Vector3, height: number, radius: number, broken: boolean, rng: Random): number
	local model = folder("Column", parent)
	Build.Part({ Name = "Plinth", Size = Vector3.new(radius * 2.7, 2, radius * 2.7), CFrame = CFrame.new(base + Vector3.new(0, 1, 0)), Color = C.RuinStoneDark, Material = RUIN_STONE, Parent = model })
	local h = if broken then height * rng:NextNumber(0.35, 0.65) else height
	local drums = math.max(2, math.floor(h / 6))
	local dh = (h - 4) / drums
	local y = base.Y + 2
	for d = 1, drums do
		local mid = Vector3.new(base.X, y + dh / 2, base.Z)
		local tilt = if broken and d == drums then CFrame.Angles(rng:NextNumber(-0.12, 0.12), 0, rng:NextNumber(-0.12, 0.12)) else CFrame.new()
		Build.Part({ Name = "Drum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(dh + 0.1, radius * 2, radius * 2), CFrame = CFrame.new(mid) * tilt * CFrame.Angles(0, 0, math.pi / 2), Color = if d % 2 == 0 then C.RuinStone else C.RuinStoneAlt, Material = RUIN_STONE, Parent = model })
		y += dh
	end
	if broken then
		Build.Part({ Name = "Moss", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, radius * 1.9, radius * 1.9), CFrame = CFrame.new(base.X, y + 0.1, base.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = C.RuinMoss, Material = Enum.Material.Grass, CanCollide = false, Parent = model })
		local yaw = rng:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(yaw), 0, math.sin(yaw)) * (radius * 2.8)
		local fallen = base + off + Vector3.new(0, radius, 0)
		Build.Part({ Name = "FallenDrum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(dh * 1.4, radius * 2, radius * 2), CFrame = CFrame.new(fallen) * CFrame.Angles(0, yaw, 0), Color = C.RuinStoneAlt, Material = RUIN_STONE, Parent = model })
	else
		Build.Part({ Name = "Capital", Size = Vector3.new(radius * 2.8, 2, radius * 2.8), CFrame = CFrame.new(base.X, y + 1, base.Z), Color = C.RuinStone, Material = RUIN_STONE, Parent = model })
		y += 2
	end
	return y
end

-- A round arch of stone blocks springing from a to b (same height).
local function arch(parent: Instance, a: Vector3, b: Vector3, depth: number, color: Color3)
	local model = folder("Arch", parent)
	local mid = (a + b) / 2
	local r = (b - a).Magnitude / 2
	local dir = (b - a).Unit
	local up = Vector3.yAxis
	local n = math.max(7, math.floor(r * 0.9))
	local chord = 2 * (r + 1.5) * math.sin(math.pi / n / 2) * 1.12
	for k = 0, n - 1 do
		local t = math.pi * (k + 0.5) / n
		local radial = dir * math.cos(t) + up * math.sin(t)
		local tangent = -dir * math.sin(t) + up * math.cos(t)
		local p = mid + radial * (r + 1.5)
		local block = Build.Part({ Name = if k == math.floor(n / 2) then "Keystone" else "Voussoir", Size = Vector3.new(chord, if k == math.floor(n / 2) then 4 else 3, depth), CFrame = CFrame.fromMatrix(p, tangent, radial), Color = if k % 2 == 0 then color else C.RuinStoneAlt, Material = RUIN_STONE, Parent = model })
		block.CanCollide = false
	end
end

local function fern(parent: Instance, position: Vector3, size: number, rng: Random)
	local model = folder("Fern", parent)
	local fronds = rng:NextInteger(6, 9)
	for f = 1, fronds do
		local yaw = (f / fronds) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local len = size * rng:NextNumber(0.8, 1.2)
		local cf = CFrame.new(position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rng:NextNumber(0.35, 0.8), 0, 0) * CFrame.new(0, 0, -len / 2)
		Build.Part({ Name = "Frond", Size = Vector3.new(len * 0.32, 0.15, len), CFrame = cf, Color = if f % 2 == 0 then C.Fern else C.FernLight, Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, Parent = model })
	end
end

-- A thin waterfall pouring from a crack in the wall at `deg`.
local function sideFall(parent: Instance, deg: number, width: number, lipY: number, bottom: number, R: number)
	local wf = folder("SideFall", parent)
	local a = math.rad(deg)
	local outward = Vector3.new(math.cos(a), 0, math.sin(a))
	local lip = Vector3.new(CX, lipY, CZ) + outward * (R - 3)
	Build.Part({ Name = "Crack", Size = Vector3.new(width + 6, 5, 8), CFrame = CFrame.lookAt(lip + Vector3.new(0, 2.5, 0), lip + Vector3.new(0, 2.5, 0) + outward), Color = C.CaveRockAlt, Material = ROCK, Parent = wf })
	local fall = lipY - bottom
	local mid = lip - outward * 2.5 - Vector3.new(0, fall / 2, 0)
	local sheet = Build.Part({ Name = "Pour", Size = Vector3.new(width, fall, 1), CFrame = CFrame.lookAt(mid, mid + outward), Color = C.Waterfall, Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CanCollide = false, CastShadow = false, Parent = wf })
	sheet.CanQuery = false
	sheet:SetAttribute("NoDress", true)
	local texture = Instance.new("Texture")
	texture.Texture = "rbxasset://textures/particles/smoke_main.dds"
	texture.StudsPerTileU = 8
	texture.StudsPerTileV = 18
	texture.Transparency = 0.4
	texture.Face = Enum.NormalId.Back
	texture.Parent = sheet
	sheet:SetAttribute("ScrollTexture", 34)
	local splash = anchor("PourSplash", Vector3.new(mid.X, bottom, mid.Z) - outward * 2, wf)
	splash.Size = Vector3.new(width + 2, 0.2, 6)
	splash:SetAttribute("FollowWater", true)
	splash:SetAttribute("FloorY", bottom)
	splash:SetAttribute("TopY", lipY)
	Fx.Steam(splash, 6, 5)
	pointLight(anchor("FallGlow", lip - outward * 5 - Vector3.new(0, 20, 0), wf), C.CrystalCyan, 30, 0.6)
end

-- Level 4 realism pass (this level only): the crystals become clear glassy
-- gems with a glowing core, the waterfalls turn see-through and glinting,
-- and the air gets slow floating dust, mist rolling over the floor and
-- fine spray around the falls. Runs after everything else is built.
local function realCaverns(model: Model, R: number, top: number, bottom: number)
	local rng = Random.new(404)
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name == "Crystal" then
			-- Outer shell: tinted glass that reflects; inner core: the glow.
			local glow = d.Color
			d.Material = Enum.Material.Glass
			d.Transparency = 0.35
			d.Reflectance = 0.18
			d.Color = glow:Lerp(Color3.new(1, 1, 1), 0.15)
			local core = Build.Part({ Name = "CrystalCore", Size = Vector3.new(d.Size.X * 0.38, d.Size.Y * 0.78, d.Size.Z * 0.38), CFrame = d.CFrame, Color = glow, Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false, CastShadow = false, Parent = d.Parent })
			core.CanQuery = false
			core:SetAttribute("NoDress", true)
		elseif d.Name == "Pour" then
			-- Clear moving water instead of a flat sheet.
			d.Material = Enum.Material.Glass
			d.Transparency = 0.5
			d.Reflectance = 0.12
			d.Color = Color3.fromRGB(170, 225, 240)
			-- Stretch the foam texture into long falling streaks.
			local front = d:FindFirstChildOfClass("Texture")
			if front then
				front.Transparency = 0.3
				front.StudsPerTileU = 2.5
				front.StudsPerTileV = 46
				local back = front:Clone()
				back.Face = Enum.NormalId.Front
				back.StudsPerTileU = 1.7
				back.StudsPerTileV = 34
				back.OffsetStudsU = 0.8
				back.Transparency = 0.45
				back.Parent = d
			end
			-- Fine spray drifting off the face of the fall.
			local spray = Instance.new("ParticleEmitter")
			spray.Name = "Spray"
			spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
			spray.Color = ColorSequence.new(Color3.fromRGB(225, 240, 245))
			spray.LightInfluence = 1
			spray.Shape = Enum.ParticleEmitterShape.Box
			spray.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
			spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.88), NumberSequenceKeypoint.new(1, 1) })
			spray.Lifetime = NumberRange.new(2, 3.5)
			spray.Rate = math.clamp(d.Size.Y / 6, 4, 14)
			spray.Speed = NumberRange.new(1, 3)
			spray.Acceleration = Vector3.new(0, -2, 0)
			spray.EmissionDirection = Enum.NormalId.Back
			spray.RotSpeed = NumberRange.new(-15, 15)
			spray.Rotation = NumberRange.new(0, 360)
			spray.Parent = d
		end
	end

	-- Old miners' torches round the wall: warm flickering firelight that
	-- rakes across the rock, so you see its cracks and layers (and a warm
	-- against cool contrast with the crystals). Kept clear of the portal,
	-- the grotto and the waterfalls.
	local torches = folder("Torches", model)
	local avoid = { PORTAL_DEG, GROTTO_DEG, EXTRA_FALLS[1], EXTRA_FALLS[2] }
	for k = 0, 13 do
		local deg = k * (360 / 14) + 6
		local clear = true
		for _, a in avoid do
			local gap = math.abs(((deg - a + 180) % 360) - 180)
			if gap < 14 then
				clear = false
			end
		end
		if not clear then
			continue
		end
		local y = bottom + (if k % 2 == 0 then 30 else 22)
		local cf = facingCenter(onCircle(deg, R - 3.2, y))
		Build.Part({ Name = "Bracket", Size = Vector3.new(0.5, 0.5, 2.6), CFrame = cf * CFrame.new(0, -0.6, -1.1), Color = Color3.fromRGB(46, 40, 36), Material = Enum.Material.Metal, Parent = torches })
		local stick = Build.Part({ Name = "Torch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.2, 0.7, 0.7), CFrame = cf * CFrame.new(0, 0.6, -2.3) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(88, 60, 38), Material = Enum.Material.Wood, Parent = torches })
		local flamePos = (cf * CFrame.new(0, 2.4, -2.9)).Position
		local flame = anchor("TorchFlame", flamePos, torches)
		local fire = Instance.new("Fire")
		fire.Size = 2.6
		fire.Heat = 7
		fire.Color = Color3.fromRGB(255, 140, 50)
		fire.SecondaryColor = Color3.fromRGB(255, 220, 120)
		fire.Parent = flame
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 160, 80)
		light.Range = 42
		light.Brightness = 2.2
		light.Shadows = true
		light.Parent = flame
		flame:SetAttribute("Flicker", 2.2)
		stick:SetAttribute("NoDress", true)
	end

	-- Slow dust hanging in the whole cave, catching the crystal light.
	local air = folder("RealAir", model)
	local dustBox = Build.Part({ Name = "DustVolume", Size = Vector3.new(R * 1.6, (top - bottom) * 0.8, R * 1.6), CFrame = CFrame.new(CX, (top + bottom) / 2, CZ), Color = C.CaveFoam, Transparency = 1, CanCollide = false, CastShadow = false, Parent = air })
	dustBox.CanQuery = false
	dustBox.CanTouch = false
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "CaveDust"
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(200, 220, 255))
	dust.LightEmission = 0.4
	dust.LightInfluence = 0.6
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.22), NumberSequenceKeypoint.new(1, 0) })
	dust.Transparency = NumberSequence.new(0.35)
	dust.Lifetime = NumberRange.new(8, 12)
	dust.Rate = 60
	dust.Speed = NumberRange.new(0.1, 0.5)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Acceleration = Vector3.new(0, -0.05, 0)
	dust.Parent = dustBox

	-- Low mist rolling over the floor (it rides on the water while the cave
	-- is still flooded, like the waterfall splashes).
	for k = 1, 6 do
		local a = (k / 6) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = rng:NextNumber(SHAFT_R + 18, R - 26)
		local p = Vector3.new(CX + math.cos(a) * r, bottom + 1, CZ + math.sin(a) * r)
		local patch = Build.Part({ Name = "FloorMist", Size = Vector3.new(44, 1, 44), CFrame = CFrame.new(p), Color = C.CaveFoam, Transparency = 1, CanCollide = false, CastShadow = false, Parent = air })
		patch.CanQuery = false
		patch.CanTouch = false
		patch:SetAttribute("FollowWater", true)
		patch:SetAttribute("FloorY", bottom)
		patch:SetAttribute("TopY", top - 20)
		local mist = Instance.new("ParticleEmitter")
		mist.Name = "Mist"
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(Color3.fromRGB(150, 170, 200))
		mist.LightInfluence = 1
		mist.Shape = Enum.ParticleEmitterShape.Box
		mist.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 16) })
		mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.86), NumberSequenceKeypoint.new(1, 1) })
		mist.Lifetime = NumberRange.new(8, 12)
		mist.Rate = 1.6
		mist.Speed = NumberRange.new(0.4, 1.2)
		mist.SpreadAngle = Vector2.new(180, 0)
		mist.EmissionDirection = Enum.NormalId.Top
		mist.Acceleration = Vector3.new(0, 0.05, 0)
		mist.RotSpeed = NumberRange.new(-6, 6)
		mist.Rotation = NumberRange.new(0, 360)
		mist.Parent = patch
	end
end

local function dressCaverns(model: Model, R: number, top: number, bottom: number)
	local rng = Random.new(44)
	local portalA = math.rad(PORTAL_DEG)

	-- Clear old dressing out of the way of the portal, its approach and
	-- the new waterfalls.
	local function blocked(p: Vector3, margin: number): boolean
		local rel = p - Vector3.new(CX, p.Y, CZ)
		local a = math.atan2(rel.Z, rel.X)
		local r = rel.Magnitude
		if r > 40 and angleGap(a, portalA) < math.rad(16) + margin then
			return true
		end
		for _, deg in EXTRA_FALLS do
			if r > R - 16 and angleGap(a, math.rad(deg)) < math.rad(6) + margin then
				return true
			end
		end
		return false
	end
	for _, group in { model:FindFirstChild("Glow"), model:FindFirstChild("Boulders"), model:FindFirstChild("Floor") } do
		if not group then
			continue
		end
		for _, child in group:GetChildren() do
			local name = child.Name
			if child:IsA("Model") and (name == "Crystals" or name == "Mushroom") then
				local first = child:FindFirstChildWhichIsA("BasePart")
				if first and blocked(first.Position, 0) then
					child:Destroy()
				end
			elseif child:IsA("BasePart") and (name == "Boulder" or name == "Spike" or name == "Mound" or name == "Tip") and blocked(child.Position, 0) then
				child:Destroy()
			end
		end
	end

	local ruins = folder("Ruins", model)

	-- The round stone portal set into the wall, lit violet from within.
	do
		local portal = folder("StonePortal", ruins)
		local outward = Vector3.new(math.cos(portalA), 0, math.sin(portalA))
		local side = Vector3.new(-outward.Z, 0, outward.X)
		local ringR = 24
		local centre = Vector3.new(CX, bottom + ringR + 2, CZ) + outward * (R - 3)
		local n = 22
		local chord = 2 * ringR * math.sin(math.pi / n) * 1.12
		for k = 0, n - 1 do
			local t = (k / n) * math.pi * 2
			local radial = side * math.cos(t) + Vector3.yAxis * math.sin(t)
			local tangent = -side * math.sin(t) + Vector3.yAxis * math.cos(t)
			local key = k == math.floor(n / 4)
			Build.Part({ Name = if key then "Keystone" else "Voussoir", Size = Vector3.new(chord, if key then 8 else 6, if key then 9 else 7), CFrame = CFrame.fromMatrix(centre + radial * (ringR + 2), tangent, radial), Color = if k % 2 == 0 then C.RuinStone else C.RuinStoneAlt, Material = RUIN_STONE, Parent = portal })
		end
		-- The dark swirl inside, with a ring of glowing runes.
		local void = Build.Part({ Name = "Void", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, ringR * 2 - 1, ringR * 2 - 1), CFrame = CFrame.lookAt(centre + outward * 1.5, centre + outward * 3) * CFrame.Angles(0, math.pi / 2, 0), Color = C.PortalVoid, Material = Enum.Material.Glass, Transparency = 0.05, CanCollide = true, CastShadow = false, Parent = portal })
		void:SetAttribute("NoDress", true)
		for k = 0, 15 do
			local t = (k / 16) * math.pi * 2
			local p = centre + side * math.cos(t) * (ringR - 4) + Vector3.yAxis * math.sin(t) * (ringR - 4) + outward * 0.6
			local rune = Build.Part({ Name = "Rune", Size = Vector3.new(if k % 2 == 0 then 2.4 else 1.2, if k % 2 == 0 then 1.2 else 2.6, 0.4), CFrame = CFrame.lookAt(p, p + outward) * CFrame.Angles(0, 0, t), Color = C.PortalRune, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = portal })
			rune:SetAttribute("NoDress", true)
		end
		local core = Build.Part({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.one * 6, CFrame = CFrame.new(centre + outward * 0.5), Color = C.CrystalViolet, Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, CastShadow = false, Parent = portal })
		core:SetAttribute("NoDress", true)
		pointLight(anchor("PortalGlow", centre - outward * 8, portal), C.PortalRune, 60, 1.6)
		local motes = anchor("PortalMotes", centre - outward * 2, portal)
		motes.Size = Vector3.new(ringR * 1.6, ringR * 1.6, 4)
		motes.CFrame = CFrame.lookAt(motes.Position, motes.Position + outward)
		Fx.Dust(motes, C.PortalRune, 30)
		-- Steps up to it and a pair of crystal braziers.
		for s = 1, 3 do
			local h = 1.4 * (4 - s)
			local p = Vector3.new(CX, bottom + h / 2, CZ) + outward * (R - 8 - s * 5)
			Build.Part({ Name = "Step", Size = Vector3.new(ringR * 2 + 10 - s * 4, h, 6), CFrame = CFrame.lookAt(p, p + outward), Color = if s % 2 == 0 then C.RuinStone else C.RuinStoneAlt, Material = RUIN_STONE, Parent = portal })
		end
		for _, sgn in { -1, 1 } do
			local p = Vector3.new(CX, bottom, CZ) + outward * (R - 16) + side * sgn * (ringR + 8)
			Build.Part({ Name = "BrazierFoot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 3, 3), CFrame = CFrame.new(p + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.RuinStoneDark, Material = RUIN_STONE, Parent = portal })
			Build.Part({ Name = "BrazierBowl", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 7, 7), CFrame = CFrame.new(p + Vector3.new(0, 9, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.RuinStone, Material = RUIN_STONE, Parent = portal })
			crystalCluster(portal, CFrame.new(p + Vector3.new(0, 10, 0)), C.CrystalCyan, 0.6, rng, true)
		end
	end

	-- A ruined colonnade leading from the middle of the cave to the portal:
	-- pairs of columns with arches between them, some fallen.
	do
		local colonnade = folder("Colonnade", ruins)
		local outward = Vector3.new(math.cos(portalA), 0, math.sin(portalA))
		local side = Vector3.new(-outward.Z, 0, outward.X)
		for k, dist in { 54, 74, 94 } do
			local brokenSide = if k == 2 then 1 elseif k == 1 then -1 else 0
			local tops = {}
			for _, sgn in { -1, 1 } do
				local base = Vector3.new(CX, bottom, CZ) + outward * dist + side * sgn * 12
				tops[sgn] = column(colonnade, base, 30, 2.6, sgn == brokenSide, rng)
			end
			if brokenSide == 0 then
				local a = Vector3.new(CX, tops[-1], CZ) + outward * dist - side * 12
				local b = Vector3.new(CX, tops[1], CZ) + outward * dist + side * 12
				arch(colonnade, a, b, 5, C.RuinStone)
			end
		end
		-- Cracked paving slabs along the way.
		for d = 44, R - 26, 7 do
			for _, s in { -1, 1 } do
				if rng:NextNumber() < 0.15 then
					continue
				end
				local p = Vector3.new(CX, bottom + 0.3, CZ) + outward * d + side * s * 4.2
				Build.Part({ Name = "Slab", Size = Vector3.new(8, 1, 6.6), CFrame = CFrame.lookAt(p, p + outward) * CFrame.Angles(rng:NextNumber(-0.03, 0.03), rng:NextNumber(-0.08, 0.08), rng:NextNumber(-0.03, 0.03)), Color = if rng:NextNumber() < 0.5 then C.RuinStoneAlt else C.RuinStoneDark, Material = RUIN_STONE, Parent = colonnade })
			end
		end
	end

	-- A lone ruined gateway under the high ledge.
	do
		local gate = folder("Gateway", ruins)
		local a0 = onCircle(29, R - 30, bottom)
		local b0 = onCircle(41, R - 30, bottom)
		local ta = column(gate, a0, 26, 2.4, false, rng)
		local tb = column(gate, b0, 26, 2.4, false, rng)
		arch(gate, Vector3.new(a0.X, ta, a0.Z), Vector3.new(b0.X, tb, b0.Z), 4.5, C.RuinStone)
	end

	-- Broken column stubs and tumbled blocks around the floor.
	for _, deg in { 150, 205, 300, 330, 95 } do
		local p = onCircle(deg + rng:NextNumber(-4, 4), rng:NextNumber(70, 100), bottom)
		if not blocked(p, 0) then
			column(ruins, p, 24, rng:NextNumber(2, 2.8), true, rng)
		end
	end

	-- The rope-and-plank bridge from the high ledge to the crystal ledge.
	do
		local bridge = folder("RopeBridge", model)
		local a = onCircle(BRIDGE_FROM, R - 6, -352)
		local b = onCircle(BRIDGE_TO, R - 8, -338)
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local along = flat.Unit
		local side = Vector3.new(-along.Z, 0, along.X)
		local SAG, WIDTH = 7, 8
		local function at(t: number): Vector3
			local p = a:Lerp(b, t)
			return p - Vector3.new(0, SAG * 4 * t * (1 - t), 0)
		end
		local count = math.floor(flat.Magnitude / 1.6)
		local prevRope: { [number]: Vector3 } = {}
		local prevEdge: { [number]: Vector3 } = {}
		for k = 0, count do
			local t = k / count
			local p = at(t)
			local q = at(math.min(1, t + 0.01))
			local dir = (q - p).Unit
			if k < count then
				Build.Part({ Name = "Plank", Size = Vector3.new(WIDTH, 0.6, 1.3), CFrame = CFrame.lookAt(p - Vector3.new(0, 0.3, 0), p - Vector3.new(0, 0.3, 0) + dir) * CFrame.Angles(0, 0, rng:NextNumber(-0.03, 0.03)), Color = if rng:NextNumber() < 0.25 then C.PlankDark else C.Plank, Material = Enum.Material.WoodPlanks, Parent = bridge })
			end
			if k % 4 == 0 or k == count then
				for _, sgn in { -1, 1 } do
					local edge = p + side * sgn * (WIDTH / 2 - 0.2)
					local rope = edge + Vector3.new(0, 3.6 + SAG * 0.25 * 4 * t * (1 - t), 0)
					beam("Hanger", edge, rope, 0.22, C.Rope, Enum.Material.Fabric, bridge, true)
					local prev = prevRope[sgn]
					if prev then
						beam("HandRope", prev, rope, 0.4, C.Rope, Enum.Material.Fabric, bridge, true, true)
						beam("FootRope", prevEdge[sgn] - Vector3.new(0, 0.6, 0), edge - Vector3.new(0, 0.6, 0), 0.32, C.Rope, Enum.Material.Fabric, bridge, true)
					end
					prevRope[sgn] = rope
					prevEdge[sgn] = edge
				end
			end
		end
		-- Log posts at both ends.
		for _, endP in { a, b } do
			for _, sgn in { -1, 1 } do
				local base = endP + side * sgn * (WIDTH / 2 + 0.6)
				Build.Part({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 1.4, 1.4), CFrame = CFrame.new(base + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.PlankDark, Material = Enum.Material.Wood, Parent = bridge })
			end
		end
		-- Lanterns hanging from the hand ropes.
		for _, t in { 0.3, 0.7 } do
			local p = at(t) + side * (WIDTH / 2) + Vector3.new(0, 3.2, 0)
			local glow = Build.Part({ Name = "Lantern", Size = Vector3.new(0.9, 1.3, 0.9), CFrame = CFrame.new(p - Vector3.new(0, 1.2, 0)), Color = C.LampGlow, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = bridge })
			glow:SetAttribute("NoDress", true)
			pointLight(glow, C.LampGlow, 18, 0.9)
		end
	end

	-- More waterfalls spilling from cracks in the wall.
	local falls = folder("SideFalls", model)
	sideFall(falls, EXTRA_FALLS[1], 7, top - 22, bottom, R)
	sideFall(falls, EXTRA_FALLS[2], 9, top - 12, bottom, R)

	-- Glowing vines hanging down the walls from the roof.
	local vines = folder("Vines", model)
	for k = 1, 22 do
		local deg = k * (360 / 22) + rng:NextNumber(-5, 5)
		local p0 = onCircle(deg, R - 2.5, top)
		if blocked(p0, math.rad(3)) or angleGap(math.rad(deg), math.rad(GROTTO_DEG)) < math.rad(10) then
			continue
		end
		local length = rng:NextNumber(20, 58)
		local segs = math.floor(length / 4)
		local prev = p0
		local inward = (Vector3.new(CX, 0, CZ) - Vector3.new(p0.X, 0, p0.Z)).Unit
		local tangent = Vector3.new(-inward.Z, 0, inward.X)
		for s = 1, segs do
			local nextP = p0 - Vector3.new(0, s * 4, 0) + tangent * math.sin(s * 0.9 + k) * 1.2 + inward * (s * 0.12)
			beam("Vine", prev, nextP, 0.45, C.Vine, Enum.Material.Grass, vines, true)
			if s % 2 == 0 then
				local leaf = Build.Part({ Name = "Leaf", Size = Vector3.new(1.6, 0.15, 0.9), CFrame = CFrame.lookAt(nextP, nextP + inward) * CFrame.Angles(0, rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6)) * CFrame.new(0.6, 0, 0), Color = C.FernLight, Material = Enum.Material.Grass, CanCollide = false, CastShadow = false, Parent = vines })
				leaf.CanQuery = false
			end
			if s % 3 == 0 then
				local berry = Build.Part({ Name = "GlowBerry", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.8, CFrame = CFrame.new(nextP + inward * 0.5), Color = C.VineGlow, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = vines })
				berry:SetAttribute("NoDress", true)
			end
			prev = nextP
		end
		if k % 3 == 0 then
			pointLight(anchor("VineGlow", prev + inward * 2, vines), C.VineGlow, 16, 0.7)
		end
	end

	-- Ferns along the foot of the wall and on the ledges.
	local ferns = folder("Ferns", model)
	for _ = 1, 30 do
		local deg = rng:NextNumber(0, 360)
		local p = onCircle(deg, rng:NextNumber(R - 18, R - 6), bottom)
		if not blocked(p, math.rad(2)) and angleGap(math.rad(deg), math.rad(GROTTO_DEG)) > math.rad(12) then
			fern(ferns, p, rng:NextNumber(4, 8), rng)
		end
	end
	for _, spot in { { 128, -338 }, { 150, -338 }, { 162, -338 }, { 290, -382 }, { 322, -382 }, { 333, -382 }, { 25, -352 }, { 45, -352 } } do
		fern(ferns, onCircle(spot[1], R - 3, spot[2]), rng:NextNumber(3.5, 6), rng)
	end

	-- Mist drifting on the water (or the floor, once it's drained).
	local mist = anchor("Mist", Vector3.new(CX, bottom + 2, CZ), model)
	mist.Size = Vector3.new(R * 1.7, 1, R * 1.7)
	mist:SetAttribute("FollowWater", true)
	mist:SetAttribute("FloorY", bottom + 2)
	mist:SetAttribute("TopY", top - 6)
	local fog = Instance.new("ParticleEmitter")
	fog.Name = "Mist"
	fog.Shape = Enum.ParticleEmitterShape.Box
	fog.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	fog.Texture = "rbxasset://textures/particles/smoke_main.dds"
	fog.Color = ColorSequence.new(C.CaveMist)
	fog.LightInfluence = 1
	fog.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 26) })
	fog.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) })
	fog.Lifetime = NumberRange.new(8, 12)
	fog.Rate = 16
	fog.Speed = NumberRange.new(0.5, 1.5)
	fog.SpreadAngle = Vector2.new(180, 10)
	fog.RotSpeed = NumberRange.new(-8, 8)
	fog.Rotation = NumberRange.new(0, 360)
	fog.Parent = mist
end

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
	-- The High Ledge has no stairs of its own: they crossed the Crystal
	-- Ledge's stairs, and the rope bridge already joins the two ledges.
	-- Still draw the same random numbers, so everything placed after this
	-- keeps its spot.
	for _ = 1, math.ceil((-352 - bottom) / 5) do
		rng:NextNumber(-0.3, 0.3)
	end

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
		-- Flat signs on round walls: stand them far enough off the wall that
		-- their ends don't cut into it (or into the boulders).
		-- 20 deg: checked clear of boulders, vines and ledges.
		local p = onCircle(20, R - 2.2, top - 12) -- flush, ends just clear of the wall
		Build.Sign("THE CAVERNS \u{2022} LEVEL 4", facingCenter(p), Vector2.new(30, 6), C.SignBack, C.SignText, model)
	end

	dressCaverns(model, R, top, bottom)
	-- Asset-pack textures: carved slate walls and mossy ruins.
	Dress.ApplyArea(model, "Caverns")
	realCaverns(model, R, top, bottom)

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

---------------------------------------------------------------------------
-- Deep Drainage art pass: grim industrial. Rusty pipes overhead, chains
-- and hooks, cone lamps, red warning lights, sparks, steam leaks, oil
-- stains and rust streaks, barrels, tyres and cages.
---------------------------------------------------------------------------

local OVERHEAD_PIPES = {
	-- direction (deg), sideways offset, axis height, radius
	{ 30, 22, -489, 4 },
	{ 150, -30, -490, 3.5 },
	{ 84, 62, -492, 3 },
}

local function ironChain(parent: Instance, top: Vector3, length: number, hook: boolean)
	local model = folder("Chain", parent)
	local links = math.max(2, math.floor(length / 1.8))
	for k = 0, links - 1 do
		local p = top - Vector3.new(0, k * 1.8 + 0.9, 0)
		local link = Build.Part({ Name = "Link", Size = Vector3.new(0.45, 2.3, 1.2), CFrame = CFrame.new(p) * CFrame.Angles(0, if k % 2 == 0 then 0 else math.pi / 2, 0), Color = C.ChainIron, Material = Enum.Material.CorrodedMetal, CanCollide = false, CastShadow = false, Parent = model })
		link.CanQuery = false
	end
	local endY = top.Y - links * 1.8
	if hook then
		local base = Vector3.new(top.X, endY, top.Z)
		local function piece(size: Vector3, cf: CFrame)
			local p = Build.Part({ Name = "Hook", Size = size, CFrame = cf, Color = C.ChainIron, Material = Enum.Material.CorrodedMetal, CanCollide = false, CastShadow = false, Parent = model })
			p.CanQuery = false
		end
		piece(Vector3.new(0.9, 3, 0.9), CFrame.new(base - Vector3.new(0, 1.5, 0)))
		piece(Vector3.new(3, 0.9, 0.9), CFrame.new(base + Vector3.new(1.1, -3, 0)) * CFrame.Angles(0, 0, math.rad(-15)))
		piece(Vector3.new(0.9, 2, 0.9), CFrame.new(base + Vector3.new(2.4, -2, 0)) * CFrame.Angles(0, 0, math.rad(-20)))
	end
	return endY
end

-- An industrial cone lamp hanging on a chain, throwing warm light down.
local function coneLamp(parent: Instance, top: Vector3, hangY: number)
	local model = folder("ConeLamp", parent)
	ironChain(model, top, top.Y - hangY, false)
	for k, spec in { { 1.6, 1.2 }, { 3, 1 }, { 4.6, 0.8 } } do
		local p = Vector3.new(top.X, hangY - k * 0.9, top.Z)
		Build.Part({ Name = "Shade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(spec[2], spec[1] * 2, spec[1] * 2), CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), Color = C.LampShade, Material = Enum.Material.Metal, CanCollide = false, CastShadow = false, Parent = model }):SetAttribute("NoDress", true)
	end
	local bulb = Build.Part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = CFrame.new(top.X, hangY - 3.4, top.Z), Color = C.SodiumLight, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = model })
	bulb:SetAttribute("NoDress", true)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Color = C.SodiumLight
	spot.Range = 44
	spot.Angle = 80
	spot.Brightness = 2.2
	spot.Shadows = true
	spot.Parent = bulb
	pointLight(bulb, C.SodiumLight, 12, 0.5)
end

local function sparks(part: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparks"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(C.Spark, C.Warning)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.4, 0.9)
	e.Rate = 14
	e.Speed = NumberRange.new(10, 18)
	e.SpreadAngle = Vector2.new(40, 40)
	e.Acceleration = Vector3.new(0, -60, 0)
	e.Drag = 1
	e.EmissionDirection = Enum.NormalId.Front
	e.Parent = part
end

local function dressDeep(model: Model, R: number, top: number, bottom: number)
	local rng = Random.new(55)
	local secretA = math.rad(SECRET_DEG)
	local dress = folder("Grime", model)

	-- Spots to keep clear: ladders, the golden valve, the shaft.
	local keepClear: { Vector3 } = { Vector3.new(300, 0, 34) }
	for _, d in model:GetDescendants() do
		if d:IsA("TrussPart") then
			table.insert(keepClear, Vector3.new(d.Position.X, 0, d.Position.Z))
		end
	end
	local function clear(p: Vector3, gap: number): boolean
		local flat = Vector3.new(p.X, 0, p.Z)
		for _, q in keepClear do
			if (flat - q).Magnitude < gap then
				return false
			end
		end
		return angleGap(math.atan2(p.Z - CZ, p.X - CX), secretA) > math.rad(12)
	end

	-- Rusty pipes running under the roof, hung on rods.
	for _, spec in OVERHEAD_PIPES do
		local a = math.rad(spec[1])
		local offset, y, r = spec[2], spec[3], spec[4]
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local n = Vector3.new(-d.Z, 0, d.X)
		local center = Vector3.new(CX, y, CZ) + n * offset
		local half = math.sqrt(R * R - offset * offset)
		local along = CFrame.lookAt(center, center + d) * CFrame.Angles(0, math.pi / 2, 0)
		Build.Part({ Name = "OverheadPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(half * 2 + 4, r * 2, r * 2), CFrame = along, Color = C.GiantPipe, Material = Enum.Material.CorrodedMetal, CastShadow = false, Parent = dress })
		local t = -half + 10
		while t < half - 6 do
			local p = center + d * t
			Build.Part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, r * 2 + 0.8, r * 2 + 0.8), CFrame = along * CFrame.new(t, 0, 0), Color = C.SteelRib, Material = Enum.Material.Metal, CastShadow = false, Parent = dress })
			beam("Hanger", p + Vector3.new(0, r, 0), Vector3.new(p.X, top, p.Z), 0.5, C.SteelRib, Enum.Material.Metal, dress, false)
			t += 18
		end
	end

	-- Chains and hooks dangling from the roof.
	for _ = 1, 14 do
		local deg = rng:NextNumber(0, 360)
		local r = rng:NextNumber(SHAFT_R + 8, R - 16)
		local p = onCircle(deg, r, top)
		if clear(p, 10) then
			ironChain(dress, p, rng:NextNumber(14, 40), rng:NextNumber() < 0.7)
		end
	end

	-- Cone lamps over the catwalk.
	for k = 0, 5 do
		local deg = k * 60 + 30
		coneLamp(dress, onCircle(deg, R - 6, top), CATWALK_Y + 20)
	end

	-- Red warning lights on the wall at catwalk level.
	for k = 0, 7 do
		local deg = k * 45
		if angleGap(math.rad(deg), secretA) < math.rad(10) then
			continue
		end
		local p = onCircle(deg, R - 0.8, CATWALK_Y + 9)
		local cage = Build.Part({ Name = "WarningCage", Size = Vector3.new(2.6, 2.6, 1.6), CFrame = facingCenter(p), Color = C.SteelRib, Material = Enum.Material.Metal, CastShadow = false, Parent = dress })
		cage:SetAttribute("NoDress", true)
		local bulb = Build.Part({ Name = "WarningLight", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = facingCenter(p) * CFrame.new(0, 0, -1.2), Color = C.Warning, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = dress })
		bulb:SetAttribute("NoDress", true)
		bulb:SetAttribute("Blink", 1.2 + (k % 3) * 0.3)
		pointLight(bulb, C.Warning, 26, 1.4)
	end

	-- Broken junction boxes spitting sparks.
	for _, deg in { 100, 250, 15 } do
		local p = onCircle(deg, R - 1.5, CATWALK_Y + 14)
		local box = Build.Part({ Name = "JunctionBox", Size = Vector3.new(5, 6, 2.4), CFrame = facingCenter(p), Color = C.Steel, Material = Enum.Material.CorrodedMetal, Parent = dress })
		local stripe = Build.Part({ Name = "Stripe", Size = Vector3.new(5.1, 1, 2.5), CFrame = facingCenter(p) * CFrame.new(0, 2.2, 0), Color = C.Hazard, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = dress })
		stripe:SetAttribute("NoDress", true)
		local spark = anchor("SparkPoint", (facingCenter(p) * CFrame.new(0, -1.5, -1.4)).Position, dress)
		spark.CFrame = facingCenter(spark.Position)
		sparks(spark)
		pointLight(spark, C.Spark, 12, 0.8)
		beam("Cable", box.Position - Vector3.new(0, 3, 0), Vector3.new(box.Position.X, CATWALK_Y + 0.5, box.Position.Z), 0.4, C.Tyre, Enum.Material.Rubber, dress, true)
	end

	-- Steam leaking from wall pipes.
	for _, spec in { { 70, -560 }, { 160, -505 }, { 280, -575 }, { 335, -545 } } do
		local p = onCircle(spec[1], R - 2, spec[2])
		local stub = Build.Part({ Name = "LeakPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 2.4, 2.4), CFrame = facingCenter(p) * CFrame.Angles(0, math.pi / 2, 0), Color = C.GiantPipe, Material = Enum.Material.CorrodedMetal, Parent = dress })
		local puff = anchor("Leak", (facingCenter(p) * CFrame.new(0, 0, -2.2)).Position, dress)
		puff.CFrame = facingCenter(puff.Position) * CFrame.Angles(math.rad(-90), 0, 0)
		Fx.Steam(puff, 5, 3)
		stub.CastShadow = false
	end

	-- Rust streaks running down the walls, oil stains on the floor.
	for k = 0, 15 do
		local deg = k * 22.5 + rng:NextNumber(-6, 6)
		local len = rng:NextNumber(14, 44)
		local y = rng:NextNumber(bottom + len / 2, top - len / 2)
		if math.abs(y - CATWALK_Y) < len / 2 + 2 and angleGap(math.rad(deg), secretA) < math.rad(10) then
			continue
		end
		local p = onCircle(deg, R - 0.15, y)
		local streak = Build.Part({ Name = "RustStreak", Size = Vector3.new(rng:NextNumber(1.5, 4), len, 0.2), CFrame = facingCenter(p), Color = C.RustStreak, Material = Enum.Material.SmoothPlastic, Transparency = 0.35, CanCollide = false, CastShadow = false, Parent = dress })
		streak.CanQuery = false
		streak:SetAttribute("NoDress", true)
	end
	for _ = 1, 12 do
		local p = onCircle(rng:NextNumber(0, 360), rng:NextNumber(SHAFT_R + 6, R - 6), bottom + 0.06)
		local size = rng:NextNumber(6, 16)
		local stain = Build.Part({ Name = "OilStain", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, size, size * rng:NextNumber(0.6, 1)), CFrame = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 3), math.pi / 2), Color = C.OilStain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.15, Transparency = 0.25, CanCollide = false, CastShadow = false, Parent = dress })
		stain.CanQuery = false
		stain:SetAttribute("NoDress", true)
	end

	-- Junk on the floor: barrels, tyres, cages with crates.
	local junk = folder("Junk", dress)
	local barrelColors = { C.BarrelRust, C.BarrelYellow, C.BarrelBlue, C.PipeRed }
	for g = 0, 4 do
		local deg = g * 72 + 50
		for b = 1, rng:NextInteger(2, 4) do
			local p = onCircle(deg + rng:NextNumber(-7, 7), rng:NextNumber(R - 16, R - 9), bottom)
			if not clear(p, 8) then
				continue
			end
			local color = barrelColors[rng:NextInteger(1, #barrelColors)]
			local tipped = rng:NextNumber() < 0.25
			local cf = if tipped then CFrame.new(p + Vector3.new(0, 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0) else CFrame.new(p + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			Build.Part({ Name = "Barrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 4, 4), CFrame = cf, Color = color, Material = Enum.Material.CorrodedMetal, Parent = junk })
			for _, off in { -1.8, 1.8 } do
				Build.Part({ Name = "Hoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 4.3, 4.3), CFrame = cf * CFrame.new(off, 0, 0), Color = color:Lerp(Color3.new(0, 0, 0), 0.4), Material = Enum.Material.Metal, CanCollide = false, Parent = junk })
			end
		end
	end
	for _, deg in { 120, 265, 345 } do
		local p = onCircle(deg, R - 12, bottom)
		if not clear(p, 8) then
			continue
		end
		for t = 0, rng:NextInteger(1, 3) do
			local cf = CFrame.new(p + Vector3.new(rng:NextNumber(-0.5, 0.5), 0.9 + t * 1.8, rng:NextNumber(-0.5, 0.5))) * CFrame.Angles(0, 0, math.pi / 2)
			Build.Part({ Name = "Tyre", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 6, 6), CFrame = cf, Color = C.Tyre, Material = Enum.Material.Rubber, Parent = junk })
			Build.Part({ Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.9, 3, 3), CFrame = cf, Color = C.SteelRib, Material = Enum.Material.Metal, CanCollide = false, Parent = junk })
		end
	end
	for _, deg in { 195, 75 } do
		local p = onCircle(deg, R - 15, bottom)
		if not clear(p, 9) then
			continue
		end
		local cf = facingCenter(p + Vector3.new(0, 4, 0))
		Build.Part({ Name = "Crate", Size = Vector3.new(6, 6, 6), CFrame = cf * CFrame.new(0, -1, 0) * CFrame.Angles(0, 0.3, 0), Color = C.PlankDark, Material = Enum.Material.WoodPlanks, Parent = junk })
		-- The cage: bars on four sides and a lid.
		for i = -3, 3 do
			for _, face in { -1, 1 } do
				Build.Part({ Name = "Bar", Size = Vector3.new(0.3, 8, 0.3), CFrame = cf * CFrame.new(i * 1.4, 0, face * 4.4), Color = C.ChainIron, Material = Enum.Material.CorrodedMetal, CastShadow = false, Parent = junk })
				Build.Part({ Name = "Bar", Size = Vector3.new(0.3, 8, 0.3), CFrame = cf * CFrame.new(face * 4.4, 0, i * 1.4), Color = C.ChainIron, Material = Enum.Material.CorrodedMetal, CastShadow = false, Parent = junk })
			end
		end
		Build.Part({ Name = "Lid", Size = Vector3.new(9.2, 0.5, 9.2), CFrame = cf * CFrame.new(0, 4.2, 0), Color = C.ChainIron, Material = Enum.Material.DiamondPlate, Parent = junk })
		ironChain(junk, Vector3.new(cf.Position.X, top, cf.Position.Z), top - (cf.Position.Y + 4.4), false)
	end

	-- Danger signs.
	for _, spec in { { 90, "HIGH PRESSURE" }, { 270, "KEEP OFF PIPES" } } do
		local p = onCircle(spec[1] :: number, R - 1.2, CATWALK_Y + 6)
		Build.Sign("\u{26A0} " .. (spec[2] :: string), facingCenter(p), Vector2.new(18, 4), C.Hazard, C.SignBack, dress)
	end
end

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
		Build.Lamp(facingCenter(p) * CFrame.Angles(math.rad(-20), 0, 0), C.SodiumLight, C.Rail, 48, lamps)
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
		local p = onCircle(180, R - 2.8, top - 14)
		Build.Sign("DEEP DRAINAGE \u{2022} LEVEL 5", facingCenter(p), Vector2.new(32, 6), C.PipeRed, C.SignText, model)
		local q = onCircle(337.5, R - 1.8, CATWALK_Y + 8) -- between two uprights, clear of the giant pipes
		Build.Sign("DANGER: STEAM", facingCenter(q), Vector2.new(16, 4), C.Hazard, C.SignBack, model)
	end

	dressDeep(model, R, top, bottom)
	-- Asset-pack iron plates on the catwalks and floors only (the dark
	-- pipes stay plain, see below).
	Dress.ApplyArea(model, "Deep")
	-- Plain rusty materials read better here than the generated textures,
	-- which turned the dark pipes black.
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("NoDress", true)
		end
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

	-- The real throne: a detailed 3D model (a private asset on the
	-- creator's account). When it loads it replaces the simple part-built
	-- toilet above; if it can't load (offline, other owner) the part
	-- throne stays.
	local id = Config.ThroneModelId
	if id and id ~= 0 then
		task.spawn(function()
			local ok, container = pcall(function()
				return game:GetService("InsertService"):LoadAsset(id)
			end)
			if not ok or not container then
				warn("[DeepBuilder] Throne model did not load:", container)
				return
			end
			local mesh = container:FindFirstChildWhichIsA("Model") or container
			local throne = Instance.new("Model")
			throne.Name = "ThroneModel"
			for _, child in mesh:GetChildren() do
				child.Parent = throne
			end
			container:Destroy()
			for _, d in throne:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = true
					d:SetAttribute("NoDress", true)
				elseif d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			local _, size = throne:GetBoundingBox()
			if size.Y < 0.01 then
				throne:Destroy()
				return
			end
			throne:ScaleTo(Config.ThroneModelHeight / size.Y * throne:GetScale())
			local boxCf, boxSize = throne:GetBoundingBox()
			-- Stand it on the top step, centred, facing down the hall.
			local target = base * CFrame.new(0, y + boxSize.Y / 2, 1) * CFrame.Angles(0, math.rad(Config.ThroneModelYaw), 0)
			throne:PivotTo(target * boxCf:ToObjectSpace(throne:GetPivot()) * CFrame.Angles(0, 0, 0))
			-- Line the box up again (PivotTo moves the pivot, not the box centre).
			local nowCf = throne:GetBoundingBox()
			throne:PivotTo(throne:GetPivot() + (target.Position - nowCf.Position))
			for _, name in { "Foot", "Bowl", "Seat", "Tank", "TankLid", "Lid", "Handle", "Jewel" } do
				for _, p in model:GetChildren() do
					if p.Name == name then
						p:Destroy()
					end
				end
			end
			throne.Parent = model
		end)
	end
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

---------------------------------------------------------------------------
-- The Bottom art pass: a golden vault. A glowing rose window, gold pipes
-- and trim, lion-head spouts pouring golden water, chandeliers, a gold
-- balcony and rune inlays in the floor.
---------------------------------------------------------------------------

local ROSE_DEG = 270
local SPOUT_DEGS = { 30, 150 }

local function goldPart(props: { [string]: any }): Part
	props.Material = props.Material or Enum.Material.Foil
	props.Reflectance = props.Reflectance or 0.18
	props.Color = props.Color or C.VaultGold
	local p = Build.Part(props :: any)
	p:SetAttribute("NoDress", true)
	return p
end

local function chandelier(parent: Instance, top: Vector3, hangY: number)
	local model = folder("Chandelier", parent)
	beam("Rod", top, Vector3.new(top.X, hangY + 4, top.Z), 0.6, C.VaultGoldDark, Enum.Material.Foil, model, true)
	local ringR = 7
	for k = 0, 11 do
		local a0 = k / 12 * math.pi * 2
		local a1 = (k + 1) / 12 * math.pi * 2
		local p0 = Vector3.new(top.X + math.cos(a0) * ringR, hangY, top.Z + math.sin(a0) * ringR)
		local p1 = Vector3.new(top.X + math.cos(a1) * ringR, hangY, top.Z + math.sin(a1) * ringR)
		beam("Ring", p0, p1, 0.8, C.VaultGold, Enum.Material.Foil, model, true):SetAttribute("NoDress", true)
		beam("Arm", Vector3.new(top.X, hangY + 4, top.Z), p0, 0.35, C.VaultGoldDark, Enum.Material.Foil, model, true):SetAttribute("NoDress", true)
		if k % 2 == 0 then
			local candle = Build.Part({ Name = "Candle", Size = Vector3.new(0.7, 1.8, 0.7), CFrame = CFrame.new(p0 + Vector3.new(0, 1.3, 0)), Color = Color3.fromRGB(250, 244, 230), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, Parent = model })
			candle:SetAttribute("NoDress", true)
			local flame = Build.Part({ Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.9, 0.6), CFrame = CFrame.new(p0 + Vector3.new(0, 2.6, 0)), Color = C.Candle, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = model })
			flame:SetAttribute("NoDress", true)
		end
	end
	local hub = goldPart({ Name = "Hub", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(top.X, hangY + 1, top.Z), CanCollide = false, CastShadow = false, Parent = model })
	pointLight(hub, C.Candle, 40, 1.3)
end

local function dressBottom(model: Model, R: number, top: number, bottom: number)
	local vaultA = math.rad(VAULT_DEG)
	local dress = folder("GoldVault", model)

	-- Gold trim round the top and bottom of the wall.
	for _, y in { bottom + 1.5, top - 2 } do
		local t = Build.Tube("GoldTrim", CFrame.new(CX, y, CZ), R - 1.2, 3, 1.2, 60, C.VaultGold, dress, {
			Material = Enum.Material.Foil,
			Reflectance = 0.18,
			CastShadow = false,
			Skip = function(a: number): boolean
				return y < bottom + VAULT_H and angleGap(a, vaultA) < math.rad(12)
			end,
		})
		for _, d in t:GetDescendants() do
			if d:IsA("BasePart") then
				d:SetAttribute("NoDress", true)
			end
		end
	end

	-- The rose window, glowing warm, with gold tracery.
	do
		local rose = folder("RoseWindow", dress)
		local a = math.rad(ROSE_DEG)
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-outward.Z, 0, outward.X)
		local ringR = 19
		-- The wall is flat panels, so 20 studs to either side of the
		-- window's middle it bulges about 1.8 studs inwards; stand the
		-- window that far off the wall or its sides sink into the stone.
		local centre = Vector3.new(CX, bottom + 40, CZ) + outward * (R - 3.6)
		local glass = Build.Part({ Name = "Glass", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, ringR * 2, ringR * 2), CFrame = CFrame.lookAt(centre + outward * 0.8, centre + outward * 2) * CFrame.Angles(0, math.pi / 2, 0), Color = C.RoseGlass, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = rose })
		glass:SetAttribute("NoDress", true)
		local inner = Build.Part({ Name = "GlassInner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, ringR * 0.8, ringR * 0.8), CFrame = CFrame.lookAt(centre + outward * 0.6, centre + outward * 2) * CFrame.Angles(0, math.pi / 2, 0), Color = C.RoseGlassAlt, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = rose })
		inner:SetAttribute("NoDress", true)
		local function onRose(t: number, r: number): Vector3
			return centre + side * math.cos(t) * r + Vector3.yAxis * math.sin(t) * r
		end
		-- Outer frame and inner ring.
		for _, spec in { { ringR + 1.2, 2.4, 28 }, { ringR * 0.42, 1.2, 16 } } do
			local r, thick, n = spec[1], spec[2], spec[3]
			for k = 0, n - 1 do
				local p0 = onRose(k / n * math.pi * 2, r)
				local p1 = onRose((k + 1) / n * math.pi * 2, r)
				goldPart({ Name = "Frame", Size = Vector3.new(thick, thick, (p1 - p0).Magnitude + thick * 0.5), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), CanCollide = false, CastShadow = false, Parent = rose })
			end
		end
		-- Spokes and petal rosettes.
		for k = 0, 11 do
			local t = k / 12 * math.pi * 2
			local p0 = onRose(t, ringR * 0.42)
			local p1 = onRose(t, ringR)
			goldPart({ Name = "Spoke", Size = Vector3.new(0.9, 0.9, (p1 - p0).Magnitude), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), CanCollide = false, CastShadow = false, Parent = rose })
			local petal = onRose(t + math.pi / 12, ringR * 0.72)
			goldPart({ Name = "Petal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 4.2, 4.2), CFrame = CFrame.lookAt(petal - outward * 0.2, petal + outward) * CFrame.Angles(0, math.pi / 2, 0), Color = C.VaultGoldDark, CanCollide = false, CastShadow = false, Parent = rose })
		end
		goldPart({ Name = "Boss", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(centre - outward * 0.6), CanCollide = false, CastShadow = false, Parent = rose })
		local glow = anchor("RoseGlow", centre - outward * 10, rose)
		pointLight(glow, C.RoseGlass, 70, 1.6)
		Fx.LightShaft(rose, centre - outward * 1, Vector3.new(CX, bottom + 4, CZ) + outward * 20, ringR * 1.4, ringR * 2.4, C.RoseGlass, 0.35)
		-- A gold balcony under it.
		local balcony = Vector3.new(CX, bottom + 20, CZ) + outward * (R - 5)
		Build.Part({ Name = "Balcony", Size = Vector3.new(ringR * 2 + 6, 2, 8), CFrame = CFrame.lookAt(balcony, balcony + outward), Color = C.AncientDark, Material = STONE, Parent = rose })
		local edge0 = balcony - outward * 3.6 - side * (ringR + 3) + Vector3.new(0, 1, 0)
		local edge1 = balcony - outward * 3.6 + side * (ringR + 3) + Vector3.new(0, 1, 0)
		Build.Railing(edge0, edge1, 4, C.VaultGold, rose, { Spacing = 2.2, Thickness = 0.5, Material = Enum.Material.Foil, Solid = false })
		for _, d in rose:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Foil then
				d:SetAttribute("NoDress", true)
				d.Reflectance = 0.18
			end
		end
	end

	-- Gold pipes up the walls, with flanges.
	for _, deg in { 0, 60, 120, 180, 225, 315 } do
		local p = onCircle(deg, R - 2.5, (top + bottom) / 2)
		goldPart({ Name = "GoldPipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(top - bottom, 5, 5), CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), Color = C.VaultGoldDark, CastShadow = false, Parent = dress })
		for y = bottom + 8, top - 6, 14 do
			goldPart({ Name = "Flange", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 6.4, 6.4), CFrame = CFrame.new(p.X, y, p.Z) * CFrame.Angles(0, 0, math.pi / 2), CastShadow = false, Parent = dress })
		end
	end

	-- Lion-head spouts pouring golden water.
	for _, deg in SPOUT_DEGS do
		local a = math.rad(deg)
		local outward = Vector3.new(math.cos(a), 0, math.sin(a))
		local y = bottom + 26
		local head = Vector3.new(CX, y, CZ) + outward * (R - 3)
		local face = CFrame.lookAt(head, head - outward)
		local spout = folder("LionSpout", dress)
		goldPart({ Name = "Mane", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 11, 11), CFrame = face * CFrame.Angles(0, math.pi / 2, 0), Color = C.VaultGoldDark, Parent = spout })
		goldPart({ Name = "Face", Size = Vector3.new(6, 6.5, 3), CFrame = face * CFrame.new(0, 0, -1.6), Parent = spout })
		goldPart({ Name = "Snout", Size = Vector3.new(3.2, 2.6, 2.4), CFrame = face * CFrame.new(0, -1.2, -3.6), Parent = spout })
		for _, sx in { -1.5, 1.5 } do
			local eye = Build.Part({ Name = "Eye", Size = Vector3.new(1, 0.6, 0.3), CFrame = face * CFrame.new(sx, 1.4, -3.2), Color = C.Rune, Material = Enum.Material.Neon, CanCollide = false, Parent = spout })
			eye:SetAttribute("NoDress", true)
		end
		for _, sx in { -3.6, 3.6 } do
			goldPart({ Name = "Ear", Size = Vector3.new(2, 2, 1.2), CFrame = face * CFrame.new(sx, 3.2, -1) * CFrame.Angles(0, 0, math.rad(45)), Parent = spout })
		end
		-- The golden stream.
		local mouth = (face * CFrame.new(0, -2.8, -4.8)).Position
		local fall = mouth.Y - bottom
		local mid = mouth - Vector3.new(0, fall / 2, 0) - outward * 1.5
		local stream = Build.Part({ Name = "Pour", Size = Vector3.new(2.4, fall, 1.4), CFrame = CFrame.lookAt(mid, mid + outward), Color = C.GoldPour, Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, CastShadow = false, Parent = spout })
		stream.CanQuery = false
		stream:SetAttribute("NoDress", true)
		local splash = anchor("PourSplash", Vector3.new(mid.X, bottom, mid.Z), spout)
		splash.Size = Vector3.new(4, 0.2, 4)
		splash:SetAttribute("FollowWater", true)
		splash:SetAttribute("FloorY", bottom)
		splash:SetAttribute("TopY", mouth.Y)
		Fx.Steam(splash, 4, 3)
		-- A basin under it.
		local basin = Vector3.new(mid.X, bottom + 1.5, mid.Z)
		Build.Part({ Name = "Basin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 10, 10), CFrame = CFrame.new(basin) * CFrame.Angles(0, 0, math.pi / 2), Color = C.AncientDark, Material = STONE, Parent = spout })
		local pool = Build.Part({ Name = "Pool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8.4, 8.4), CFrame = CFrame.new(basin + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.GoldPour, Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Parent = spout })
		pool:SetAttribute("NoDress", true)
		pointLight(pool, C.GoldPour, 18, 0.8)
	end

	-- Chandeliers hanging from the roof.
	for _, deg in { 30, 150, 270 } do
		chandelier(dress, onCircle(deg, 56, top), top - 18)
	end

	-- Rune inlays round the drain circle.
	for k = 0, 23 do
		local t = k / 24 * math.pi * 2
		local p = Vector3.new(CX + math.cos(t) * 50, bottom + 0.08, CZ + math.sin(t) * 50)
		local rune = Build.Part({ Name = "FloorRune", Size = Vector3.new(if k % 3 == 0 then 3 else 1.4, 0.15, if k % 3 == 0 then 1.4 else 3), CFrame = CFrame.new(p) * CFrame.Angles(0, -t, 0), Color = C.Rune, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = dress })
		rune:SetAttribute("NoDress", true)
		rune.CanQuery = false
	end
	local inlay = Build.Tube("GoldInlay", CFrame.new(CX, bottom + 0.06, CZ), 56, 0.12, 1.2, 60, C.VaultGold, dress, { Material = Enum.Material.Foil, CanCollide = false, CastShadow = false })
	for _, d in inlay:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("NoDress", true)
			d.CanQuery = false
		end
	end

	-- Gold sparkle drifting in the air.
	local motes = anchor("GoldMotes", Vector3.new(CX, (top + bottom) / 2, CZ), dress)
	motes.Size = Vector3.new(R * 1.6, top - bottom - 10, R * 1.6)
	Fx.Dust(motes, C.Rune, 30)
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
		-- A king's hoard: heaps of gold coins and gems spilling around the
		-- steps, and two tall golden pillars with glowing crowns.
		do
			local rng = Random.new(77)
			for _, sgn in { -1, 1 } do
				for heap = 0, 2 do
					local hc = throneBase * CFrame.new(sgn * (22 + heap * 2), 0, -6 + heap * 7)
					local hr = 6 - heap
					for n = 1, 34 do
						local a = rng:NextNumber(0, math.pi * 2)
						local d = hr * math.sqrt(rng:NextNumber())
						local h = (1 - d / hr) * (hr * 0.7) + 0.2
						local gem = n % 9 == 0
						local p = Build.Part({
							Name = if gem then "HoardGem" else "HoardCoin",
							Shape = if gem then Enum.PartType.Block else Enum.PartType.Cylinder,
							Size = if gem then Vector3.one * 0.9 else Vector3.new(0.3, 1.6, 1.6),
							CFrame = hc * CFrame.new(math.cos(a) * d, h, math.sin(a) * d) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6.28), math.pi / 2 + rng:NextNumber(-0.5, 0.5)),
							Color = if gem then Color3.fromHSV(rng:NextNumber(), 0.7, 1) else C.Throne,
							Material = if gem then Enum.Material.Glass else Enum.Material.Foil,
							Reflectance = 0.2,
							CanCollide = false,
							CastShadow = not gem,
							Parent = hall,
						})
						p:SetAttribute("NoDress", true)
					end
					-- The heap's body under the loose coins.
					local mound = Build.Part({ Name = "HoardMound", Shape = Enum.PartType.Ball, Size = Vector3.new(hr * 2, hr * 1.4, hr * 2), CFrame = hc * CFrame.new(0, -hr * 0.15, 0), Color = C.Throne, Material = Enum.Material.Foil, Reflectance = 0.15, Parent = hall })
					mound:SetAttribute("NoDress", true)
				end
				local base = throneBase * CFrame.new(sgn * 24, 0, 17)
				local pillar = Build.Part({ Name = "KingPillar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(VAULT_H - 4, 3.4, 3.4), CFrame = base * CFrame.new(0, (VAULT_H - 4) / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Throne, Material = Enum.Material.Foil, Reflectance = 0.2, Parent = hall })
				pillar:SetAttribute("NoDress", true)
				local orb = Build.Part({ Name = "KingOrb", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = base * CFrame.new(0, 22, -2.4), Color = Color3.fromRGB(255, 80, 160), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = hall })
				orb:SetAttribute("NoDress", true)
				pointLight(orb, Color3.fromRGB(255, 120, 190), 22, 1.4)
			end
			-- A spotlight from the roof onto the throne, casting real shadows.
			local lamp = anchor("ThroneSpot", (throneBase * CFrame.new(0, VAULT_H - 2, -22)).Position, hall)
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Front
			spot.Angle = 55
			spot.Range = 60
			spot.Brightness = 3
			spot.Color = Color3.fromRGB(255, 230, 170)
			spot.Shadows = true
			spot.Parent = lamp
			lamp.CFrame = CFrame.lookAt(lamp.Position, (throneBase * CFrame.new(0, 14, 0)).Position)
		end
		-- The Royal Plunger floats in front of the throne, in reach from
		-- the first step.
		royalPlunger(hall, (throneBase * CFrame.new(0, 13, -17)).Position)
		Fx.LightShaft(hall, (throneBase * CFrame.new(0, VAULT_H, 0)).Position, (throneBase * CFrame.new(0, 8, 0)).Position, 14, 26, C.Throne, 0.8)
	end

	-- Treasure resting spots that TreasureService uses come from Config;
	-- the crown sits on the broken pillar found above.
	model:SetAttribute("CrownPillarTop", crownPillarTop)
	model:SetAttribute("CrownPillar", crownPillarPos)

	do
		-- Between the roof (above) and the rose window arch (below).
		local p = onCircle(270, R - 2.6, top - 10)
		Build.Sign("THE BOTTOM \u{2022} LEVEL 6", facingCenter(p), Vector2.new(30, 6), C.AncientDark, C.Rune, model)
	end

	dressBottom(model, R, top, bottom)
	-- Asset-pack textures: dressed sandstone blocks and hammered gold.
	Dress.ApplyArea(model, "Bottom")
	Dress.ApplyNamed(model, "Bottom")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d:SetAttribute("NoDress", true)
		end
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
