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
local PURPLE = Color3.fromRGB(70, 22, 110)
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

-- Lounge look: marble pillars with warm shadow-casting lamps at the corners,
-- and glowing strips along both long edges that the DJ booth recolours.
local function loungeDecor(center: Vector3, model: Model)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = center + Vector3.new(sx * 72, 0, sz * 23)
			Build.UprightCylinder("PillarBase", p + Vector3.new(0, 0.8, 0), 2.4, 1.6, GOLD, model, Enum.Material.Foil)
			Build.UprightCylinder("Pillar", p + Vector3.new(0, 8, 0), 1.5, 13, Color3.fromRGB(245, 240, 250), model, Enum.Material.Marble)
			local lamp = Build.Part({ Name = "PillarLamp", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.4, CFrame = CFrame.new(p + Vector3.new(0, 16.2, 0)), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon, CastShadow = false, Parent = model })
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 214, 160)
			light.Range = 34
			light.Brightness = 1.6
			light.Shadows = true
			light.Parent = lamp
		end
	end
	for _, sz in { -1, 1 } do
		local strip = Build.Part({ Name = "MoodStrip", Size = Vector3.new(146, 0.3, 0.6), CFrame = CFrame.new(center + Vector3.new(0, 0.45, sz * 28.4)), Color = Color3.fromRGB(190, 110, 255), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = model })
		for i = -2, 2 do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(i * 30, 1, 0)
			a.Parent = strip
			local glow = Instance.new("PointLight")
			glow.Name = "MoodLight"
			glow.Color = strip.Color
			glow.Range = 18
			glow.Brightness = 1.4
			glow.Parent = a
		end
	end
end

-- A DJ booth: desk with two spinning decks, speaker stacks and a disco ball.
-- VIPLoungeService gives the desk its "change the vibe" prompt.
local function djBooth(pos: Vector3, model: Model)
	local booth = Instance.new("Model")
	booth.Name = "DJBooth"
	local base = CFrame.new(pos)
	local desk = Build.Part({ Name = "Desk", Size = Vector3.new(12, 3.6, 4.6), CFrame = base * CFrame.new(0, 1.8, 0), Color = Color3.fromRGB(28, 22, 40), Parent = booth })
	Build.Part({ Name = "MoodStrip", Size = Vector3.new(12.2, 1, 0.3), CFrame = base * CFrame.new(0, 2.6, 2.4), Color = Color3.fromRGB(190, 110, 255), Material = Enum.Material.Neon, CanCollide = false, Parent = booth })
	Build.Part({ Name = "DeskTop", Size = Vector3.new(12.4, 0.3, 5), CFrame = base * CFrame.new(0, 3.75, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = booth })
	for _, dx in { -3, 3 } do
		local deck = Build.Part({ Name = "Deck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3.2, 3.2), CFrame = base * CFrame.new(dx, 4.05, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(20, 20, 24), CanCollide = false, Parent = booth })
		Build.Part({ Name = "DeckLabel", Size = Vector3.new(0.35, 0.25, 2.4), CFrame = deck.CFrame * CFrame.new(0.05, 0, 0), Color = GOLD, Material = Enum.Material.Neon, CanCollide = false, Parent = deck })
	end
	for _, dx in { -8.5, 8.5 } do
		Build.Part({ Name = "Speaker", Size = Vector3.new(4, 8, 4), CFrame = base * CFrame.new(dx, 4, 0), Color = Color3.fromRGB(24, 24, 30), Parent = booth })
		for _, dy in { 2.2, 5.8 } do
			Build.Part({ Name = "Cone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.8, 2.8), CFrame = base * CFrame.new(dx, dy, 2.05) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Metal, CanCollide = false, Parent = booth })
		end
	end
	local ball = Build.Part({ Name = "DiscoBall", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.6, CFrame = base * CFrame.new(0, 15, 6), Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Foil, Reflectance = 0.5, CanCollide = false, Parent = booth })
	Build.Part({ Name = "DiscoString", Size = Vector3.new(0.15, 6, 0.15), CFrame = base * CFrame.new(0, 19.8, 6), Color = Color3.fromRGB(60, 60, 60), CanCollide = false, Parent = booth })
	local spot = Instance.new("SpotLight")
	spot.Name = "MoodLight"
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 80
	spot.Range = 30
	spot.Brightness = 2
	spot.Color = Color3.fromRGB(190, 110, 255)
	spot.Parent = ball
	local glitter = Instance.new("Sparkles")
	glitter.SparkleColor = Color3.fromRGB(255, 255, 255)
	glitter.Parent = ball
	local sign = Build.Sign("\u{1F3A7} DJ BOOTH", base * CFrame.new(0, 6.4, -2) * CFrame.Angles(0, math.pi, 0), Vector2.new(9, 2.2), Color3.fromRGB(40, 16, 64), Color3.fromRGB(255, 220, 120), booth)
	sign.Name = "VibeSign"
	desk:SetAttribute("VIPToy", "DJ")
	booth.Parent = model
end

-- A bubbling hot tub with four seats and a jets button.
local function hotTub(pos: Vector3, model: Model)
	local tub = Instance.new("Model")
	tub.Name = "HotTub"
	Build.FlatRing("TubRim", pos + Vector3.new(0, 1.6, 0), 6.6, 8.4, 3.2, 24, Color3.fromRGB(245, 242, 248), tub, Enum.Material.Marble)
	Build.UprightCylinder("TubFloor", pos + Vector3.new(0, 0.5, 0), 6.8, 0.6, Color3.fromRGB(90, 200, 230), tub, Enum.Material.CeramicTiles)
	local water = Build.UprightCylinder("TubWater", pos + Vector3.new(0, 2.4, 0), 6.7, 0.3, Color3.fromRGB(80, 200, 255), tub, Enum.Material.Glass)
	water.Transparency = 0.35
	water.CanCollide = false
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(110, 220, 255)
	glow.Range = 16
	glow.Brightness = 1.6
	glow.Parent = water
	local source = Build.Part({ Name = "BubbleSource", Size = Vector3.new(11, 0.2, 11), CFrame = CFrame.new(pos + Vector3.new(0, 2.3, 0)), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CastShadow = false, Parent = tub })
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Name = "Bubbles"
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.1) })
	bubbles.LightEmission = 0.6
	bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	bubbles.Lifetime = NumberRange.new(0.6, 1.2)
	bubbles.Rate = 8
	bubbles.Speed = NumberRange.new(1.5, 3)
	bubbles.SpreadAngle = Vector2.new(10, 10)
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.Parent = source
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "Steam"
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) })
	steam.Lifetime = NumberRange.new(2, 3)
	steam.Rate = 3
	steam.Speed = NumberRange.new(1, 2)
	steam.EmissionDirection = Enum.NormalId.Top
	steam.Parent = source
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local p = pos + Vector3.new(math.cos(a) * 5, 1.1, math.sin(a) * 5)
		local seat = Instance.new("Seat")
		seat.Name = "TubSeat"
		seat.Anchored = true
		seat.Size = Vector3.new(2.4, 0.4, 2.4)
		seat.Transparency = 1
		seat.CFrame = CFrame.lookAt(p, Vector3.new(pos.X, p.Y, pos.Z))
		seat.Parent = tub
	end
	local button = Build.Part({ Name = "JetsButton", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.6, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, 3.45, -7.5)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(80, 230, 140), Material = Enum.Material.Neon, CanCollide = false, Parent = tub })
	button:SetAttribute("VIPToy", "HotTub")
	tub.Parent = model
