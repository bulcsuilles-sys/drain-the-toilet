--!strict
-- Draws the water on this player's screen and keeps it moving:
--   * the surface follows the lobby's water level smoothly, down through
--     the bowl, the drain pipe, the Pipe Junction and the Sewer
--   * in round areas foam spiral arms swirl around a dark vortex; in the
--     sewer tunnel foam streaks flow downstream instead
--   * a ring of foam hugs the porcelain at the waterline
--   * a giant rubber duck bobs along with the current
--   * an invisible floor under the surface lets players wade waist-deep
--
-- The server owns the real progress (ReplicatedStorage.LobbyState). Water is
-- drawn locally so it can move every frame without network jitter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local WaterController = {}

local W = Config.World
local WaterCfg = Config.Water
local C = Style.Colors
local CENTER = W.BowlCenter
-- Middle of the area the water is in now (the bowl, or the deep areas
-- stacked under the Sewer's drain).
local center = Vector3.new(CENTER.X, 0, CENTER.Z)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local ARMS = 4
local ARM_SEGMENTS = 16
local FOAM_SEGMENTS = 54

local folder: Folder
local surface: Part
local deep: Part
local floorPart: Part
local vortexOuter: Part
local vortexInner: Part
local armParts: { Part } = {}
local foamParts: { Part } = {}
local duckParts: { Part } = {}
local duckRest: CFrame? = nil -- where the duck sits once the water is gone
local DUCK_REST_HEIGHT = 8 -- body centre above the floor when it sits on it
local duckOffsets: { CFrame } = {}

-- Junk floating in the murky underground water: barrels, tyres, a pallet.
type Floater = { Parts: { Part }, Offsets: { CFrame }, Base: { number }, Slot: number, Spin: number }
local floaters: { Floater } = {}

local currentY = Config.Stages[1].TopY
local rotation = 0
local swirlBoost = 0
local sizedY = math.huge
local clock = 0

local function newPart(name: string, shape: Enum.PartType, color: Color3, transparency: number, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.one
	part.Parent = folder
	return part
end

-- A classic toy rubber duck made of smooth ellipsoids (block parts with a
-- sphere mesh stretch into any egg shape), so it reads as one rounded toy.
local function buildDuck()
	local S = 2.4 -- duck scale; a default character is about 5 studs tall
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, reflectance: number?)
		local part = newPart(name, Enum.PartType.Block, color, 0)
		part.Size = size * S
		part.CastShadow = true
		part.Reflectance = reflectance or 0.06
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		table.insert(duckParts, part)
		table.insert(duckOffsets, CFrame.new(offset.Position * S) * offset.Rotation)
	end
	-- The duck faces -Z.
	add("Body", Vector3.new(10, 7, 13), CFrame.new(0, 0, 0), C.Duck)
	add("Chest", Vector3.new(8.6, 6.6, 7.4), CFrame.new(0, 0.9, -3.6), C.Duck)
	add("Tail", Vector3.new(4.6, 3, 6.4), CFrame.new(0, 2.2, 5.4) * CFrame.Angles(math.rad(-38), 0, 0), C.Duck)
	add("WingL", Vector3.new(1.8, 3.8, 6.4), CFrame.new(-4.6, 1, 0.8) * CFrame.Angles(math.rad(-14), 0, math.rad(-6)), C.DuckShade)
	add("WingR", Vector3.new(1.8, 3.8, 6.4), CFrame.new(4.6, 1, 0.8) * CFrame.Angles(math.rad(-14), 0, math.rad(6)), C.DuckShade)
	add("Head", Vector3.new(7.2, 7, 7), CFrame.new(0, 6.6, -3.4), C.Duck)
	add("Tuft", Vector3.new(1.2, 2.4, 2.6), CFrame.new(0, 10.2, -3) * CFrame.Angles(math.rad(-20), 0, 0), C.Duck)
	add("BeakTop", Vector3.new(4.8, 1.6, 3.8), CFrame.new(0, 5.9, -7.3), C.DuckBeak, 0.1)
	add("BeakBottom", Vector3.new(4, 1.1, 3), CFrame.new(0, 5.1, -6.9), C.DuckBeak:Lerp(C.Eye, 0.12))
	add("CheekL", Vector3.new(1.8, 1.2, 0.8), CFrame.new(-2.7, 5.6, -5.8) * CFrame.Angles(0, math.rad(-35), 0), C.DuckCheek)
	add("CheekR", Vector3.new(1.8, 1.2, 0.8), CFrame.new(2.7, 5.6, -5.8) * CFrame.Angles(0, math.rad(35), 0), C.DuckCheek)
	add("EyeL", Vector3.new(1.2, 1.7, 0.9), CFrame.new(-1.6, 7.5, -6.3) * CFrame.Angles(0, math.rad(-18), 0), C.Eye, 0.2)
	add("EyeR", Vector3.new(1.2, 1.7, 0.9), CFrame.new(1.6, 7.5, -6.3) * CFrame.Angles(0, math.rad(18), 0), C.Eye, 0.2)
	add("ShineL", Vector3.new(0.5, 0.5, 0.4), CFrame.new(-1.4, 7.95, -6.75), C.EyeShine)
	add("ShineR", Vector3.new(0.5, 0.5, 0.4), CFrame.new(1.8, 7.95, -6.75), C.EyeShine)
end

local function buildFloaters()
	local function floater(parts: { { any } }): Floater
		local f: Floater = { Parts = {}, Offsets = {}, Base = {}, Slot = #floaters + 1, Spin = (math.random() - 0.5) * 0.4 }
		for _, spec in parts do
			local part = newPart("Junk", spec[1], spec[3], 0, spec[5])
			part.Size = spec[2]
			part.CastShadow = true
			table.insert(f.Parts, part)
			table.insert(f.Offsets, spec[4])
			table.insert(f.Base, 0)
		end
		table.insert(floaters, f)
		return f
	end
	local CYL = Enum.PartType.Cylinder
	local BLOCK = Enum.PartType.Block
	local metal = Enum.Material.Metal
	for _, color in { C.BarrelRust, C.BarrelBlue, C.BarrelRust } do
		floater({
			{ CYL, Vector3.new(6.4, 5, 5), color, CFrame.new(0, 0.6, 0), metal },
			{ CYL, Vector3.new(0.8, 5.2, 5.2), C.BarrelBand, CFrame.new(-1.6, 0.6, 0), metal },
			{ CYL, Vector3.new(0.8, 5.2, 5.2), C.BarrelBand, CFrame.new(1.6, 0.6, 0), metal },
		})
	end
	for _ = 1, 2 do
		local ring = {}
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			table.insert(ring, { CYL, Vector3.new(1.8, 2.2, 2.2), C.Tyre, CFrame.new(math.cos(a) * 3, 0.3, math.sin(a) * 3) * CFrame.Angles(0, -a, 0), Enum.Material.SmoothPlastic })
		end
		floater(ring)
	end
	local wood = Color3.fromRGB(168, 140, 104)
	floater({
		{ BLOCK, Vector3.new(10, 0.6, 2.4), wood, CFrame.new(0, 0.9, -3.4), Enum.Material.WoodPlanks },
		{ BLOCK, Vector3.new(10, 0.6, 2.4), wood, CFrame.new(0, 0.9, 0), Enum.Material.WoodPlanks },
		{ BLOCK, Vector3.new(10, 0.6, 2.4), wood, CFrame.new(0, 0.9, 3.4), Enum.Material.WoodPlanks },
		{ BLOCK, Vector3.new(1, 1, 9.6), wood:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(-4, 0.2, 0), Enum.Material.WoodPlanks },
		{ BLOCK, Vector3.new(1, 1, 9.6), wood:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(4, 0.2, 0), Enum.Material.WoodPlanks },
	})
	floater({ { BLOCK, Vector3.new(4.4, 4, 4.4), C.Cardboard, CFrame.new(0, 0.8, 0) * CFrame.Angles(0.2, 0.4, 0.1), Enum.Material.SmoothPlastic } })
end

local function build()
	local old = workspace:FindFirstChild("LocalWater")
	if old then
		old:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "LocalWater"
	folder.Parent = workspace

	-- Clear water: a lightly tinted, mostly see-through surface so you can
	-- see the floor, treasures and your own legs underneath. (The old
	-- opaque deep layer is kept but hidden, in case a style wants it.)
	surface = newPart("Surface", Enum.PartType.Cylinder, C.Water, 0.68)
	surface.Reflectance = 0.12
	deep = newPart("Deep", Enum.PartType.Cylinder, C.WaterDeep, 1)
	vortexOuter = newPart("VortexOuter", Enum.PartType.Cylinder, C.WaterDeep, 0.15)
	vortexInner = newPart("VortexInner", Enum.PartType.Cylinder, C.WaterVortex, 0.05)

	floorPart = newPart("WadeFloor", Enum.PartType.Cylinder, C.Water, 1)
	floorPart.CanCollide = true

	for _ = 1, ARMS * ARM_SEGMENTS do
		table.insert(armParts, newPart("Swirl", Enum.PartType.Block, C.Foam, 0.4))
	end
	for i = 1, ARMS * ARM_SEGMENTS do
		local t = ((i - 1) % ARM_SEGMENTS) / ARM_SEGMENTS
		armParts[i].Transparency = 0.1 + 0.55 * t
	end
	for _ = 1, FOAM_SEGMENTS do
		table.insert(foamParts, newPart("EdgeFoam", Enum.PartType.Block, C.Foam, 0.15))
	end
	buildDuck()
	buildFloaters()
end

local function disk(part: Part, y: number, radius: number, thickness: number)
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(thickness, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center.X, y, center.Z) * UPRIGHT
end

-- A long flat slab filling the sewer tunnel at height y.
local function slab(part: Part, y: number, halfZ: number, thickness: number, inset: number)
	local zone = DrainMath.Zones.Sewer
	part.Shape = Enum.PartType.Block
	part.Size = Vector3.new(zone.MaxX - zone.MinX - inset * 2, thickness, math.max(halfZ - inset, 0.5) * 2)
	part.CFrame = CFrame.new((zone.MinX + zone.MaxX) / 2, y, CENTER.Z)
end

local function spiralPoint(arm: number, t: number, radius: number, y: number): Vector3
	-- Arms start just outside the vortex so they never overlap its disks
	-- (overlapping see-through parts flickered in the middle of the water).
	local r = radius * (0.19 + 0.73 * t)
	local theta = (arm / ARMS) * math.pi * 2 - t * 2.8 + rotation
	return Vector3.new(center.X + math.cos(theta) * r, y, center.Z + math.sin(theta) * r)
end

local bulkParts: { BasePart } = {}
local bulkCFrames: { CFrame } = {}

-- Water colours for each area.
-- Surface, deep, vortex, foam.
local MURKY_FOAM = Color3.fromRGB(176, 166, 136)
local ZONE_COLORS: { [string]: { Color3 } } = {
	Bowl = { C.Water, C.WaterDeep, C.WaterVortex, C.Foam },
	DrainPipe = { C.Water, C.WaterDeep, C.WaterVortex, C.Foam },
	Junction = { C.PipeWater, C.PipeWaterDeep, C.PipeWaterDeep:Lerp(Color3.new(0, 0, 0), 0.4), C.Foam },
	Shaft = { C.PipeWater, C.PipeWaterDeep, C.PipeWaterDeep:Lerp(Color3.new(0, 0, 0), 0.4), C.Foam },
	Sewer = { C.SewerWater, C.SewerWaterDeep, C.SewerWaterDeep, MURKY_FOAM },
	Shaft2 = { C.CaveWater, C.CaveWaterDeep, C.CaveWaterDeep, C.CaveFoam },
	Caverns = { C.CaveWater, C.CaveWaterDeep, C.CaveWaterDeep:Lerp(Color3.new(0, 0, 0), 0.4), C.CaveFoam },
	Shaft3 = { C.DeepWater, C.DeepWaterDeep, C.DeepWaterDeep, MURKY_FOAM },
	Deep = { C.DeepWater, C.DeepWaterDeep, C.DeepWaterDeep:Lerp(Color3.new(0, 0, 0), 0.4), MURKY_FOAM },
	Shaft4 = { C.BottomWater, C.BottomWaterDeep, C.BottomWaterDeep, C.BottomFoam },
	Bottom = { C.BottomWater, C.BottomWaterDeep, C.BottomWaterDeep:Lerp(Color3.new(0, 0, 0), 0.4), C.BottomFoam },
}
-- Areas where junk floats around (not the clean bowl or the narrow pipes).
local JUNK_ZONES = { Junction = true, Sewer = true, Deep = true, Bottom = true }
local currentZone = ""

-- Parts the server marked FollowWater (like splashes under pouring pipes)
-- ride the water surface, but stay between their FloorY and TopY.
local followers: { BasePart } = {}
local function watchFollowers()
	local function check(d: Instance)
		if d:IsA("BasePart") and d:GetAttribute("FollowWater") then
			table.insert(followers, d)
		end
	end
	for _, d in workspace:GetDescendants() do
		check(d)
	end
	workspace.DescendantAdded:Connect(check)
end

local function applyZone(zone: DrainMath.Zone)
	currentZone = zone.Name
	center = zone.Center
	local junk = JUNK_ZONES[zone.Name] == true
	for _, f in floaters do
		for _, part in f.Parts do
			part.Transparency = if junk then 0 else 1
		end
	end
	local colors = ZONE_COLORS[zone.Name] or ZONE_COLORS.Bowl
	-- Lobby water styles from the shop.
	local waterStyle = Remotes.GetStateFolder():GetAttribute("WaterStyle")
	if waterStyle == "WaterNeon" then
		colors = { Color3.fromRGB(60, 255, 230), Color3.fromRGB(20, 140, 200), Color3.fromRGB(10, 60, 120), Color3.fromRGB(200, 255, 250) }
	end
	-- Glass with Future lighting bends and reflects what is around it, so
	-- the water reads as real water instead of a tinted plastic sheet.
	surface.Material = if waterStyle == "WaterNeon" then Enum.Material.Neon else Enum.Material.Glass
	surface.Transparency = if waterStyle == "WaterNeon" then 0.55 else 0.42
	surface.Reflectance = if waterStyle == "WaterNeon" then 0.12 else 0.22
	local glitter = surface:FindFirstChild("Glitter") :: ParticleEmitter?
	if waterStyle == "WaterGlitter" and not glitter then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Glitter"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 255), Color3.fromRGB(200, 230, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.8, 0)
		e.Lifetime = NumberRange.new(0.8, 1.6)
		e.Rate = 120
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(30, 30)
		e.EmissionDirection = Enum.NormalId.Right -- the cylinder's top
		e.Parent = surface
	elseif waterStyle ~= "WaterGlitter" and glitter then
		glitter:Destroy()
	end
	surface.Color = colors[1]
	deep.Color = colors[2]
	vortexOuter.Color = colors[2]
	vortexInner.Color = colors[3]
	for _, part in armParts do
		part.Color = colors[4]
	end
	for _, part in foamParts do
		part.Color = colors[4]
	end
	local round = zone.Kind ~= "Box"
	vortexOuter.Transparency = if round then 0.55 else 1
	vortexInner.Transparency = if round then 0 else 1 -- solid, so it never sorts against the see-through disk under it
	-- Flowing streaks in the tunnel are fainter than the swirl arms.
	for i, part in armParts do
		local t = ((i - 1) % ARM_SEGMENTS) / ARM_SEGMENTS
		part.Transparency = if round then 0.1 + 0.55 * t else 0.62 + 0.3 * t
	end
	sizedY = math.huge -- force a resize
end

local function placeRound(zone: DrainMath.Zone, y: number, resize: boolean)
	local isBowl = zone.Kind == "Bowl"
	local radius = DrainMath.RadiusAt(zone, y) + (if isBowl then 0.6 else 0.3) -- tuck the edge into the wall
	if resize then
		disk(surface, y, radius, 0.4)
		local deepY = y - WaterCfg.WadeDepth - 0.8
		disk(deep, deepY, DrainMath.RadiusAt(DrainMath.ZoneAt(deepY), deepY) + 0.4, 0.3)
		local floorY = y - WaterCfg.WadeDepth - 1
		disk(floorPart, floorY, math.max(DrainMath.RadiusAt(zone, floorY) - 0.6, 1), 2)
	end
	-- Clear gaps between the layers' top faces (surface top is y + 0.2), so
	-- they don't fight over which one is drawn on top.
	disk(vortexOuter, y + 0.28, radius * 0.17, 0.06)
	disk(vortexInner, y + 0.37, radius * 0.08, 0.06)

	-- Spiral foam arms.
	local foamY = y + 0.25
	local scale = math.clamp(radius / 70, 0.2, 1.3)
	for arm = 0, ARMS - 1 do
		for i = 0, ARM_SEGMENTS - 1 do
			local t0 = i / ARM_SEGMENTS
			local t1 = (i + 1) / ARM_SEGMENTS
			local p0 = spiralPoint(arm, t0, radius, foamY)
			local p1 = spiralPoint(arm, t1, radius, foamY)
			local part = armParts[arm * ARM_SEGMENTS + i + 1]
			if resize then
				part.Size = Vector3.new((0.8 + 3.4 * t0) * scale, 0.12, (p1 - p0).Magnitude * 1.15)
			end
			table.insert(bulkParts, part)
			table.insert(bulkCFrames, CFrame.lookAt((p0 + p1) / 2, p1))
		end
	end

	-- Bubbly foam ring at the waterline.
	for k = 0, FOAM_SEGMENTS - 1 do
		local a = (k / FOAM_SEGMENTS) * math.pi * 2 + rotation * 0.35
		local r = radius - 1.3
		local pos = Vector3.new(center.X + math.cos(a) * r, y + 0.22 + math.sin(clock * 2 + k) * 0.05, center.Z + math.sin(a) * r)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local part = foamParts[k + 1]
		if resize then
			part.Size = Vector3.new(2.6 * math.clamp(radius / 40, 0.5, 1), 0.14, math.max(2 * math.pi * r / FOAM_SEGMENTS * 0.72, 0.3))
		end
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, CFrame.lookAt(pos, pos + tangent))
	end

	-- The rubber duck rides the current.
	local duckAngle = rotation * 0.7 + 1.3
	local duckR = radius * 0.5
	local duckPos = Vector3.new(center.X + math.cos(duckAngle) * duckR, y + 1.6 + math.sin(clock * 1.7) * 0.35, center.Z + math.sin(duckAngle) * duckR)
	local heading = Vector3.new(-math.sin(duckAngle), 0, math.cos(duckAngle))
	-- Junk drifts round more slowly than the duck, at different distances.
	for i, f in floaters do
		local a = (i / #floaters) * math.pi * 2 + rotation * 0.45
		local r = radius * (0.35 + 0.45 * ((i * 0.618) % 1))
		local pos = Vector3.new(center.X + math.cos(a) * r, y + math.sin(clock * 1.4 + i) * 0.25, center.Z + math.sin(a) * r)
		local cf = CFrame.new(pos) * CFrame.Angles(math.sin(clock * 0.9 + i) * 0.06, clock * f.Spin + i, math.sin(clock * 1.1 + i) * 0.06)
		for k, part in f.Parts do
			table.insert(bulkParts, part)
			table.insert(bulkCFrames, cf * f.Offsets[k])
		end
	end
	return CFrame.lookAt(duckPos, duckPos + heading)
end

-- In the sewer the water flows along the tunnel instead of swirling.
local FLOW_SPEED = 9 -- studs per second
local function placeTunnel(zone: DrainMath.Zone, y: number, resize: boolean)
	local halfZ = DrainMath.SewerHalfWidthAtY(y)
	local length = zone.MaxX - zone.MinX
	if resize then
		slab(surface, y, halfZ + 0.3, 0.4, 0)
		local deepY = y - WaterCfg.WadeDepth - 0.8
		slab(deep, deepY, DrainMath.SewerHalfWidthAtY(deepY) + 0.3, 0.3, 0)
		local floorY = y - WaterCfg.WadeDepth - 1
		slab(floorPart, floorY, DrainMath.SewerHalfWidthAtY(floorY), 2, 0.6)
	end

	-- Foam streaks drifting downstream in lanes.
	local lanes = 8
	local count = #armParts
	for i = 1, count do
		local lane = (i - 1) % lanes
		local k = math.floor((i - 1) / lanes)
		-- A fixed "random" offset per streak so they don't line up in rows.
		local jitter = math.sin(i * 12.9898) * 43758.5453 % 1
		local u = ((k / (count / lanes)) + clock * FLOW_SPEED / length + jitter * 0.5) % 1
		local x = zone.MinX + 4 + u * (length - 8)
		local laneZ = ((lane + 0.5) / lanes * 2 - 1) + (jitter - 0.5) * 0.2
		local z = CENTER.Z + laneZ * (halfZ - 3) + math.sin(clock * 0.8 + i) * 0.8
		local part = armParts[i]
		if resize then
			part.Size = Vector3.new(0.5 + (i % 3) * 0.5, 0.12, 2 + (i % 5) * 1.3)
		end
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, CFrame.new(x, y + 0.25, z) * CFrame.Angles(0, math.pi / 2, 0))
	end

	-- Foam along both walls.
	local perSide = math.floor(FOAM_SEGMENTS / 2)
	for k = 0, FOAM_SEGMENTS - 1 do
		local side = if k < perSide then 1 else -1
		local j = k % perSide
		local u = ((j / perSide) + clock * FLOW_SPEED * 0.6 / length) % 1
		local x = zone.MinX + 2 + u * (length - 4)
		local part = foamParts[k + 1]
		if resize then
			part.Size = Vector3.new(1.8, 0.14, length / perSide * 0.7)
		end
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, CFrame.new(x, y + 0.22 + math.sin(clock * 2 + k) * 0.05, CENTER.Z + side * (halfZ - 1)) * CFrame.Angles(0, math.pi / 2, 0))
	end

	-- The duck drifts up and down the tunnel.
	local swing = (length / 2 - 30)
	local phase = clock * 0.035
	local duckX = (zone.MinX + zone.MaxX) / 2 + math.sin(phase) * swing
	local dir = if math.cos(phase) >= 0 then 1 else -1
	local duckPos = Vector3.new(duckX, y + 1.6 + math.sin(clock * 1.7) * 0.35, CENTER.Z + math.sin(clock * 0.21) * halfZ * 0.3)
	-- vortex parts are hidden in the tunnel; park them on the surface
	vortexOuter.CFrame = CFrame.new(duckPos)
	vortexInner.CFrame = CFrame.new(duckPos)
	-- Junk floats downstream and wraps round to the start.
	for i, f in floaters do
		local u = ((i / #floaters) + clock * FLOW_SPEED * 0.4 / length) % 1
		local x = zone.MinX + 8 + u * (length - 16)
		local z = CENTER.Z + (((i * 0.618) % 1) * 2 - 1) * (halfZ - 6)
		local cf = CFrame.new(x, y + math.sin(clock * 1.4 + i) * 0.25, z) * CFrame.Angles(math.sin(clock * 0.9 + i) * 0.06, clock * f.Spin + i, math.sin(clock * 1.1 + i) * 0.06)
		for k, part in f.Parts do
			table.insert(bulkParts, part)
			table.insert(bulkCFrames, cf * f.Offsets[k])
		end
	end
	return CFrame.lookAt(duckPos, duckPos + Vector3.new(dir, 0, 0))
end

local introY: number? = nil -- the intro drives the water while it plays

local function update(dt: number)
	clock += dt
	local state = Remotes.GetStateFolder()
	local targetY = introY or DrainMath.WaterYFromState(state)

	local rising = targetY > currentY
	local follow = if rising then WaterCfg.RefillFollowSpeed else WaterCfg.FollowSpeed
	currentY += (targetY - currentY) * (1 - math.exp(-follow * dt))
	if introY then
		currentY = introY
	end

	-- With the toilet fully drained there is no water left, so nothing
	-- swirls and the duck sits still on the floor like a real one would.
	local dry = state:GetAttribute("Phase") == "Drained" and introY == nil
	swirlBoost *= math.exp(-WaterCfg.SwirlDecay * dt)
	if not dry then
		rotation += (WaterCfg.SwirlBase + swirlBoost) * dt
	end

	local y = currentY
	local zone = DrainMath.ZoneAt(y)
	if zone.Name ~= currentZone then
		applyZone(zone)
	end
	local resize = math.abs(y - sizedY) > 0.05
	if resize then
		sizedY = y
	end

	table.clear(bulkParts)
	table.clear(bulkCFrames)

	local duckCF = if zone.Kind == "Box" then placeTunnel(zone, y, resize) else placeRound(zone, y, resize)
	if dry then
		-- Rest on the floor: keep where it stranded, no bobbing or tilting.
		if not duckRest then
			local p = duckCF.Position
			local restY = Config.Underground.Bottom.FloorY + DUCK_REST_HEIGHT
			duckRest = CFrame.new(p.X, restY, p.Z) * duckCF.Rotation
		end
		duckCF = duckRest :: CFrame
	else
		duckRest = nil
		duckCF *= CFrame.Angles(math.sin(clock * 1.3) * 0.05, 0, math.sin(clock * 1.7) * 0.07)
	end
	for i, part in duckParts do
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, duckCF * duckOffsets[i])
	end

	for i = #followers, 1, -1 do
		local part = followers[i]
		if not part.Parent then
			table.remove(followers, i)
			continue
		end
		local floorY = (part:GetAttribute("FloorY") :: number?) or -math.huge
		local topY = (part:GetAttribute("TopY") :: number?) or math.huge
		local p = part.Position
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, CFrame.new(p.X, math.clamp(y, floorY, math.max(topY, floorY)) + 0.2, p.Z))
	end

	workspace:BulkMoveTo(bulkParts, bulkCFrames, Enum.BulkMoveMode.FireCFrameChanged)

	-- If the water rose past us, lift our character back on top.
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not introY then
		local floorTop = y - WaterCfg.WadeDepth
		if root.Position.Y < floorTop - 0.5 and root.Position.Y > floorTop - 25 and DrainMath.IsOverWater(root.Position, floorTop, -2) then
			root.CFrame += Vector3.new(0, floorTop + 3.2 - root.Position.Y, 0)
		end
	end
