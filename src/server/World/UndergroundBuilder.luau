--!strict
-- Builds everything under the bathroom floor, top to bottom:
--
--   Drain pipe     straight down from the hole in the bowl
--   Pipe Junction  a big round tiled chamber full of candy-coloured pipes,
--                  a catwalk and a walk-in pipe (secret!)
--   Shaft          from the Junction's floor grate into the Sewer roof
--   Sewer          a long brick tunnel with an arched roof, walkways on
--                  both sides, lamps, ladders, and a drain down to the
--                  deep areas (see DeepBuilder)
--
-- Every size comes from Config.Underground, so the water maths in
-- DrainMath and the walls here always line up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Build = require(script.Parent.Build)
local Dress = require(script.Parent.Dress)
local Fx = require(script.Parent.Fx)
local DeepBuilder = require(script.Parent.DeepBuilder)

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

-- Keeps every part in `root` built with one of `materials` on Roblox's own
-- material (Dress.Apply skips them).
local function mark(root: Instance, materials: { Enum.Material })
	local set = {}
	for _, m in materials do
		set[m] = true
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and set[d.Material] then
			d:SetAttribute("NoDress", true)
		end
	end
end

-- A hanging chain of alternating links from `top`, `length` studs long.
local function chain(parent: Instance, top: Vector3, length: number, color: Color3)
	local link = 1.6
	local n = math.floor(length / link)
	for i = 0, n - 1 do
		local p = top - Vector3.new(0, (i + 0.5) * link, 0)
		Build.Part({ Name = "Link", Size = Vector3.new(0.3, link + 0.3, 0.9), CFrame = CFrame.new(p) * CFrame.Angles(0, if i % 2 == 0 then 0 else math.pi / 2, 0), Color = color, Material = Enum.Material.CorrodedMetal, CanCollide = false, CastShadow = false, Parent = parent })
	end
	local hook = top - Vector3.new(0, n * link + 1, 0)
	Build.Part({ Name = "Hook", Size = Vector3.new(0.5, 2.2, 1.4), CFrame = CFrame.new(hook), Color = color, Material = Enum.Material.CorrodedMetal, CanCollide = false, Parent = parent })
end

