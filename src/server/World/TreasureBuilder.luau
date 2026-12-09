--!strict
-- Builds the lost treasures (things that went down the toilet) as chunky,
-- toy-like models. Each is built at a small size and then scaled up, so it
-- reads clearly next to a 5-stud player.
--
-- Every model gets: a warm glow, sparkles, an invisible Hitbox that
-- TreasureService listens to, and the attribute TreasureId.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Build = require(script.Parent.Build)

local TreasureBuilder = {}

local GOLD = Color3.fromRGB(255, 200, 56)
local GOLD_DARK = Color3.fromRGB(214, 146, 30)
local WHITE = Color3.fromRGB(250, 250, 246)
local C = Style.Colors

type Add = (name: string, size: Vector3, cf: CFrame, color: Color3, extra: { [string]: any }?) -> Part

-- Returns an `add` helper that puts parts into `model`.
local function adder(model: Model): Add
	return function(name, size, cf, color, extra)
		local e = extra or {}
		local part = Build.Part({
			Name = name,
			Shape = e.Shape,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = e.Material,
			Reflectance = e.Reflectance,
			Transparency = e.Transparency,
			CanCollide = false,
			Parent = model,
		})
		if e.Rounded then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		return part
	end
end

-- A ring of short cylinders standing upright in the XY plane.
local function uprightRing(add: Add, center: CFrame, radius: number, tube: number, segments: number, color: Color3, extra: { [string]: any }?)
	local chord = 2 * math.pi * radius / segments * 1.08
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local p = center * CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0)
		local tangent = center:VectorToWorldSpace(Vector3.new(-math.sin(a), math.cos(a), 0))
		add("Band", Vector3.new(chord, tube * 2, tube * 2), CFrame.lookAt(p.Position, p.Position + tangent) * CFrame.Angles(0, math.pi / 2, 0), color, extra)
	end
end

local BUILDERS: { [string]: (add: Add) -> number } = {}

-- Each builder makes the item around the origin, resting on y = 0, and
-- returns the scale to apply.

BUILDERS.Ring = function(add)
	local metal = { Material = Enum.Material.Metal, Reflectance = 0.35 }
	uprightRing(add, CFrame.new(0, 3.9, 0), 3.2, 0.75, 22, GOLD, metal)
	add("Setting", Vector3.new(1.6, 1, 1.6), CFrame.new(0, 7.6, 0), GOLD_DARK, metal)
	add("Gem", Vector3.new(2, 2, 2), CFrame.new(0, 9, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), Color3.fromRGB(170, 236, 255), { Material = Enum.Material.Glass, Reflectance = 0.4, Transparency = 0.15 })
	return 1.5
end

BUILDERS.Sock = function(add)
	local red = Color3.fromRGB(240, 70, 84)
	add("Leg", Vector3.new(10, 2.6, 5), CFrame.new(0, 1.3, 0), red, { Material = Enum.Material.Fabric })
	add("Foot", Vector3.new(4.8, 2.6, 8), CFrame.new(3.4, 1.3, 4.2), red, { Material = Enum.Material.Fabric })
	add("Heel", Vector3.new(4.4, 2.7, 3.6), CFrame.new(3.4, 1.3, 1.4), WHITE, { Material = Enum.Material.Fabric, Rounded = true })
	add("Toe", Vector3.new(5, 2.8, 2), CFrame.new(3.4, 1.3, 7.6), WHITE, { Material = Enum.Material.Fabric })
	add("Cuff", Vector3.new(1.6, 2.8, 5.3), CFrame.new(-4.4, 1.3, 0), WHITE, { Material = Enum.Material.Fabric })
	for _, x in { -2, 0.2 } do
		add("Stripe", Vector3.new(0.9, 2.75, 5.2), CFrame.new(x, 1.3, 0), WHITE, { Material = Enum.Material.Fabric })
	end
	return 1.7
end

BUILDERS.Phone = function(add)
	add("Body", Vector3.new(7, 0.9, 13.5), CFrame.new(0, 0.45, 0), Color3.fromRGB(34, 38, 54), { Reflectance = 0.15 })
	add("Edge", Vector3.new(7.3, 0.7, 13.8), CFrame.new(0, 0.4, 0), Color3.fromRGB(255, 120, 160))
	add("Screen", Vector3.new(6.2, 0.2, 12), CFrame.new(0, 0.95, 0), Color3.fromRGB(90, 200, 255), { Material = Enum.Material.Neon })
	add("Notch", Vector3.new(2, 0.25, 0.6), CFrame.new(0, 1.05, -5.7), Color3.fromRGB(34, 38, 54))
	-- App icons.
	local icons = { C.PipeOrange, C.PipeYellow, C.PipeTeal, C.PipeRed, C.PipePurple, C.Duck }
	for i, color in icons do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		add("App", Vector3.new(1.4, 0.25, 1.4), CFrame.new(-2 + col * 2, 1.08, -3.6 + row * 2.2), color)
	end
	return 1.8