end

-- Spin the swirl faster for a moment (plunges, milestones).
-- Ripples: rings of little foam flecks spreading out from the player
-- while they float (more often while swimming) and from every plunge.
local RIPPLE_BITS = 18
local ripplePool: { { Part } } = {}
local function ripple(at: Vector3, startR: number, endR: number, life: number)
	if not folder or not surface then
		return
	end
	local bits = table.remove(ripplePool)
	if not bits then
		local made = {}
		for _ = 1, RIPPLE_BITS do
			local p = newPart("Ripple", Enum.PartType.Block, C.Foam, 1)
			p.Size = Vector3.new(0.9, 0.08, 0.35)
			table.insert(made, p)
		end
		bits = made
	end
	local y = currentY + 0.24
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - start) / life
		if t >= 1 then
			conn:Disconnect()
			for _, p in bits do
				p.Transparency = 1
			end
			table.insert(ripplePool, bits)
			return
		end
		local r = startR + (endR - startR) * (1 - (1 - t) ^ 2)
		for i, p in bits do
			local a = (i / RIPPLE_BITS) * math.pi * 2
			p.Size = Vector3.new(r * 0.33, 0.08, 0.3)
			p.CFrame = CFrame.new(at.X + math.cos(a) * r, y, at.Z + math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0)
			p.Transparency = 0.45 + 0.55 * t
		end
	end)
