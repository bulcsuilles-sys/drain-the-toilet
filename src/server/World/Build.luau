--!strict
-- Small helpers for building the world out of parts.

local Build = {}

export type PartProps = {
	Name: string?,
	Shape: Enum.PartType?,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Reflectance: number?,
	Transparency: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
	Parent: Instance?,
}

function Build.Part(props: PartProps): Part
	local part = Instance.new("Part")
	part.Name = props.Name or "Part"
	part.Shape = props.Shape or Enum.PartType.Block
	part.Anchored = true
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Reflectance = props.Reflectance or 0
	part.Transparency = props.Transparency or 0
	part.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	part.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = props.Parent
	return part
end

-- CFrame on a horizontal circle whose X axis runs along the circle (tangent)
-- and whose Z axis points in towards the centre.
function Build.RingCFrame(center: Vector3, radius: number, angle: number, y: number?): CFrame
	local pos = Vector3.new(center.X + math.cos(angle) * radius, y or center.Y, center.Z + math.sin(angle) * radius)
	local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
	return CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, math.pi / 2, 0)
end

-- A vertical cylinder (Roblox cylinders run along X, so we turn it upright).
function Build.UprightCylinder(name: string, position: Vector3, radius: number, height: number, color: Color3, parent: Instance, material: Enum.Material?): Part
	return Build.Part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material,
		Parent = parent,
	})
end

-- A rounded ring (torus) made of short cylinders with balls at the joints.
function Build.Torus(name: string, center: Vector3, ringRadius: number, tubeRadius: number, segments: number, color: Color3, parent: Instance, material: Enum.Material?, reflectance: number?): Model
	local model = Instance.new("Model")
	model.Name = name
	local chord = 2 * math.pi * ringRadius / segments
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		Build.Part({
			Name = "Tube",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(chord * 1.04, tubeRadius * 2, tubeRadius * 2),
			CFrame = Build.RingCFrame(center, ringRadius, a),
			Color = color,
			Material = material,
			Reflectance = reflectance,
			Parent = model,
		})
		local j = a + math.pi / segments
		Build.Part({
			Name = "Joint",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * tubeRadius * 2,
			CFrame = CFrame.new(center + Vector3.new(math.cos(j) * ringRadius, 0, math.sin(j) * ringRadius)),
			Color = color,
			Material = material,
			Reflectance = reflectance,
			Parent = model,
		})
	end
	model.Parent = parent
	return model
end

-- A flat ring with rounded inner and outer edges (a toilet seat).
function Build.FlatRing(name: string, center: Vector3, innerRadius: number, outerRadius: number, thickness: number, segments: number, color: Color3, parent: Instance, material: Enum.Material?): Model
	local model = Instance.new("Model")
	model.Name = name
	local edge = thickness / 2
	local midRadius = (innerRadius + outerRadius) / 2
	local width = outerRadius - innerRadius - thickness -- leaves room for rounded edges
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local outerChord = 2 * math.pi * (outerRadius) / segments
		Build.Part({
			Name = "Slab",
			Size = Vector3.new(outerChord * 1.06, thickness, width + 0.2),
			CFrame = Build.RingCFrame(center, midRadius, a),
			Color = color,
			Material = material,
			Parent = model,
		})
	end
	-- Rounded edges, slightly darker on the inside lip so the shape reads.
	Build.Torus("InnerEdge", center, innerRadius + edge, edge, segments, color, model, material)
	Build.Torus("OuterEdge", center, outerRadius - edge, edge, segments, color, model, material)
	model.Parent = parent
	return model
end

