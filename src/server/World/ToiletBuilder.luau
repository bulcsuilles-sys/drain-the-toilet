--!strict
-- Builds the one giant toilet: bowl, rim, seat, lid, tank, pedestal and the
-- sealed drain at the bottom. All sizes come from Config.World.
--
-- The water is not built here. Each player's client draws and animates the
-- water itself (see Client > Controllers > WaterController) so it can move
-- smoothly every frame.
--
-- Phase 2 hook: the drain at the bottom (Drain/Grate) is where the drainage
-- system starts. Remove the grate when the drain opens.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Style = require(game:GetService("ReplicatedStorage").Shared.Style)
local Build = require(script.Parent.Build)

local ToiletBuilder = {}

local W = Config.World
local C = Style.Colors
local M = Style.Materials

local function log(...)
	if Config.Debug.Verbose then
		print("[ToiletBuilder]", ...)
	end
end

-- Smooth hemisphere made with solid modelling (CSG). Looks best.
local function buildBowlCSG(parent: Instance): BasePart?
	local center = W.BowlCenter
	local R = W.BowlRadius
	local T = W.BowlThickness

	local temp = Instance.new("Folder")
	temp.Name = "BowlCSGTemp"
	temp.Parent = workspace

	local outer = Build.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (R + T) * 2, CFrame = CFrame.new(center), Color = C.Porcelain, Parent = temp })
	local inner = Build.Part({ Shape = Enum.PartType.Ball, Size = Vector3.one * R * 2, CFrame = CFrame.new(center), Color = C.Porcelain, Parent = temp })
	local cutHeight = R + T + 4
	local topCut = Build.Part({
		Size = Vector3.new((R + T) * 2 + 8, cutHeight, (R + T) * 2 + 8),
		CFrame = CFrame.new(center + Vector3.new(0, cutHeight / 2, 0)),
		Color = C.Porcelain,
		Parent = temp,
	})
	local holeHeight = T + 12
	local hole = Build.Part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(holeHeight, W.DrainRadius * 2, W.DrainRadius * 2),
		CFrame = CFrame.new(center - Vector3.new(0, R + T / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = C.Porcelain,
		Parent = temp,
	})

	local ok, result = pcall(function()
		return outer:SubtractAsync(
			{ inner, topCut, hole },
			Enum.CollisionFidelity.PreciseConvexDecomposition,
			Enum.RenderFidelity.Precise
		)
	end)
	temp:Destroy()

	if not ok or not result then
		warn("[ToiletBuilder] Smooth bowl failed, using segmented bowl instead:", result)
		return nil
	end

	local bowl = result :: UnionOperation
	bowl.Name = "Bowl"
	bowl.Anchored = true
	bowl.UsePartColor = true
	bowl.Color = C.Porcelain
	bowl.Material = M.Porcelain
	bowl.Reflectance = Style.PorcelainReflectance
	bowl.Parent = parent
	return bowl
end

