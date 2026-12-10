--!strict
-- Treading water. While your character is in the water it floats at the
-- surface (it never swims under): the body bobs gently, the legs pedal in
-- slow alternating circles (an "eggbeater" kick, the way water polo
-- players stay up) and the arms scull side to side just under the
-- surface. Moving leans the body forward and turns the pedalling into a
-- quicker kick with a small breaststroke pull.
--
-- Works for R15 and R6 avatars. The pose is layered on top of whatever
-- animation is playing by setting joint Transforms after the animator has
-- posed them each frame (RunService.Stepped).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DrainMath = require(ReplicatedStorage.Shared.DrainMath)

local SwimController = {}

local player = Players.LocalPlayer
local Water: any

type Joint = { M: Motor6D, Side: number }

local rig = {
	R6 = false,
	Root = nil :: Motor6D?,
	Waist = nil :: Motor6D?,
	Hips = {} :: { Joint },
	Knees = {} :: { Joint },
	Shoulders = {} :: { Joint },
	Elbows = {} :: { Joint },
}
local weight = 0 -- 0 = walking normally, 1 = fully floating
local moveWeight = 0 -- 0 = treading in place, 1 = swimming along the top
local clock = 0

local function findRig(character: Model)
	rig.Root, rig.Waist = nil, nil
	for _, list in { rig.Hips, rig.Knees, rig.Shoulders, rig.Elbows } do
		table.clear(list)
	end
	local function motor(partName: string, jointName: string): Motor6D?
		local part = character:FindFirstChild(partName)
		local m = part and part:FindFirstChild(jointName)
		return if m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint")) then m :: any else nil
	end
	local function add(list: { Joint }, m: Motor6D?, side: number)
		if m then
			table.insert(list, { M = m, Side = side })
		end
	end
	if character:FindFirstChild("LowerTorso") then
		rig.R6 = false
		rig.Root = motor("LowerTorso", "Root")
		rig.Waist = motor("UpperTorso", "Waist")
		add(rig.Hips, motor("LeftUpperLeg", "LeftHip"), 1)
		add(rig.Hips, motor("RightUpperLeg", "RightHip"), -1)
		add(rig.Knees, motor("LeftLowerLeg", "LeftKnee"), 1)
		add(rig.Knees, motor("RightLowerLeg", "RightKnee"), -1)
		add(rig.Shoulders, motor("LeftUpperArm", "LeftShoulder"), 1)
		add(rig.Shoulders, motor("RightUpperArm", "RightShoulder"), -1)
		add(rig.Elbows, motor("LeftLowerArm", "LeftElbow"), 1)
		add(rig.Elbows, motor("RightLowerArm", "RightElbow"), -1)
	else
		-- R6: hips and shoulders live in the Torso.
		rig.R6 = true
		local root = character:FindFirstChild("HumanoidRootPart")
		local rj = root and root:FindFirstChild("RootJoint")
		rig.Root = if rj and rj:IsA("Motor6D") then rj else nil
		add(rig.Hips, motor("Torso", "Left Hip"), 1)
		add(rig.Hips, motor("Torso", "Right Hip"), -1)
		add(rig.Shoulders, motor("Torso", "Left Shoulder"), 1)
		add(rig.Shoulders, motor("Torso", "Right Shoulder"), -1)
	end
end

local function inWater(root: BasePart): boolean
	local y = Water.GetWaterY()
	local p = root.Position
	return p.Y < y + 2.5 and p.Y > y - 7 and DrainMath.IsOverWater(p, y, -1)
end

-- Blend a pose into the joint, so going in and out of water is smooth.
local function pose(m: Motor6D, cf: CFrame, w: number)
	m.Transform = m.Transform:Lerp(cf, w)
end

local holdingTool = false