-- A hollow tube made of flat panels, open at both ends, that you can stand
-- inside. `cf` is the centre of the tube and its UpVector is the tube's
-- axis. Optional fromAngle/toAngle (radians) build only part of the ring,
-- e.g. a half-pipe or an arch. Angle 0 points along cf's X axis.
export type TubeOptions = {
	FromAngle: number?,
	ToAngle: number?,
	Skip: ((angle: number) -> boolean)?, -- return true to leave a panel out
	Material: Enum.Material?,
	Reflectance: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
}
function Build.Tube(name: string, cf: CFrame, radius: number, length: number, thickness: number, segments: number, color: Color3, parent: Instance, options: TubeOptions?): Model
	local opts: TubeOptions = options or {}
	local model = Instance.new("Model")
	model.Name = name
	local from = opts.FromAngle or 0
	local to = opts.ToAngle or math.pi * 2
	local step = (to - from) / segments
	local mid = radius + thickness / 2
	local chord = 2 * mid * math.sin(math.abs(step) / 2) * 1.06 + thickness * 0.15
	for i = 0, segments - 1 do
		local a = from + (i + 0.5) * step
		if opts.Skip and opts.Skip(a) then
			continue
		end
		local localPos = Vector3.new(math.cos(a) * mid, 0, math.sin(a) * mid)
		local panelCF = CFrame.lookAt(localPos, Vector3.new(0, 0, 0))
		Build.Part({
			Name = "Panel",
			Size = Vector3.new(chord, length, thickness),
			CFrame = cf * panelCF,
			Color = color,
			Material = opts.Material,
			Reflectance = opts.Reflectance,
			CanCollide = opts.CanCollide,
			CastShadow = opts.CastShadow,
			Parent = model,
		})
	end
	model.Parent = parent
	return model
end

-- A flat ring (washer) of panels lying in cf's XZ plane: floors and
-- ceilings with a round hole in the middle.
function Build.Annulus(name: string, cf: CFrame, innerRadius: number, outerRadius: number, thickness: number, segments: number, color: Color3, parent: Instance, material: Enum.Material?): Model
	local model = Instance.new("Model")
	model.Name = name
	local width = outerRadius - innerRadius
	local mid = (innerRadius + outerRadius) / 2
	local chord = 2 * math.pi * outerRadius / segments * 1.04
	for i = 0, segments - 1 do
		local a = (i + 0.5) / segments * math.pi * 2
		local localPos = Vector3.new(math.cos(a) * mid, 0, math.sin(a) * mid)
		Build.Part({
			Name = "Panel",
			Size = Vector3.new(chord, thickness, width),
			CFrame = cf * CFrame.lookAt(localPos, Vector3.new(0, 0, 0)),
			Color = color,
			Material = material,
			Parent = model,
		})
	end
	model.Parent = parent
	return model
end

-- Chunky bolt heads in a circle (around a flange, a door...).
function Build.BoltRing(cf: CFrame, radius: number, count: number, size: number, color: Color3, parent: Instance)
	for i = 0, count - 1 do
		local a = (i / count) * math.pi * 2
		Build.Part({
			Name = "Bolt",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			CFrame = cf * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius),
			Color = color,
			Material = Enum.Material.Metal,
			Reflectance = 0.2,
			CanCollide = false,
			CastShadow = false,
			Parent = parent,
		})
	end
end

-- A round chrome drain grate lying flat, centred on `center`.
function Build.Grate(name: string, center: Vector3, radius: number, color: Color3, parent: Instance): Model
	local grate = Instance.new("Model")
	grate.Name = name
	Build.Torus("Ring", center, radius + 1, 1.8, 32, color, grate, Enum.Material.Metal, 0.35)
	for i = -3, 3 do
		local offset = i * (radius / 3.6)
		local half = math.sqrt(math.max(radius ^ 2 - offset ^ 2, 1))
		Build.Part({
			Name = "Bar",
			Size = Vector3.new(1.8, 1.8, half * 2 + 1.5),
			CFrame = CFrame.new(center + Vector3.new(offset, 0, 0)),
			Color = color,
			Material = Enum.Material.Metal,
			Reflectance = 0.35,
			Parent = grate,
		})
	end
	-- A cross bar so it reads as a real grate.
	Build.Part({
		Name = "Bar",
		Size = Vector3.new(radius * 2 + 1.5, 1.8, 1.8),
		CFrame = CFrame.new(center),
		Color = color,
		Material = Enum.Material.Metal,
		Reflectance = 0.35,
		Parent = grate,
	})
	-- Invisible lid so nobody slips between the bars.
	Build.Part({
		Name = "Blocker",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, radius * 2 + 2, radius * 2 + 2),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Transparency = 1,
		CastShadow = false,
		Parent = grate,
	})
	grate.Parent = parent
	return grate
