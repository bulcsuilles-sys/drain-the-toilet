--!strict
-- Your plunger: holding it, plunging on click/tap (hold to keep going),
-- the push-down animation and the squashy rubber cup.
--
-- The server decides whether a plunge counts. This script plays the
-- feedback straight away so it feels instant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Profile = require(script.Parent.ProfileController)

local PlungerController = {}

local player = Players.LocalPlayer
local HUD: any
local Effects: any
local Water: any

local TOOL_NAME = "Plunger"

local equippedTool: Tool? = nil
local restGrip: CFrame? = nil
local holding = false
local lastPlunge = 0
local strokeStart = -1
local strokeHit = true -- false when plunging thin air (smaller, limp stroke)

local function cooldown(): number
	local id = player:GetAttribute("EquippedPlunger") :: string?
	local def = Config.Plungers[id or Config.DefaultPlunger] or Config.Plungers[Config.DefaultPlunger]
	-- The Plunge Speed upgrade makes it quicker (same maths as the server).
	local profile = Profile.Get()
	local level = if profile and profile.Upgrades then profile.Upgrades.Speed or 0 else 0
	local speed = Economy.GetUpgrade("Speed")
	return def.Cooldown * (1 - (if speed then speed.PerLevel else 0) * level)
end

local function rootPart(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Work out a Grip that points the plunger down and a bit forward from the
-- hand, whatever avatar type (R15 or R6) the player uses.
local function calibrate(tool: Tool)
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local root = rootPart()
	if not handle or not root then
		return
	end
	local h0 = handle.CFrame
	local g0 = tool.Grip
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local down = (look * Config.Plunge.ForwardLean - Vector3.yAxis).Unit -- where the cup points
	local up = -down
	local right = root.CFrame.RightVector
	right = (right - up * right:Dot(up)).Unit
	local back = right:Cross(up)
	local desired = CFrame.fromMatrix(h0.Position, right, up, back)
	local grip = desired:Inverse() * h0 * g0
	restGrip = grip
	tool.Grip = grip
	Remotes.Get("SetGrip"):FireServer(grip)
end

local function cupMesh(): SpecialMesh?
	local tool = equippedTool
	local cup = tool and tool:FindFirstChild("Cup")
	return cup and cup:FindFirstChild("CupMesh") :: SpecialMesh?
end

local function tipPosition(): Vector3?
	local tool = equippedTool
	local handle = tool and tool:FindFirstChild("Handle") :: BasePart?
	local tip = handle and handle:FindFirstChild("Tip") :: Attachment?
	return tip and tip.WorldPosition
end

-- Animate the stroke each frame: fast push down, springy return.
local PUSH = 0.07
local RETURN = 0.22
local function animate()
	local tool = equippedTool
	if not tool or not restGrip or strokeStart < 0 then
		return
	end
	local t = os.clock() - strokeStart
	local total = PUSH + RETURN
	local style = player:GetAttribute("PlungeAnim")
	local spin = if style == "AnimSpin" and t < total then CFrame.Angles(0, t / total * math.pi * 2, 0) else CFrame.identity
	if style == "AnimDouble" and t < total then
		-- Two quick pumps in the time of one.
		t = (t % (total / 2)) * 2
		if os.clock() - strokeStart >= total then
			t = total
		end
	end
	local s: number
	if t < PUSH then
		s = t / PUSH
	elseif t < PUSH + RETURN then
		local u = (t - PUSH) / RETURN
		-- ease out with a tiny overshoot
		s = 1 - (1 - (1 - u) ^ 3) - math.sin(u * math.pi) * 0.12
	else
		s = 0
	end
	if os.clock() - strokeStart >= total then
		strokeStart = -1
	end
	local depth = if strokeHit then 1 else 0.45
	tool.Grip = CFrame.new(0, s * Config.Plunge.StrokeLength * depth, 0) * spin * restGrip
	local mesh = cupMesh()
	if mesh then
		local squash = math.max(s, 0) * depth
		mesh.Scale = Vector3.new(1 + 0.28 * squash, 1 - 0.42 * squash, 1 + 0.28 * squash)
	end
end

local function tryPlunge()
	local tool = equippedTool
	local root = rootPart()
	if not tool or not root then
		return
	end
	local now = os.clock()
	if now - lastPlunge < cooldown() then
		return
	end
	lastPlunge = now
	strokeStart = now

	local state = Remotes.GetStateFolder()
	if state:GetAttribute("Phase") ~= "Draining" then
		strokeHit = false
		return
	end
	if not Water.IsInPlungeZone(root.Position) then
		strokeHit = false
		Effects.PlaySound("NotInWater")
		HUD.FlashHint()
		return
	end

	strokeHit = true
	Remotes.Get("Plunge"):FireServer()
	local tip = tipPosition() or (root.Position + root.CFrame.LookVector * 3)
	Effects.LocalPlunge(Vector3.new(tip.X, Water.GetWaterY(), tip.Z))
	Water.Boost(Config.Water.SwirlPerPlunge)
end

local function onEquipped(tool: Tool)
	equippedTool = tool
	restGrip = nil
	-- Wait for the hold pose to settle, then point the plunger down.
	task.delay(0.25, function()
		if equippedTool == tool then
			calibrate(tool)
		end
	end)
end

local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= TOOL_NAME or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true)
	tool.Equipped:Connect(function()
		onEquipped(tool)
	end)
	tool.Unequipped:Connect(function()
		holding = false
		if equippedTool == tool then
			equippedTool = nil
		end
	end)
	tool.Activated:Connect(function()
		holding = true
		tryPlunge()
		task.spawn(function()
			while holding and equippedTool == tool do
				task.wait(0.05)
				if holding then
					tryPlunge()
				end
			end
		end)
	end)
	tool.Deactivated:Connect(function()
		holding = false
	end)
	if tool.Parent == player.Character then
		onEquipped(tool)
	end
end

function PlungerController.IsEquipped(): boolean
	return equippedTool ~= nil
end

function PlungerController.Start(hud: any, effects: any, water: any)
	HUD = hud
	Effects = effects
	Water = water

	local function watch(container: Instance)
		for _, child in container:GetChildren() do
			hookTool(child)
		end
		container.ChildAdded:Connect(hookTool)
	end
	watch(player:WaitForChild("Backpack"))
	player.CharacterAdded:Connect(function(character)
		equippedTool = nil
		holding = false
		watch(character)
		watch(player:WaitForChild("Backpack"))
	end)
	if player.Character then
		watch(player.Character)
	end

	RunService.RenderStepped:Connect(animate)
end

return PlungerController
