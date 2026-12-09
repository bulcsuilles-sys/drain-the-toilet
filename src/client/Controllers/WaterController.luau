--!strict
-- Draws the toilet water on this player's screen and keeps it moving:
--   * the surface follows the lobby's drain progress smoothly
--   * foam spiral arms swirl around a dark vortex in the middle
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
local duckOffsets: { CFrame } = {}

local currentDepth = WaterCfg.StartDepth
local rotation = 0
local swirlBoost = 0
local sizedRadius = -1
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

local function buildDuck()
	local S = 1.8 -- duck scale; a default character is about 5 studs tall
	local function add(name: string, shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3)
		local part = newPart(name, shape, color, 0)
		part.Size = size * S
		part.CastShadow = true
		part.Reflectance = 0.04
		table.insert(duckParts, part)
		table.insert(duckOffsets, CFrame.new(offset.Position * S) * offset.Rotation)
	end
	-- The duck faces -Z.
	add("DuckBody", Enum.PartType.Ball, Vector3.one * 9, CFrame.new(0, 0, 0), C.Duck)
	add("DuckChest", Enum.PartType.Ball, Vector3.one * 7.4, CFrame.new(0, 0.6, -2), C.Duck)
	add("DuckTail", Enum.PartType.Ball, Vector3.one * 4.2, CFrame.new(0, 2.2, 4), C.Duck)
	add("DuckHead", Enum.PartType.Ball, Vector3.one * 6, CFrame.new(0, 5.2, -2.8), C.Duck)
	add("DuckBeak", Enum.PartType.Block, Vector3.new(2.8, 0.9, 2.6), CFrame.new(0, 4.6, -6.2), C.DuckBeak)
	add("DuckBeakTop", Enum.PartType.Block, Vector3.new(2.6, 0.7, 2.3), CFrame.new(0, 5.3, -6.0) * CFrame.Angles(math.rad(8), 0, 0), C.DuckBeak)
	add("DuckEyeL", Enum.PartType.Ball, Vector3.one * 1.1, CFrame.new(-1.6, 6.1, -5.2), C.Eye)
	add("DuckEyeR", Enum.PartType.Ball, Vector3.one * 1.1, CFrame.new(1.6, 6.1, -5.2), C.Eye)
	add("DuckWingL", Enum.PartType.Ball, Vector3.new(2.4, 2.4, 2.4) * 2, CFrame.new(-3.4, 0.8, 0.6), C.Duck:Lerp(C.DuckBeak, 0.12))
	add("DuckWingR", Enum.PartType.Ball, Vector3.new(2.4, 2.4, 2.4) * 2, CFrame.new(3.4, 0.8, 0.6), C.Duck:Lerp(C.DuckBeak, 0.12))
end

local function build()
	local old = workspace:FindFirstChild("LocalWater")
	if old then
		old:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "LocalWater"
	folder.Parent = workspace

	surface = newPart("Surface", Enum.PartType.Cylinder, C.Water, 0.28, Enum.Material.Glass)
	surface.Reflectance = 0.12
	deep = newPart("Deep", Enum.PartType.Cylinder, C.WaterDeep, 0.04)
	vortexOuter = newPart("VortexOuter", Enum.PartType.Cylinder, C.WaterDeep, 0.15)
	vortexInner = newPart("VortexInner", Enum.PartType.Cylinder, C.WaterVortex, 0.05)

	floorPart = newPart("WadeFloor", Enum.PartType.Cylinder, C.Water, 1)
	floorPart.CanCollide = true

	for _ = 1, ARMS * ARM_SEGMENTS do
		table.insert(armParts, newPart("Swirl", Enum.PartType.Block, C.Foam, 0.4))
	end
	for i = 1, ARMS * ARM_SEGMENTS do
		local t = ((i - 1) % ARM_SEGMENTS) / ARM_SEGMENTS
		armParts[i].Transparency = 0.25 + 0.6 * t
	end
	for _ = 1, FOAM_SEGMENTS do
		table.insert(foamParts, newPart("EdgeFoam", Enum.PartType.Block, C.Foam, 0.3))
	end
	buildDuck()
end

local function disk(part: Part, y: number, radius: number, thickness: number)
	part.Size = Vector3.new(thickness, radius * 2, radius * 2)
	part.CFrame = CFrame.new(CENTER.X, y, CENTER.Z) * UPRIGHT
end

local function spiralPoint(arm: number, t: number, radius: number, y: number): Vector3
	local r = radius * (0.12 + 0.8 * t)
	local theta = (arm / ARMS) * math.pi * 2 - t * 2.8 + rotation
	return Vector3.new(CENTER.X + math.cos(theta) * r, y, CENTER.Z + math.sin(theta) * r)
