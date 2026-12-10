--!strict
-- Small gameplay props placed around the world:
--   * Sell Bins, where you sell the water and finds in your bag (one per
--     floor; the floating Sell Dock in SellDock.luau covers the water)
--   * the VIP lounge on top of the tank, and the VIP pad on the seat that
--     takes VIPs up there (others get offered the VIP pass)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Build = require(script.Parent.Build)

local ExtrasBuilder = {}

local W = Config.World
local GOLD = Color3.fromRGB(255, 200, 70)
local VELVET = Color3.fromRGB(120, 24, 52)
local BIN_GREEN = Color3.fromRGB(46, 120, 84)
local BIN_DARK = Color3.fromRGB(30, 70, 52)

local SEAT_TOP = W.BowlCenter.Y + W.RimTubeRadius + W.SeatThickness - 1
local SEAT_MID = (W.SeatInnerRadius + W.SeatOuterRadius) / 2

-- Floor spots for Scrap Bins (bottom-centre of the bin, then which way it
-- faces). Underground spots sit on walkable floors next to each water area.
local BIN_SPOTS: { { Name: string, Position: Vector3, Yaw: number } } = {
	{ Name = "Seat", Position = Vector3.new(W.BowlCenter.X - SEAT_MID * math.sin(0.42), SEAT_TOP, W.BowlCenter.Z - SEAT_MID * math.cos(0.42)), Yaw = math.rad(-24) },
	{ Name = "Junction", Position = Vector3.new(20, -120, -52), Yaw = 0 },
	{ Name = "Sewer", Position = Vector3.new(100, -208, 29), Yaw = math.pi },
	{ Name = "Caverns", Position = Vector3.new(282.6, -410, 98.5), Yaw = math.pi },
	{ Name = "Deep", Position = Vector3.new(300, -528, 90), Yaw = math.pi },
	{ Name = "Bottom", Position = Vector3.new(370, -740, 0), Yaw = -math.pi / 2 },
}