end
WaterController.Ripple = function(at: Vector3)
	ripple(at, 0.6, 7, 1.4)
end

local rippleClock = 0
local function playerRipples(dt: number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local p = root.Position
	if p.Y > currentY + 2.5 or p.Y < currentY - 6 or not DrainMath.IsOverWater(p, currentY, -1) then
		return
	end
	rippleClock -= dt
	if rippleClock <= 0 then
		local moving = humanoid.MoveDirection.Magnitude > 0.1
		rippleClock = if moving then 0.35 else 1.1
		ripple(p, 1.4, if moving then 5 else 4, if moving then 1.1 else 1.8)
	end
end

function WaterController.Boost(amount: number)
	swirlBoost = math.min(swirlBoost + amount, WaterCfg.SwirlMax)
end

-- The water surface height as currently drawn.
function WaterController.GetWaterY(): number
	return currentY
end

-- The middle of the area the water is in now (only X and Z matter).
function WaterController.GetCenter(): Vector3
	return center
end

-- Which area the water is in right now ("Bowl", "Junction", "Sewer"...).
function WaterController.GetZoneName(): string
	return DrainMath.ZoneAt(currentY).Name
end

function WaterController.IsInPlungeZone(position: Vector3): boolean
	return DrainMath.IsInPlungeZone(position, WaterController.GetWaterY(), 0)
end

-- The intro shows the water at this height (nil gives it back to the game).
-- The giant duck and the floating junk hide while it plays, so they don't
-- float up right into the camera.
function WaterController.SetIntroY(y: number?)
	local hide = y ~= nil
	if hide ~= (introY ~= nil) then
		local m = if hide then 1 else 0
		for _, f in floaters do
			for _, part in f.Parts do
				part.LocalTransparencyModifier = m
			end
		end
		for _, part in duckParts do
			part.LocalTransparencyModifier = m
		end
	end
	introY = y
end

function WaterController.Start()
	currentY = DrainMath.WaterYFromState(Remotes.GetStateFolder())
	build()
	task.spawn(watchFollowers)
	RunService.Heartbeat:Connect(update)
	RunService.Heartbeat:Connect(playerRipples)
	-- Redraw colours when the lobby's water style changes.
	Remotes.GetStateFolder():GetAttributeChangedSignal("WaterStyle"):Connect(function()
		currentZone = ""
	end)
end

return WaterController