end

local bulkParts: { BasePart } = {}
local bulkCFrames: { CFrame } = {}

local function update(dt: number)
	clock += dt
	local state = Remotes.GetStateFolder()
	local work = (state:GetAttribute("Work") :: number?) or 0
	local required = (state:GetAttribute("WorkRequired") :: number?) or Config.Drain.WorkRequired
	local targetDepth = DrainMath.DepthForProgress(work / required)

	local rising = targetDepth < currentDepth
	local follow = if rising then WaterCfg.RefillFollowSpeed else WaterCfg.FollowSpeed
	currentDepth += (targetDepth - currentDepth) * (1 - math.exp(-follow * dt))

	swirlBoost *= math.exp(-WaterCfg.SwirlDecay * dt)
	rotation += (WaterCfg.SwirlBase + swirlBoost) * dt

	local y = DrainMath.WaterY(currentDepth)
	local radius = DrainMath.BowlRadiusAtY(y) + 0.6 -- tuck the edge into the porcelain
	local resize = math.abs(radius - sizedRadius) > 0.05

	if resize then
		sizedRadius = radius
		disk(surface, y, radius, 0.4)
		disk(deep, y - 2.3, DrainMath.BowlRadiusAtY(y - 2.3) + 0.4, 0.3)
		local floorTop = y - WaterCfg.WadeDepth
		disk(floorPart, floorTop - 1, math.max(DrainMath.BowlRadiusAtY(floorTop - 1) - 0.6, 1), 2)
	end
	disk(vortexOuter, y + 0.12, radius * 0.17, 0.2)
	disk(vortexInner, y + 0.16, radius * 0.08, 0.2)

	table.clear(bulkParts)
	table.clear(bulkCFrames)

	-- Spiral foam arms.
	local foamY = y + 0.25
	local scale = math.clamp(radius / 70, 0.45, 1.3)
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
		local pos = Vector3.new(CENTER.X + math.cos(a) * r, y + 0.22 + math.sin(clock * 2 + k) * 0.05, CENTER.Z + math.sin(a) * r)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local part = foamParts[k + 1]
		if resize then
			part.Size = Vector3.new(2.6, 0.14, 2 * math.pi * r / FOAM_SEGMENTS * 0.72)
		end
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, CFrame.lookAt(pos, pos + tangent))
	end

	-- The rubber duck rides the current.
	local duckAngle = rotation * 0.7 + 1.3
	local duckR = radius * 0.55
	local duckPos = Vector3.new(CENTER.X + math.cos(duckAngle) * duckR, y + 1.4 + math.sin(clock * 1.7) * 0.35, CENTER.Z + math.sin(duckAngle) * duckR)
	local heading = Vector3.new(-math.sin(duckAngle), 0, math.cos(duckAngle))
	local duckCF = CFrame.lookAt(duckPos, duckPos + heading) * CFrame.Angles(math.sin(clock * 1.3) * 0.05, 0, math.sin(clock * 1.7) * 0.07)
	for i, part in duckParts do
		table.insert(bulkParts, part)
		table.insert(bulkCFrames, duckCF * duckOffsets[i])
	end

	workspace:BulkMoveTo(bulkParts, bulkCFrames, Enum.BulkMoveMode.FireCFrameChanged)

	-- If the water rose past us (refill), lift our character back on top.
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local floorTop = y - WaterCfg.WadeDepth
		local flat = Vector3.new(root.Position.X - CENTER.X, 0, root.Position.Z - CENTER.Z).Magnitude
		if flat < DrainMath.BowlRadiusAtY(floorTop) - 2 and root.Position.Y < floorTop - 0.5 and root.Position.Y > floorTop - 25 then
			root.CFrame += Vector3.new(0, floorTop + 3.2 - root.Position.Y, 0)
		end
	end
end

-- Spin the swirl faster for a moment (plunges, milestones).
function WaterController.Boost(amount: number)
	swirlBoost = math.min(swirlBoost + amount, WaterCfg.SwirlMax)
end

-- The water surface height as currently drawn.
function WaterController.GetWaterY(): number
	return DrainMath.WaterY(currentDepth)
end

function WaterController.IsInPlungeZone(position: Vector3): boolean
	return DrainMath.IsInPlungeZone(position, WaterController.GetWaterY(), 0)
end

function WaterController.Start()
	local state = Remotes.GetStateFolder()
	local work = (state:GetAttribute("Work") :: number?) or 0
	local required = (state:GetAttribute("WorkRequired") :: number?) or Config.Drain.WorkRequired
	currentDepth = DrainMath.DepthForProgress(work / required)
	build()
	RunService.Heartbeat:Connect(update)
end

return WaterController
