--!strict
-- The Sell Station: a bright little market stall. A blue counter (the part
-- you hold E at), a glass tank of glowing water, a pile of gold coins, a
-- red-and-white striped awning and the big "SELL WATER" sign on top, so it
-- reads from across the room. Used on the floating Sell Dock and for the
-- fixed sell stations on every floor.

local Build = require(script.Parent.Build)

local SellStall = {}

-- The sign art (made for this game, uploaded privately).
local SIGN = "rbxassetid://72591297928090"
local SIGN_ASPECT = 1024 / 294

local BLUE = Color3.fromRGB(30, 140, 255)
local WHITE = Color3.fromRGB(245, 245, 248)
local RED = Color3.fromRGB(235, 60, 72)
local GOLD = Color3.fromRGB(255, 200, 60)
local WATER = Color3.fromRGB(40, 170, 255)

local function signFace(board: BasePart, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = board
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = SIGN
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = gui
end

-- Builds a stall standing on the floor at cf (its -Z is the front, where
-- players stand). Returns the model and the counter (marked ScrapBin, so
-- it gets the sell prompt).
function SellStall.Build(cf: CFrame, parent: Instance, name: string?): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name or "SellStall"
	local function part(n: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return Build.Part({ Name = n, Size = size, CFrame = cf * at, Color = color, Material = material or Enum.Material.SmoothPlastic, CanCollide = collide == true, Parent = m })
	end

	-- Counter.
	local counter = part("Counter", Vector3.new(8, 3.6, 3), CFrame.new(0, 1.8, -0.6), BLUE, Enum.Material.SmoothPlastic, true)
	counter:SetAttribute("ScrapBin", true)
	part("CounterTop", Vector3.new(8.6, 0.5, 3.6), CFrame.new(0, 3.85, -0.6), WHITE, nil, true)
	part("Kick", Vector3.new(8.2, 0.5, 3.2), CFrame.new(0, 0.25, -0.6), Color3.fromRGB(20, 90, 190))
	local stripe = part("Stripe", Vector3.new(8.1, 0.45, 0.2), CFrame.new(0, 1.3, -2.15), GOLD, Enum.Material.Neon)
	stripe.CastShadow = false
	-- A big gold coin badge on the front.
	part("Badge", Vector3.new(0.3, 2, 2), CFrame.new(0, 2.55, -2.2) * CFrame.Angles(0, math.pi / 2, 0), GOLD, Enum.Material.Foil).Shape = Enum.PartType.Cylinder
	part("BadgeRim", Vector3.new(0.2, 2.3, 2.3), CFrame.new(0, 2.55, -2.12) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(200, 140, 30), Enum.Material.Metal).Shape = Enum.PartType.Cylinder

	-- Glass tank of glowing water on the counter.
	local tankAt = CFrame.new(-2.5, 6.3, 0)
	local glass = part("Tank", Vector3.new(4.4, 3.2, 3.2), tankAt * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(220, 245, 255), Enum.Material.Glass)
	glass.Shape = Enum.PartType.Cylinder
	glass.Transparency = 0.7
	local water = part("TankWater", Vector3.new(3.4, 2.8, 2.8), tankAt * CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), WATER, Enum.Material.Neon)
	water.Shape = Enum.PartType.Cylinder
	water.Transparency = 0.05
	part("TankLid", Vector3.new(0.5, 3.5, 3.5), tankAt * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.pi / 2), WHITE).Shape = Enum.PartType.Cylinder
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(Color3.new(1, 1, 1))
	bubbles.Size = NumberSequence.new(0.25)
	bubbles.Lifetime = NumberRange.new(1, 1.4)
	bubbles.Speed = NumberRange.new(1.5, 2.5)
	bubbles.Rate = 6
	bubbles.EmissionDirection = Enum.NormalId.Right -- up, once the cylinder is turned
	bubbles.Parent = water
	local glow = Instance.new("PointLight")
	glow.Color = WATER
	glow.Range = 12
	glow.Brightness = 1.2
	glow.Parent = water

	-- A pile of coins.
	for i, spec in { { 2.0, 0.0, 0 }, { 2.6, -0.5, 0.3 }, { 1.5, -0.6, 0.6 }, { 2.2, -0.3, 0.9 }, { 2.4, 0.4, 0.2 } } do
		local coin = part("Coin", Vector3.new(0.35, 1.3, 1.3), CFrame.new(spec[1], 4.28 + (i - 1) * 0.18, spec[2] - 0.6) * CFrame.Angles(0, spec[3], math.pi / 2 + (i % 2) * 0.15), GOLD, Enum.Material.Foil)
		coin.Shape = Enum.PartType.Cylinder
	end

	-- Posts and a striped awning.
	for _, x in { -4.1, 4.1 } do
		for _, z in { -2.4, 1.6 } do
			part("Post", Vector3.new(0.5, 8.4, 0.5), CFrame.new(x, 4.2, z), WHITE, nil, true)
		end
	end
	local stripes = 8
	for i = 1, stripes do
		local x = -4.8 + (i - 0.5) * (9.6 / stripes)
		part("Awning", Vector3.new(9.6 / stripes, 0.35, 5.4), CFrame.new(x, 8.75, -0.4) * CFrame.Angles(math.rad(-12), 0, 0), if i % 2 == 0 then WHITE else RED, Enum.Material.Fabric)
	end
	-- Scalloped front edge.
	for i = 1, stripes do
		local x = -4.8 + (i - 0.5) * (9.6 / stripes)
		local s = part("Scallop", Vector3.new(0.3, 1.2, 1.2), CFrame.new(x, 8.05, -3.05) * CFrame.Angles(0, math.pi / 2, 0), if i % 2 == 0 then WHITE else RED, Enum.Material.Fabric)
		s.Shape = Enum.PartType.Cylinder
	end

	-- The sign on top, readable from both sides.
	local w = 9.6
	local board = part("Sign", Vector3.new(w, w / SIGN_ASPECT, 0.2), CFrame.new(0, 9.4 + w / SIGN_ASPECT / 2, -0.4), WHITE)
	board.Transparency = 1
	board.CastShadow = false
	signFace(board, Enum.NormalId.Front)
	signFace(board, Enum.NormalId.Back)

	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 230, 170)
	lamp.Range = 16
	lamp.Brightness = 1
	lamp.Parent = stripe

	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d:SetAttribute("NoDress", true)
		end
	end
	m.PrimaryPart = counter
	m.Parent = parent
	return m, counter
end

return SellStall