end

-- A caged work lamp with a warm glow. `cf` sits on the wall, LookVector
-- pointing out into the room.
function Build.Lamp(cf: CFrame, glow: Color3, cage: Color3, range: number, parent: Instance): Model
	local lamp = Instance.new("Model")
	lamp.Name = "Lamp"
	Build.Part({
		Name = "Mount",
		Size = Vector3.new(3, 3, 2.4),
		CFrame = cf * CFrame.new(0, 0, -1.2),
		Color = cage,
		Material = Enum.Material.Metal,
		CastShadow = false,
		Parent = lamp,
	})
	local bulb = Build.Part({
		Name = "Bulb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 3.2,
		CFrame = cf * CFrame.new(0, 0, -3.6),
		Color = glow,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
		Parent = lamp,
	})
	for _, angle in { 0, math.pi / 2 } do
		Build.Part({
			Name = "Cage",
			Size = Vector3.new(0.35, 4.2, 4.2),
			CFrame = cf * CFrame.new(0, 0, -3.6) * CFrame.Angles(0, angle, 0),
			Color = cage,
			Material = Enum.Material.Metal,
			Transparency = 0.55,
			CanCollide = false,
			CastShadow = false,
			Parent = lamp,
		})
	end
	local light = Instance.new("PointLight")
	light.Color = glow
	light.Range = range
	light.Brightness = 0.6
	light.Shadows = false
	light.Parent = bulb
	lamp.Parent = parent
	return lamp
end