end

BUILDERS.ToyCar = function(add)
	local red = Color3.fromRGB(240, 56, 64)
	add("Body", Vector3.new(4.6, 1.5, 9), CFrame.new(0, 1.75, 0), red, { Reflectance = 0.12 })
	add("Nose", Vector3.new(4.4, 1, 2), CFrame.new(0, 1.5, -5), red, { Reflectance = 0.12 })
	add("Cabin", Vector3.new(3.8, 1.5, 4), CFrame.new(0, 3.2, 0.8), red, { Reflectance = 0.12 })
	add("Windscreen", Vector3.new(3.4, 1.3, 0.3), CFrame.new(0, 3.2, -1.25) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(150, 226, 255), { Material = Enum.Material.Glass, Transparency = 0.2 })
	add("Stripe", Vector3.new(1.1, 0.1, 11), CFrame.new(0, 2.55, -0.9), WHITE)
	add("Spoiler", Vector3.new(4.8, 0.3, 1.2), CFrame.new(0, 3.2, 4.4), WHITE)
	for _, x in { -1.8, 1.8 } do
		add("Strut", Vector3.new(0.3, 0.9, 0.3), CFrame.new(x, 2.7, 4.4), WHITE)
	end
	for _, x in { -2.4, 2.4 } do
		for _, z in { -3, 3 } do
			add("Wheel", Vector3.new(1, 2.4, 2.4), CFrame.new(x, 1.2, z), Color3.fromRGB(30, 30, 36), { Shape = Enum.PartType.Cylinder })
			add("Hubcap", Vector3.new(1.05, 1, 1), CFrame.new(x * 1.02, 1.2, z), GOLD, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
		end
	end
	add("Number", Vector3.new(0.1, 1.2, 1.2), CFrame.new(2.31, 1.8, 0), WHITE, { Shape = Enum.PartType.Cylinder })
	return 1.3
end

BUILDERS.Teeth = function(add)
	local gum = Color3.fromRGB(255, 140, 160)
	for layer = 0, 1 do
		local y = if layer == 0 then 0.9 else 2.9
		local up = if layer == 0 then -1 else 1
		local tilt = if layer == 0 then 0 else math.rad(-14)
		local base = CFrame.new(0, y, 0) * CFrame.Angles(tilt, 0, 0)
		for i = 0, 8 do
			local a = math.rad(-80 + i * 20)
			local p = base * CFrame.new(math.sin(a) * 3.2, 0, -math.cos(a) * 3.2)
			local face = CFrame.lookAt(p.Position, (base * CFrame.new(0, 0, 0)).Position) * CFrame.Angles(0, math.pi, 0)
			add("Gum", Vector3.new(1.4, 0.9, 1.6), face * CFrame.new(0, -up * 0.5, 0.2), gum, { Rounded = true })
			add("Tooth", Vector3.new(1.05, 1.2, 0.9), face * CFrame.new(0, up * 0.35, -0.1), WHITE, { Reflectance = 0.1 })
		end
	end
	return 1.7
end

BUILDERS.Watch = function(add)
	local strap = Color3.fromRGB(122, 74, 46)
	add("Strap", Vector3.new(2.8, 0.4, 15), CFrame.new(0, 0.2, 0), strap, { Material = Enum.Material.Fabric })
	add("Buckle", Vector3.new(3.2, 0.6, 0.6), CFrame.new(0, 0.4, 7.2), GOLD, { Material = Enum.Material.Metal })
	add("Case", Vector3.new(1.4, 6, 6), CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2), GOLD, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal, Reflectance = 0.35 })
	add("Face", Vector3.new(0.2, 4.8, 4.8), CFrame.new(0, 1.75, 0) * CFrame.Angles(0, 0, math.pi / 2), WHITE, { Shape = Enum.PartType.Cylinder })
	add("Crown", Vector3.new(1, 0.8, 0.8), CFrame.new(3.3, 1, 0) * CFrame.Angles(0, 0, 0), GOLD, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal })
	add("HourHand", Vector3.new(0.35, 0.15, 1.4), CFrame.new(0, 1.9, 0) * CFrame.Angles(0, math.rad(60), 0) * CFrame.new(0, 0, -0.6), C.Eye)
	add("MinuteHand", Vector3.new(0.25, 0.15, 2.1), CFrame.new(0, 1.92, 0) * CFrame.Angles(0, math.rad(-20), 0) * CFrame.new(0, 0, -0.9), C.Eye)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		add("Tick", Vector3.new(0.25, 0.12, 0.5), CFrame.new(math.cos(a) * 1.95, 1.86, math.sin(a) * 1.95) * CFrame.Angles(0, -a + math.pi / 2, 0), GOLD_DARK)
	end
	return 1.9
