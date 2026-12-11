--!strict
-- The floating Sell Dock: a little wooden raft with a water pump on it that
-- rides on the water surface, so on every level there is always somewhere
-- to climb out of the water and sell what's in your bag, without
-- teleporting. It sits against the wall of whichever area the water is in
-- and follows the water down as it drains, stage after stage.
--
-- (Each floor also has a fixed Sell Bin for once the water has gone.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local Build = require(script.Parent.Build)
local SellStall = require(script.Parent.SellStall)

local SellDock = {}

local WOOD = Color3.fromRGB(150, 104, 66)
local WOOD_DARK = Color3.fromRGB(104, 70, 44)
local GOLD = Color3.fromRGB(255, 205, 80)

-- Which way the dock sits from the middle of each area (degrees), picked
-- to stay clear of gates, ladders and big props.
local ANGLE = { Bowl = 40, Junction = 160, Caverns = 120, Deep = 220, Bottom = 140 }

local model: Model
local root: BasePart

local function build(): Model
	local m = Instance.new("Model")
	m.Name = "SellDock"
	-- Local frame: deck centre at the origin, +Z points out of the water
	-- towards the wall, -Z points at the middle of the water (the ramp).
	local base = CFrame.new()
	root = Build.Part({ Name = "Deck", Size = Vector3.new(14, 1.2, 11), CFrame = base, Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = m })
	for i = -2, 2 do
		Build.Part({ Name = "Plank", Size = Vector3.new(14.2, 0.25, 0.35), CFrame = base * CFrame.new(0, 0.7, i * 2.4), Color = WOOD_DARK, Material = Enum.Material.Wood, CanCollide = false, Parent = m })
	end
	-- Barrel floats under the corners, half under water.
	for _, x in { -5.5, 5.5 } do
		for _, z in { -3.6, 3.6 } do
			local barrel = Build.Part({ Name = "Float", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.2, 3, 3), CFrame = base * CFrame.new(x, -1.6, z) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(70, 120, 200), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
			barrel.Reflectance = 0.05
			Build.Part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 3.15, 3.15), CFrame = base * CFrame.new(x, -1.6, z) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
		end
	end
	-- Ramp from the water (where swimmers' feet are) up onto the deck.
	local ramp = Instance.new("WedgePart")
	ramp.Name = "Ramp"
	ramp.Anchored = true
	ramp.Size = Vector3.new(6, 3.6, 7)
	-- A wedge rises towards its -Z face; turn it so it rises towards the deck.
	ramp.CFrame = base * CFrame.new(0, -1.2, -8.9) * CFrame.Angles(0, math.pi, 0)
	ramp.Color = WOOD
	ramp.Material = Enum.Material.WoodPlanks
	ramp.TopSurface = Enum.SurfaceType.Smooth
	ramp.Parent = m
	-- Rope rails along the sides.
	for _, x in { -6.6, 6.6 } do
		for _, z in { -4.8, 0, 4.8 } do
			Build.Part({ Name = "Post", Size = Vector3.new(0.4, 2.6, 0.4), CFrame = base * CFrame.new(x, 1.9, z), Color = WOOD_DARK, Material = Enum.Material.Wood, Parent = m })
		end
		Build.Part({ Name = "Rope", Size = Vector3.new(0.25, 0.25, 9.8), CFrame = base * CFrame.new(x, 2.9, 0), Color = Color3.fromRGB(220, 200, 150), Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
	end

	-- The sell stall: you hold E at its counter to sell.
	SellStall.Build(base * CFrame.new(0, 0.6, 3.4), m, "Stall")
	-- Little flag so you can spot it from across the water.
	Build.Part({ Name = "FlagPole", Size = Vector3.new(0.3, 9, 0.3), CFrame = base * CFrame.new(-6.2, 5.1, 4.6), Color = Color3.fromRGB(220, 220, 225), Material = Enum.Material.Metal, CanCollide = false, Parent = m })
	Build.Part({ Name = "Flag", Size = Vector3.new(3, 2, 0.1), CFrame = base * CFrame.new(-4.6, 8.4, 4.6), Color = GOLD, Material = Enum.Material.Fabric, CanCollide = false, Parent = m })

	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d:SetAttribute("NoDress", true)
		end
	end
	m.PrimaryPart = root
	return m
end

-- Where the dock should be for a water height, or nil in a narrow pipe or
-- shaft (it waits where it was until the water reaches the next area).
local function placeFor(y: number): CFrame?
	local zone = DrainMath.ZoneAt(y)
	local deckY = y + 0.75
	if zone.Kind == "Box" then
		local half = DrainMath.SewerHalfWidthAtY(y)
		if half < 10 then
			return nil
		end
		local pos = Vector3.new(zone.MinX + 40, deckY, zone.Center.Z + half - 7)
		-- -Z (the ramp) faces the middle of the tunnel.
		return CFrame.lookAt(pos, pos - Vector3.new(0, 0, 1))
	end
	local angle = ANGLE[zone.Name]
	if not angle then
		return nil
	end
	local radius = DrainMath.RadiusAt(zone, y)
	if radius < 24 then
		return nil
	end
	local a = math.rad(angle)
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	local pos = Vector3.new(zone.Center.X, deckY, zone.Center.Z) + out * (radius - 8)
	-- The dock's -Z (the ramp) faces the middle, +Z the wall.
	return CFrame.lookAt(pos, pos - out)
end

-- Builds the dock. getWaterY returns the current water height.
function SellDock.Start(getWaterY: () -> number)
	local existing = workspace:FindFirstChild("SellDock")
	if existing then
		existing:Destroy()
	end
	model = build()
	local first = placeFor(getWaterY()) or CFrame.new(Config.World.BowlCenter + Vector3.new(0, 1000, 0))
	model:PivotTo(first)
	model.Parent = workspace
	task.spawn(function()
		local last = first
		while model.Parent do
			task.wait(0.15)
			local target = placeFor(getWaterY())
			if target and (target.Position - last.Position).Magnitude > 0.02 then
				last = target
				model:PivotTo(target)
			end
		end
	end)
end

return SellDock