-- A painted sign with chunky text. `cf` is the sign's centre with its
-- front (LookVector) facing the reader.
function Build.Sign(text: string, cf: CFrame, size: Vector2, back: Color3, textColor: Color3, parent: Instance): Part
	local board = Build.Part({
		Name = "Sign",
		Size = Vector3.new(size.X, size.Y, 0.8),
		CFrame = cf,
		Color = back,
		CastShadow = false,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0.4
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = textColor
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.Parent = label
	local strokeUi = Instance.new("UIStroke")
	strokeUi.Thickness = 3
	strokeUi.Color = Color3.fromRGB(16, 22, 44)
	strokeUi.Parent = label
	return board
end

-- A square steel grate lying flat over a square hole (2 * half wide), with a
-- frame and an invisible lid so nobody slips through the gaps.
function Build.SquareGrate(name: string, center: Vector3, half: number, color: Color3, parent: Instance): Model
	local grate = Instance.new("Model")
	grate.Name = name
	local size = half * 2
	for _, offset in { -half + 0.9, half - 0.9 } do
		Build.Part({ Name = "Frame", Size = Vector3.new(size, 2, 1.8), CFrame = CFrame.new(center + Vector3.new(0, 0, offset)), Color = color, Material = Enum.Material.Metal, Parent = grate })
		Build.Part({ Name = "Frame", Size = Vector3.new(1.8, 2, size), CFrame = CFrame.new(center + Vector3.new(offset, 0, 0)), Color = color, Material = Enum.Material.Metal, Parent = grate })
	end
	local count = 7
	for i = 1, count - 1 do
		local offset = -half + i * size / count
		Build.Part({ Name = "Bar", Size = Vector3.new(1.4, 1.6, size), CFrame = CFrame.new(center + Vector3.new(offset, 0, 0)), Color = color, Material = Enum.Material.Metal, Reflectance = 0.2, Parent = grate })
	end
	Build.Part({ Name = "Bar", Size = Vector3.new(size, 1.6, 1.4), CFrame = CFrame.new(center), Color = color, Material = Enum.Material.Metal, Reflectance = 0.2, Parent = grate })
	Build.Part({ Name = "Blocker", Size = Vector3.new(size, 2, size), CFrame = CFrame.new(center), Color = color, Transparency = 1, CastShadow = false, Parent = grate })
	grate.Parent = parent
	return grate
end

-- A straight safety railing along the floor from a to b (both at deck
-- height): posts, a top rail and a knee rail. Purely decorative pieces
-- don't collide, but an invisible wall stops players walking off.
function Build.Railing(a: Vector3, b: Vector3, height: number, color: Color3, parent: Instance, options: { Spacing: number?, Thickness: number?, Solid: boolean?, Material: Enum.Material? }?)
	local opts = options or {}
	local spacing = opts.Spacing or 8
	local t = opts.Thickness or 0.5
	local material = opts.Material or Enum.Material.Metal
	local flat = Vector3.new(b.X - a.X, b.Y - a.Y, b.Z - a.Z)
	local length = flat.Magnitude
	if length < 0.1 then
		return
	end
	local count = math.max(1, math.ceil(length / spacing))
	for i = 0, count do
		local p = a:Lerp(b, i / count)
		Build.Part({ Name = "Post", Size = Vector3.new(t, height, t), CFrame = CFrame.new(p + Vector3.new(0, height / 2, 0)), Color = color, Material = material, CanCollide = false, CastShadow = false, Parent = parent })
	end
	for _, frac in { 1, 0.5 } do
		local y = Vector3.new(0, height * frac, 0)
		Build.Part({ Name = "Rail", Size = Vector3.new(t, t, length + t), CFrame = CFrame.lookAt((a + b) / 2 + y, b + y), Color = color, Material = material, CanCollide = false, CastShadow = false, Parent = parent })
	end
	if opts.Solid ~= false then
		Build.Part({ Name = "RailBlock", Size = Vector3.new(0.4, height + 3, length), CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, (height + 3) / 2, 0), b + Vector3.new(0, (height + 3) / 2, 0)), Color = color, Transparency = 1, CastShadow = false, Parent = parent })
	end
end