end

-- A gold confetti cannon on a velvet base.
local function confettiCannon(pos: Vector3, model: Model)
	local cannon = Instance.new("Model")
	cannon.Name = "ConfettiCannon"
	local base = Build.Part({ Name = "CannonBase", Size = Vector3.new(4, 2, 4), CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)), Color = PURPLE, Material = Enum.Material.Fabric, Parent = cannon })
	Build.Part({ Name = "CannonTrim", Size = Vector3.new(4.3, 0.3, 4.3), CFrame = CFrame.new(pos + Vector3.new(0, 2.1, 0)), Color = GOLD, Material = Enum.Material.Foil, Parent = cannon })
	-- Points up and forward (+Z, into the lounge).
	local aim = CFrame.lookAt(pos + Vector3.new(0, 3.6, 0), pos + Vector3.new(0, 3.6, 0) + Vector3.new(0, 2.6, 1))
	local barrel = Build.Part({ Name = "Barrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 1.8, 1.8), CFrame = aim * CFrame.new(0, 0, -1.6) * CFrame.Angles(0, math.pi / 2, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = cannon })
	local muzzle = Build.Part({ Name = "Muzzle", Size = Vector3.new(1.4, 1.4, 0.2), CFrame = aim * CFrame.new(0, 0, -4.15), Color = Color3.fromRGB(255, 120, 200), Material = Enum.Material.Neon, CanCollide = false, Parent = cannon })
	local confetti = Instance.new("ParticleEmitter")
	confetti.Name = "Confetti"
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 70)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 140)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 255)),
	})
	confetti.Size = NumberSequence.new(1.4)
	confetti.LightEmission = 0.4
	confetti.Lifetime = NumberRange.new(2.5, 4)
	confetti.Rate = 0
	confetti.Speed = NumberRange.new(16, 26)
	confetti.SpreadAngle = Vector2.new(30, 30)
	confetti.Acceleration = Vector3.new(0, -9, 0)
	confetti.Drag = 1.6
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.RotSpeed = NumberRange.new(-300, 300)
	confetti.EmissionDirection = Enum.NormalId.Front
	confetti.Parent = muzzle
	Build.Sign("\u{1F389} CONFETTI!", CFrame.new(pos + Vector3.new(0, 1, 2.05)) * CFrame.Angles(0, math.pi, 0), Vector2.new(3.8, 1.2), PURPLE, Color3.fromRGB(255, 220, 120), cannon)
	base:SetAttribute("VIPToy", "Confetti")
	cannon.Parent = model