local function scrapBin(spot: { Name: string, Position: Vector3, Yaw: number }, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "ScrapBin_" .. spot.Name
	local base = CFrame.new(spot.Position) * CFrame.Angles(0, spot.Yaw, 0)
	local body = Build.Part({
		Name = "Body",
		Size = Vector3.new(9, 6, 5.5),
		CFrame = base * CFrame.new(0, 3, 0),
		Color = BIN_GREEN,
		Material = Enum.Material.DiamondPlate,
		Parent = model,
	})
	body:SetAttribute("ScrapBin", true)
	Build.Part({ Name = "Rim", Size = Vector3.new(9.6, 0.6, 6.1), CFrame = base * CFrame.new(0, 6.1, 0), Color = BIN_DARK, Material = Enum.Material.Metal, Parent = model })
	-- Lid propped open at the back.
	Build.Part({ Name = "Lid", Size = Vector3.new(9.4, 0.4, 5.6), CFrame = base * CFrame.new(0, 7.6, 3.2) * CFrame.Angles(math.rad(-65), 0, 0), Color = BIN_DARK, Material = Enum.Material.Metal, Parent = model })
	-- A heap of junk peeking out.
	local junk = { Color3.fromRGB(200, 170, 90), Color3.fromRGB(150, 150, 160), Color3.fromRGB(190, 90, 70), Color3.fromRGB(90, 140, 200) }
	for i = 1, 5 do
		Build.Part({
			Name = "Junk",
			Shape = if i % 2 == 0 then Enum.PartType.Ball else Enum.PartType.Block,
			Size = Vector3.one * (1.2 + (i % 3) * 0.5),
			CFrame = base * CFrame.new(-3 + i * 1.2, 6.3, (i % 2) * 1.2 - 0.6) * CFrame.Angles(i, i * 2, 0),
			Color = junk[(i % #junk) + 1],
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = model,
		})
	end
	-- Glowing stripe and a sign so it reads in the dark.
	local stripe = Build.Part({ Name = "Stripe", Size = Vector3.new(9.1, 0.5, 5.6), CFrame = base * CFrame.new(0, 1.2, 0), Color = Color3.fromRGB(255, 210, 80), Material = Enum.Material.Neon, CanCollide = false, Parent = model })
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 140)
	light.Range = 14
	light.Brightness = 0.8
	light.Parent = stripe
	Build.Sign("\u{1F4B0} SELL", base * CFrame.new(0, 10, -0.2) * CFrame.Angles(0, math.pi, 0), Vector2.new(10, 2.6), Color3.fromRGB(24, 40, 34), Color3.fromRGB(255, 220, 110), model)
	Build.Part({ Name = "Post", Size = Vector3.new(0.4, 2.6, 0.4), CFrame = base * CFrame.new(0, 7.6, 0), Color = BIN_DARK, Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	model.Parent = parent
end

-- A fancy VIP sign: purple velvet board, gold frame, gold gradient text and
-- a soft glow, so it reads as premium instead of a flat yellow block.
local PURPLE = Color3.fromRGB(70, 22, 110)
local function vipSign(text: string, cf: CFrame, size: Vector2, parent: Instance): Part
	local board = Build.Part({ Name = "VIPSign", Size = Vector3.new(size.X, size.Y, 0.8), CFrame = cf, Color = PURPLE, Material = Enum.Material.Fabric, CastShadow = false, Parent = parent })
	local t = 0.5
	for _, spec in {
		{ Vector3.new(size.X + t * 2, t, 1.1), Vector3.new(0, size.Y / 2 + t / 2, 0) },
		{ Vector3.new(size.X + t * 2, t, 1.1), Vector3.new(0, -size.Y / 2 - t / 2, 0) },
		{ Vector3.new(t, size.Y, 1.1), Vector3.new(size.X / 2 + t / 2, 0, 0) },
		{ Vector3.new(t, size.Y, 1.1), Vector3.new(-size.X / 2 - t / 2, 0, 0) },
	} do
		Build.Part({ Name = "Frame", Size = spec[1], CFrame = cf * CFrame.new(spec[2]), Color = GOLD, Material = Enum.Material.Foil, CastShadow = false, Parent = parent })
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.Parent = board
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.Parent = gui
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new(Color3.fromRGB(120, 40, 170), Color3.fromRGB(40, 10, 70))
	bgGrad.Rotation = 90
	bgGrad.Parent = bg
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = bg
	local textGrad = Instance.new("UIGradient")
	textGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 170)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 200, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 140, 30)),
	})
	textGrad.Rotation = 90
	textGrad.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(60, 20, 10)
	stroke.Parent = label
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(220, 150, 255)
	glow.Range = 18
	glow.Brightness = 1.2
	glow.Parent = board
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120))
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Rate = 6
	sparkle.Speed = NumberRange.new(0.5, 1.5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.LightEmission = 1
	sparkle.Parent = board
	return board
end

-- VIP lounge on the tank lid.
local function vipLounge(parent: Instance): CFrame
	local model = Instance.new("Model")
	model.Name = "VIPLounge"
	local frontZ = W.BowlCenter.Z + W.SeatOuterRadius + 14
	local lidTop = W.BowlCenter.Y - 24 + W.TankHeight + 12
	local center = Vector3.new(W.BowlCenter.X, lidTop, frontZ + W.TankDepth / 2)
	local cf = CFrame.new(center)

	-- Red carpet, gold rope posts, sofas, a gold plunger statue.
	Build.Part({ Name = "Carpet", Size = Vector3.new(150, 0.4, 56), CFrame = cf * CFrame.new(0, 0.2, 0), Color = VELVET, Material = Enum.Material.Fabric, Parent = model })
	Build.Part({ Name = "CarpetTrim", Size = Vector3.new(152, 0.3, 58), CFrame = cf * CFrame.new(0, 0.1, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = model })
	for i = -3, 3 do
		for _, z in { -27, 27 } do
			local post = Build.UprightCylinder("RopePost", center + Vector3.new(i * 24, 2.5, z), 0.6, 5, GOLD, model, Enum.Material.Foil)
			post.CanCollide = false
			Build.Part({ Name = "PostTop", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = CFrame.new(center + Vector3.new(i * 24, 5.4, z)), Color = GOLD, Material = Enum.Material.Foil, Parent = model })
			if i < 3 then
				Build.Part({ Name = "Rope", Size = Vector3.new(24, 0.5, 0.5), CFrame = CFrame.new(center + Vector3.new(i * 24 + 12, 4.4, z)), Color = VELVET, Material = Enum.Material.Fabric, CanCollide = false, Parent = model })
			end
		end
	end
	for _, side in { -1, 1 } do
		local sofa = cf * CFrame.new(side * 50, 0, 10) * CFrame.Angles(0, if side < 0 then math.pi / 2 else -math.pi / 2, 0)
		Build.Part({ Name = "SofaSeat", Size = Vector3.new(16, 2.4, 6), CFrame = sofa * CFrame.new(0, 1.6, 0), Color = VELVET, Material = Enum.Material.Fabric, Parent = model })
		Build.Part({ Name = "SofaBack", Size = Vector3.new(16, 5, 1.6), CFrame = sofa * CFrame.new(0, 3.6, 3), Color = VELVET, Material = Enum.Material.Fabric, Parent = model })
		for _, arm in { -1, 1 } do
			Build.Part({ Name = "SofaArm", Size = Vector3.new(1.6, 3.6, 6), CFrame = sofa * CFrame.new(arm * 8, 2.2, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = model })
		end
		local seat = Instance.new("Seat")
		seat.Name = "Cushion"
		seat.Anchored = true
		seat.Size = Vector3.new(4, 0.6, 4)
		seat.Transparency = 1
		seat.CFrame = sofa * CFrame.new(0, 3, -0.5)
		seat.Parent = model
	end
	-- Gold plunger statue in the middle.
	Build.UprightCylinder("Plinth", center + Vector3.new(0, 1.5, 12), 5, 3, Color3.fromRGB(40, 30, 40), model, Enum.Material.Marble)
	Build.UprightCylinder("StatueStick", center + Vector3.new(0, 10, 12), 0.8, 14, GOLD, model, Enum.Material.Foil)
	local cup = Build.Part({ Name = "StatueCup", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 5, 7), CFrame = CFrame.new(center + Vector3.new(0, 18, 12)), Color = GOLD, Material = Enum.Material.Foil, Parent = model })
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = GOLD
	sparkle.Parent = cup
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 220, 140)
	glow.Range = 40
	glow.Brightness = 1.2
	glow.Parent = cup
	vipSign("\u{1F451} VIP", cf * CFrame.new(0, 16, 26) * CFrame.Angles(0, math.pi, 0), Vector2.new(30, 9), model)

	-- Pad back down to the seat.
	local back = Build.Part({ Name = "ReturnPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 10, 10), CFrame = CFrame.new(center + Vector3.new(-30, 0.6, -16)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(110, 200, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = model })
	back:SetAttribute("ReturnPad", true)
	Build.Sign("\u{2B07} BACK TO SEAT", CFrame.new(center + Vector3.new(-30, 6, -16)) * CFrame.Angles(0, math.pi, 0), Vector2.new(12, 2.6), Color3.fromRGB(20, 40, 60), Color3.fromRGB(170, 230, 255), model)

	-- The VIP scrap bin.
	scrapBin({ Name = "VIP", Position = center + Vector3.new(30, 0.4, -16), Yaw = 0 }, model)

	model.Parent = parent
	return CFrame.new(center + Vector3.new(0, 4, -10))
end

-- The VIP pad on the seat. Returns the pad.
local function vipPad(parent: Instance): BasePart
	local angle = -0.42
	local pos = Vector3.new(W.BowlCenter.X - SEAT_MID * math.sin(angle), SEAT_TOP + 0.3, W.BowlCenter.Z - SEAT_MID * math.cos(angle))
	-- Purple velvet base, a gold rim and a softly glowing purple centre,
	-- with sparkles rising off it.
	Build.Part({ Name = "VIPPadBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 13, 13), CFrame = CFrame.new(pos - Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = PURPLE, Material = Enum.Material.Fabric, CanCollide = false, Parent = parent })
	Build.Torus("VIPPadRim", pos + Vector3.new(0, 0.15, 0), 6.3, 0.45, 24, GOLD, parent, Enum.Material.Foil, 0.15)
	local pad = Build.Part({ Name = "VIPPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(170, 90, 255), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Parent = parent })
	pad:SetAttribute("VIPPad", true)
	local rise = Instance.new("ParticleEmitter")
	rise.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rise.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(210, 150, 255))
	rise.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	rise.Lifetime = NumberRange.new(1.2, 2)
	rise.Rate = 14
	rise.Speed = NumberRange.new(3, 6)
	rise.EmissionDirection = Enum.NormalId.Right -- the cylinder lies on its side, so +X points up
	rise.SpreadAngle = Vector2.new(12, 12)
	rise.LightEmission = 1
	rise.Parent = pad
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(200, 140, 255)
	light.Range = 16
	light.Brightness = 1.5
	light.Parent = pad
	vipSign("\u{1F451} VIP", CFrame.lookAt(pos + Vector3.new(0, 9, 0), Vector3.new(W.BowlCenter.X, pos.Y + 9, W.BowlCenter.Z)) * CFrame.Angles(0, math.pi, 0), Vector2.new(9, 3.4), parent)
	return pad
end

-- Stone steps spiralling up the inside of the bowl to the seat, so you can
-- walk out of the water (to the Sell Bin on the seat) at any water level
-- instead of teleporting. The bottom of the bowl is shallow enough to walk
-- on, so the steps start where it gets steep.
local function bowlStairs(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "BowlStairs"
	local c = W.BowlCenter
	local R = W.BowlRadius
	local STEP_RISE = 1.4
	local STEP_ALONG = 3.6 -- studs between steps along the wall
	local START_Y = 92
	local END_Y = SEAT_TOP - 0.4
	local END_ANGLE = math.rad(232) -- ends next to the Sell Bin on the seat
	-- Walk the spiral backwards from the top so it ends exactly there.
	local steps = {}
	local angle = END_ANGLE
	local y = END_Y
	while y >= START_Y do
		local wall = math.sqrt(math.max(R * R - (c.Y - math.min(y, c.Y)) ^ 2, 0))
		-- Stay inside the seat's inner edge near the top so heads clear it.
		local r = math.min(wall - 2.6, W.SeatInnerRadius - 6)
		table.insert(steps, 1, { Y = y, Angle = angle, Radius = r })
		angle -= STEP_ALONG / r
		y -= STEP_RISE
	end
	local stone = Color3.fromRGB(236, 232, 224)
	local edgeColor = Color3.fromRGB(70, 150, 230)
	for i, s in steps do
		local pos = Vector3.new(c.X + math.cos(s.Angle) * s.Radius, s.Y - 0.5, c.Z + math.sin(s.Angle) * s.Radius)
		local out = Vector3.new(math.cos(s.Angle), 0, math.sin(s.Angle))
		local cf = CFrame.lookAt(pos, pos + out)
		-- Deep enough to reach back into the curved wall. The top few bridge
		-- the gap over the rim onto the seat.
		local depth = if s.Y > W.BowlCenter.Y + 5 then 13 else 7
		Build.Part({ Name = "Step", Size = Vector3.new(5, 1, depth), CFrame = cf * CFrame.new(0, 0, -1 - (depth - 7) / 2), Color = stone, Material = Enum.Material.Marble, Parent = model })
		-- A thin blue nosing so the steps read from across the bowl.
		Build.Part({ Name = "Nosing", Size = Vector3.new(5.04, 0.24, 0.5), CFrame = cf * CFrame.new(0, 0.42, 2.27), Color = edgeColor, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = model })
		if i % 6 == 0 then
			local lamp = Build.Part({ Name = "StepLight", Size = Vector3.new(0.8, 0.3, 0.8), CFrame = cf * CFrame.new(1.6, 0.6, -2.4), Color = Color3.fromRGB(255, 236, 190), Material = Enum.Material.Neon, CanCollide = false, Parent = model })
			local light = Instance.new("PointLight")
			light.Range = 10
			light.Brightness = 0.7
			light.Color = Color3.fromRGB(255, 230, 180)
			light.Parent = lamp
		end
	end
	-- Sign at the bottom of the steps.
	local first = steps[1]
	if first then
		local p = Vector3.new(c.X + math.cos(first.Angle) * (first.Radius + 1), first.Y + 4, c.Z + math.sin(first.Angle) * (first.Radius + 1))
		Build.Sign("\u{2B06} WAY OUT", CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)), Vector2.new(7, 1.8), Color3.fromRGB(20, 50, 90), Color3.fromRGB(170, 230, 255), model)
	end
	model.Parent = parent
end

export type Built = { VIPPad: BasePart, LoungeCFrame: CFrame }

function ExtrasBuilder.Build(): Built
	local existing = workspace:FindFirstChild("Extras")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Extras"
	for _, spot in BIN_SPOTS do
		scrapBin(spot, root)
	end
	bowlStairs(root)
	local lounge = vipLounge(root)
	local pad = vipPad(root)
	root.Parent = workspace
	local _ = Style
	return { VIPPad = pad, LoungeCFrame = lounge }
end

return ExtrasBuilder
