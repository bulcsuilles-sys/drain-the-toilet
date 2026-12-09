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

function ToolService.BuildPlunger(def: Config.PlungerDef): Tool
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.ToolTip = `{def.DisplayName}: click or tap to plunge`
	tool.CanBeDropped = false
	tool.RequiresHandle = true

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

	-- K scales the whole plunger. Bigger than life so it reads clearly in
	-- third person and on small phone screens.
	local K = 1.35
	local upright = CFrame.Angles(0, 0, math.pi / 2) -- cylinders run along X; turn them to Y
	local rubber = Enum.Material.SmoothPlastic
	visualPart("Stick", Enum.PartType.Cylinder, Vector3.new(4.8, 0.42, 0.42) * K, CFrame.new(0, -1.75 * K, 0) * upright, def.StickColor, def.StickMaterial, handle, tool)
	visualPart("Knob", Enum.PartType.Ball, Vector3.one * 0.62 * K, CFrame.new(0, 0.65 * K, 0), def.CupColor, rubber, handle, tool)
	visualPart("Collar", Enum.PartType.Cylinder, Vector3.new(0.5, 0.85, 0.85) * K, CFrame.new(0, -4.0 * K, 0) * upright, def.CupColor, rubber, handle, tool)

	local cup = visualPart("Cup", Enum.PartType.Block, Vector3.new(2.5, 1.8, 2.5) * K, CFrame.new(0, -4.75 * K, 0), def.CupColor, rubber, handle, tool)
	cup.Reflectance = 0.12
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
	local tool = ToolService.BuildPlunger(PlayerDataService.GetPlunger(player))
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
		player:GetAttributeChangedSignal("EquippedPlunger"):Connect(function()
			if player.Character then
				task.spawn(equipPlunger, player, player.Character)
			end
		end)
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