end

BUILDERS.Chest = function(add)
	local wood = Color3.fromRGB(150, 92, 52)
	add("Base", Vector3.new(6, 3.4, 4), CFrame.new(0, 1.7, 0), wood, { Material = Enum.Material.WoodPlanks })
	for _, x in { -2.6, 2.6 } do
		add("Band", Vector3.new(0.5, 3.5, 4.1), CFrame.new(x, 1.7, 0), GOLD, { Material = Enum.Material.Metal })
	end
	-- Lid tipped open at the back hinge.
	local hinge = CFrame.new(0, 3.4, 2) * CFrame.Angles(math.rad(-40), 0, 0)
	add("Lid", Vector3.new(6, 1.2, 4), hinge * CFrame.new(0, 0.6, -2), wood, { Material = Enum.Material.WoodPlanks })
	add("LidBand", Vector3.new(6.1, 1.25, 0.5), hinge * CFrame.new(0, 0.6, -3.8), GOLD, { Material = Enum.Material.Metal })
	add("Lock", Vector3.new(1, 1.2, 0.4), CFrame.new(0, 2.6, -2.15), GOLD, { Material = Enum.Material.Metal })
	add("Coins", Vector3.new(5.4, 0.6, 3.4), CFrame.new(0, 3.3, 0), GOLD, { Material = Enum.Material.Neon })
	for i = 0, 5 do
		add("Coin", Vector3.new(0.3, 1.2, 1.2), CFrame.new(-2 + i * 0.8, 3.7 + (i % 2) * 0.25, -0.6 + (i % 3) * 0.5) * CFrame.Angles(0, i, math.rad(70)), GOLD, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Metal, Reflectance = 0.3 })
	end
	add("Gem", Vector3.new(1, 1, 1), CFrame.new(1.4, 3.9, 0.6) * CFrame.Angles(0.6, 0.6, 0), Color3.fromRGB(255, 70, 120), { Material = Enum.Material.Glass, Reflectance = 0.3 })
	return 1.6
end

local function decorate(model: Model, def: Config.TreasureDef, size: Vector3)
	local glowPart = Build.Part({
		Name = "Glow",
		Size = Vector3.one,
		CFrame = model:GetPivot() + Vector3.new(0, size.Y / 2 + 1, 0),
		Color = GOLD,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 140)
	light.Range = if def.Secret then 12 else 18
	light.Brightness = if def.Secret then 0.8 else 1.4
	light.Shadows = false
	light.Parent = glowPart
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 236, 150))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.4, 1.1), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Lifetime = NumberRange.new(1, 1.8)
	sparkles.Rate = if def.Secret then 3 else 8
	sparkles.Speed = NumberRange.new(1.5, 3)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = glowPart

	local hitbox = Build.Part({
		Name = "Hitbox",
		Size = size + Vector3.new(3, 4, 3),
		CFrame = model:GetPivot() + Vector3.new(0, size.Y / 2 + 1, 0),
		Color = GOLD,
		Transparency = 1,
		CanCollide = false,
		CastShadow = false,
		Parent = model,
	})
	hitbox.CanQuery = false
	hitbox.CanTouch = true
end

function TreasureBuilder.Build(def: Config.TreasureDef, parent: Instance): Model?
	local builder = BUILDERS[def.Id]
	if not builder then
		warn(`[TreasureBuilder] No model for treasure {def.Id}`)
		return nil
	end
	local model = Instance.new("Model")
	model.Name = def.Id
	local scale = builder(adder(model))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	-- Pivot at the bottom centre, then scale and move into place.
	local _, size = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(0, 0, 0)
	model:ScaleTo(scale)
	model:PivotTo(CFrame.new(def.Position) * CFrame.Angles(0, math.rad(def.Yaw), 0))
	decorate(model, def, size * scale)
	model:SetAttribute("TreasureId", def.Id)
	model.Parent = parent
	return model
end

return TreasureBuilder
