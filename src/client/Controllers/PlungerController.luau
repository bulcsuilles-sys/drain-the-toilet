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
	-- The plunger in hand (the King Plunger has its own slot).
	local held = equippedTool and equippedTool:GetAttribute("PlungerId")
	local id = if type(held) == "string" then held else player:GetAttribute("EquippedPlunger") :: string?
	local def = Config.Plungers[id or Config.DefaultPlunger] or Config.Plungers[Config.DefaultPlunger]
	-- The Plunge Speed upgrade makes it quicker (same maths as the server).
	local profile = Profile.Get()
	local level = if profile and profile.Upgrades then profile.Upgrades.Speed or 0 else 0
	return Economy.Cooldown(def.Cooldown, level)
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
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local down = (look * Config.Plunge.ForwardLean - Vector3.yAxis).Unit -- where the cup points
	local up = -down
	local right = root.CFrame.RightVector
	right = (right - up * right:Dot(up)).Unit
	local back = right:Cross(up)
	-- Work from the hand's grip point, not from where the handle happens to
	-- be: right after a plunger is swapped the handle can still be in an
	-- old spot, and the plunger then stuck out of the hand at an angle.
	-- (Roblox welds Handle = grip point * Grip:Inverse().)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local att = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local grip: CFrame
	if att then
		local point = att.WorldCFrame
		local desired = CFrame.fromMatrix(point.Position, right, up, back)
		grip = desired:Inverse() * point
	else
		local h0 = handle.CFrame
		local desired = CFrame.fromMatrix(h0.Position, right, up, back)
		grip = desired:Inverse() * h0 * tool.Grip
	end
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

-- How far to pull the plunger back up the hand so the cup never sinks
-- into the floor (stairs, slopes, the edge of the water floor...).
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local function groundLift(tool: Tool): number
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local tip = handle and handle:FindFirstChild("Tip") :: Attachment?
	local character = player.Character
	if not handle or not tip or not character then
		return 0
	end
	-- Measure from the hand (it doesn't move when we lift the plunger, so
	-- this never feeds back on itself), along the plunger, for its full
	-- length plus a stroke.
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local from = if hand and hand:IsA("BasePart") then hand.Position else handle.Position
	local dir = tip.WorldPosition - handle.Position
	if dir.Magnitude < 0.1 then
		return 0
	end
	local length = tip.Position.Magnitude + Config.Plunge.StrokeLength
	rayParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(from, dir.Unit * length, rayParams)
	if not hit then
		return 0
	end
	return math.clamp(length - hit.Distance + 0.15, 0, 2.5)
end

-- Animate the stroke each frame, like a real plunge: a short wind-up
-- (lift), a hard push down, a moment pressed into the drain, then a
-- springy pull back up. strokeS is how far down the stroke is (negative
-- during the wind-up); the body pose below follows it.
local LIFT = 0.06
local PUSH = 0.08
local HOLD = 0.05
local RETURN = 0.2
local strokeS = 0
local function animate()
	local tool = equippedTool
	if not tool or not restGrip then
		return
	end
	if strokeStart < 0 then
		strokeS = 0
		-- Resting: still keep the cup out of the floor.
		tool.Grip = CFrame.new(0, -groundLift(tool), 0) * restGrip
		return
	end
	local t = os.clock() - strokeStart
	local total = LIFT + PUSH + HOLD + RETURN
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
	if t < LIFT then
		s = -0.3 * math.sin(t / LIFT * math.pi / 2)
	elseif t < LIFT + PUSH then
		local u = (t - LIFT) / PUSH
		s = -0.3 + 1.3 * (u * u) -- accelerate into the drain
	elseif t < LIFT + PUSH + HOLD then
		s = 1
	elseif t < total then
		local u = (t - LIFT - PUSH - HOLD) / RETURN
		-- ease out with a tiny overshoot
		s = 1 - (1 - (1 - u) ^ 3) - math.sin(u * math.pi) * 0.12
	else
		s = 0
	end
	strokeS = s
	if os.clock() - strokeStart >= total then
		strokeStart = -1
	end
	local depth = if strokeHit then 1 else 0.45
	tool.Grip = CFrame.new(0, s * Config.Plunge.StrokeLength * depth - groundLift(tool), 0) * spin * restGrip
	local mesh = cupMesh()
	if mesh then
		local squash = math.max(s, 0) * depth
		mesh.Scale = Vector3.new(1 + 0.28 * squash, 1 - 0.42 * squash, 1 + 0.28 * squash)
	end
