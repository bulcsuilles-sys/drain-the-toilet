--!strict
-- Steam vents in Deep Drainage. Every vent (a part with the attribute
-- SteamVent) blasts a column of steam on a timer, and anyone standing on it
-- gets thrown up into the air. Timers use the server clock, so everybody
-- sees the same vent blow at the same moment.
--   Period  seconds between blasts
--   Offset  shifts the timer so vents don't all fire together
--   Active  how long each blast lasts

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HazardController = {}

local LAUNCH_SPEED = 95
local REACH = 4 -- studs from the vent's centre that count as "on it"

type Vent = { Part: BasePart, Burst: ParticleEmitter, Sound: Sound, WasActive: boolean, Launched: boolean }
local vents: { Vent } = {}

local function addVent(part: BasePart)
	for _, v in vents do
		if v.Part == part then
			return
		end
	end
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "SteamBurst"
	burst.Texture = "rbxasset://textures/particles/smoke_main.dds"
	burst.Color = ColorSequence.new(Color3.fromRGB(236, 244, 244))
	burst.LightInfluence = 0.6
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) })
	burst.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	burst.Lifetime = NumberRange.new(1, 1.6)
	burst.Rate = 60
	burst.Speed = NumberRange.new(30, 45)
	burst.SpreadAngle = Vector2.new(8, 8)
	burst.EmissionDirection = Enum.NormalId.Top
	burst.Enabled = false
	burst.Parent = part
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/swoosh.wav"
	sound.Volume = 0.7
	sound.PlaybackSpeed = 0.5
	sound.RollOffMaxDistance = 140
	sound.Parent = part
	table.insert(vents, { Part = part, Burst = burst, Sound = sound, WasActive = false, Launched = false })
end

local function onHeartbeat()
	if #vents == 0 then
		return
	end
	local now = workspace:GetServerTimeNow()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for i = #vents, 1, -1 do
		local v = vents[i]
		local part = v.Part
		if not part.Parent then
			table.remove(vents, i)
			continue
		end
		local period = (part:GetAttribute("Period") :: number?) or 5
		local offset = (part:GetAttribute("Offset") :: number?) or 0
		local activeFor = (part:GetAttribute("Active") :: number?) or 1.4
		local active = (now + offset) % period < activeFor
		if active ~= v.WasActive then
			v.WasActive = active
			v.Burst.Enabled = active
			v.Launched = false
			if active then
				v.Sound:Play()
			end
		end
		if active and not v.Launched and root then
			local rel = part.CFrame:PointToObjectSpace(root.Position)
			if math.abs(rel.X) < REACH and math.abs(rel.Z) < REACH and rel.Y > -1 and rel.Y < 9 then
				v.Launched = true
				local vel = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(vel.X, LAUNCH_SPEED, vel.Z)
			end
		end
	end
end

function HazardController.Start()
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("SteamVent") then
			addVent(d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			task.defer(function()
				if d:GetAttribute("SteamVent") then
					addVent(d)
				end
			end)
		end
	end)
	RunService.Heartbeat:Connect(onHeartbeat)
end

return HazardController