end

-- A golden throne with a spotlight that switches on when someone sits.
local function throne(pos: Vector3, model: Model)
	local t = Instance.new("Model")
	t.Name = "Throne"
	-- Faces +Z, into the lounge; its back is towards -Z.
	local face = CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
	Build.Part({ Name = "Dais", Size = Vector3.new(11, 0.8, 7), CFrame = face * CFrame.new(0, 0.4, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = t })
	Build.Part({ Name = "DaisTop", Size = Vector3.new(9, 0.6, 5.6), CFrame = face * CFrame.new(0, 1.1, 0), Color = PURPLE, Material = Enum.Material.Fabric, Parent = t })
	Build.Part({ Name = "ThroneBase", Size = Vector3.new(5, 2.4, 4), CFrame = face * CFrame.new(0, 2.6, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = t })
	Build.Part({ Name = "Cushion", Size = Vector3.new(4.4, 0.6, 3.6), CFrame = face * CFrame.new(0, 4.1, -0.1), Color = PURPLE, Material = Enum.Material.Fabric, Parent = t })
	Build.Part({ Name = "ThroneBack", Size = Vector3.new(5, 9, 0.8), CFrame = face * CFrame.new(0, 7.8, 2.1), Color = GOLD, Material = Enum.Material.Foil, Parent = t })
	Build.Part({ Name = "BackPad", Size = Vector3.new(3.8, 7, 0.3), CFrame = face * CFrame.new(0, 7.6, 1.6), Color = PURPLE, Material = Enum.Material.Fabric, Parent = t })
	for _, dx in { -2.8, 2.8 } do
		Build.Part({ Name = "Armrest", Size = Vector3.new(0.8, 1.6, 4), CFrame = face * CFrame.new(dx, 4.6, 0), Color = GOLD, Material = Enum.Material.Foil, Parent = t })
	end
	for i, dx in { -1.8, 0, 1.8 } do
		local mid = i == 2
		Build.Part({ Name = "CrownJewel", Shape = Enum.PartType.Ball, Size = Vector3.one * (if mid then 1.6 else 1.1), CFrame = face * CFrame.new(dx, if mid then 13.1 else 12.7, 2.1), Color = if mid then Color3.fromRGB(255, 80, 120) else GOLD, Material = if mid then Enum.Material.Neon else Enum.Material.Foil, Parent = t })
	end
	local seat = Instance.new("Seat")
	seat.Name = "ThroneSeat"
	seat.Anchored = true
	seat.Size = Vector3.new(3.4, 0.4, 3)
	seat.Transparency = 1
	seat.CFrame = face * CFrame.new(0, 4.4, -0.2)
	seat.Parent = t
	local lampPos = pos + Vector3.new(0, 20, 10)
	local lamp = Build.Part({ Name = "ThroneSpot", Size = Vector3.one, CFrame = CFrame.lookAt(lampPos, pos + Vector3.new(0, 5, 0)), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CastShadow = false, Parent = t })
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 35
	spot.Range = 32
	spot.Brightness = 5
	spot.Color = Color3.fromRGB(255, 230, 170)
	spot.Shadows = true
	spot.Enabled = false
	spot.Parent = lamp
	local shine = Instance.new("ParticleEmitter")
	shine.Name = "Shine"
	shine.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	shine.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120))
	shine.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	shine.Lifetime = NumberRange.new(1, 1.6)
	shine.Rate = 18
	shine.Speed = NumberRange.new(2, 4)
	shine.SpreadAngle = Vector2.new(180, 180)
	shine.LightEmission = 1
	shine.Enabled = false
	shine.Parent = seat
	Build.Sign("\u{1F451} SIT FOR A PHOTO", face * CFrame.new(0, 0.6, -3.55), Vector2.new(8, 1.1), PURPLE, Color3.fromRGB(255, 220, 120), t)
	t.Parent = model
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
	local carpet = Build.Part({ Name = "Carpet", Size = Vector3.new(150, 0.4, 56), CFrame = cf * CFrame.new(0, 0.2, 0), Color = Color3.new(1, 1, 1), Material = Enum.Material.Fabric, Parent = model })
	carpet.MaterialVariant = Style.PackVariants.VIPCarpet.Name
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

	loungeDecor(center, model)
	djBooth(center + Vector3.new(-60, 0, -14), model)
	hotTub(center + Vector3.new(58, 0, -12), model)
	confettiCannon(center + Vector3.new(14, 0, -22), model)
	throne(center + Vector3.new(0, 0, -22), model)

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
