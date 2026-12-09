--!strict
-- Small gameplay props placed around the world:
--   * Scrap Bins, where you sell the finds in your bag (one per area)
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
	Build.Sign("\u{1FA99} SELL FINDS", base * CFrame.new(0, 10, -0.2) * CFrame.Angles(0, math.pi, 0), Vector2.new(10, 2.6), Color3.fromRGB(24, 40, 34), Color3.fromRGB(255, 220, 110), model)
	Build.Part({ Name = "Post", Size = Vector3.new(0.4, 2.6, 0.4), CFrame = base * CFrame.new(0, 7.6, 0), Color = BIN_DARK, Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	model.Parent = parent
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
	Build.Sign("\u{1F451} VIP LOUNGE", cf * CFrame.new(0, 16, 26) * CFrame.Angles(0, math.pi, 0), Vector2.new(40, 8), VELVET, GOLD, model)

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
	local pad = Build.Part({ Name = "VIPPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), Color = GOLD, Material = Enum.Material.Neon, CanCollide = false, Parent = parent })
	pad:SetAttribute("VIPPad", true)
	Build.Part({ Name = "VIPPadRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 12.5, 12.5), CFrame = CFrame.new(pos - Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = VELVET, Material = Enum.Material.Fabric, CanCollide = false, Parent = parent })
	Build.Sign("\u{1F451} VIP LOUNGE", CFrame.lookAt(pos + Vector3.new(0, 9, 0), Vector3.new(W.BowlCenter.X, pos.Y + 9, W.BowlCenter.Z)) * CFrame.Angles(0, math.pi, 0), Vector2.new(12, 3), VELVET, GOLD, parent)
	return pad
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
	local lounge = vipLounge(root)
	local pad = vipPad(root)
	root.Parent = workspace
	local _ = Style
	return { VIPPad = pad, LoungeCFrame = lounge }
end

return ExtrasBuilder