-- Fallback: hemisphere from bands of tilted panels. Always works.
local function buildBowlSegments(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Bowl"
	local center = W.BowlCenter
	local R = W.BowlRadius
	local T = W.BowlThickness
	local bands = 14
	local segments = 56
	local mid = R + T / 2
	for b = 0, bands - 1 do
		local phi0 = (b / bands) * (math.pi / 2)
		local phi1 = ((b + 1) / bands) * (math.pi / 2)
		local phi = (phi0 + phi1) / 2
		local ringR = mid * math.cos(phi)
		if ringR < W.DrainRadius then
			continue
		end
		local y = center.Y - mid * math.sin(phi)
		local bandLength = mid * (phi1 - phi0) * 1.08
		local chord = 2 * math.pi * (R + T) * math.cos(phi0) / segments * 1.08
		for s = 0, segments - 1 do
			local a = (s / segments) * math.pi * 2
			local cf = Build.RingCFrame(Vector3.new(center.X, y, center.Z), ringR, a)
			-- tilt the panel so it follows the curve of the bowl
			-- (RingCFrame's Z axis points in towards the centre)
			cf = cf * CFrame.Angles(-phi, 0, 0)
			Build.Part({
				Name = "Panel",
				Size = Vector3.new(chord, bandLength, T),
				CFrame = cf,
				Color = C.Porcelain,
				Material = M.Porcelain,
				Reflectance = Style.PorcelainReflectance,
				Parent = model,
			})
		end
	end
	model.Parent = parent
end

-- A thin band that hugs the inside of the bowl at a given depth.
local function wallBand(parent: Instance, name: string, depth: number, height: number, color: Color3, transparency: number)
	local R = W.BowlRadius
	local center = W.BowlCenter
	local phi = math.asin(math.clamp(depth / R, 0, 0.999))
	local radius = math.sqrt(R * R - depth * depth) - 0.12
	local segments = 72
	local chord = 2 * math.pi * radius / segments * 1.04
	local model = Instance.new("Model")
	model.Name = name
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local cf = Build.RingCFrame(Vector3.new(center.X, center.Y - depth, center.Z), radius, a) * CFrame.Angles(-phi, 0, 0)
		Build.Part({
			Name = "Band",
			Size = Vector3.new(chord, height, 0.3),
			CFrame = cf,
			Color = color,
			Transparency = transparency,
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
	end
	model.Parent = parent
end

-- Details that sell the scale: flush holes under the rim, a shadowed lip,
-- and old waterline stains revealed as the water drops.
local function buildBowlDetails(parent: Instance)
	local details = Instance.new("Model")
	details.Name = "BowlDetails"
	local R = W.BowlRadius
	local center = W.BowlCenter

	-- Shadowed lip just under the rim.
	Build.Torus("RimLip", center - Vector3.new(0, 2.5, 0), R + 1.2, 2.2, 72, C.PorcelainShade, details, M.Porcelain)

	-- Flush holes all the way round, each about as tall as a player's head.
	local holes = 44
	for i = 0, holes - 1 do
		local a = (i / holes) * math.pi * 2
		local cf = Build.RingCFrame(center, R + 0.6, a, center.Y - 4.6)
		Build.Part({
			Name = "FlushHole",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.2, 3.6, 3.6),
			CFrame = cf * CFrame.Angles(0, math.pi / 2, 0),
			Color = C.FlushHole,
			Material = M.Porcelain,
			CanCollide = false,
			CastShadow = false,
			Parent = details,
		})
	end

	-- Waterline stains: a strong one where the water starts, fainter ones lower.
	wallBand(details, "WaterlineStain", Config.Water.StartDepth + 1.2, 3, C.PorcelainStain, 0.15)
	wallBand(details, "OldStainA", 34, 2, C.PorcelainStain, 0.55)
	wallBand(details, "OldStainB", 58, 2.5, C.PorcelainStain, 0.45)
	details.Parent = parent
end

local function buildTank(parent: Instance)
	local tank = Instance.new("Model")
	tank.Name = "Tank"
	local frontZ = W.BowlCenter.Z + W.SeatOuterRadius + 14
	local bottomY = W.BowlCenter.Y - 24
	local center = Vector3.new(W.BowlCenter.X, bottomY + W.TankHeight / 2, frontZ + W.TankDepth / 2)

	Build.Part({
		Name = "Body",
		Size = Vector3.new(W.TankWidth, W.TankHeight, W.TankDepth),
		CFrame = CFrame.new(center),
		Color = C.Porcelain,
		Material = M.Porcelain,
		Reflectance = Style.PorcelainReflectance,
		Parent = tank,
	})
	-- Rounded vertical corners.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Build.UprightCylinder(
				"Corner",
				center + Vector3.new(sx * W.TankWidth / 2, 0, sz * W.TankDepth / 2) - Vector3.new(sx * 6, 0, sz * 6),
				8,
				W.TankHeight,
				C.Porcelain,
				tank,
				M.Porcelain
			)
		end
	end
	-- Lid slab with a soft overhang.
	local topY = bottomY + W.TankHeight
	Build.Part({
		Name = "Lid",
		Size = Vector3.new(W.TankWidth + 14, 12, W.TankDepth + 14),
		CFrame = CFrame.new(center.X, topY + 6, center.Z),
		Color = C.Porcelain,
		Material = M.Porcelain,
		Reflectance = Style.PorcelainReflectance,
		Parent = tank,
	})
	Build.Part({
		Name = "LidTrim",
		Size = Vector3.new(W.TankWidth + 10, 3, W.TankDepth + 10),
		CFrame = CFrame.new(center.X, topY + 0.5, center.Z),
		Color = C.PorcelainShade,
		Material = M.Porcelain,
		Parent = tank,
	})
	-- Chrome flush lever on the front-left.
	local leverBase = Vector3.new(center.X - W.TankWidth / 2 + 36, topY - 34, frontZ - 2)
	Build.Part({
		Name = "FlushPlate",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 22, 22),
		CFrame = CFrame.new(leverBase) * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.Chrome,
		Material = M.Chrome,
		Reflectance = 0.35,
		Parent = tank,
	})
	Build.Part({
		Name = "FlushLever",
		Size = Vector3.new(44, 7, 7),
		CFrame = CFrame.new(leverBase + Vector3.new(20, -2, -5)) * CFrame.Angles(0, 0, math.rad(-6)),
		Color = C.Chrome,
		Material = M.Chrome,
		Reflectance = 0.35,
		Parent = tank,
	})
	Build.Part({
		Name = "FlushKnob",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 10,
		CFrame = CFrame.new(leverBase + Vector3.new(42, -4.3, -5)),
		Color = C.Chrome,
		Material = M.Chrome,
		Reflectance = 0.35,
		Parent = tank,
	})
	-- Neck joining tank to the bowl.
	Build.Part({
		Name = "Neck",
		Size = Vector3.new(W.TankWidth * 0.55, 60, 52),
		CFrame = CFrame.new(W.BowlCenter.X, W.BowlCenter.Y - 34, frontZ - 18),
		Color = C.Porcelain,
		Material = M.Porcelain,
		Reflectance = Style.PorcelainReflectance,
		Parent = tank,
	})
	tank.Parent = parent
	return frontZ
end

local function buildSeatAndLid(parent: Instance, tankFrontZ: number)
	local seatY = W.BowlCenter.Y + W.RimTubeRadius + W.SeatThickness / 2 - 1
	local seatCenter = Vector3.new(W.BowlCenter.X, seatY, W.BowlCenter.Z)
	local seat = Build.FlatRing("Seat", seatCenter, W.SeatInnerRadius, W.SeatOuterRadius, W.SeatThickness, 72, C.Seat, parent, Enum.Material.SmoothPlastic)

	-- Little rubber bumpers under the seat, resting on the rim.
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2 + math.pi / 6
		local p = W.BowlCenter + Vector3.new(math.cos(a), 0, math.sin(a)) * (W.BowlRadius + W.BowlThickness + 10)
		Build.UprightCylinder("Bumper", p + Vector3.new(0, W.RimTubeRadius - 1, 0), 4, 4, C.PorcelainShade, seat)
	end

	-- The raised lid, leaning slightly back against the tank.
	local lidRadius = W.SeatOuterRadius
	local hinge = Vector3.new(W.BowlCenter.X, seatY + W.SeatThickness / 2, tankFrontZ - 20)
	local lean = math.rad(4)
	local lidCF = CFrame.new(hinge) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, lidRadius, 0)
	Build.Part({
		Name = "Lid",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(W.SeatThickness, lidRadius * 2, lidRadius * 2),
		CFrame = lidCF * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.Seat,
		Material = Enum.Material.SmoothPlastic,
		Parent = seat,
	})
	-- Hinges.
	for _, sx in { -1, 1 } do
		Build.Part({
			Name = "Hinge",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(26, 11, 11),
			CFrame = CFrame.new(hinge + Vector3.new(sx * 46, 1, 0)),
			Color = C.Chrome,
			Material = M.Chrome,
			Reflectance = 0.35,
			Parent = seat,
		})
	end
	return seatY + W.SeatThickness / 2
end

local function buildPedestal(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Pedestal"
	local floor = W.FloorY
	local bowlBottom = W.BowlCenter.Y - W.BowlRadius - W.BowlThickness
	local top = bowlBottom + 20
	local height = top - floor
	Build.UprightCylinder("Column", Vector3.new(W.BowlCenter.X, floor + height / 2, W.BowlCenter.Z), 50, height, C.Porcelain, model, M.Porcelain)
	Build.UprightCylinder("Flare", Vector3.new(W.BowlCenter.X, floor + 5, W.BowlCenter.Z), 62, 10, C.Porcelain, model, M.Porcelain)
	Build.Torus("FlareLip", Vector3.new(W.BowlCenter.X, floor + 10, W.BowlCenter.Z), 58, 4, 48, C.Porcelain, model, M.Porcelain)
	-- Bolt caps on the base.
	for _, sx in { -1, 1 } do
		Build.Part({
			Name = "BoltCap",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(12, 12, 12),
			CFrame = CFrame.new(W.BowlCenter.X + sx * 56, floor + 10, W.BowlCenter.Z - 8),
			Color = C.Porcelain,
			Material = M.Porcelain,
			Parent = model,
		})
	end
	model.Parent = parent
end

local function buildDrain(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Drain"
	local bottomY = W.BowlCenter.Y - W.BowlRadius
	-- Dark pipe under the hole, so looking down shows a deep throat.
	Build.UprightCylinder("Throat", Vector3.new(W.BowlCenter.X, bottomY - 14, W.BowlCenter.Z), W.DrainRadius + 2, 20, C.DrainDark, model)
	-- A chrome grate keeps the drain sealed in Phase 1.
	local grate = Instance.new("Model")
	grate.Name = "Grate"
	local gy = bottomY + 1.5
	Build.Torus("Ring", Vector3.new(W.BowlCenter.X, gy, W.BowlCenter.Z), W.DrainRadius + 1, 1.6, 28, C.Chrome, grate, M.Chrome, 0.35)
	for i = -2, 2 do
		local offset = i * (W.DrainRadius / 2.6)
		local half = math.sqrt(math.max(W.DrainRadius ^ 2 - offset ^ 2, 1))
		Build.Part({
			Name = "Bar",
			Size = Vector3.new(1.6, 1.6, half * 2 + 1),
			CFrame = CFrame.new(W.BowlCenter.X + offset, gy, W.BowlCenter.Z),
			Color = C.Chrome,
			Material = M.Chrome,
			Reflectance = 0.35,
			Parent = grate,
		})
	end
	grate.Parent = model
	model.Parent = parent
end

-- Builds the toilet and returns the CFrame players should spawn at.
function ToiletBuilder.Build(): CFrame
	local existing = workspace:FindFirstChild("GiantToilet")
	if existing then
		existing:Destroy()
	end
	local toilet = Instance.new("Model")
	toilet.Name = "GiantToilet"
	toilet.Parent = workspace

	if not buildBowlCSG(toilet) then
		buildBowlSegments(toilet)
	end
	log("Bowl built")

	buildBowlDetails(toilet)
	Build.Torus("Rim", W.BowlCenter, W.BowlRadius + W.BowlThickness / 2, W.RimTubeRadius, 72, C.Porcelain, toilet, M.Porcelain, Style.PorcelainReflectance)
	local tankFrontZ = buildTank(toilet)
	local seatTop = buildSeatAndLid(toilet, tankFrontZ)
	buildPedestal(toilet)
	buildDrain(toilet)

	-- Spawn on the front of the seat, facing the water.
	local spawnPos = Vector3.new(W.BowlCenter.X, seatTop + 0.5, W.BowlCenter.Z - (W.SeatInnerRadius + W.SeatOuterRadius) / 2)
	local spawnCF = CFrame.lookAt(spawnPos, Vector3.new(W.BowlCenter.X, spawnPos.Y, W.BowlCenter.Z))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SeatSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = spawnCF
	spawn.Neutral = true
	spawn.Duration = 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = toilet

	log("Toilet built")
	return spawnCF + Vector3.new(0, 3, 0)
end

return ToiletBuilder