-- A flight of steel stairs from `bottom` to `top` (both are the walking
-- surface at the ends, centred on the stair's width), with side stringers
-- and railings on both sides.
function Build.Stairs(bottom: Vector3, top: Vector3, width: number, color: Color3, parent: Instance, options: { StepColor: Color3?, Material: Enum.Material?, Rails: boolean? }?)
	local opts = options or {}
	local model = Instance.new("Model")
	model.Name = "Stairs"
	local material = opts.Material or Enum.Material.Metal
	local rise = top.Y - bottom.Y
	local run = Vector3.new(top.X - bottom.X, 0, top.Z - bottom.Z)
	local forward = run.Unit
	local right = forward:Cross(Vector3.yAxis)
	local steps = math.max(2, math.ceil(math.abs(rise) / 1.6))
	local stepDepth = run.Magnitude / steps
	for i = 1, steps do
		local p = bottom + forward * (stepDepth * (i - 0.5)) + Vector3.new(0, rise * i / steps, 0)
		Build.Part({ Name = "Step", Size = Vector3.new(width, 0.5, stepDepth + 0.2), CFrame = CFrame.lookAt(p - Vector3.new(0, 0.25, 0), p - Vector3.new(0, 0.25, 0) + forward), Color = opts.StepColor or color, Material = material, Parent = model })
	end
	-- A smooth invisible ramp so walking up feels good.
	local mid = (bottom + top) / 2
	local slope = (top - bottom)
	Build.Part({ Name = "Ramp", Size = Vector3.new(width, 0.4, slope.Magnitude), CFrame = CFrame.lookAt(mid - Vector3.new(0, 0.2, 0), top - Vector3.new(0, 0.2, 0)), Color = color, Transparency = 1, CastShadow = false, Parent = model })
	for _, side in { -1, 1 } do
		local off = right * side * (width / 2 + 0.3)
		Build.Part({ Name = "Stringer", Size = Vector3.new(0.5, 1.6, slope.Magnitude + 1), CFrame = CFrame.lookAt(mid + off - Vector3.new(0, 0.9, 0), top + off - Vector3.new(0, 0.9, 0)), Color = color, Material = material, CastShadow = false, Parent = model })
		if opts.Rails ~= false then
			Build.Railing(bottom + off, top + off, 3.2, color, model, { Spacing = 6, Thickness = 0.35, Material = material })
		end
	end
	model.Parent = parent
	return model
end

-- A deck (catwalk) between two points with railings on both sides.
-- `a` and `b` are the walking surface at each end.
function Build.Catwalk(a: Vector3, b: Vector3, width: number, color: Color3, deckColor: Color3, parent: Instance, options: { Material: Enum.Material?, Rails: boolean?, Name: string? }?)
	local opts = options or {}
	local model = Instance.new("Model")
	model.Name = opts.Name or "Catwalk"
	local length = (b - a).Magnitude
	local forward = (b - a).Unit
	local right = forward:Cross(Vector3.yAxis).Unit
	Build.Part({ Name = "Deck", Size = Vector3.new(width, 0.6, length), CFrame = CFrame.lookAt((a + b) / 2 - Vector3.new(0, 0.3, 0), b - Vector3.new(0, 0.3, 0)), Color = deckColor, Material = opts.Material or Enum.Material.DiamondPlate, Parent = model })
	for _, side in { -1, 1 } do
		local off = right * side * (width / 2 - 0.3)
		Build.Part({ Name = "Edge", Size = Vector3.new(0.6, 1.2, length), CFrame = CFrame.lookAt((a + b) / 2 + off - Vector3.new(0, 0.6, 0), b + off - Vector3.new(0, 0.6, 0)), Color = color, Material = Enum.Material.Metal, CastShadow = false, Parent = model })
		if opts.Rails ~= false then
			Build.Railing(a + off, b + off, 3.4, color, model, { Spacing = 6, Thickness = 0.4 })
		end
	end
	model.Parent = parent
	return model
end

-- Thin scaffold leg with X bracing, from the floor up to `top`.
function Build.ScaffoldLeg(top: Vector3, floorY: number, color: Color3, parent: Instance, spread: number?)
	local h = top.Y - floorY
	if h <= 1 then
		return
	end
	local s = spread or 3
	for _, dx in { -s, s } do
		Build.Part({ Name = "Leg", Size = Vector3.new(0.6, h, 0.6), CFrame = CFrame.new(top.X + dx, floorY + h / 2, top.Z), Color = color, Material = Enum.Material.Metal, CanCollide = false, CastShadow = false, Parent = parent })
	end
	local seg = s * 3
	local n = math.max(1, math.floor(h / seg))
	for i = 0, n - 1 do
		local y0 = floorY + i * h / n
		local y1 = floorY + (i + 1) * h / n
		local p0 = Vector3.new(top.X - s, y0, top.Z)
		local p1 = Vector3.new(top.X + s, y1, top.Z)
		Build.Part({ Name = "Brace", Size = Vector3.new(0.3, 0.3, (p1 - p0).Magnitude), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Color = color, Material = Enum.Material.Metal, CanCollide = false, CastShadow = false, Parent = parent })
		Build.Part({ Name = "Tie", Size = Vector3.new(s * 2, 0.3, 0.3), CFrame = CFrame.new(top.X, y1, top.Z), Color = color, Material = Enum.Material.Metal, CanCollide = false, CastShadow = false, Parent = parent })
	end
end

return Build
