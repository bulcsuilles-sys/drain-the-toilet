--!strict
-- Swimming legs. While your character is in the water it treads water:
-- the legs kick up and down (a flutter kick), faster when you move, so it
-- looks like you are swimming to stay on top instead of standing on an
-- invisible floor.
--
-- Works for R15 and R6 avatars. The kick is layered on top of whatever
-- animation is playing by adjusting the leg joints after the animator has
-- posed them each frame (RunService.Stepped).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DrainMath = require(ReplicatedStorage.Shared.DrainMath)

local SwimController = {}

local player = Players.LocalPlayer
local Water: any

type Leg = { Hip: Motor6D, Knee: Motor6D?, Side: number, R6: boolean }

local legs: { Leg } = {}
local weight = 0 -- 0 = walking normally, 1 = fully swimming
local clock = 0

local function findLegs(character: Model)
	table.clear(legs)
	local function motor(partName: string, jointName: string): Motor6D?
		local part = character:FindFirstChild(partName)
		local m = part and part:FindFirstChild(jointName)
		return if m and m:IsA("Motor6D") then m else nil
	end
	-- R15
	local lHip, rHip = motor("LeftUpperLeg", "LeftHip"), motor("RightUpperLeg", "RightHip")
	if lHip and rHip then
		table.insert(legs, { Hip = lHip, Knee = motor("LeftLowerLeg", "LeftKnee"), Side = 1, R6 = false })
		table.insert(legs, { Hip = rHip, Knee = motor("RightLowerLeg", "RightKnee"), Side = -1, R6 = false })
		return
	end
	-- R6: the hips live in the Torso.
	local l6, r6 = motor("Torso", "Left Hip"), motor("Torso", "Right Hip")
	if l6 and r6 then
		table.insert(legs, { Hip = l6, Side = 1, R6 = true })
		table.insert(legs, { Hip = r6, Side = -1, R6 = true })
	end
end

local function inWater(root: BasePart): boolean
	local y = Water.GetWaterY()
	local p = root.Position
	return p.Y < y + 2.5 and p.Y > y - 7 and DrainMath.IsOverWater(p, y, -1)
end

local function step(_: number, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or #legs == 0 then
		return
	end
	local target = if inWater(root) and humanoid.Health > 0 then 1 else 0
	weight += (target - weight) * (1 - math.exp(-8 * dt))
	if weight < 0.01 then
		return
	end
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	clock += dt * (if moving then 9 else 5.5)
	local swing = if moving then 0.55 else 0.4
	for _, leg in legs do
		-- Legs kick in opposite phase, like a real flutter kick.
		local phase = clock + (if leg.Side > 0 then 0 else math.pi)
		local hip = math.sin(phase) * swing * weight
		if leg.R6 then
			-- R6 hips swing about their Z axis (the right hip is mirrored).
			leg.Hip.Transform = CFrame.Angles(0, 0, hip * leg.Side)
		else
			leg.Hip.Transform = CFrame.Angles(hip, 0, 0)
			if leg.Knee then
				-- The knee bends on the way back and straightens on the kick.
				local bend = (0.25 + 0.3 * math.max(0, math.sin(phase + 1.2))) * weight
				leg.Knee.Transform = CFrame.Angles(-bend, 0, 0)
			end
		end
	end
end

function SwimController.Start(water: any)
	Water = water
	local function onCharacter(character: Model)
		weight = 0
		character:WaitForChild("Humanoid", 10)
		-- Joints arrive with the parts; give the avatar a moment to load.
		task.wait(0.5)
		findLegs(character)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService.Stepped:Connect(step)
end

return SwimController
