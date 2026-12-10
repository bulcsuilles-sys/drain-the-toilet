--!strict
-- The giant bathroom around the toilet. You are toy-sized: the room is an
-- ordinary, realistic bathroom (white subway tile, beige floor tiles, a
-- window with daylight, a sink and mirror, a bathtub with a shower
-- curtain, a red plunger on the floor), and tiny steel scaffolding with
-- stairs and catwalks climbs around the toilet like a miniature worksite.
--
-- Scale: the seat (about 160 studs up) is a real seat's 40 cm, so roughly
-- 4 studs per centimetre. Furniture follows that.
--
-- The walls and ceiling don't cast shadows, so the sun still lights the
-- room like daylight through a window.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Style = require(game:GetService("ReplicatedStorage").Shared.Style)
local Build = require(script.Parent.Build)
local Dress = require(script.Parent.Dress)

local BathroomBuilder = {}

local W = Config.World
local C = Style.Colors

local MIN_X, MAX_X = -560, 560
local MIN_Z, MAX_Z = -720, 236
local HEIGHT = 900 -- ceiling
local TILE_TOP = 600 -- subway tile height, warm paint above
local FLOOR = W.FloorY
local WALL_T = 20

local SEAT_TOP = W.BowlCenter.Y + W.RimTubeRadius + W.SeatThickness - 1

local function part(props: Build.PartProps): Part
	return Build.Part(props)
end

-- Splits a rectangle (x0..x1, z0..z1) into the pieces left over after
-- cutting out a square hole of half-size h centred on (cx, cz).
local function rectMinusHole(x0: number, x1: number, z0: number, z1: number, cx: number, cz: number, h: number): { { number } }
	local hx0, hx1, hz0, hz1 = cx - h, cx + h, cz - h, cz + h
	if x1 <= hx0 or x0 >= hx1 or z1 <= hz0 or z0 >= hz1 then
		return { { x0, x1, z0, z1 } }
	end
	local pieces = {}
	if z0 < hz0 then
		table.insert(pieces, { x0, x1, z0, hz0 })
	end
	if z1 > hz1 then
		table.insert(pieces, { x0, x1, hz1, z1 })
	end
	local mz0, mz1 = math.max(z0, hz0), math.min(z1, hz1)
	if x0 < hx0 then
		table.insert(pieces, { x0, hx0, mz0, mz1 })
	end
	if x1 > hx1 then
		table.insert(pieces, { hx1, x1, mz0, mz1 })
	end
	return pieces
end

---------------------------------------------------------------------------
-- Room shell
---------------------------------------------------------------------------

local FLOOR_TILE = 112
local GROUT = 2.4

local function buildFloor(parent: Instance)
	local floor = Instance.new("Model")
	floor.Name = "Floor"
	-- A square hole under the toilet for the drain pipe. The pedestal hides it.
	local hole = Config.Underground.DrainPipeRadius + 3
	local cx, cz = W.BowlCenter.X, W.BowlCenter.Z
	-- Grout bed underneath.
	for _, r in rectMinusHole(MIN_X, MAX_X, MIN_Z, MAX_Z, cx, cz, hole) do
		Build.Part({ Name = "Grout", Size = Vector3.new(r[2] - r[1], 4, r[4] - r[3]), CFrame = CFrame.new((r[1] + r[2]) / 2, FLOOR - 2.6, (r[3] + r[4]) / 2), Color = C.FloorGrout, Material = Enum.Material.SmoothPlastic, Parent = floor })
	end
	-- Big square tiles, each a slightly different shade like real stone.
	local rng = Random.new(7)
	for x = MIN_X, MAX_X - 0.01, FLOOR_TILE do
		for z = MAX_Z, MIN_Z + 0.01, -FLOOR_TILE do
			local x1 = math.min(x + FLOOR_TILE, MAX_X)
			local z0 = math.max(z - FLOOR_TILE, MIN_Z)
			local half = GROUT / 2
			for _, r in rectMinusHole(x + half, x1 - half, z0 + half, z - half, cx, cz, hole) do
				local shade = rng:NextNumber(-0.025, 0.025)
				local col = C.BathFloor
				Build.Part({
					Name = "Tile",
					Size = Vector3.new(r[2] - r[1], 2, r[4] - r[3]),
					CFrame = CFrame.new((r[1] + r[2]) / 2, FLOOR - 1, (r[3] + r[4]) / 2),
					Color = Color3.new(math.clamp(col.R + shade, 0, 1), math.clamp(col.G + shade, 0, 1), math.clamp(col.B + shade * 1.2, 0, 1)),
					Material = Enum.Material.SmoothPlastic,
					Reflectance = 0.04,
					Parent = floor,
				})
			end
		end
	end
	floor.Parent = parent
end

-- One wall. `cf` sits at floor level in the middle of the wall's inner
-- face, LookVector pointing into the room. `holes` are openings
-- {centre along the wall, bottom, width, height} (window, door).
local TILE_H, TILE_W = 40, 80 -- subway tiles, 2:1