-- A dark round tunnel mouth set into a flat wall: brick ring, black hole,
-- and optionally murky water spilling out of it down to `floorY`.
local function tunnelMouth(parent: Instance, center: Vector3, outward: Vector3, radius: number, ringColor: Color3, floorY: number?, pourColor: Color3?)
	local model = folder("TunnelMouth", parent)
	Build.Tube("Ring", axisCFrame(center - outward * 0.6, outward), radius, 2.4, 2.6, 28, ringColor, model, { Material = Enum.Material.Brick })
	Build.Part({ Name = "Darkness", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, radius * 2, radius * 2), CFrame = CFrame.lookAt(center + outward * 0.4, center + outward * 10) * CFrame.Angles(0, math.pi / 2, 0), Color = C.DrainDark, CastShadow = false, CanCollide = false, Parent = model })
	if floorY and pourColor then
		local lip = center - Vector3.new(0, radius - 0.6, 0) - outward * 1.4
		local fall = lip.Y - floorY
		local stream = Build.Part({ Name = "Pour", Size = Vector3.new(radius * 1.1, fall, 1), CFrame = CFrame.lookAt(lip - Vector3.new(0, fall / 2, 0) - outward * 1.5, lip - Vector3.new(0, fall / 2, 0) - outward * 10), Color = pourColor, Transparency = 0.35, CanCollide = false, CastShadow = false, Parent = model })
		stream.CanQuery = false
		local texture = Instance.new("Texture")
		texture.Texture = "rbxasset://textures/particles/smoke_main.dds"
		texture.StudsPerTileU = 8
		texture.StudsPerTileV = 16
		texture.Transparency = 0.5
		texture.Face = Enum.NormalId.Front
		texture.Parent = stream
		stream:SetAttribute("ScrollTexture", 26)
		local splash = Build.Part({ Name = "PourSplash", Size = Vector3.new(radius, 0.2, radius), CFrame = CFrame.new(lip.X, floorY, lip.Z) - outward * 3, Color = pourColor, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
		splash.CanQuery = false
		splash:SetAttribute("FollowWater", true)
		splash:SetAttribute("FloorY", floorY)
		splash:SetAttribute("TopY", lip.Y)
		Fx.Steam(splash, 4, 4)
	end
	return model
end

local addDrips = Fx.Drips
local addSteam = Fx.Steam
local addDust = Fx.Dust
local lightShaft = Fx.LightShaft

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
		Build.Tube("Stripe", CFrame.new(CX, y, CZ), U.DrainPipeRadius, stripe + 0.05, 2, 24, if i % 2 == 0 then C.PipeInside else C.PipeInsideAlt, model, { CastShadow = false, Material = Enum.Material.Metal })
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
	Build.Tube("Body", cf, spec.Radius, length, 1.6, 20, spec.Color, model, { Material = Enum.Material.Metal })

	-- Chunky flange at the mouth, and one where it meets the wall.
	local mouthCF = axisCFrame(Vector3.new(CX, spec.Y, CZ) + outward * (mouthR + 1.2), outward)
	Build.Tube("MouthFlange", mouthCF, spec.Radius + 1.4, 2.4, 2.4, 20, spec.Color:Lerp(Color3.new(1, 1, 1), 0.12), model, { Material = Enum.Material.Metal })
	Build.BoltRing(mouthCF * CFrame.new(0, -1.3, 0), spec.Radius + 2.6, 8, 1.4, C.Bolt, model)
	if spec.Jut > 3 then
		local wallCF = axisCFrame(Vector3.new(CX, spec.Y, CZ) + outward * (J.Radius - 1.6), outward)
		Build.Tube("WallFlange", wallCF, spec.Radius + 1.4, 3, 3, 20, spec.Color:Lerp(Color3.new(0, 0, 0), 0.15), model, { Material = Enum.Material.Metal })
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
		-- A sheet of water running along the pipe floor, out past the mouth
		-- flange, then falling to the floor. (It used to start inside the
		-- pipe wall, so the flat sheet cut through the flange.)
		-- Starts level with the pipe's inside floor and stays just in front
		-- of the mouth, so it never passes through the pipe or its flange.
		local thick = 2
		local lip = Vector3.new(CX, spec.Y - spec.Radius + 1.8, CZ) + outward * (mouthR - 0.3 - thick / 2)
		local fall = lip.Y - J.FloorY
		local stream = Build.Part({
			Name = "Pour",
			Size = Vector3.new(spec.Radius * 0.8, fall, thick),
			CFrame = CFrame.lookAt(lip - Vector3.new(0, fall / 2, 0), lip - Vector3.new(0, fall / 2, 0) + outward),
			Color = C.PourWater,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.25,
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

		-- Splashes where it hits the water. The client keeps this part on
		-- the water surface (attribute FollowWater), never below FloorY.
		local splash = Build.Part({ Name = "PourSplash", Size = Vector3.new(spec.Radius, 0.2, spec.Radius), CFrame = CFrame.new(lip.X, J.FloorY, lip.Z), Color = C.PourWater, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
		splash.CanQuery = false
		splash.CanTouch = false
		splash:SetAttribute("FollowWater", true)
		splash:SetAttribute("FloorY", J.FloorY)
		splash:SetAttribute("TopY", lip.Y)
		local spray = Instance.new("ParticleEmitter")
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(Color3.fromRGB(226, 220, 200))
		spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
		spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		spray.Lifetime = NumberRange.new(0.6, 1.1)
		spray.Rate = 30
		spray.Speed = NumberRange.new(6, 12)
		spray.SpreadAngle = Vector2.new(50, 50)
		spray.Acceleration = Vector3.new(0, -30, 0)
		spray.EmissionDirection = Enum.NormalId.Top
		spray.Parent = splash
		addSteam(splash, 3, 4)
	end
end

-- Thin dark railing along an arc of the Junction (posts and a top rail).
local function arcRailing(parent: Instance, fromDeg: number, toDeg: number, radius: number, floorY: number, steps: number)
	local stepDeg = (toDeg - fromDeg) / steps
	for i = 0, steps do
		local post = onCircle(fromDeg + i * stepDeg, radius, floorY + 2.6)
		Build.Part({ Name = "Post", Size = Vector3.new(0.45, 5.2, 0.45), CFrame = CFrame.new(post), Color = C.Rail, Material = Enum.Material.Metal, Parent = parent })
		if i < steps then
			for _, h in { 5.2, 2.8 } do
				local r0 = onCircle(fromDeg + i * stepDeg, radius, floorY + h)
				local r1 = onCircle(fromDeg + (i + 1) * stepDeg, radius, floorY + h)
				Build.Part({ Name = "Rail", Shape = Enum.PartType.Cylinder, Size = Vector3.new((r1 - r0).Magnitude + 0.3, 0.5, 0.5), CFrame = CFrame.lookAt((r0 + r1) / 2, r1) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Rail, Material = Enum.Material.Metal, Parent = parent })
			end
		end
	end
end

-- A concrete ledge hugging the Junction wall between two angles.
local function arcLedge(parent: Instance, name: string, fromDeg: number, toDeg: number, depth: number, topY: number, thickness: number)
	local model = folder(name, parent)
	local inner, outer = J.Radius - depth, J.Radius + 1
	local steps = math.max(4, math.floor((toDeg - fromDeg) / 5))
	local stepDeg = (toDeg - fromDeg) / steps
	for i = 0, steps - 1 do
		local deg = fromDeg + (i + 0.5) * stepDeg
		local p = onCircle(deg, (inner + outer) / 2, topY - thickness / 2)
		local chord = 2 * math.pi * outer * (stepDeg / 360) * 1.05
		Build.Part({ Name = "Deck", Size = Vector3.new(chord, thickness, outer - inner), CFrame = CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), Color = C.ConcreteLedge, Material = M.Concrete, Parent = model })
	end
	arcRailing(model, fromDeg + 1, toDeg - 1, inner + 0.6, topY, steps)
	return model
end

-- A pipe that runs up the Junction wall from floor to ceiling, bowing out
-- sideways around the big round window. `offset` is its sideways distance
-- (along the wall) from the window's centre line, `bowTo` how far out it
-- bends at the window's height.
local function wallPipe(parent: Instance, centerDeg: number, offset: number, bowTo: number, centerY: number, radius: number, color: Color3)
	local model = folder("WallPipe", parent)
	local wallR = J.Radius - radius - 0.4
	local span = 40
	local function pointAt(y: number): Vector3
		local b = 1 - math.clamp(math.abs(y - centerY) / span, 0, 1)
		b = b * b * (3 - 2 * b)
		local x = offset + (bowTo - offset) * b
		return onCircle(centerDeg + math.deg(x / wallR), wallR, y)
	end
	local y = J.FloorY
	local prev = pointAt(y)
	local band = 0
	while y < J.CeilingY do
		y = math.min(y + 3, J.CeilingY)
		local p = pointAt(y)
		Build.Part({ Name = "Segment", Shape = Enum.PartType.Cylinder, Size = Vector3.new((p - prev).Magnitude + 0.15, radius * 2, radius * 2), CFrame = CFrame.lookAt((p + prev) / 2, p) * CFrame.Angles(0, math.pi / 2, 0), Color = color, Material = Enum.Material.Metal, Parent = model })
		Build.Part({ Name = "Joint", Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, CFrame = CFrame.new(p), Color = color, Material = Enum.Material.Metal, Parent = model })
		band += 1
		if band % 5 == 0 then
			Build.Part({ Name = "Clamp", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, radius * 2 + 0.7, radius * 2 + 0.7), CFrame = CFrame.lookAt(p, p + (p - prev)) * CFrame.Angles(0, math.pi / 2, 0), Color = C.PipeBand, Material = Enum.Material.Metal, Parent = model })
		end
		prev = p
	end
end

-- The big round barred window with warm light behind it.
local PORTAL_DEG = 90
local PORTAL_Y = -76
local PORTAL_R = 18
local function buildPortal(parent: Instance)
	local model = folder("Portal", parent)
	local a = math.rad(PORTAL_DEG)
	local outward = Vector3.new(math.cos(a), 0, math.sin(a))
	local side = Vector3.new(-math.sin(a), 0, math.cos(a))
	local center = Vector3.new(CX, PORTAL_Y, CZ) + outward * J.Radius

	-- Flat concrete face behind the wall's gap, with a round hole in it.
	local plateR = 27
	local face = center + outward * 1.5
	for x = -plateR, plateR - 1.5, 1.5 do
		local xm = x + 0.75
		local h = if math.abs(xm) < PORTAL_R + 0.5 then math.sqrt((PORTAL_R + 0.5) ^ 2 - xm * xm) else 0
		for _, sign in { 1, -1 } do
			local y0, y1 = h, plateR
			if y1 - y0 > 0.05 then
				local mid = face + side * xm + Vector3.new(0, sign * (y0 + y1) / 2, 0)
				Build.Part({ Name = "Face", Size = Vector3.new(1.55, y1 - y0, 2), CFrame = CFrame.lookAt(mid, mid + outward), Color = C.ConcreteWall, Material = M.Concrete, CastShadow = false, Parent = model })
			end
		end
	end

	-- Stepped concrete rims, like a porthole set deep in the wall.
	Build.Tube("Rim1", axisCFrame(center - outward * 1, outward), PORTAL_R, 7, 2.6, 40, C.ConcreteLedge, model, { Material = M.Concrete })
	Build.Tube("Rim2", axisCFrame(center - outward * 2.5, outward), PORTAL_R + 2.6, 2.6, 2.4, 40, C.ConcreteWallAlt, model, { Material = M.Concrete })
	Build.Tube("Rim3", axisCFrame(center - outward * 1.8, outward), PORTAL_R + 5, 1.6, 1.8, 40, C.ConcreteWall, model, { Material = M.Concrete })

	-- Bars.
	local barsAt = center + outward * 1.5
	for x = -PORTAL_R + 1.4, PORTAL_R - 1.4, 1.9 do
		local h = math.sqrt(math.max(PORTAL_R * PORTAL_R - x * x, 0)) * 2
		Build.Part({ Name = "Bar", Size = Vector3.new(0.45, h, 0.45), CFrame = CFrame.lookAt(barsAt + side * x, barsAt + side * x + outward), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
	end
	for _, y in { -8, 3 } do
		local w = math.sqrt(PORTAL_R * PORTAL_R - y * y) * 2
		Build.Part({ Name = "CrossBar", Size = Vector3.new(w, 0.7, 0.7), CFrame = CFrame.lookAt(barsAt + Vector3.new(0, y, 0), barsAt + Vector3.new(0, y, 0) + outward), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
	end
	-- A little barred door in the middle (a way on, one day).
	for _, x in { -3.6, 3.6 } do
		Build.Part({ Name = "DoorFrame", Size = Vector3.new(0.8, 14, 0.8), CFrame = CFrame.lookAt(barsAt + side * x + Vector3.new(0, -PORTAL_R + 7.5, 0), barsAt + side * x + Vector3.new(0, -PORTAL_R + 7.5, 0) + outward), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
	end

	-- The warm room beyond: a short tunnel, a lit back wall, hanging lamps.
	local roomLen = 26
	Build.Tube("Room", axisCFrame(center + outward * (1.5 + roomLen / 2), outward), PORTAL_R, roomLen, 2, 32, C.PortalRoom, model, { Material = M.Concrete, CastShadow = false })
	local back = center + outward * (1.5 + roomLen)
	Build.Part({ Name = "BackWall", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, PORTAL_R * 2 + 2, PORTAL_R * 2 + 2), CFrame = CFrame.lookAt(back, back + outward) * CFrame.Angles(0, math.pi / 2, 0), Color = C.PortalBack, Material = M.Concrete, Parent = model })
	Build.Part({ Name = "RoomFloor", Size = Vector3.new(PORTAL_R * 1.6, 1, roomLen), CFrame = CFrame.lookAt(center + outward * (1.5 + roomLen / 2) - Vector3.new(0, PORTAL_R - 3, 0), center + outward * 100 - Vector3.new(0, PORTAL_R - 3, 0)), Color = C.PortalRoom, Material = M.Concrete, Parent = model })
	for k, depth in { 8, 18 } do
		local lampPos = center + outward * depth + Vector3.new(0, PORTAL_R - 5, 0) + side * (if k == 1 then -4 else 5)
		Build.Part({ Name = "Cord", Size = Vector3.new(0.2, 4, 0.2), CFrame = CFrame.new(lampPos + Vector3.new(0, 2.6, 0)), Color = C.Rail, CanCollide = false, Parent = model })
		Build.Part({ Name = "Shade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 3.4, 3.4), CFrame = CFrame.new(lampPos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Rail, Material = Enum.Material.Metal, CanCollide = false, Parent = model })
		Build.Part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = CFrame.new(lampPos), Color = C.PortalGlow, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = model })
	end
	-- The glow that spills through the bars (with shadows, for the stripes).
	local glow = Build.Part({ Name = "GlowSource", Size = Vector3.one, CFrame = CFrame.new(center + outward * 14), Color = C.PortalGlow, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
	local light = Instance.new("PointLight")
	light.Color = C.PortalGlow
	light.Range = 60
	light.Brightness = 3
	light.Shadows = true
	light.Parent = glow
	local fill = Instance.new("SurfaceLight")
	fill.Face = Enum.NormalId.Front
	fill.Color = C.PortalGlow
	fill.Range = 20
	fill.Brightness = 2
	fill.Angle = 120
	fill.Parent = Build.Part({ Name = "RoomLight", Size = Vector3.new(PORTAL_R, PORTAL_R, 0.2), CFrame = CFrame.lookAt(back - outward * 1, back - outward * 10), Color = C.PortalGlow, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })

	-- Shafts of warm light falling through the bars into the hazy room,
	-- with dust drifting in them.
	local floorMid = Vector3.new(CX, J.FloorY + 2, CZ) + outward * 18
	lightShaft(model, center - outward * 1, floorMid, PORTAL_R * 1.8, PORTAL_R * 3.2, C.PortalGlow, 1)
	lightShaft(model, center - outward * 1 + side * 6, floorMid + side * 14 - outward * 6, PORTAL_R * 0.9, PORTAL_R * 1.8, C.PortalGlow, 0.7)
	lightShaft(model, center - outward * 1 - side * 7, floorMid - side * 16 - outward * 4, PORTAL_R * 0.8, PORTAL_R * 1.6, C.PortalGlow, 0.6)
	local dustBox = Build.Part({ Name = "DustVolume", Size = Vector3.new(PORTAL_R * 2.4, 34, 30), CFrame = CFrame.lookAt(center - outward * 16 - Vector3.new(0, 10, 0), center - outward * 100 - Vector3.new(0, 10, 0)), Color = C.PortalGlow, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
	dustBox.CanQuery = false
	dustBox.CanTouch = false
	addDust(dustBox, C.PortalGlow, 14)

	-- Pipes bowing around the window, three on each side.
	-- Spaced so neighbours never touch, even where they lean round the
	-- window (a slanted pipe's gap to the next one is narrower).
	for _, spec in { { 12, 26.5, 2.6 }, { 19.5, 34.5, 3 }, { 27.5, 43, 3.4 } } do
		for _, sign in { -1, 1 } do
			wallPipe(model, PORTAL_DEG, sign * spec[1], sign * spec[2], PORTAL_Y, spec[3], C.PipeBlue)
		end
	end

	-- Ledge in front of the window, with a ladder up from the floor.
	local ledgeTop = PORTAL_Y - PORTAL_R - 1.5
	local ledge = arcLedge(model, "PortalLedge", PORTAL_DEG - 32, PORTAL_DEG + 32, 13, ledgeTop, 3)
	local ladderPos = onCircle(PORTAL_DEG + 36, J.Radius - 1.4, J.FloorY + (ledgeTop - J.FloorY) / 2)
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, math.floor((ledgeTop - J.FloorY) / 2 + 0.5) * 2, 2)
	ladder.CFrame = CFrame.lookAt(ladderPos, Vector3.new(CX, ladderPos.Y, CZ))
	ladder.Color = C.Rail
	ladder.Material = Enum.Material.Metal
	ladder.Parent = ledge
	-- A step up onto the ledge beside the ladder.
	local step = onCircle(PORTAL_DEG + 33.5, J.Radius - 4, ledgeTop - 0.5)
	Build.Part({ Name = "Step", Size = Vector3.new(4, 1, 6), CFrame = CFrame.lookAt(step, Vector3.new(CX, step.Y, CZ)), Color = C.ConcreteLedge, Material = M.Concrete, Parent = ledge })

	-- Clutter on the ledge: an old tyre, barrels, a shelf of boxes.
	local function onLedge(deg: number, r: number): CFrame
		local p = onCircle(deg, r, ledgeTop)
		return CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ))
	end
	local tyre = onLedge(PORTAL_DEG - 14, J.Radius - 5)
	Build.Torus("Tyre", tyre.Position + Vector3.new(0, 1.2, 0), 2.6, 1.2, 14, C.Tyre, ledge)
	for i, spec in { { -22, C.BarrelRust }, { -26, C.BarrelBlue } } do
		local cf = onLedge(PORTAL_DEG + spec[1] :: number, J.Radius - 4)
		local barrel = Build.UprightCylinder("Barrel", cf.Position + Vector3.new(0, 3, 0), 2.4, 6, spec[2] :: Color3, ledge, Enum.Material.Metal)
		barrel.CanCollide = true
		Build.UprightCylinder("BarrelBand", cf.Position + Vector3.new(0, 3.6 - i * 0.3, 0), 2.5, 0.9, C.BarrelBand, ledge, Enum.Material.Metal)
	end
	do
		local cf = onLedge(PORTAL_DEG + 22, J.Radius - 3.5)
		for _, h in { 0.3, 4.3 } do
			Build.Part({ Name = "Shelf", Size = Vector3.new(9, 0.4, 4), CFrame = cf * CFrame.new(0, h, 0), Color = C.Rail, Material = Enum.Material.Metal, Parent = ledge })
		end
		for _, x in { -4.3, 4.3 } do
			for _, z in { -1.8, 1.8 } do
				Build.Part({ Name = "Leg", Size = Vector3.new(0.3, 8.6, 0.3), CFrame = cf * CFrame.new(x, 4.3, z), Color = C.Rail, Material = Enum.Material.Metal, Parent = ledge })
			end
		end
		Build.Part({ Name = "Box", Size = Vector3.new(4, 3, 3.2), CFrame = cf * CFrame.new(-2, 2, 0) * CFrame.Angles(0, 0.1, 0), Color = C.Cardboard, Parent = ledge })
		Build.Part({ Name = "Box", Size = Vector3.new(3, 2.4, 3), CFrame = cf * CFrame.new(2.2, 5.7, 0) * CFrame.Angles(0, -0.15, 0), Color = C.Cardboard, Parent = ledge })
		Build.Part({ Name = "Box", Size = Vector3.new(3.4, 2.4, 3), CFrame = cf * CFrame.new(-2, 5.7, 0.2), Color = C.Cardboard:Lerp(Color3.new(1, 1, 1), 0.3), Parent = ledge })
	end
end

-- Staple rungs climbing the wall (decoration, like a service ladder).
local function buildRungs(parent: Instance, deg: number)
	local model = folder("Rungs", parent)
	for y = J.FloorY + 4, J.CeilingY - 4, 3.2 do
		local p = onCircle(deg, J.Radius - 1.2, y)
		local cf = CFrame.lookAt(p, Vector3.new(CX, y, CZ))
		Build.Part({ Name = "Rung", Size = Vector3.new(3, 0.35, 0.35), CFrame = cf, Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
		for _, x in { -1.4, 1.4 } do
			Build.Part({ Name = "Leg", Size = Vector3.new(0.3, 0.3, 1.4), CFrame = cf * CFrame.new(x, 0, 0.6), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
		end
	end
end

local function buildCatwalk(parent: Instance)
	local fromDeg, toDeg = 252, 330
	local topY = SECRET_PIPE_Y - SECRET_PIPE_RADIUS
	local model = arcLedge(parent, "Catwalk", fromDeg, toDeg, 15, topY, 1.2)
	for _, d in model:GetChildren() do
		if d.Name == "Deck" and d:IsA("BasePart") then
			d.Material = M.Grate
			d.Color = C.Rail:Lerp(C.ConcreteLedge, 0.4)
		end
	end
	-- Brackets underneath.
	for deg = fromDeg + 4, toDeg - 4, 10 do
		local b = onCircle(deg, J.Radius - 3, topY - 4)
		Build.Part({ Name = "Bracket", Size = Vector3.new(1, 6, 5), CFrame = CFrame.lookAt(b, Vector3.new(CX, b.Y, CZ)) * CFrame.Angles(math.rad(35), 0, 0), Color = C.Rail, Material = Enum.Material.Metal, Parent = model })
	end
	local ladderPos = onCircle(fromDeg - 2.5, J.Radius - 1.4, J.FloorY + (topY - J.FloorY) / 2)
	local ladder = Instance.new("TrussPart")
	ladder.Name = "Ladder"
	ladder.Anchored = true
	ladder.Size = Vector3.new(2, math.floor((topY - J.FloorY) / 2 + 0.5) * 2, 2)
	ladder.CFrame = CFrame.lookAt(ladderPos, Vector3.new(CX, ladderPos.Y, CZ))
	ladder.Color = C.Rail
	ladder.Material = Enum.Material.Metal
	ladder.Parent = model
end

local function buildJunction(parent: Instance): Model
	local model = folder("PipeJunction", parent)
	local height = J.CeilingY - J.FloorY

	-- Weathered concrete wall in bands, with gaps for the walk-in pipe and
	-- the big window.
	local bands = 8
	local band = height / bands
	local secretA = math.rad(SECRET_PIPE_ANGLE)
	local portalA = math.rad(PORTAL_DEG)
	local function angleGap(a: number, b: number): number
		return math.abs(((a - b + math.pi) % (math.pi * 2)) - math.pi)
	end
	for i = 0, bands - 1 do
		local y0 = J.FloorY + i * band
		local y1 = y0 + band
		local hitsSecret = y1 > SECRET_PIPE_Y - SECRET_PIPE_RADIUS + 0.5 and y0 < SECRET_PIPE_Y + SECRET_PIPE_RADIUS + 1.6
		local hitsPortal = y1 > PORTAL_Y - 24 and y0 < PORTAL_Y + 24
		Build.Tube("WallBand", CFrame.new(CX, (y0 + y1) / 2, CZ), J.Radius, band + 0.05, 4, 72, if i % 3 == 1 then C.ConcreteWallAlt else C.ConcreteWall, model, {
			Material = M.Concrete,
			Skip = function(a: number): boolean
				return (hitsSecret and angleGap(a, secretA) < math.rad(6)) or (hitsPortal and angleGap(a, portalA) < math.rad(17))
			end,
			CastShadow = false,
		})
	end
	-- A darker damp band along the bottom, and a waterline stain.
	Build.Tube("DampBand", CFrame.new(CX, J.FloorY + 5, CZ), J.Radius - 0.3, 10, 0.4, 72, C.ConcreteDark, model, {
		Material = M.Concrete,
		CanCollide = false,
		CastShadow = false,
		Skip = function(a: number): boolean
			return angleGap(a, portalA) < math.rad(17)
		end,
	})
	Build.Tube("Stain", CFrame.new(CX, J.CeilingY - 8, CZ), J.Radius - 0.3, 1.2, 0.4, 72, C.ConcreteDark, model, {
		Material = M.Concrete,
		CanCollide = false,
		CastShadow = false,
		Skip = function(a: number): boolean
			return angleGap(a, portalA) < math.rad(19)
		end,
	})

	-- Concrete floor in rings, the grate in the middle.
	local floorCF = CFrame.new(CX, J.FloorY - 3, CZ)
	Build.Annulus("FloorInner", floorCF, U.ShaftRadius, 30, 6, 28, C.JunctionFloorAlt, model, M.Concrete)
	Build.Annulus("FloorOuter", floorCF, 30, J.Radius + 4, 6, 60, C.JunctionFloor, model, M.Concrete)
	Build.Torus("GrateCollar", Vector3.new(CX, J.FloorY + 0.2, CZ), U.ShaftRadius + 2.2, 2, 32, C.ConcreteLedge, model, M.Concrete)
	Build.Grate("JunctionGrate", Vector3.new(CX, J.FloorY + 0.9, CZ), U.ShaftRadius, C.Rail:Lerp(C.Bolt, 0.4), model)

	-- Ceiling with the drain pipe coming through, and a ring-shaped
	-- skylight grille round it letting daylight pour in from the bathroom
	-- above (the look of the reference: a bright pale shaft lit from the top).
	local SKY_IN, SKY_OUT = U.DrainPipeRadius + 6, 44
	Build.Annulus("Ceiling", CFrame.new(CX, J.CeilingY + 2, CZ), SKY_OUT, J.Radius + 4, 4, 60, C.ConcreteDark, model, M.Concrete)
	Build.Annulus("CeilingCollar", CFrame.new(CX, J.CeilingY + 2, CZ), U.DrainPipeRadius, SKY_IN, 4, 24, C.ConcreteDark, model, M.Concrete)
	do
		local sky = Build.Annulus("Skylight", CFrame.new(CX, J.CeilingY + 3.5, CZ), SKY_IN, SKY_OUT, 1, 36, C.Daylight, model, Enum.Material.Neon)
		for _, d in sky:GetChildren() do
			if d:IsA("BasePart") then
				d.CastShadow = false
				d.CanCollide = false
				d:SetAttribute("NoDress", true)
			end
		end
		-- Grille bars across the skylight ring.
		for i = 0, 23 do
			local a = i / 24 * math.pi * 2
			local mid = (SKY_IN + SKY_OUT) / 2
			local p = Vector3.new(CX + math.cos(a) * mid, J.CeilingY + 1.5, CZ + math.sin(a) * mid)
			Build.Part({ Name = "SkyBar", Size = Vector3.new(1.2, 2, SKY_OUT - SKY_IN + 2), CFrame = CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), Color = C.Rail, Material = Enum.Material.Metal, CastShadow = false, Parent = model })
		end
		Build.Torus("SkyRingIn", Vector3.new(CX, J.CeilingY + 0.5, CZ), SKY_IN, 1.2, 24, C.Rail, model, Enum.Material.Metal)
		Build.Torus("SkyRingOut", Vector3.new(CX, J.CeilingY + 0.5, CZ), SKY_OUT, 1.2, 36, C.Rail, model, Enum.Material.Metal)
		-- Down-facing daylight and slanted shafts of sun.
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.3
			local p = Vector3.new(CX + math.cos(a) * 32, J.CeilingY + 0.2, CZ + math.sin(a) * 32)
			local src = Build.Part({ Name = "SunSource", Size = Vector3.new(10, 0.2, 10), CFrame = CFrame.lookAt(p, p - Vector3.yAxis), Color = C.Daylight, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
			src.CanQuery = false
			local sl = Instance.new("SurfaceLight")
			sl.Face = Enum.NormalId.Front
			sl.Range = 60
			sl.Angle = 80
			sl.Brightness = 1.6
			sl.Color = C.Sunbeam
			sl.Parent = src
		end
		for i, spec in { { 0.4, 1 }, { 2.2, 0.8 }, { 4.1, 0.7 } } do
			local a = spec[1]
			local top = Vector3.new(CX + math.cos(a) * 30, J.CeilingY, CZ + math.sin(a) * 30)
			local bottom = Vector3.new(CX + math.cos(a + 0.5) * 44, J.FloorY + 4, CZ + math.sin(a + 0.5) * 44)
			lightShaft(model, top, bottom, 12, 30, C.Sunbeam, spec[2])
		end
	end
	local flangeY = J.CeilingY - 1.6
	Build.Tube("CeilingFlange", CFrame.new(CX, flangeY, CZ), U.DrainPipeRadius, 3.2, 3, 24, C.PipeBlue, model, { Material = Enum.Material.Metal })
	Build.BoltRing(CFrame.new(CX, flangeY - 1.7, CZ), U.DrainPipeRadius + 1.5, 10, 1.5, C.Bolt, model)
	-- Leaky joints puffing steam.
	for _, leak in { onCircle(150, J.Radius - 4, -88), onCircle(330, J.Radius - 5, -60), onCircle(212, J.Radius - 4, -54) } do
		local p = Build.Part({ Name = "Leak", Size = Vector3.one, CFrame = CFrame.new(leak), Color = C.Bolt, Transparency = 1, CanCollide = false, CastShadow = false, Parent = model })
		p.CanQuery = false
		addSteam(p, 4, 3)
	end
	for _, spot in { Vector3.new(20, 0, -34), Vector3.new(-40, 0, 10), Vector3.new(30, 0, 44) } do
		local drip = Build.Part({ Name = "DripPoint", Size = Vector3.new(1, 0.2, 1), CFrame = CFrame.new(CX + spot.X, J.CeilingY - 0.2, CZ + spot.Z), Color = C.Concrete, Transparency = 1, CanCollide = false, Parent = model })
		addDrips(drip, 2)
	end

	buildPortal(model)

	-- Pipes coming out of the walls.
	local pipes = folder("Pipes", model)
	buildWallPipe(pipes, { Angle = 25, Y = -66, Radius = 9, Jut = 16, Color = C.PipeBlue, Pour = true })
	-- Angles keep every outlet clear of the vertical wall pipes and of the
	-- pipes bowing round the window (those reach out to about 56 and 124 deg).
	buildWallPipe(pipes, { Angle = 160, Y = -108, Radius = 7, Jut = 12, Color = C.PipeBlueDark })
	buildWallPipe(pipes, { Angle = 205, Y = -76, Radius = 10, Jut = 20, Color = C.PipeBlue })
	buildWallPipe(pipes, { Angle = 172, Y = -52, Radius = 6, Jut = 10, Color = C.PipeBlueDark, Pour = true })
	buildWallPipe(pipes, { Angle = 268, Y = -58, Radius = 5, Jut = 8, Color = C.PipeBlueDark, Pour = true })
	buildWallPipe(pipes, { Angle = SECRET_PIPE_ANGLE, Y = SECRET_PIPE_Y, Radius = SECRET_PIPE_RADIUS, Jut = 3, Color = C.PipeBlueDark, Behind = 34 })

	-- A rusty valve wheel on top of the big pipe.
	do
		local base = onCircle(205, J.Radius - 12, -76 + 10)
		Build.UprightCylinder("ValveStem", base + Vector3.new(0, 4, 0), 1.4, 8, C.Bolt, pipes, Enum.Material.Metal)
		local wheelCenter = base + Vector3.new(0, 8.5, 0)
		Build.Torus("ValveWheel", wheelCenter, 6, 1.1, 20, C.Rust, pipes, Enum.Material.Metal)
		for k = 0, 2 do
			Build.Part({ Name = "Spoke", Size = Vector3.new(12, 0.9, 0.9), CFrame = CFrame.new(wheelCenter) * CFrame.Angles(0, k * math.pi / 3, 0), Color = C.Rust, Material = Enum.Material.Metal, Parent = pipes })
		end
		Build.Part({ Name = "Hub", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, CFrame = CFrame.new(wheelCenter), Color = C.Bolt, Material = Enum.Material.Metal, Parent = pipes })
	end

	-- Thick vertical pipes elsewhere around the room.
	for _, spec in { { 8, 4 }, { 140, 3.4 }, { 238, 4 }, { 344, 3.4 } } do
		wallPipe(pipes, spec[1], 0, 0, 0, spec[2], C.PipeBlue)
	end

	buildRungs(model, 45)
	buildRungs(model, 222)
	buildCatwalk(model)

	-- Pale sunlit concrete: the plain Concrete material reads cleaner than
	-- the dark wet texture here.
	mark(model, { M.Concrete, M.Metal, M.CorrodedMetal })

	-- Cool, dim work lights high up. The warm light comes from the window.
	local lamps = folder("Lamps", model)
	for _, deg in { 0, 50, 130, 185, 250, 310 } do
		local p = onCircle(deg, J.Radius - 0.4, J.CeilingY - 12)
		Build.Lamp(CFrame.lookAt(p, Vector3.new(CX, p.Y - 20, CZ)), C.WorkLight, C.Rail, 46, lamps)
	end

	-- Stencilled signs.
	do
		-- Inset enough that a flat sign's ends clear the curved wall.
		local q = onCircle(316, J.Radius - 1.6, J.FloorY + 9)
		Build.Sign("SEWER  \u{25BC}", CFrame.lookAt(q, Vector3.new(CX, q.Y, CZ)), Vector2.new(20, 5), C.SignBack, C.SignText, model)
		-- Was at 32 deg, half hidden behind the big outlet pipe.
		local p = onCircle(328, J.Radius - 1.9, J.CeilingY - 24)
		Build.Sign("JUNCTION 7", CFrame.lookAt(p, Vector3.new(CX, p.Y, CZ)), Vector2.new(24, 5), C.SignBack, C.SignText, model)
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
	Build.Tube("Pipe", CFrame.new(CX, (top + bottom) / 2, CZ), U.ShaftRadius, top - bottom, 2, 24, C.PipeInside, model, { CastShadow = false, Material = Enum.Material.Metal })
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
	-- The channel bed, with a square hole near the east end: the drain down
	-- to the Caverns, covered by a grate until the Sewer is cleared.
	do
		local half = U.ShaftRadius
		local x0, x1 = S.DrainX - half, S.DrainX + half
		local function bed(fromX: number, toX: number, z: number, width: number)
			Build.Part({ Name = "Channel", Size = Vector3.new(toX - fromX, 4, width), CFrame = CFrame.new((fromX + toX) / 2, S.FloorY - 2, z), Color = C.ChannelBed, Material = Enum.Material.Slate, Parent = floor })
		end
		bed(S.MinX, x0, CZ, S.ChannelHalfWidth * 2)
		bed(x1, S.MaxX, CZ, S.ChannelHalfWidth * 2)
		local side = S.ChannelHalfWidth - half
		bed(x0, x1, CZ + half + side / 2, side)
		bed(x0, x1, CZ - half - side / 2, side)
		-- The hole is square but the pipe under it is round: fill the four
		-- corners with a ring of channel bed (its top a hair below the bed,
		-- so the two never flicker) and cap the joint with a metal collar.
		Build.Annulus("DrainCorners", CFrame.new(S.DrainX, S.FloorY - 2.1, CZ), half, half * 1.45, 4, 28, C.ChannelBed, floor, Enum.Material.Slate)
		Build.Torus("DrainCollar", Vector3.new(S.DrainX, S.FloorY + 0.15, CZ), half + 1.2, 1.6, 32, C.Rail:Lerp(C.Bolt, 0.4), floor, Enum.Material.Metal)
		Build.SquareGrate("SewerGrate", Vector3.new(S.DrainX, S.FloorY + 0.9, CZ), half, C.Rail:Lerp(C.Bolt, 0.4), floor)
		-- Below the long pipe, between two pilasters (240 and 304).
		local signP = Vector3.new(S.DrainX - 28, S.WalkwayY + 4, CZ + S.HalfWidth - 0.6)
		Build.Sign("DEEP SYSTEM \u{25BC}", CFrame.lookAt(signP, Vector3.new(signP.X, signP.Y, CZ)), Vector2.new(20, 4.5), C.PipeRed, C.SignText, floor)
	end

	-- Ladders from the channel up to the walkways.
	for i, x in { 40, 152, 264 } do
		local side = if i % 2 == 0 then -1 else 1
		local ladder = Instance.new("TrussPart")
		ladder.Name = "Ladder"
		ladder.Anchored = true
		ladder.Size = Vector3.new(2, walkH, 2)
		-- Stand clear of the wall and its moss strip (they flickered through).
		ladder.CFrame = CFrame.new(x, S.FloorY + walkH / 2, CZ + side * (S.ChannelHalfWidth - 1.5))
		ladder.Color = C.Catwalk
		ladder.Material = Enum.Material.Metal
		-- The truss is only there to be climbed; what you see is a slim
		-- wall ladder bolted flat to the channel wall (the bare truss looked
		-- like a stray scaffold pole).
		ladder.Transparency = 1
		ladder.Parent = floor
		local wallZ = CZ + side * (S.ChannelHalfWidth - 0.3)
		for _, dx in { -1.1, 1.1 } do
			Build.Part({ Name = "LadderRail", Size = Vector3.new(0.3, walkH + 1.5, 0.3), CFrame = CFrame.new(x + dx, S.FloorY + (walkH + 1.5) / 2, wallZ - side * 0.5), Color = C.Catwalk, Material = Enum.Material.Metal, CanCollide = false, Parent = floor })
			for _, y in { S.FloorY + 2, S.FloorY + walkH - 1 } do
				Build.Part({ Name = "LadderBracket", Size = Vector3.new(0.25, 0.25, 0.6), CFrame = CFrame.new(x + dx, y, wallZ - side * 0.2), Color = C.Bolt, Material = Enum.Material.Metal, CanCollide = false, Parent = floor })
			end
		end
		for y = S.FloorY + 1, S.FloorY + walkH - 0.5, 1.2 do
			Build.Part({ Name = "LadderRung", Size = Vector3.new(2.2, 0.2, 0.2), CFrame = CFrame.new(x, y, wallZ - side * 0.5), Color = C.Catwalk, Material = Enum.Material.Metal, CanCollide = false, Parent = floor })
		end
	end

	-- End walls.
	local ends = folder("Ends", model)
	local endH = (S.WallTopY + S.HalfWidth + 6) - (S.FloorY - 4)
	local endY = (S.FloorY - 4) + endH / 2
	Build.Part({ Name = "WestWall", Size = Vector3.new(4, endH, S.HalfWidth * 2 + 8), CFrame = CFrame.new(S.MinX - 2, endY, CZ), Color = C.BrickAlt, Material = M.Brick, Parent = ends })
	-- The east wall has a big round hole for the barred window (below).
	do
		local holeR, holeY = 26.5, S.WallTopY - 2
		local y0, y1 = S.FloorY - 4, S.FloorY - 4 + endH
		local w = 2
		for z = -S.HalfWidth - 4, S.HalfWidth + 4 - w, w do
			local zm = z + w / 2
			local h = if math.abs(zm) < holeR then math.sqrt(holeR * holeR - zm * zm) else 0
			local spans = if h > 0 then { { y0, holeY - h }, { holeY + h, y1 } } else { { y0, y1 } }
			for _, sp in spans do
				if sp[2] - sp[1] > 0.05 then
					Build.Part({ Name = "EastWall", Size = Vector3.new(4, sp[2] - sp[1], w + 0.05), CFrame = CFrame.new(S.MaxX + 2, (sp[1] + sp[2]) / 2, CZ + zm), Color = C.BrickAlt, Material = M.Brick, Parent = ends })
				end
			end
		end
		Build.Part({ Name = "PortalBlocker", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, holeR * 2, holeR * 2), CFrame = CFrame.new(S.MaxX + 1, holeY, CZ), Color = C.BrickAlt, Transparency = 1, CastShadow = false, Parent = ends })
	end

	-- West: a giant outlet pipe high on the wall.
	do
		local r = 11
		local mouth = Vector3.new(S.MinX + 6, S.WallTopY + 4, CZ)
		Build.Tube("Outlet", axisCFrame(mouth - Vector3.new(3, 0, 0), Vector3.new(1, 0, 0)), r, 6, 2, 22, C.PipeTeal, ends)
		Build.Tube("OutletFlange", axisCFrame(mouth + Vector3.new(0.6, 0, 0), Vector3.new(1, 0, 0)), r + 1.2, 2.4, 2.6, 22, C.PipeTeal:Lerp(Color3.new(1, 1, 1), 0.2), ends)
		Build.BoltRing(axisCFrame(mouth + Vector3.new(2, 0, 0), Vector3.new(1, 0, 0)), r + 2.4, 10, 1.4, C.Bolt, ends)
		Build.Part({ Name = "Darkness", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2, r * 2), CFrame = CFrame.new(S.MinX + 0.6, mouth.Y, CZ), Color = C.DrainDark, CastShadow = false, Parent = ends })
	end

	-- East: a huge round barred window with a dim, lamp-lit tunnel beyond
	-- (the way down is the drain in the channel).
	do
		local r = 26
		local center = Vector3.new(S.MaxX - 0.5, S.WallTopY - 2, CZ)
		local out = Vector3.new(1, 0, 0)
		local side = Vector3.new(0, 0, 1)
		-- Stepped brick rims.
		Build.Tube("PortalRim1", axisCFrame(center - out * 1.2, out), r, 3, 3, 40, C.BrickArch, ends, { Material = Enum.Material.Brick })
		Build.Tube("PortalRim2", axisCFrame(center - out * 2.4, out), r + 3, 2, 2.6, 40, C.BrickAlt, ends, { Material = Enum.Material.Brick })
		-- Rusty bars and cross bars.
		for x = -r + 1.6, r - 1.6, 2.4 do
			local h = math.sqrt(math.max(r * r - x * x, 0)) * 2
			Build.Part({ Name = "Bar", Size = Vector3.new(0.6, h, 0.6), CFrame = CFrame.new(center + side * x - out * 0.5), Color = C.Rust, Material = Enum.Material.CorrodedMetal, Parent = ends })
		end
		for _, y in { -12, 0, 12 } do
			local w = math.sqrt(r * r - y * y) * 2
			Build.Part({ Name = "CrossBar", Size = Vector3.new(0.9, 0.9, w), CFrame = CFrame.new(center + Vector3.new(0, y, 0) - out * 0.5), Color = C.Rust, Material = Enum.Material.CorrodedMetal, Parent = ends })
		end
		-- The tunnel beyond: brick tube, a lit back wall and hanging lamps.
		local len = 40
		Build.Tube("BeyondTunnel", axisCFrame(center + out * (len / 2 + 1), out), r, len, 3, 32, C.BrickAlt, ends, { Material = Enum.Material.Brick, CastShadow = false })
		local back = center + out * (len + 1)
		Build.Part({ Name = "BeyondBack", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2 + 4, r * 2 + 4), CFrame = CFrame.new(back), Color = C.PortalBack:Lerp(C.BrickAlt, 0.5), Material = Enum.Material.Brick, Parent = ends })
		for k, depth in { 12, 28 } do
			local lampPos = center + out * depth + Vector3.new(0, r - 8, 0) + side * (if k == 1 then -5 else 6)
			Build.Part({ Name = "Cord", Size = Vector3.new(0.2, 6, 0.2), CFrame = CFrame.new(lampPos + Vector3.new(0, 3.6, 0)), Color = C.Rail, CanCollide = false, Parent = ends })
			Build.Part({ Name = "Shade", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 4, 4), CFrame = CFrame.new(lampPos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Rail, Material = Enum.Material.Metal, CanCollide = false, Parent = ends })
			local bulb = Build.Part({ Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = CFrame.new(lampPos), Color = C.PortalGlow, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = ends })
			local light = Instance.new("PointLight")
			light.Color = C.PortalGlow
			light.Range = 34
			light.Brightness = 1.4
			light.Shadows = true
			light.Parent = bulb
		end
		lightShaft(ends, center + out * 4, center - out * 50 - Vector3.new(0, r + 4, 0), r * 1.6, r * 2.6, C.PortalGlow, 0.6)
		-- Narrow enough to fit inside the arch, above the portal's rim.
		Build.Sign("DEEP SYSTEM \u{2022} USE DRAIN", CFrame.lookAt(Vector3.new(S.MaxX - 0.6, S.WallTopY + r + 4.5, CZ), Vector3.new(S.MinX, S.WallTopY + r + 4.5, CZ)), Vector2.new(26, 4.5), C.SignBack, C.SignText, ends)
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
		-- Clear of the brick pilasters (which stand 2.5 out from the wall)
		-- and of the side-tunnel rings, instead of running through them.
		local z = CZ + S.HalfWidth - r - 2.8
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

	-- Round side tunnels spilling murky water into the channel, chains
	-- hanging from the arch, and old barrels on the walkways.
	local extras = folder("Dressing", model)
	-- Halfway between the brick pilasters (every 64 studs from x 48), so
	-- the round tunnel rings don't cut into them.
	for _, spot in { { 80, -1 }, { 144, 1 }, { 208, -1 } } do
		local x, side = spot[1], spot[2]
		local wallZ = CZ + side * S.HalfWidth
		tunnelMouth(extras, Vector3.new(x, S.WalkwayY + 13, wallZ - side * 0.2), Vector3.new(0, 0, side), 9, C.BrickArch, S.WalkwayY, C.SewerWater:Lerp(C.PourWater, 0.4))
	end
	for x = S.MinX + 40, S.MaxX - 40, 56 do
		for _, dz in { -14, 12 } do
			if math.abs(x - CX) > U.ShaftRadius + 6 then
				chain(extras, Vector3.new(x + dz * 0.3, S.WallTopY + math.sqrt(S.HalfWidth ^ 2 - dz ^ 2) - 2, CZ + dz), 18 + (x % 3) * 6, C.Rust)
			end
		end
	end
	for i, spot in { { 60, -1 }, { 66, -1 }, { 176, 1 }, { 236, -1 }, { 320, 1 } } do
		local x, side = spot[1], spot[2]
		local z = CZ + side * (S.HalfWidth - 4)
		local col = if i % 2 == 0 then C.BarrelBlue else C.BarrelRust
		local b = Build.UprightCylinder("Barrel", Vector3.new(x, S.WalkwayY + 3, z - side * 1.2), 2.4, 6, col, extras, Enum.Material.CorrodedMetal)
		b.CanCollide = true
		Build.UprightCylinder("BarrelBand", Vector3.new(x, S.WalkwayY + 4.2, z - side * 1.2), 2.5, 0.8, C.BarrelBand, extras, Enum.Material.Metal)
	end

	-- Dark old brick everywhere, rusty painted pipes (plain materials: the
	-- generated rust texture made them look like red wood).
	for _, name in { "Pipes", "Ends" } do
		local f = model:FindFirstChild(name)
		if f then
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "Darkness" and d.Name ~= "Sign" and d.Material ~= Enum.Material.Brick and d.Material ~= Enum.Material.Neon and d:GetAttribute("Variant") == nil then
					d.Material = Enum.Material.Metal
				end
			end
		end
	end
	mark(model, { M.Brick, M.Metal, M.CorrodedMetal })

	-- Big friendly sign where you drop in (high up, so it shows early).
	Build.Sign("SEWER \u{2022} LEVEL 3", CFrame.lookAt(Vector3.new(CX + 16, S.WallTopY - 4, CZ - S.HalfWidth + 0.6), Vector3.new(CX + 16, S.WallTopY - 4, CZ)), Vector2.new(26, 5.5), C.SignBack, C.SignText, model)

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
	local sewer = buildSewer(root)
	if sewer then
		-- The sewer marks its bricks NoDress (so the general pass keeps
		-- them brick); the sewer's own brick texture still goes on.
		Dress.ApplyArea(sewer, "Sewer", true)
	end
	DeepBuilder.Build(root)
	Dress.Apply(root)

	root.Parent = workspace
	log("Underground built")
	return root
end

return UndergroundBuilder
