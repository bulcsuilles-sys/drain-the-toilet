--!strict
-- Particle and light effects shared by the world builders: drips, steam,
-- floating dust and soft shafts of light.

local Build = require(script.Parent.Build)

local Fx = {}

-- A dripping water effect (falling drops) from a part's bottom face.
function Fx.Drips(part: BasePart, rate: number)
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

-- Soft steam drifting up from a part (a leaky flange, a hot pipe).
function Fx.Steam(part: BasePart, rate: number, size: number?)
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "Steam"
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(220, 232, 232))
	steam.LightInfluence = 0.8
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, (size or 3) * 0.4), NumberSequenceKeypoint.new(1, (size or 3) * 2.2) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.75), NumberSequenceKeypoint.new(1, 1) })
	steam.Lifetime = NumberRange.new(3, 5)
	steam.Rate = rate
	steam.Speed = NumberRange.new(2, 4)
	steam.SpreadAngle = Vector2.new(25, 25)
	steam.Acceleration = Vector3.new(0, 1.5, 0)
	steam.RotSpeed = NumberRange.new(-20, 20)
	steam.Rotation = NumberRange.new(0, 360)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Parent = part
end

-- Floating dust caught in light, filling a box of space.
function Fx.Dust(part: BasePart, color: Color3, rate: number)
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(color)
	dust.LightEmission = 0.8
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
	dust.Transparency = NumberSequence.new(0.2)
	dust.Lifetime = NumberRange.new(5, 8)
	dust.Rate = rate
	dust.Speed = NumberRange.new(0.2, 0.8)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Parent = part
end

-- A soft shaft of light: camera-facing beams from `from` to `to`.
function Fx.LightShaft(parent: Instance, from: Vector3, to: Vector3, width0: number, width1: number, color: Color3, strength: number)
	local holder = Build.Part({ Name = "LightShaft", Size = Vector3.one, CFrame = CFrame.new(from), Color = color, Transparency = 1, CanCollide = false, CastShadow = false, Parent = parent })
	holder.CanQuery = false
	holder.CanTouch = false
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = holder
	a1.WorldPosition = to
	-- Two layers: a wide faint glow and a tighter brighter core.
	for _, layer in { { 1, 0.86 }, { 0.55, 0.78 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.FaceCamera = true
		beam.Width0 = width0 * layer[1]
		beam.Width1 = width1 * layer[1]
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		local t = 1 - (1 - layer[2]) * strength
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t), NumberSequenceKeypoint.new(0.6, t + (1 - t) * 0.5), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments = 1
		beam.Parent = holder
	end
end

return Fx