local function buildWall(parent: Instance, name: string, cf: CFrame, length: number, holes: { { number } }, tileToCeiling: { number }?)
	local wall = Instance.new("Model")
	wall.Name = name
	-- Grout lines over a tiled block (wall-local x0..x1, y a..b): one
	-- horizontal line per row, and staggered joints between tiles.
	local function grout(x0: number, x1: number, a: number, b: number)
		local row = math.ceil((a - FLOOR) / TILE_H)
		local y = FLOOR + row * TILE_H
		while y < b - 0.5 do
			Build.Part({ Name = "Grout", Size = Vector3.new(x1 - x0, 1.2, 0.6), CFrame = cf * CFrame.new((x0 + x1) / 2, y, -0.2), Color = C.WallGrout, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, Parent = wall })
			y += TILE_H
		end
		local r0 = math.floor((a - FLOOR) / TILE_H)
		local r1 = math.ceil((b - FLOOR) / TILE_H) - 1
		for r = r0, r1 do
			local ya = math.max(a, FLOOR + r * TILE_H)
			local yb = math.min(b, FLOOR + (r + 1) * TILE_H)
			if yb - ya < 0.5 then
				continue
			end
			local offset = if r % 2 == 0 then 0 else TILE_W / 2
			local k = math.ceil((x0 + length / 2 - offset) / TILE_W)
			local x = -length / 2 + offset + k * TILE_W
			while x < x1 - 0.5 do
				if x > x0 + 0.5 then
					Build.Part({ Name = "Grout", Size = Vector3.new(1.2, yb - ya, 0.6), CFrame = cf * CFrame.new(x, (ya + yb) / 2, -0.2), Color = C.WallGrout, Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false, Parent = wall })
				end
				x += TILE_W
			end
		end
	end
	-- Cut the wall into vertical strips around the holes, and each strip
	-- into the tiled part and the painted part.
	local cuts = { -length / 2, length / 2 }
	for _, h in holes do
		table.insert(cuts, h[1] - h[3] / 2)
		table.insert(cuts, h[1] + h[3] / 2)
	end
	table.sort(cuts)
	local function addBlock(x0: number, x1: number, y0: number, y1: number)
		if x1 - x0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		local tileTop = TILE_TOP
		if tileToCeiling and x0 >= tileToCeiling[1] - 0.01 and x1 <= tileToCeiling[2] + 0.01 then
			tileTop = HEIGHT
		end
		local function block(a: number, b: number, tiled: boolean)
			if b - a < 0.05 then
				return
			end
			local p = part({
				Name = if tiled then "Tiles" else "Paint",
				Size = Vector3.new(x1 - x0, b - a, WALL_T),
				CFrame = cf * CFrame.new((x0 + x1) / 2, (a + b) / 2, WALL_T / 2),
				Color = if tiled then C.WallTile else C.WallPaint,
				Material = if tiled then Enum.Material.SmoothPlastic else Enum.Material.Plaster,
				Reflectance = if tiled then 0.06 else 0,
				CastShadow = false,
				Parent = wall,
			})
			p:SetAttribute("NoDress", true)
			if tiled then
				grout(x0, x1, a, b)
			end
		end
		block(y0, math.min(y1, tileTop), true)
		block(math.max(y0, tileTop), y1, false)
	end
	for i = 1, #cuts - 1 do
		local x0, x1 = cuts[i], cuts[i + 1]
		local mid = (x0 + x1) / 2
		local spans = { { FLOOR, HEIGHT } }
		for _, h in holes do
			if mid > h[1] - h[3] / 2 and mid < h[1] + h[3] / 2 then
				spans = { { FLOOR, h[2] }, { h[2] + h[4], HEIGHT } }
			end
		end
		for _, s in spans do
			addBlock(x0, x1, s[1], s[2])
		end
	end
	-- Bullnose trim on top of the tiles.
	local trim = part({
		Name = "TileTrim",
		Size = Vector3.new(length, 6, 3),
		CFrame = cf * CFrame.new(0, TILE_TOP + 3, -1.5),
		Color = C.WallTile,
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.05,
		CastShadow = false,
		Parent = wall,
	})
	trim:SetAttribute("NoDress", true)
	wall.Parent = parent
	return wall
end

