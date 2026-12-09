--!strict
-- The giant bathroom around the toilet: checkered tile floor, two tiled walls
-- (open sky above, no ceiling), a toilet paper roll and a bath mat.
-- Purely decoration for Phase 1; later phases can hang secrets off it.

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Style = require(game:GetService("ReplicatedStorage").Shared.Style)
local Build = require(script.Parent.Build)

local BathroomBuilder = {}

local W = Config.World
local C = Style.Colors
local M = Style.Materials

local TILE = 56
local GROUT = 2.5
local MIN_X, MAX_X = -620, 620
local MIN_Z, MAX_Z = -760, 480
local WALL_HEIGHT = 760
local WAINSCOT = 300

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

local function buildFloor(parent: Instance)
	local floor = Instance.new("Model")
	floor.Name = "Floor"
	local y = W.FloorY
	-- A square hole under the toilet for the drain pipe to go through.
	-- The pedestal hides it.
	local cx, cz = W.BowlCenter.X, W.BowlCenter.Z
	local hole = Config.Underground.DrainPipeRadius + 3
	-- Grout bed underneath.
	for _, r in rectMinusHole(MIN_X, MAX_X, MIN_Z, MAX_Z, cx, cz, hole) do
		Build.Part({
			Name = "Grout",
			Size = Vector3.new(r[2] - r[1], 4, r[4] - r[3]),
			CFrame = CFrame.new((r[1] + r[2]) / 2, y - 2.6, (r[3] + r[4]) / 2),
			Color = C.Grout,
			Material = M.Floor,
			Parent = floor,
		})
	end
	local nx = math.floor((MAX_X - MIN_X) / TILE)
	local nz = math.floor((MAX_Z - MIN_Z) / TILE)
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			local cxTile = MIN_X + (ix + 0.5) * TILE
			local czTile = MIN_Z + (iz + 0.5) * TILE
			local half = (TILE - GROUT) / 2
			for _, r in rectMinusHole(cxTile - half, cxTile + half, czTile - half, czTile + half, cx, cz, hole) do
				Build.Part({
					Name = "Tile",
					Size = Vector3.new(r[2] - r[1], 2, r[4] - r[3]),
					CFrame = CFrame.new((r[1] + r[2]) / 2, y - 1, (r[3] + r[4]) / 2),
					Color = if (ix + iz) % 2 == 0 then C.FloorA else C.FloorB,
					Material = M.Floor,
					Reflectance = 0.04,
					Parent = floor,
				})
			end
		end
	end
	floor.Parent = parent
end

-- A wall along X (at z = zPos) or along Z (at x = xPos).
local function buildWall(parent: Instance, name: string, alongX: boolean, fixed: number, from: number, to: number, facing: number)
	local wall = Instance.new("Model")
	wall.Name = name
	local length = to - from
	local mid = (from + to) / 2
	local thickness = 16

	local function place(along: number, y: number, inset: number): CFrame
		if alongX then
			return CFrame.new(along, y, fixed - facing * inset)
		end
		return CFrame.new(fixed - facing * inset, y, along)
	end
	local function size(len: number, h: number, depth: number): Vector3
		if alongX then
			return Vector3.new(len, h, depth)
		end
		return Vector3.new(depth, h, len)
	end

	-- Painted upper wall and backing.
	Build.Part({
		Name = "Back",
		Size = size(length, WALL_HEIGHT, thickness),
		CFrame = place(mid, W.FloorY + WALL_HEIGHT / 2, -thickness / 2),
		Color = C.WallPaint,
		Material = M.Wall,
		Parent = wall,
	})
	-- Grout behind the tiles.
	Build.Part({
		Name = "TileGrout",
		Size = size(length, WAINSCOT, 1),
		CFrame = place(mid, W.FloorY + WAINSCOT / 2, 0.5),
		Color = C.Grout,
		Material = M.Wall,
		Parent = wall,
	})
	-- Tiles.
	local tile = 50
	local cols = math.floor(length / tile)
	local rows = math.floor(WAINSCOT / tile)
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			Build.Part({
				Name = "WallTile",
				Size = size(tile - 2, tile - 2, 1.4),
				CFrame = place(from + (c + 0.5) * tile, W.FloorY + (r + 0.5) * tile, 1.2),
				Color = if (c + r) % 2 == 0 then C.WallTile else C.WallTileAlt,
				Material = M.Wall,
				Reflectance = 0.05,
				Parent = wall,
			})
		end
	end
	-- Trim on top of the tiles and a skirting board at the floor.
	Build.Part({
		Name = "TileTrim",
		Size = size(length, 8, 5),
		CFrame = place(mid, W.FloorY + WAINSCOT + 3, 2.5),
		Color = C.Skirting,
		Material = M.Wall,
		Parent = wall,
	})
	Build.Part({
		Name = "Skirting",
		Size = size(length, 10, 4),
		CFrame = place(mid, W.FloorY + 5, 2),
		Color = C.Skirting,
		Material = M.Wall,
		Parent = wall,
	})
	wall.Parent = parent
end

local function buildPaperRoll(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "ToiletPaper"
	local wallX = MIN_X
	local center = Vector3.new(wallX + 70, W.FloorY + 380, 40)
	-- Chrome holder arms.
	for _, dz in { -62, 62 } do
		Build.Part({
			Name = "Arm",
			Size = Vector3.new(70, 8, 8),
			CFrame = CFrame.new(wallX + 35, center.Y, center.Z + dz),
			Color = C.Chrome,
			Material = M.Chrome,
			Reflectance = 0.35,
			Parent = model,
		})
	end
	Build.Part({
		Name = "Rod",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(132, 8, 8),
		CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.Chrome,
		Material = M.Chrome,
		Reflectance = 0.35,
		Parent = model,
	})
	-- The roll and its cardboard core.
	Build.Part({
		Name = "Roll",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(112, 96, 96),
		CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi / 2, 0),
		Color = C.PaperRoll,
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	-- A sheet hanging down the front.
	Build.Part({
		Name = "Sheet",
		Size = Vector3.new(1.5, 150, 110),
		CFrame = CFrame.new(center + Vector3.new(48, -75, 0)),
		Color = C.PaperRoll,
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	model.Parent = parent
end

local function buildBathMat(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "BathMat"
	local center = Vector3.new(W.BowlCenter.X, W.FloorY + 1.5, W.BowlCenter.Z - 210)
	local length, depth = 220, 110
	Build.Part({
		Name = "Mat",
		Size = Vector3.new(length - depth, 3, depth),
		CFrame = CFrame.new(center),
		Color = C.BathMat,
		Material = M.Fabric,
		Parent = model,
	})
	for _, sx in { -1, 1 } do
		Build.UprightCylinder("End", center + Vector3.new(sx * (length - depth) / 2, 0, 0), depth / 2, 3, C.BathMat, model, M.Fabric)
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
	bathroom.Parent = workspace

	buildFloor(bathroom)
	-- Back wall behind the tank (faces -Z), left wall (faces +X).
	buildWall(bathroom, "BackWall", true, MAX_Z, MIN_X, MAX_X, 1)
	buildWall(bathroom, "LeftWall", false, MIN_X, MIN_Z, MAX_Z, -1)
	buildPaperRoll(bathroom)
	buildBathMat(bathroom)
end

return BathroomBuilder
