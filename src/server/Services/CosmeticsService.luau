--!strict
-- Puts a player's cosmetics on their character: trail, aura, hat, the name
-- tag over their head (VIP badge, earned title, bought tag) and which
-- plunging animation the client plays. The plunger skin is applied by
-- ToolService when it builds the plunger.
--
-- Cosmetics only change looks, never power.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage.Shared.Shop)
local Style = require(ReplicatedStorage.Shared.Style)
local PlayerDataService = require(script.Parent.PlayerDataService)

local CosmeticsService = {}

local TAG = "DTT_Cosmetic"

local function clear(character: Model)
	for _, d in character:GetDescendants() do
		if d:GetAttribute(TAG) then
			d:Destroy()
		end
	end
end

local function mark(inst: Instance): Instance
	inst:SetAttribute(TAG, true)
	return inst
end

local function addTrail(root: BasePart, colors: ColorSequence)
	local a0 = mark(Instance.new("Attachment")) :: Attachment
	a0.Position = Vector3.new(0, 1, 0)
	a0.Parent = root
	local a1 = mark(Instance.new("Attachment")) :: Attachment
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root
	local trail = mark(Instance.new("Trail")) :: Trail
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = colors
	trail.Lifetime = 0.6
	trail.LightEmission = 0.6
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = root
end

local function addAura(root: BasePart, color: Color3)
	local aura = mark(Instance.new("ParticleEmitter")) :: ParticleEmitter
	aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	aura.Color = ColorSequence.new(color)
	aura.LightEmission = 1
	aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 0) })
	aura.Lifetime = NumberRange.new(0.8, 1.4)
	aura.Rate = 18
	aura.Speed = NumberRange.new(0.5, 2)
	aura.SpreadAngle = Vector2.new(180, 180)
	aura.Shape = Enum.ParticleEmitterShape.Cylinder
	aura.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	aura.Parent = root
	local light = mark(Instance.new("PointLight")) :: PointLight
	light.Color = color
	light.Range = 10
	light.Brightness = 0.8
	light.Parent = root
end

-- Simple hats built from parts, welded to the head.
local function addHat(head: BasePart, key: string)
	local parts: { { any } } = {}
	if key == "HatCrown" then
		local white = Color3.fromRGB(246, 246, 240)
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			table.insert(parts, { Enum.PartType.Cylinder, Vector3.new(1.3, 0.9, 0.9), CFrame.new(math.cos(a) * 0.7, 1.15, math.sin(a) * 0.7) * CFrame.Angles(0, 0, math.pi / 2), white })
		end
		table.insert(parts, { Enum.PartType.Cylinder, Vector3.new(0.3, 1.9, 1.9), CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.pi / 2), white })
	elseif key == "HatDuck" then
		table.insert(parts, { Enum.PartType.Ball, Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 1.2, 0.1), Style.Colors.Duck })
		table.insert(parts, { Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 1.9, -0.3), Style.Colors.Duck })
		table.insert(parts, { Enum.PartType.Block, Vector3.new(0.5, 0.25, 0.5), CFrame.new(0, 1.85, -0.75), Style.Colors.DuckBeak })
	elseif key == "HatPlunger" then
		table.insert(parts, { Enum.PartType.Ball, Vector3.new(1.6, 1, 1.6), CFrame.new(0, 0.85, 0), Color3.fromRGB(236, 48, 64) })
		table.insert(parts, { Enum.PartType.Cylinder, Vector3.new(2.2, 0.3, 0.3), CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(176, 120, 74) })
	end
	for _, spec in parts do
		local part = mark(Instance.new("Part")) :: Part
		part.Name = "Hat"
		part.Shape = spec[1]
		part.Size = spec[2]
		part.Color = spec[4]
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = head.CFrame * spec[3]
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = part
		weld.Parent = part
		part.Parent = head
	end
end

local function addNameTag(head: BasePart, player: Player, d: PlayerDataService.PlayerData)
	local lines: { { Text: string, Color: Color3 } } = {}
	if d.Passes.VIP then
		table.insert(lines, { Text = "\u{1F451} VIP", Color = Shop.VIPColor })
	end
	local tag = d.Equipped.Tag and Shop.Tags[d.Equipped.Tag]
	if tag then
		table.insert(lines, { Text = tag.Text, Color = tag.Color })
	end
	if d.Title ~= "" then
		table.insert(lines, { Text = d.Title, Color = Color3.fromRGB(150, 230, 255) })
	end
	if #lines == 0 then
		return
	end
	local gui = mark(Instance.new("BillboardGui")) :: BillboardGui
	gui.Name = "NameTag"
	gui.Size = UDim2.fromOffset(220, 26 * #lines)
	gui.StudsOffset = Vector3.new(0, 2.6 + 0.35 * #lines, 0)
	gui.MaxDistance = 120
	gui.AlwaysOnTop = false
	gui.Adornee = head
	-- Other players see your tag; you don't, so it never floats in front of
	-- your own view (it was covering signs and the HUD).
	gui.PlayerToHideFrom = player
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	for _, line in lines do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, 24)
		label.BackgroundTransparency = 1
		label.Font = Style.Font
		label.TextScaled = true
		label.Text = line.Text
		label.TextColor3 = line.Color
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(16, 22, 44)
		stroke.Parent = label
		label.Parent = gui
	end
	gui.Parent = head
end

function CosmeticsService.Apply(player: Player)
	local character = player.Character
	local d = PlayerDataService.Get(player)
	if not character or not d then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local head = character:FindFirstChild("Head") :: BasePart?
	if not root or not head then
		return
	end
	clear(character)
	local eq = d.Equipped
	if eq.Trail and Shop.Trails[eq.Trail] then
		addTrail(root, Shop.Trails[eq.Trail])
	end
	if eq.Aura and Shop.Auras[eq.Aura] then
		addAura(root, Shop.Auras[eq.Aura])
	end
	if eq.Hat then
		addHat(head, eq.Hat)
	end
	addNameTag(head, player, d)
	player:SetAttribute("PlungeAnim", eq.Animation or "")
	player:SetAttribute("PlungerSkin", eq.Skin or "")
	player:SetAttribute("IsVIP", d.Passes.VIP == true)
end

function CosmeticsService.Init()
	-- Re-apply on spawn and whenever their profile changes (cheap enough:
	-- only a few instances).
	local last: { [Player]: string } = {}
	local function signature(d: PlayerDataService.PlayerData): string
		local eq = d.Equipped
		return table.concat({ eq.Trail or "", eq.Aura or "", eq.Hat or "", eq.Tag or "", eq.Animation or "", eq.Skin or "", d.Title, tostring(d.Passes.VIP) }, "|")
	end
	PlayerDataService.OnLoaded(function(player, d)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 10)
			character:WaitForChild("HumanoidRootPart", 10)
			CosmeticsService.Apply(player)
		end)
		CosmeticsService.Apply(player)
		last[player] = signature(d)
	end)
	-- Poll for changes a couple of times a second (equips, new titles).
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local d = PlayerDataService.Get(player)
				if d then
					local sig = signature(d)
					if sig ~= last[player] then
						last[player] = sig
						CosmeticsService.Apply(player)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return CosmeticsService
