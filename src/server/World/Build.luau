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

return Build
