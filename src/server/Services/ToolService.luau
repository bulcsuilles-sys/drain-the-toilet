--!strict
-- Builds the plunger Tool from a Config.Plungers entry and hands one to every
-- player when they spawn.
--
-- Layout inside the Tool (the client relies on these names):
--   Handle  invisible grip point in the player's hand
--   Stick   wooden handle, runs down the Handle's -Y axis
--   Cup     rubber cup (SpecialMesh "CupMesh" is squashed when plunging)
--   Tip     Attachment at the bottom of the cup, where splashes appear

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local ToolService = {}

local TOOL_NAME = "Plunger"

local function visualPart(name: string, shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, handle: BasePart, tool: Tool): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = handle.CFrame * offset
	-- A classic Weld with a fixed offset, so the shape never depends on
	-- where the parts happened to be when the weld switched on.
	local weld = Instance.new("Weld")
	weld.Part0 = handle
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = tool
	return part
end

-- Particles for a skin's effect, on the cup.
local function addSkinEffect(cup: BasePart, skin: Shop.SkinDef)
	if not skin.Effect then
		return
	end
	if skin.Effect == "Rainbow" then
		cup:SetAttribute("Rainbow", true) -- the client cycles the colour
		return
	end
	if skin.Effect == "Fire" then
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 4
		fire.Color = Color3.fromRGB(255, 140, 40)
		fire.SecondaryColor = Color3.fromRGB(255, 60, 20)
		fire.Parent = cup
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "SkinFx"
	emitter.Color = ColorSequence.new(skin.EffectColor or Color3.new(1, 1, 1))
	emitter.LightEmission = 0.7
	emitter.Rate = 6
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.25, 0)
	if skin.Effect == "Bubbles" then
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Acceleration = Vector3.new(0, 4, 0)
		emitter.Size = NumberSequence.new(0.35, 0.1)
	elseif skin.Effect == "Snow" then
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Acceleration = Vector3.new(0, -3, 0)
	else
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	end
	emitter.Parent = cup
end

function ToolService.BuildPlunger(def: Config.PlungerDef, skinKey: string?): Tool
	local skin = skinKey and Shop.Skins[skinKey]
	if skin then
		-- Same plunger (same power), different look.
		local skinned = table.clone(def) :: any
		skinned.StickColor = skin.Stick
		skinned.CupColor = skin.Cup
		skinned.StickMaterial = skin.StickMaterial
		def = skinned
	end
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.ToolTip = `{def.DisplayName}: click or tap to plunge`
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	-- Inventory picture for this plunger (hotbar slot).
	for key, other in Config.Plungers do
		if other.DisplayName == def.DisplayName then
			tool.TextureId = (Icons.Plungers :: any)[key] or ""
		end
	end

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.5, 0.5, 0.5)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	-- K scales the whole plunger. 0.62 makes it a real plunger next to a
	-- Roblox character: about 3.5 studs long, reaching from the hand to
	-- just above the feet.
	local K = 0.62
	local upright = CFrame.Angles(0, 0, math.pi / 2) -- cylinders run along X; turn them to Y
	local rubber = Enum.Material.SmoothPlastic
	visualPart("Stick", Enum.PartType.Cylinder, Vector3.new(4.8, 0.42, 0.42) * K, CFrame.new(0, -1.75 * K, 0) * upright, def.StickColor, def.StickMaterial, handle, tool)
	visualPart("Knob", Enum.PartType.Ball, Vector3.one * 0.62 * K, CFrame.new(0, 0.65 * K, 0), def.CupColor, rubber, handle, tool)
	visualPart("Collar", Enum.PartType.Cylinder, Vector3.new(0.5, 0.85, 0.85) * K, CFrame.new(0, -4.0 * K, 0) * upright, def.CupColor, rubber, handle, tool)

	local cup = visualPart("Cup", Enum.PartType.Block, Vector3.new(2.5, 1.8, 2.5) * K, CFrame.new(0, -4.75 * K, 0), def.CupColor, rubber, handle, tool)
	cup.Reflectance = 0.12
	if skin then
		cup.Material = skin.CupMaterial
		addSkinEffect(cup, skin)
	end
	local mesh = Instance.new("SpecialMesh")
	mesh.Name = "CupMesh"
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.one
	mesh.Parent = cup

	visualPart("Lip", Enum.PartType.Cylinder, Vector3.new(0.35, 2.4, 2.4) * K, CFrame.new(0, -5.4 * K, 0) * upright, def.CupColor:Lerp(Color3.new(0, 0, 0), 0.3), rubber, handle, tool)

	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, -5.6 * K, 0)
	tip.Parent = handle

	return tool
end

local function equipPlunger(player: Player, character: Model)
	local backpack = player:WaitForChild("Backpack", 10)
	if not backpack then
		return
	end
	for _, container in { backpack, character } do
		for _, existing in container:GetChildren() do
			if existing.Name == TOOL_NAME and existing:IsA("Tool") then
				existing:Destroy()
			end
		end
	end
	local skin = player:GetAttribute("PlungerSkin")
	local tool = ToolService.BuildPlunger(PlayerDataService.GetPlunger(player), if type(skin) == "string" and skin ~= "" then skin else nil)
	tool.Parent = backpack

	-- Put it straight in their hand so new players can start right away.
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		task.wait(0.5)
		if tool.Parent == backpack and humanoid.Health > 0 then
			humanoid:EquipTool(tool)
		end
	end
end

function ToolService.GetEquipped(player: Player): Tool?
	local character = player.Character
	if not character then
		return nil
	end
	local tool = character:FindFirstChild(TOOL_NAME)
	if tool and tool:IsA("Tool") then
		return tool
	end
	return nil
end

function ToolService.Init()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			equipPlunger(player, character)
		end)
		-- A new plunger (bought, won or picked): swap the one in their hands.
		for _, attr in { "EquippedPlunger", "PlungerSkin" } do
			player:GetAttributeChangedSignal(attr):Connect(function()
				if player.Character then
					task.spawn(equipPlunger, player, player.Character)
				end
			end)
		end
		if player.Character then
			task.spawn(equipPlunger, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	-- Each client works out a grip that points the plunger down in front of
	-- them, then tells us so everyone else sees it held the same way.
	Remotes.Get("SetGrip").OnServerEvent:Connect(function(player, grip)
		if typeof(grip) ~= "CFrame" then
			return
		end
		if grip.Position.Magnitude > 4 then
			return
		end
		local tool = ToolService.GetEquipped(player)
		if tool then
			tool.Grip = grip
		end
	end)
end

return ToolService