local function stepR15(w: number, mv: number)
	local t = clock
	-- Bob: the whole body rises a little on each push of the legs.
	if rig.Root then
		local bob = math.sin(t * 2) * 0.16
		local lean = -0.35 * mv -- lean forward when swimming along
		pose(rig.Root, CFrame.new(0, bob, 0) * CFrame.Angles(lean, math.sin(t) * 0.04, 0), w)
	end
	if rig.Waist then
		pose(rig.Waist, CFrame.Angles(0.08 + 0.1 * mv, 0, 0), w)
	end
	-- Legs: thighs forward like sitting on a chair, each lower leg pedals
	-- in a slow circle, the two legs half a turn apart.
	for _, hip in rig.Hips do
		local phase = t * (2 + 2.5 * mv) + (if hip.Side > 0 then 0 else math.pi)
		local tread = CFrame.Angles(0.75 + 0.18 * math.sin(phase), 0, hip.Side * (0.22 + 0.08 * math.cos(phase)))
		local kick = CFrame.Angles(math.sin(phase) * 0.5, 0, 0)
		pose(hip.M, tread:Lerp(kick, mv), w)
	end
	for _, knee in rig.Knees do
		local phase = t * (2 + 2.5 * mv) + (if knee.Side > 0 then 0 else math.pi)
		local tread = CFrame.Angles(-1.05 - 0.3 * math.cos(phase), 0, 0)
		local kick = CFrame.Angles(-(0.2 + 0.3 * math.max(0, math.sin(phase + 1.2))), 0, 0)
		pose(knee.M, tread:Lerp(kick, mv), w)
	end
	-- Arms: held out to the sides just under the surface, sweeping
	-- forward and back (sculling). Swimming adds a slow breaststroke pull.
	-- Holding the plunger, the arms are busy plunging instead.
	if holdingTool then
		return
	end
	for _, sh in rig.Shoulders do
		local s = math.sin(t * 2.6)
		local tread = CFrame.Angles(0.35, sh.Side * 0.35 * s, -sh.Side * 0.8)
		local pull = math.sin(t * 2.5)
		local stroke = CFrame.Angles(1.3 + 0.35 * pull, sh.Side * 0.5 * pull, -sh.Side * 0.4)
		pose(sh.M, tread:Lerp(stroke, mv), w)
	end
	for _, el in rig.Elbows do
		local bend = 0.45 + 0.15 * math.sin(t * 2.6 + 0.8)
		pose(el.M, CFrame.Angles(bend + 0.3 * mv, 0, 0), w)
	end
end

local function stepR6(w: number, mv: number)
	local t = clock
	if rig.Root then
		pose(rig.Root, CFrame.new(0, 0, math.sin(t * 2) * 0.16), w)
	end
	for _, hip in rig.Hips do
		local phase = t * (2 + 2.5 * mv) + (if hip.Side > 0 then 0 else math.pi)
		pose(hip.M, CFrame.Angles(0, 0, hip.Side * (0.5 + 0.35 * math.sin(phase))), w)
	end
	for _, sh in (if holdingTool then {} else rig.Shoulders) :: { Joint } do
		pose(sh.M, CFrame.Angles(-sh.Side * 1.1, 0, sh.Side * 0.4 * math.sin(t * 2.6)), w)
	end
end

-- In the water you stand on an invisible floor, so Roblox thinks you are
-- walking and plays footsteps. Mute them there and play water strokes.
local swish: Sound? = nil
local function waterSounds(root: BasePart, w: number, mv: number)
	local running = root:FindFirstChild("Running")
	if running and running:IsA("Sound") then
		if running:GetAttribute("DryVolume") == nil then
			running:SetAttribute("DryVolume", running.Volume)
		end
		local dry = running:GetAttribute("DryVolume") :: number
		running.Volume = if w > 0.3 then 0 else dry
	end
	if not swish or swish.Parent ~= root then
		local s = Instance.new("Sound")
		s.Name = "WaterStrokes"
		s.SoundId = "rbxasset://sounds/action_swim.mp3"
		s.Looped = true
		s.Volume = 0
		s.PlaybackSpeed = 0.9
		s.RollOffMinDistance = 8
		s.RollOffMaxDistance = 80
		s.Parent = root
		s:Play()
		swish = s
	end
	local sw = swish :: Sound
	sw.Volume = 0.35 * w * mv
	sw.PlaybackSpeed = 0.8 + 0.25 * mv
end

local function step(_: number, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	-- The avatar's look loads after spawning and swaps the limbs (and
	-- their joints), so look the joints up again when they go stale.
	local first = rig.Hips[1]
	if not first or not first.M:IsDescendantOf(character :: Model) then
		findRig(character :: Model)
		if #rig.Hips == 0 then
			return
		end
	end
	local target = if inWater(root) and humanoid.Health > 0 then 1 else 0
	weight += (target - weight) * (1 - math.exp(-6 * dt))
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	moveWeight += ((if moving then 1 else 0) - moveWeight) * (1 - math.exp(-5 * dt))
	waterSounds(root :: BasePart, weight, moveWeight)
	if weight < 0.01 then
		return
	end
	clock += dt
	holdingTool = character:FindFirstChildOfClass("Tool") ~= nil
	if rig.R6 then
		stepR6(weight, moveWeight)
	else
		stepR15(weight, moveWeight)
	end
end

function SwimController.Start(water: any)
	Water = water
	local function onCharacter(character: Model)
		weight = 0
		character:WaitForChild("Humanoid", 10)
		-- Joints arrive with the parts; give the avatar a moment to load.
		task.wait(0.5)
		findRig(character)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	RunService.Stepped:Connect(step)
end

return SwimController