end

-- The body plunges too: both hands on the stick, the knees bend and the
-- back leans over the drain as the cup goes down, then everything springs
-- back. Set after the animator each frame (Stepped), on top of its pose.
local holdWeight = 0
local function bodyPose(_: number, dt: number)
	local character = player.Character
	if not character then
		return
	end
	local target = if equippedTool and equippedTool.Parent == character then 1 else 0
	holdWeight += (target - holdWeight) * (1 - math.exp(-10 * dt))
	if holdWeight < 0.01 then
		return
	end
	local w = holdWeight
	local s = strokeS
	local down = math.max(s, 0)
	local function joint(part: string, name: string): Motor6D?
		local p = character:FindFirstChild(part)
		local m = p and p:FindFirstChild(name)
		return if m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint")) then m :: any else nil
	end
	local function apply(m: Motor6D?, cf: CFrame)
		if m then
			m.Transform = m.Transform * CFrame.identity:Lerp(cf, w)
		end
	end
	if character:FindFirstChild("LowerTorso") then
		-- R15
		apply(joint("LowerTorso", "Root"), CFrame.new(0, -0.32 * down + 0.06 * math.min(s, 0), 0))
		apply(joint("UpperTorso", "Waist"), CFrame.Angles(-0.38 * down + 0.12 * math.min(s, 0), 0, 0))
		apply(joint("RightUpperArm", "RightShoulder"), CFrame.Angles(-0.4 * s, 0, 0))
		-- The left hand joins the right one on the stick.
		apply(joint("LeftUpperArm", "LeftShoulder"), CFrame.Angles(1.3 - 0.45 * s, 0, 0.42))
		apply(joint("LeftLowerArm", "LeftElbow"), CFrame.Angles(0.35, 0, 0))
		for _, side in { "Left", "Right" } do
			apply(joint(side .. "UpperLeg", side .. "Hip"), CFrame.Angles(0.45 * down, 0, 0))
			apply(joint(side .. "LowerLeg", side .. "Knee"), CFrame.Angles(-0.7 * down, 0, 0))
		end
	else
		-- R6: lean and push with the arms.
		apply(joint("Torso", "Right Shoulder"), CFrame.Angles(0, 0, 0.4 * s))
		apply(joint("Torso", "Left Shoulder"), CFrame.Angles(0, 0, -(1.3 - 0.45 * s)))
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

	-- Bag full: no scoop. The server says so too (and won't count it).
	local p = Profile.Get()
	if p then
		local cap = (player:GetAttribute("BagCap") :: number?) or Economy.BagCapacity(p.Upgrades and p.Upgrades.Bag or 0, p.Passes and p.Passes.VIP == true, p.Passes and p.Passes.UnlimitedBag == true)
		if ((player:GetAttribute("BagWater") :: number?) or 0) >= cap then
			strokeHit = false
			Remotes.Get("Plunge"):FireServer() -- lets the server tell us, rate-limited
			return
		end
	end

	strokeHit = true
	Remotes.Get("Plunge"):FireServer()
	local tip = tipPosition() or (root.Position + root.CFrame.LookVector * 3)
	Effects.LocalPlunge(Vector3.new(tip.X, Water.GetWaterY(), tip.Z))
	if Water.Ripple then
		Water.Ripple(tip)
	end
	Water.Boost(Config.Water.SwirlPerPlunge)
end

local function onEquipped(tool: Tool)
	equippedTool = tool
	restGrip = nil
	-- Wait for the hold pose to settle, then point the plunger down.
	for _, wait in { 0.25, 0.8 } do
		task.delay(wait, function()
			if equippedTool == tool then
				calibrate(tool)
			end
		end)
	end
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
	RunService.Stepped:Connect(bodyPose)
end

return PlungerController
