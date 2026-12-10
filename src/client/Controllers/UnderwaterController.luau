--!strict
-- What it looks like below the surface, and the moving light in the water.
--
-- When the camera dips under the water: a blue-green tint, a soft blur,
-- murky distance (depth of field), drifting specks and bubbles, and the
-- surface seen from below as a bright rippling ceiling. Sounds get muffled.
--
-- Above and below: a caustics texture (Config.Water.CausticsId, the
-- rippling light pattern sunlight makes in a pool) slides across the water
-- surface and the floor you wade on, so the water never looks like a flat
-- tinted sheet.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)

local UnderwaterController = {}

local Water: any

local tint: ColorCorrectionEffect
local blur: BlurEffect
local motes: Part
local muffle: EqualizerSoundEffect
local under = false
local savedDof: { [string]: number }? = nil

local function caustic(part: BasePart, face: Enum.NormalId, transparency: number, studs: number): Texture?
	local id = Config.Water.CausticsId
	if not id or id == "" then
		return nil
	end
	local t = Instance.new("Texture")
	t.Name = "Caustics"
	t.Texture = id
	t.Face = face
	t.StudsPerTileU = studs
	t.StudsPerTileV = studs
	t.Transparency = transparency
	t.Color3 = Color3.fromRGB(210, 245, 255)
	t.Parent = part
	return t
end

local function buildEffects()
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "DTT_Underwater"
	tint.TintColor = Color3.fromRGB(105, 185, 215)
	tint.Saturation = -0.1
	tint.Contrast = 0.08
	tint.Brightness = -0.04
	tint.Enabled = false
	tint.Parent = Lighting
	blur = Instance.new("BlurEffect")
	blur.Name = "DTT_UnderwaterBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting

	-- Specks and bubbles drifting around the camera while under.
	motes = Instance.new("Part")
	motes.Name = "UnderwaterMotes"
	motes.Anchored = true
	motes.CanCollide = false
	motes.CanQuery = false
	motes.CanTouch = false
	motes.Transparency = 1
	motes.Size = Vector3.new(26, 14, 26)
	motes.Parent = workspace.CurrentCamera
	local specks = Instance.new("ParticleEmitter")
	specks.Name = "Specks"
	specks.Shape = Enum.ParticleEmitterShape.Box
	specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	specks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	specks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	specks.Color = ColorSequence.new(Color3.fromRGB(200, 240, 230))
	specks.LightEmission = 0.2
	specks.Size = NumberSequence.new(0.12)
	specks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 1) })
	specks.Lifetime = NumberRange.new(3, 5)
	specks.Speed = NumberRange.new(0.2, 0.6)
	specks.SpreadAngle = Vector2.new(180, 180)
	specks.Rate = 0
	specks.Parent = motes
	local bubbles = specks:Clone()
	bubbles.Name = "Bubbles"
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.35) })
	bubbles.Color = ColorSequence.new(Color3.fromRGB(235, 252, 255))
	bubbles.LightEmission = 0.6
	bubbles.Acceleration = Vector3.new(0, 4, 0)
	bubbles.Speed = NumberRange.new(1, 2)
	bubbles.SpreadAngle = Vector2.new(15, 15)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Parent = motes

	-- Muffled hearing under water.
	local group = SoundService:FindFirstChild("DTT_All") :: SoundGroup?
	if not group then
		local g = Instance.new("SoundGroup")
		g.Name = "DTT_All"
		g.Parent = SoundService
		group = g
	end
	muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = 0
	muffle.MidGain = 0
	muffle.LowGain = 0
	muffle.Enabled = false
	muffle.Parent = group
end

local function setUnder(on: boolean)
	if on == under then
		return
	end
	under = on
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad)
	tint.Enabled = true
	blur.Enabled = true
	muffle.Enabled = true
	TweenService:Create(tint, info, {
		TintColor = if on then Color3.fromRGB(105, 185, 215) else Color3.new(1, 1, 1),
		Contrast = if on then 0.14 else 0,
		Saturation = if on then -0.1 else 0,
		Brightness = if on then -0.09 else 0,
	}):Play()
	TweenService:Create(blur, info, { Size = if on then 3 else 0 }):Play()
	muffle.HighGain = if on then -30 else 0
	muffle.MidGain = if on then -10 else 0
	local dof = Lighting:FindFirstChild("DTT_DepthOfField") :: DepthOfFieldEffect?
	if dof then
		if on then
			savedDof = { Far = dof.FarIntensity, Focus = dof.FocusDistance, Radius = dof.InFocusRadius }
			dof.FarIntensity = 0.75
			dof.FocusDistance = 6
			dof.InFocusRadius = 14
		elseif savedDof then
			dof.FarIntensity = savedDof.Far
			dof.FocusDistance = savedDof.Focus
			dof.InFocusRadius = savedDof.Radius
			savedDof = nil
		end
	end
	for _, name in { "Specks", "Bubbles" } do
		local e = motes:FindFirstChild(name) :: ParticleEmitter
		e.Rate = if on then (if name == "Specks" then 40 else 6) else 0
	end
	if not on then
		task.delay(0.4, function()
			if not under then
				tint.Enabled = false
				blur.Enabled = false
				muffle.Enabled = false
			end
		end)
	end
end

-- Put every sound in the game through one group so it can be muffled.
local function groupSounds()
	local group = SoundService:FindFirstChild("DTT_All") :: SoundGroup
	local function adopt(s: Instance)
		if s:IsA("Sound") and s.SoundGroup == nil then
			s.SoundGroup = group
		end
	end
	local Players = game:GetService("Players")
	for _, root in { workspace, SoundService, ReplicatedStorage, Players.LocalPlayer } do
		for _, d in root:GetDescendants() do
			pcall(adopt, d)
		end
		root.DescendantAdded:Connect(function(d)
			pcall(adopt, d)
		end)
	end
end

function UnderwaterController.Start(water: any)
	Water = water
	buildEffects()
	task.spawn(groupSounds)

	-- Caustics on the water surface (both sides) and on the wading floor.
	local textures: { Texture } = {}
	task.spawn(function()
		local folder = workspace:WaitForChild("LocalWater", 20)
		if not folder then
			return
		end
		local surface = folder:WaitForChild("Surface", 10) :: BasePart?
		local floorPart = folder:WaitForChild("WadeFloor", 10) :: BasePart?
		-- Cylinders run along X: Right is the top, Left the bottom.
		if surface then
			local top = caustic(surface, Enum.NormalId.Right, 0.82, 22)
			local bottom = caustic(surface, Enum.NormalId.Left, 0.45, 18)
			if top then
				table.insert(textures, top)
			end
			if bottom then
				table.insert(textures, bottom)
			end
		end
		if floorPart then
			local floorTex = caustic(floorPart, Enum.NormalId.Right, 0.55, 14)
			if floorTex then
				table.insert(textures, floorTex)
			end
		end
	end)

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		-- Slide the light pattern two ways at once so it seems to ripple.
		for i, tex in textures do
			local s = 1 + i * 0.37
			tex.OffsetStudsU = math.sin(t * 0.21 * s) * 6 + t * 0.9
			tex.OffsetStudsV = math.cos(t * 0.17 * s) * 6 + t * 0.55 * (if i % 2 == 0 then -1 else 1)
		end
		local camera = workspace.CurrentCamera
		local pos = camera.CFrame.Position
		local waterY = Water.GetWaterY()
		local isUnder = pos.Y < waterY - 0.08 and DrainMath.IsOverWater(pos, waterY, 0)
		setUnder(isUnder)
		if under then
			motes.CFrame = CFrame.new(pos)
		end
	end)
end

return UnderwaterController