local function buildCeiling(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Ceiling"
	local cx, cz = (MIN_X + MAX_X) / 2, (MIN_Z + MAX_Z) / 2
	part({
		Name = "Ceiling",
		Size = Vector3.new(MAX_X - MIN_X + WALL_T * 2, 16, MAX_Z - MIN_Z + WALL_T * 2),
		CFrame = CFrame.new(cx, HEIGHT + 8, cz),
		Color = C.Ceiling,
		Material = Enum.Material.Plaster,
		CastShadow = false,
		Parent = model,
	})
	-- Recessed downlights.
	for _, p in { Vector3.new(-280, 0, -360), Vector3.new(280, 0, -360), Vector3.new(-280, 0, 40), Vector3.new(300, 0, 40) } do
		local pos = Vector3.new(p.X, HEIGHT - 0.5, p.Z)
		Build.Part({ Name = "DownlightRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.5, 44, 44), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
		Build.Part({ Name = "Downlight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 34, 34), CFrame = CFrame.new(pos - Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.LightWarm, Material = Enum.Material.Neon, CastShadow = false, Parent = model })
	end
	-- The round glass ceiling lamp over the middle of the room.
	local lampPos = Vector3.new(0, HEIGHT - 26, -260)
	Build.Part({ Name = "LampBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 120, 120), CFrame = CFrame.new(lampPos + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.3, CastShadow = false, Parent = model })
	local globe = Build.Part({ Name = "LampGlobe", Shape = Enum.PartType.Ball, Size = Vector3.new(130, 70, 130), CFrame = CFrame.new(lampPos), Color = C.LightWarm, Material = Enum.Material.Neon, CastShadow = false, Parent = model })
	globe.Transparency = 0.05
	-- Air vent.
	local vent = Vector3.new(-40, HEIGHT - 0.6, 120)
	Build.Part({ Name = "Vent", Size = Vector3.new(110, 1.2, 60), CFrame = CFrame.new(vent), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	for i = -4, 4 do
		Build.Part({ Name = "VentSlat", Size = Vector3.new(96, 1.4, 2), CFrame = CFrame.new(vent + Vector3.new(0, -0.3, i * 5.6)), Color = C.Grout, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	end
	model.Parent = parent
end

---------------------------------------------------------------------------
-- Window and door
---------------------------------------------------------------------------

local WINDOW = { X = -300, Bottom = 400, Width = 250, Height = 360 }

local function buildWindow(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Window"
	local z = MAX_Z
	local cx = WINDOW.X
	local y0, y1 = WINDOW.Bottom, WINDOW.Bottom + WINDOW.Height
	local cy = (y0 + y1) / 2
	local frame = C.Skirting
	-- Bright daylight behind frosted glass.
	local light = Build.Part({ Name = "Daylight", Size = Vector3.new(WINDOW.Width, WINDOW.Height, 2), CFrame = CFrame.new(cx, cy, z + WALL_T - 2), Color = C.Daylight, Material = Enum.Material.Neon, CastShadow = false, Parent = model })
	local surface = Instance.new("SurfaceLight")
	surface.Face = Enum.NormalId.Front
	surface.Range = 60
	surface.Angle = 120
	surface.Brightness = 3
	surface.Color = C.Daylight
	surface.Parent = light
	light.CFrame = CFrame.lookAt(light.Position, light.Position - Vector3.zAxis)
	Build.Part({ Name = "Glass", Size = Vector3.new(WINDOW.Width, WINDOW.Height, 1), CFrame = CFrame.new(cx, cy, z + 6), Color = Color3.fromRGB(230, 240, 245), Material = Enum.Material.Glass, Transparency = 0.5, CastShadow = false, Parent = model })
	-- Frame, sash bar and a deep sill.
	local fw = 14
	for _, sx in { -1, 1 } do
		Build.Part({ Name = "Jamb", Size = Vector3.new(fw, WINDOW.Height + fw * 2, WALL_T + 6), CFrame = CFrame.new(cx + sx * (WINDOW.Width / 2 + fw / 2 - 2), cy, z + WALL_T / 2 - 3), Color = frame, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	end
	Build.Part({ Name = "Head", Size = Vector3.new(WINDOW.Width + fw * 2, fw, WALL_T + 6), CFrame = CFrame.new(cx, y1 + fw / 2 - 2, z + WALL_T / 2 - 3), Color = frame, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	Build.Part({ Name = "Sill", Size = Vector3.new(WINDOW.Width + fw * 3, 10, WALL_T + 30), CFrame = CFrame.new(cx, y0 - 3, z + WALL_T / 2 - 14), Color = frame, Material = Enum.Material.SmoothPlastic, Parent = model })
	Build.Part({ Name = "Sash", Size = Vector3.new(WINDOW.Width, 9, 6), CFrame = CFrame.new(cx, cy - 10, z + 4), Color = frame, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	-- A roller blind pulled a third of the way down.
	local blindH = WINDOW.Height * 0.32
	Build.Part({ Name = "Blind", Size = Vector3.new(WINDOW.Width - 6, blindH, 1), CFrame = CFrame.new(cx, y1 - blindH / 2, z - 2), Color = C.Blind, Material = Enum.Material.Fabric, CastShadow = false, Parent = model })
	Build.Part({ Name = "BlindBar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(WINDOW.Width - 2, 4, 4), CFrame = CFrame.new(cx, y1 - blindH, z - 2.5), Color = C.Blind, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	Build.Part({ Name = "BlindRoll", Shape = Enum.PartType.Cylinder, Size = Vector3.new(WINDOW.Width + 4, 12, 12), CFrame = CFrame.new(cx, y1 + 2, z - 5), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	model.Parent = parent
end

local DOOR = { X = 330, Width = 300, Height = 760 }

local function buildDoor(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Door"
	local z = MIN_Z
	local cx = DOOR.X
	-- The door, slightly open, swinging into the room.
	local hingeX = cx - DOOR.Width / 2
	local openAngle = math.rad(22)
	local doorCF = CFrame.new(hingeX, FLOOR, z) * CFrame.Angles(0, -openAngle, 0)
	Build.Part({ Name = "Leaf", Size = Vector3.new(DOOR.Width - 6, DOOR.Height - 4, 14), CFrame = doorCF * CFrame.new(DOOR.Width / 2, DOOR.Height / 2, 10), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, Parent = model })
	-- Raised panels.
	for _, py in { 0.28, 0.72 } do
		Build.Part({ Name = "Panel", Size = Vector3.new(DOOR.Width * 0.72, DOOR.Height * 0.36, 2), CFrame = doorCF * CFrame.new(DOOR.Width / 2, DOOR.Height * py, 17.5), Color = C.DoorPanel, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	end
	local knob = doorCF * CFrame.new(DOOR.Width - 34, 370, 24)
	Build.Part({ Name = "Rose", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 28, 28), CFrame = knob * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	Build.Part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.new(26, 26, 22), CFrame = knob * CFrame.new(0, 0, 6), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	-- Gap behind the open door: a dim hallway.
	Build.Part({ Name = "Hall", Size = Vector3.new(DOOR.Width, DOOR.Height, 2), CFrame = CFrame.new(cx, DOOR.Height / 2, z - WALL_T - 30), Color = C.Hall, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	-- Casing.
	for _, sx in { -1, 1 } do
		Build.Part({ Name = "Casing", Size = Vector3.new(16, DOOR.Height + 16, WALL_T + 8), CFrame = CFrame.new(cx + sx * (DOOR.Width / 2 + 6), (DOOR.Height + 16) / 2, z - WALL_T / 2 + 4), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	end
	Build.Part({ Name = "Casing", Size = Vector3.new(DOOR.Width + 28, 16, WALL_T + 8), CFrame = CFrame.new(cx, DOOR.Height + 8, z - WALL_T / 2 + 4), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
	model.Parent = parent
end

---------------------------------------------------------------------------
-- Furniture
---------------------------------------------------------------------------

-- Vanity unit, basin, tap and mirror on the left wall.
local function buildSink(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Sink"
	local wallX = MIN_X
	local depth, width, height = 200, 300, 330
	local cz = -170
	local cx = wallX + depth / 2
	-- Cabinet with two doors and a plinth.
	part({ Name = "Cabinet", Size = Vector3.new(depth - 10, height - 30, width), CFrame = CFrame.new(cx - 5, FLOOR + 14 + (height - 30) / 2, cz), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, Parent = model })
	Build.Part({ Name = "Plinth", Size = Vector3.new(depth - 24, 14, width - 16), CFrame = CFrame.new(cx - 12, FLOOR + 7, cz), Color = C.Grout, Material = Enum.Material.SmoothPlastic, Parent = model })
	for _, sz in { -1, 1 } do
		Build.Part({ Name = "DoorGap", Size = Vector3.new(1, height - 60, 1.2), CFrame = CFrame.new(cx + depth / 2 - 9.6, FLOOR + 14 + (height - 30) / 2, cz), Color = C.Grout, Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = model })
		Build.Part({ Name = "Handle", Size = Vector3.new(4, 50, 5), CFrame = CFrame.new(cx + depth / 2 - 8, FLOOR + height - 60, cz + sz * 16), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.3, Parent = model })
	end
	-- Countertop and basin.
	local topY = FLOOR + height
	Build.Part({ Name = "Counter", Size = Vector3.new(depth + 10, 14, width + 16), CFrame = CFrame.new(cx, topY - 7, cz), Color = C.Porcelain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, Parent = model })
	Build.Part({ Name = "Basin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 120, 170), CFrame = CFrame.new(cx + 6, topY + 0.5, cz) * CFrame.Angles(0, 0, math.pi / 2), Color = C.PorcelainShade, Material = Enum.Material.SmoothPlastic, Reflectance = 0.1, CastShadow = false, Parent = model })
	Build.Part({ Name = "Plughole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.2, 14, 14), CFrame = CFrame.new(cx + 6, topY + 0.6, cz) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, CastShadow = false, Parent = model })
	-- Tap.
	local tapBase = Vector3.new(wallX + 30, topY, cz)
	Build.UprightCylinder("TapBody", tapBase + Vector3.new(0, 30, 0), 9, 60, C.Chrome, model, Enum.Material.Metal)
	Build.Part({ Name = "Spout", Shape = Enum.PartType.Cylinder, Size = Vector3.new(50, 10, 10), CFrame = CFrame.new(tapBase + Vector3.new(25, 56, 0)), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	Build.Part({ Name = "Lever", Size = Vector3.new(30, 5, 6), CFrame = CFrame.new(tapBase + Vector3.new(4, 66, 0)) * CFrame.Angles(0, 0, math.rad(18)), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	-- Soap pump bottle and a cup of toothbrushes.
	local soap = Vector3.new(wallX + 44, topY, cz + 115)
	Build.UprightCylinder("Soap", soap + Vector3.new(0, 30, 0), 16, 60, C.Soap, model, Enum.Material.Glass).Transparency = 0.15
	Build.UprightCylinder("Pump", soap + Vector3.new(0, 68, 0), 5, 16, C.Skirting, model)
	Build.Part({ Name = "Nozzle", Size = Vector3.new(16, 4, 4), CFrame = CFrame.new(soap + Vector3.new(6, 76, 0)), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, Parent = model })
	local cup = Vector3.new(wallX + 44, topY, cz - 118)
	Build.UprightCylinder("Cup", cup + Vector3.new(0, 22, 0), 13, 44, C.Cup, model, Enum.Material.SmoothPlastic)
	for i, col in { C.BrushA, C.BrushB } do
		local tilt = if i == 1 then -0.18 else 0.2
		Build.Part({ Name = "Toothbrush", Size = Vector3.new(4, 90, 4), CFrame = CFrame.new(cup + Vector3.new(0, 60, (i - 1.5) * 8)) * CFrame.Angles(tilt, 0, tilt * 0.6), Color = col, Material = Enum.Material.SmoothPlastic, Parent = model })
	end
	-- Mirror with a thin frame.
	local mirrorY = topY + 70 + 180
	Build.Part({ Name = "MirrorFrame", Size = Vector3.new(4, 360, width - 10), CFrame = CFrame.new(wallX + 2, mirrorY, cz), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.2, CastShadow = false, Parent = model })
	Build.Part({ Name = "Mirror", Size = Vector3.new(2, 348, width - 22), CFrame = CFrame.new(wallX + 4.5, mirrorY, cz), Color = C.Mirror, Material = Enum.Material.Glass, Reflectance = 0.55, CastShadow = false, Parent = model })
	-- Towel ring beside it.
	local ring = Vector3.new(wallX + 6, topY + 150, cz + width / 2 + 90)
	Build.Torus("TowelRing", ring, 26, 2.2, 20, C.Chrome, model, Enum.Material.Metal, 0.3):PivotTo(CFrame.new(ring) * CFrame.Angles(0, 0, math.pi / 2))
	Build.Part({ Name = "HandTowel", Size = Vector3.new(10, 150, 80), CFrame = CFrame.new(ring + Vector3.new(8, -90, 0)), Color = C.Towel, Material = Enum.Material.Fabric, Parent = model })
	model.Parent = parent
	return topY, cx, cz, depth, width
end

-- Bathtub along the right wall with a shower and a half-drawn curtain.
local function buildTub(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Bathtub"
	local x0, x1 = MAX_X - 280, MAX_X
	local z0, z1 = -420, MAX_Z
	local h = 220
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local rim = 18
	-- Apron (front panel) and rims.
	Build.Part({ Name = "Apron", Size = Vector3.new(rim, h, z1 - z0), CFrame = CFrame.new(x0 + rim / 2, FLOOR + h / 2, cz), Color = C.Porcelain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, Parent = model })
	Build.Part({ Name = "Rim", Size = Vector3.new(x1 - x0, 12, rim), CFrame = CFrame.new(cx, FLOOR + h - 6, z0 + rim / 2), Color = C.Porcelain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, Parent = model })
	Build.Part({ Name = "Rim", Size = Vector3.new(x1 - x0, 12, rim), CFrame = CFrame.new(cx, FLOOR + h - 6, z1 - rim / 2), Color = C.Porcelain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, Parent = model })
	Build.Part({ Name = "Rim", Size = Vector3.new(rim, 12, z1 - z0), CFrame = CFrame.new(x1 - rim / 2, FLOOR + h - 6, cz), Color = C.Porcelain, Material = Enum.Material.SmoothPlastic, Reflectance = 0.08, Parent = model })
	Build.Part({ Name = "Inside", Size = Vector3.new(x1 - x0 - rim * 2, h - 40, z1 - z0 - rim * 2), CFrame = CFrame.new(cx, FLOOR + (h - 40) / 2, cz), Color = C.PorcelainShade, Material = Enum.Material.SmoothPlastic, Parent = model })
	-- Bath tap and shower on the back wall.
	local tap = Vector3.new(cx + 40, FLOOR + h + 50, z1 - 8)
	Build.Part({ Name = "BathSpout", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 12, 12), CFrame = CFrame.new(tap) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	Build.Part({ Name = "Valve", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 40, 40), CFrame = CFrame.new(tap + Vector3.new(0, 120, 6)) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	local riserTop = Vector3.new(cx + 40, FLOOR + 760, z1 - 8)
	Build.UprightCylinder("ShowerRiser", riserTop - Vector3.new(0, 200, 0), 4, 400, C.Chrome, model, Enum.Material.Metal)
	Build.Part({ Name = "ShowerArm", Size = Vector3.new(6, 6, 60), CFrame = CFrame.new(riserTop + Vector3.new(0, 0, -30)), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	Build.Part({ Name = "ShowerHead", Shape = Enum.PartType.Cylinder, Size = Vector3.new(10, 44, 44), CFrame = CFrame.new(riserTop + Vector3.new(0, -6, -60)) * CFrame.Angles(math.rad(-30), 0, math.pi / 2), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	-- Curved shower rail and the curtain bunched up near the back.
	local railY = FLOOR + 820
	Build.Part({ Name = "CurtainRail", Shape = Enum.PartType.Cylinder, Size = Vector3.new(z1 - z0, 6, 6), CFrame = CFrame.new(x0 + 4, railY, cz) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	Build.Part({ Name = "CurtainRailEnd", Size = Vector3.new(x1 - x0, 6, 6), CFrame = CFrame.new(cx, railY, z0 + 3), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.4, Parent = model })
	local folds = 9
	local curtainW = 260
	for i = 0, folds - 1 do
		local z = z1 - 20 - i * curtainW / folds
		local wobble = if i % 2 == 0 then 6 else -6
		Build.Part({ Name = "Curtain", Size = Vector3.new(3, railY - FLOOR - h - 40, curtainW / folds + 6), CFrame = CFrame.new(x0 + 4 + wobble, (railY + FLOOR + h + 40) / 2 - 6, z) * CFrame.Angles(0, if i % 2 == 0 then 0.35 else -0.35, 0), Color = C.Curtain, Material = Enum.Material.Fabric, CastShadow = false, Parent = model })
	end
	-- A folded towel hanging over the tub edge.
	Build.Part({ Name = "Towel", Size = Vector3.new(10, 120, 120), CFrame = CFrame.new(x0 - 4, FLOOR + h - 50, z0 + 140), Color = C.Towel, Material = Enum.Material.Fabric, Parent = model })
	Build.Part({ Name = "Towel", Size = Vector3.new(rim + 12, 8, 120), CFrame = CFrame.new(x0 + rim / 2, FLOOR + h + 4, z0 + 140), Color = C.Towel, Material = Enum.Material.Fabric, Parent = model })
	model.Parent = parent
	return h, x0
end

-- Toilet roll on a chrome floor stand, beside the toilet.
local function buildPaperStand(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "ToiletPaper"
	local base = Vector3.new(-300, FLOOR, 120)
	Build.UprightCylinder("Foot", base + Vector3.new(0, 3, 0), 46, 6, C.Chrome, model, Enum.Material.Metal)
	Build.UprightCylinder("Pole", base + Vector3.new(0, 150, 0), 5, 300, C.Chrome, model, Enum.Material.Metal)
	local rollCenter = base + Vector3.new(0, 210, -50)
	Build.Part({ Name = "Arm", Size = Vector3.new(8, 8, 60), CFrame = CFrame.new(base + Vector3.new(0, 210, -26)), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	Build.Part({ Name = "Roll", Shape = Enum.PartType.Cylinder, Size = Vector3.new(110, 100, 100), CFrame = CFrame.new(rollCenter) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = C.PaperRoll, Material = Enum.Material.Fabric, Parent = model })
	Build.Part({ Name = "Core", Shape = Enum.PartType.Cylinder, Size = Vector3.new(111, 36, 36), CFrame = CFrame.new(rollCenter), Color = C.Cardboard, Material = Enum.Material.Cardboard, Parent = model })
	Build.Part({ Name = "Sheet", Size = Vector3.new(104, 90, 1.5), CFrame = CFrame.new(rollCenter + Vector3.new(0, -45, -50)), Color = C.PaperRoll, Material = Enum.Material.Fabric, Parent = model })
	-- Spare rolls stacked on the floor.
	for i, p in { Vector3.new(-440, 0, 90), Vector3.new(-440, 0, 196), Vector3.new(-440, 100, 143) } do
		local c = p + Vector3.new(0, FLOOR + 50, 0)
		Build.Part({ Name = "Spare" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(110, 100, 100), CFrame = CFrame.new(c), Color = C.PaperRoll, Material = Enum.Material.Fabric, Parent = model })
	end
	model.Parent = parent
end

-- The famous red plunger, giant from where you stand.
local function buildPlunger(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Plunger"
	local base = Vector3.new(230, FLOOR, -480)
	Build.Part({ Name = "Cup", Shape = Enum.PartType.Ball, Size = Vector3.new(150, 130, 150), CFrame = CFrame.new(base + Vector3.new(0, 2, 0)), Color = C.PlungerRed, Material = Enum.Material.Rubber, Reflectance = 0.05, Parent = model })
	Build.UprightCylinder("Flare", base + Vector3.new(0, 4, 0), 80, 8, C.PlungerRed, model, Enum.Material.Rubber)
	Build.Part({ Name = "CupFloor", Size = Vector3.new(170, 4, 170), CFrame = CFrame.new(base - Vector3.new(0, 2.5, 0)), Color = C.BathFloor, Transparency = 1, Parent = model })
	-- Wooden handle leaning back against the wall side.
	local tilt = CFrame.Angles(math.rad(-16), 0, math.rad(10))
	local handle = CFrame.new(base + Vector3.new(0, 66, 0)) * tilt
	Build.Part({ Name = "Handle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(420, 22, 22), CFrame = handle * CFrame.new(0, 210, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.Wood, Material = Enum.Material.Wood, Parent = model })
	Build.Part({ Name = "Neck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 34, 34), CFrame = handle * CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.PlungerRed, Material = Enum.Material.Rubber, Parent = model })
	model.Parent = parent
end

local function buildMat(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "BathMat"
	local center = Vector3.new(40, FLOOR + 1.5, -300)
	Build.Part({ Name = "Mat", Size = Vector3.new(170, 3, 240), CFrame = CFrame.new(center) * CFrame.Angles(0, math.rad(8), 0), Color = C.BathMat, Material = Enum.Material.Fabric, Parent = model })
	model.Parent = parent
end

-- Light switch, socket and a towel rail on the walls.
local function buildWallBits(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "WallBits"
	local sw = CFrame.new(MIN_X + 1, FLOOR + 440, -470)
	Build.Part({ Name = "SwitchPlate", Size = Vector3.new(3, 46, 30), CFrame = sw, Color = C.Skirting, Material = Enum.Material.SmoothPlastic, Parent = model })
	Build.Part({ Name = "Switch", Size = Vector3.new(4, 16, 9), CFrame = sw * CFrame.new(1.5, 0, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color = C.Skirting, Material = Enum.Material.SmoothPlastic, Parent = model })
	-- Towel bar on the back wall between the window and the toilet.
	local bar = Vector3.new(-100, FLOOR + 470, MAX_Z - 14)
	Build.Part({ Name = "TowelBar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(170, 6, 6), CFrame = CFrame.new(bar), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	for _, sx in { -1, 1 } do
		Build.Part({ Name = "Bracket", Size = Vector3.new(6, 6, 14), CFrame = CFrame.new(bar + Vector3.new(sx * 82, 0, 7)), Color = C.Chrome, Material = Enum.Material.Metal, Parent = model })
	end
	Build.Part({ Name = "Towel", Size = Vector3.new(110, 150, 6), CFrame = CFrame.new(bar + Vector3.new(0, -70, -3)), Color = C.Towel, Material = Enum.Material.Fabric, Parent = model })
	Build.Part({ Name = "WashCloth", Size = Vector3.new(50, 60, 7), CFrame = CFrame.new(bar + Vector3.new(0, -30, -6)), Color = C.Skirting, Material = Enum.Material.Fabric, Parent = model })
	-- Water supply: chrome pipe from the floor up into the tank's side.
	local frontZ = W.BowlCenter.Z + W.SeatOuterRadius + 14
	local tankY = W.BowlCenter.Y - 24 + 40
	local px = W.BowlCenter.X + W.TankWidth / 2 + 46
	local pz = frontZ + W.TankDepth / 2 + 30
	Build.UprightCylinder("SupplyPipe", Vector3.new(px, (FLOOR + tankY) / 2, pz), 4, tankY - FLOOR, C.Chrome, model, Enum.Material.Metal)
	Build.Part({ Name = "SupplyElbow", Size = Vector3.new(48, 8, 8), CFrame = CFrame.new(px - 22, tankY, pz), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	Build.Part({ Name = "ShutOff", Shape = Enum.PartType.Cylinder, Size = Vector3.new(12, 20, 20), CFrame = CFrame.new(px, FLOOR + 60, pz - 8) * CFrame.Angles(0, math.pi / 2, 0), Color = C.Chrome, Material = Enum.Material.Metal, Reflectance = 0.35, Parent = model })
	model.Parent = parent
end

---------------------------------------------------------------------------
-- Tiny steel scaffolding around the toilet
---------------------------------------------------------------------------

local function buildScaffold(parent: Instance, sinkTop: number, sinkFrontX: number, sinkZ: number, tubTop: number, tubX: number)
	local model = Instance.new("Model")
	model.Name = "Scaffold"
	local steel = C.Scaffold
	local deck = C.ScaffoldDeck
	local y = SEAT_TOP
	local function legsUnder(a: Vector3, b: Vector3, every: number)
		local n = math.max(1, math.floor((b - a).Magnitude / every))
		for i = 0, n do
			Build.ScaffoldLeg(a:Lerp(b, i / n) - Vector3.new(0, 0.6, 0), FLOOR, steel, model, 2.5)
		end
	end

	-- West: off the seat's left side, a catwalk to a landing, then stairs
	-- up along the front of the sink and a short bridge onto its counter.
	local seatW = Vector3.new(W.BowlCenter.X - W.SeatOuterRadius + 6, y, W.BowlCenter.Z - 30)
	local landingW = Vector3.new(-300, y, -40)
	Build.Catwalk(seatW, landingW, 9, steel, deck, model, { Name = "CatwalkWest" })
	legsUnder(seatW + Vector3.new(-8, 0, 0), landingW, 30)
	Build.Part({ Name = "Deck", Size = Vector3.new(14, 0.6, 14), CFrame = CFrame.new(landingW + Vector3.new(-3, -0.3, -4)), Color = deck, Material = Enum.Material.DiamondPlate, Parent = model })
	local stairTop = Vector3.new(sinkFrontX + 12, sinkTop, sinkZ - 90)
	Build.Stairs(landingW + Vector3.new(-4, 0, -10), stairTop, 8, steel, model, { StepColor = deck })
	legsUnder(landingW + Vector3.new(-4, 0, -10), stairTop, 40)
	Build.Catwalk(stairTop + Vector3.new(4, 0, -4), Vector3.new(sinkFrontX - 22, sinkTop, sinkZ - 94), 8, steel, deck, model, { Name = "CounterBridge" })
	Build.ScaffoldLeg(stairTop - Vector3.new(0, 0.6, 0), FLOOR, steel, model, 2.5)
	Build.Railing(landingW + Vector3.new(-10, 0, 3), landingW + Vector3.new(4, 0, 3), 3.4, steel, model)

	-- A stair tower from the floor up to the west catwalk, so the little
	-- worksite reads from the ground.
	local towerMid = Vector3.new(-210, y - 50, -200)
	Build.Stairs(Vector3.new(-210, FLOOR + 0.5, -340), towerMid, 8, steel, model, { StepColor = deck })
	Build.Stairs(towerMid + Vector3.new(0, 0, 6), Vector3.new(-210, y, -41), 8, steel, model, { StepColor = deck })
	legsUnder(towerMid, Vector3.new(-210, y, -46), 30)
	Build.ScaffoldLeg(towerMid - Vector3.new(0, 0.6, 0), FLOOR, steel, model, 3)

	-- East: from the seat's right side down a short flight to a long
	-- catwalk running across to the bathtub rim.
	local seatE = Vector3.new(W.BowlCenter.X + W.SeatOuterRadius - 6, y, W.BowlCenter.Z - 36)
	local eastLanding = Vector3.new(170, y, -60)
	Build.Catwalk(seatE, eastLanding, 9, steel, deck, model, { Name = "CatwalkEast" })
	legsUnder(seatE + Vector3.new(8, 0, 0), eastLanding, 30)
	local tubEdge = Vector3.new(tubX + 6, tubTop, -150)
	Build.Stairs(eastLanding + Vector3.new(4, 0, -4), tubEdge, 8, steel, model, { StepColor = deck })
	legsUnder(eastLanding, tubEdge, 40)

	-- Front: a curved catwalk on the floor around the pedestal, with its
	-- railing, like a viewing deck (out of reach, pure set dressing).
	local ringY = FLOOR + 22
	local ringR = 92
	local steps = 18
	for i = 0, steps - 1 do
		local a0 = math.rad(200 + i * 140 / steps)
		local a1 = math.rad(200 + (i + 1) * 140 / steps)
		local p0 = Vector3.new(math.cos(a0) * ringR, ringY, math.sin(a0) * ringR)
		local p1 = Vector3.new(math.cos(a1) * ringR, ringY, math.sin(a1) * ringR)
		local mid = (p0 + p1) / 2
		Build.Part({ Name = "RingDeck", Size = Vector3.new(14, 0.6, (p1 - p0).Magnitude + 0.4), CFrame = CFrame.lookAt(mid, p1), Color = deck, Material = Enum.Material.DiamondPlate, CanCollide = false, Parent = model })
		Build.Railing(p0 + (p0 - Vector3.new(0, ringY, 0)).Unit * 7, p1 + (p1 - Vector3.new(0, ringY, 0)).Unit * 7, 3.4, steel, model, { Solid = false })
		if i % 3 == 0 then
			Build.ScaffoldLeg(mid - Vector3.new(0, 0.6, 0), FLOOR, steel, model, 2.5)
		end
	end
	model.Parent = parent
end

function BathroomBuilder.Build()
	local existing = workspace:FindFirstChild("Bathroom")
	if existing then
		existing:Destroy()
	end
	local bathroom = Instance.new("Model")
	bathroom.Name = "Bathroom"

	buildFloor(bathroom)
	-- Walls: back (behind the tank, with the window), left (sink), right
	-- (bathtub, tiled to the ceiling), front (door).
	local lenX = MAX_X - MIN_X
	local lenZ = MAX_Z - MIN_Z
	local midX = (MIN_X + MAX_X) / 2
	local midZ = (MIN_Z + MAX_Z) / 2
	buildWall(bathroom, "BackWall", CFrame.lookAt(Vector3.new(midX, FLOOR, MAX_Z), Vector3.new(midX, FLOOR, MAX_Z - 1)), lenX, {
		{ WINDOW.X - midX, WINDOW.Bottom, WINDOW.Width, WINDOW.Height },
	}, { MAX_X - 300 - midX, MAX_X - midX })
	buildWall(bathroom, "LeftWall", CFrame.lookAt(Vector3.new(MIN_X, FLOOR, midZ), Vector3.new(MIN_X + 1, FLOOR, midZ)), lenZ, {})
	buildWall(bathroom, "RightWall", CFrame.lookAt(Vector3.new(MAX_X, FLOOR, midZ), Vector3.new(MAX_X - 1, FLOOR, midZ)), lenZ, {}, { -(MAX_Z - midZ) - 1, (MAX_Z - midZ) + 1 })
	buildWall(bathroom, "FrontWall", CFrame.lookAt(Vector3.new(midX, FLOOR, MIN_Z), Vector3.new(midX, FLOOR, MIN_Z + 1)), lenX, {
		{ -(DOOR.X - midX), FLOOR, DOOR.Width, DOOR.Height },
	})
	buildCeiling(bathroom)
	buildWindow(bathroom)
	buildDoor(bathroom)
	local sinkTop, sinkX, sinkZ, sinkDepth = buildSink(bathroom)
	local tubTop, tubX = buildTub(bathroom)
	buildPaperStand(bathroom)
	buildPlunger(bathroom)
	buildMat(bathroom)
	buildWallBits(bathroom)
	buildScaffold(bathroom, sinkTop, sinkX + sinkDepth / 2, sinkZ, tubTop, tubX)

	-- Built with the sink on -X; mirror it so, seen from the seat (looking
	-- at the tank), the sink is on the left and the bathtub on the right,
	-- like the reference picture.
	for _, d in bathroom:GetDescendants() do
		if d:IsA("BasePart") then
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = d.CFrame:GetComponents()
			d.CFrame = CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
		end
	end

	Dress.ApplyNamed(bathroom, "Bathroom")
	bathroom.Parent = workspace
end

return BathroomBuilder
