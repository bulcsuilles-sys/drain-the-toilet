--!strict
-- Feedback that makes plunging feel good: sounds, splashes, ripples,
-- floating "+1" coins, camera punch, and the big clog-break moments.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Comfort = require(script.Parent.Comfort)
local Juice = require(script.Parent.Parent.UI.Juice)
local TreasureReveal = require(script.Parent.Parent.UI.TreasureReveal)

local EffectsController = {}

local HUD: any
local Water: any

local fxFolder: Folder

local function getFxFolder(): Folder
	if not fxFolder or not fxFolder.Parent then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "LocalFx"
		fxFolder.Parent = workspace
	end
	return fxFolder
end

-- Play a sound from Config.Sounds. With a position it plays in 3D there.
function EffectsController.PlaySound(name: string, position: Vector3?, pitchJitter: number?, speed: number?)
	local def = Config.Sounds[name]
	if not def or def.Id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = def.Id
	sound.Volume = def.Volume
	sound.PlaybackSpeed = def.Speed * (speed or 1) * (1 + (math.random() - 0.5) * (pitchJitter or 0))
	if position then
		local holder = Instance.new("Part")
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.one
		holder.CFrame = CFrame.new(position)
		holder.Parent = getFxFolder()
		sound.RollOffMinDistance = 20
		sound.RollOffMaxDistance = 400
		sound.Parent = holder
		Debris:AddItem(holder, 30)
	else
		sound.Parent = SoundService
		Debris:AddItem(sound, 30)
	end
	sound:Play()
end

local function anchoredPart(size: Vector3, cf: CFrame, color: Color3, transparency: number, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Transparency = transparency
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = getFxFolder()
	return part
end

-- Water splash: droplets flying up plus two expanding ripples.
function EffectsController.Splash(position: Vector3, strength: number)
	local holder = anchoredPart(Vector3.one, CFrame.new(position), Color3.new(1, 1, 1), 1)
	local attachment = Instance.new("Attachment")
	attachment.Parent = holder

	local droplets = Instance.new("ParticleEmitter")
	droplets.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	droplets.Color = ColorSequence.new(Style.Colors.Foam, Style.Colors.Water)
	droplets.LightEmission = 0.35
	droplets.LightInfluence = 0.6
	droplets.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9 * strength),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	droplets.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	droplets.Lifetime = NumberRange.new(0.45, 0.8)
	droplets.Speed = NumberRange.new(10 * strength, 20 * strength)
	droplets.SpreadAngle = Vector2.new(38, 38)
	droplets.EmissionDirection = Enum.NormalId.Top
	droplets.Acceleration = Vector3.new(0, -70, 0)
	droplets.Drag = 1
	droplets.Rate = 0
	droplets.Parent = attachment
	droplets:Emit(math.floor(14 * strength))
	Debris:AddItem(holder, 1.5)

	local upright = CFrame.Angles(0, 0, math.pi / 2)
	for i = 0, 1 do
		task.delay(i * 0.12, function()
			local ring = anchoredPart(Vector3.new(0.08, 1, 1), CFrame.new(position + Vector3.new(0, 0.3 + i * 0.02, 0)) * upright, Style.Colors.Foam, 0.25, Enum.PartType.Cylinder)
			local size = (6 + 3 * i) * strength
			TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.08, size * 2, size * 2),
				Transparency = 1,
			}):Play()
			Debris:AddItem(ring, 0.6)
		end)
	end
end

-- Floating "+1" that rises from the water.
function EffectsController.CoinPopup(amount: number, position: Vector3, mega: boolean?, unit: string?)
	local holder = anchoredPart(Vector3.one, CFrame.new(position + Vector3.new(math.random(-10, 10) / 10, 2.5, 0)), Color3.new(1, 1, 1), 1)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 50)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Parent = holder

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Style.Font
	local suffix = if unit then " " .. unit else ""
	label.Text = if mega then `MEGA! +{Economy.Short(amount)}{suffix}` else `+{Economy.Short(amount)}{suffix}`
	label.TextScaled = true
	label.TextColor3 = if mega then Color3.fromRGB(255, 110, 200) elseif unit then Color3.fromRGB(120, 220, 255) else Style.UI.Gold
	if mega then
		billboard.Size = UDim2.fromOffset(200, 70)
	end
	label.Parent = billboard
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = if unit and not mega then Color3.fromRGB(10, 40, 80) else Style.UI.GoldDark:Lerp(Color3.new(0, 0, 0), 0.4)
	stroke.Parent = label

	TweenService:Create(holder, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = holder.CFrame + Vector3.new(0, 4.5, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), {
		TextTransparency = 1,
	}):Play()
	TweenService:Create(stroke, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), {
		Transparency = 1,
	}):Play()
	Debris:AddItem(holder, 1)
end

-- Quick field-of-view punch so each plunge has weight.
local punching = false
function EffectsController.CameraPunch(amount: number)
	local camera = workspace.CurrentCamera
	if not camera or punching or not Comfort.Shake() then
		return
	end
	punching = true
	local base = camera.FieldOfView
	local tweenIn = TweenService:Create(camera, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base - amount })
	tweenIn:Play()
	tweenIn.Completed:Wait()
	local tweenOut = TweenService:Create(camera, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = base })
	tweenOut:Play()
	tweenOut.Completed:Wait()
	punching = false
end

-- The drain giving way: a whirlpool funnel spinning down into the hole,
-- a burst of spray, a white flash and a big camera kick.
function EffectsController.DrainBurst(position: Vector3, radius: number)
	local folder = Instance.new("Folder")
	folder.Name = "DrainBurst"
	folder.Parent = getFxFolder()

	-- Funnel: rings of foam, smaller and lower towards the middle.
	local RINGS, PER_RING = 7, 16
	local parts: { BasePart } = {}
	local spec: { { number } } = {}
	for k = 0, RINGS - 1 do
		local r = radius * (1.9 - k * 0.24) + 1.5
		local y = position.Y + 1.5 - k * 2.4
		for i = 0, PER_RING - 1 do
			local part = anchoredPart(Vector3.new(1.2 + (RINGS - k) * 0.25, 0.3, 2 * math.pi * r / PER_RING * 0.6), CFrame.new(position), Style.Colors.Foam, 0.15)
			part.Parent = folder
			table.insert(parts, part)
			table.insert(spec, { r, y, (i / PER_RING) * math.pi * 2 + k * 0.4, 2.5 + k * 0.9 })
		end
	end
	local core = anchoredPart(Vector3.new(0.4, radius * 2, radius * 2), CFrame.new(position + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Style.Colors.DrainDark, 0.1, Enum.PartType.Cylinder)
	core.Parent = folder

	local start = os.clock()
	local DURATION = 3.6
	local cframes: { CFrame } = table.create(#parts)
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > DURATION then
			connection:Disconnect()
			folder:Destroy()
			return
		end
		local fade = math.clamp((t - DURATION * 0.55) / (DURATION * 0.45), 0, 1)
		local grow = math.clamp(t / 0.35, 0, 1)
		for i, part in parts do
			local s = spec[i]
			local a = s[3] + t * s[4]
			local r = s[1] * grow
			local p = Vector3.new(position.X + math.cos(a) * r, s[2] - fade * 3, position.Z + math.sin(a) * r)
			cframes[i] = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
			part.Transparency = 0.15 + 0.85 * fade
		end
		core.Transparency = 0.1 + 0.9 * fade
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)

	-- Spray shooting up.
	local holder = anchoredPart(Vector3.new(radius * 1.5, 1, radius * 1.5), CFrame.new(position), Style.Colors.Foam, 1)
	holder.Parent = folder
	local spray = Instance.new("ParticleEmitter")
	spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
	spray.Color = ColorSequence.new(Color3.fromRGB(236, 246, 250))
	spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
	spray.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	spray.Lifetime = NumberRange.new(1, 1.8)
	spray.Speed = NumberRange.new(30, 60)
	spray.SpreadAngle = Vector2.new(35, 35)
	spray.Acceleration = Vector3.new(0, -70, 0)
	spray.Rate = 0
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = holder
	spray:Emit(160)

	-- Flash (unless flashes are turned off).
	if Comfort.TryFlash() then
		local flash = Instance.new("ColorCorrectionEffect")
		flash.Name = "BurstFlash"
		flash.Brightness = 0.35
		flash.Parent = Lighting
		TweenService:Create(flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
		Debris:AddItem(flash, 0.8)
	end

	task.spawn(EffectsController.CameraPunch, 7)
	EffectsController.Shake(2, 1)
end

-- A short rumble for the big moments.
function EffectsController.Shake(duration: number, magnitude: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not Comfort.Shake() then
		return
	end
	if Comfort.ReducedMotion() then
		magnitude *= 0.4
	end
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < duration do
			local fade = 1 - (os.clock() - start) / duration
			humanoid.CameraOffset = Vector3.new((math.random() - 0.5), (math.random() - 0.5), 0) * magnitude * fade
			task.wait()
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

-- A burst of confetti (lobby entrance).
function EffectsController.Confetti(position: Vector3)
	local holder = anchoredPart(Vector3.one, CFrame.new(position), Color3.new(1, 1, 1), 1)
	local attachment = Instance.new("Attachment")
	attachment.Parent = holder
	local colors = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 70), Color3.fromRGB(90, 200, 255), Color3.fromRGB(120, 255, 140) }
	for _, color in colors do
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new(0.5)
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.Speed = NumberRange.new(20, 35)
		e.Acceleration = Vector3.new(0, -30, 0)
		e.Lifetime = NumberRange.new(1.5, 2.5)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Rate = 0
		e.Parent = attachment
		e:Emit(30)
	end
	Debris:AddItem(holder, 3)
end

-- The Toilet King's celebration inside the throne hall: three waves of
-- tumbling paper confetti and gold glitter that rain down around the
-- throne (slow fall, flat spinning squares so it reads as paper).
function EffectsController.ThroneConfetti(position: Vector3)
	local holder = anchoredPart(Vector3.new(30, 1, 30), CFrame.new(position), Color3.new(1, 1, 1), 1)
	holder.CanQuery = false
	local attachment = Instance.new("Attachment")
	attachment.Parent = holder
	local colors = {
		Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 70), Color3.fromRGB(90, 200, 255),
		Color3.fromRGB(120, 255, 140), Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 160, 60),
	}
	local emitters = {}
	for _, color in colors do
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.55) })
		e.Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, -0.6), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, -0.6) })
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(60, 60)
		e.Speed = NumberRange.new(8, 22)
		e.Acceleration = Vector3.new(0, -9, 0)
		e.Drag = 1.2
		e.Lifetime = NumberRange.new(3.5, 5)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-300, 300)
		e.LightEmission = 0.3
		e.Rate = 0
		e.Parent = attachment
		table.insert(emitters, e)
	end
	local glitter = Instance.new("ParticleEmitter")
	glitter.Color = ColorSequence.new(Color3.fromRGB(255, 225, 110))
	glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	glitter.Shape = Enum.ParticleEmitterShape.Box
	glitter.Speed = NumberRange.new(4, 12)
	glitter.Acceleration = Vector3.new(0, -4, 0)
	glitter.Lifetime = NumberRange.new(2, 3.5)
	glitter.LightEmission = 1
	glitter.Rate = 0
	glitter.Parent = attachment
	task.spawn(function()
		for wave = 1, 3 do
			for _, e in emitters do
				e:Emit(if wave == 1 then 45 else 25)
			end
			glitter:Emit(80)
			task.wait(1.1)
		end
	end)
	Debris:AddItem(holder, 10)
end

-- Called by the PlungerController the moment you plunge (before the server answers).
-- Every hit: a pop and a sound within the frame (vault: "Game Feel and
-- Juice"). The combo makes the plunge sound climb in pitch and the camera
-- kick a little harder, and every 10/25/50/100 hits gets a cheer.
function EffectsController.LocalPlunge(position: Vector3)
	local combo = Juice.ComboHit()
	local heat = math.min(combo, 40) / 40
	EffectsController.PlaySound("Plunge", nil, 0.1, 1 + heat * 0.35)
	EffectsController.PlaySound("PlungePop", nil, 0.15, 1 + heat * 0.25)
	EffectsController.Splash(position, 1 + heat * 0.6)
	task.spawn(EffectsController.CameraPunch, 1.6 + heat * 1.4)

	-- Ring burst where you clicked (or at the splash, on touch screens).
	local at = Juice.WorldToScreen(position)
	if UserInputService.MouseEnabled then
		at = UserInputService:GetMouseLocation()
	end
	if at then
		Juice.Burst(at, if combo >= 10 then Style.UI.Gold else nil)
	end

	if Juice.IsCheer(combo) then
		EffectsController.PlaySound("Milestone", nil, 0.05, 1 + heat * 0.2)
		EffectsController.Shake(0.25, 0.3)
		if at then
			Juice.Burst(at, Style.UI.Accent)
		end
	end
end

function EffectsController.Start(hud: any, water: any)
	HUD = hud
	Water = water

	Remotes.Get("Reward").OnClientEvent:Connect(function(amount: number, reason: string, position: Vector3?)
		-- Plunging scoops water into the bag: a blue "+5 L" pop, no coins.
		if reason == "Water" or reason == "WaterMega" or reason == "WaterAuto" then
			local mega = reason == "WaterMega"
			if position and reason ~= "WaterAuto" and amount > 0 then
				EffectsController.CoinPopup(amount, position, mega, "L")
			end
			if mega then
				EffectsController.PlaySound("Milestone", nil, 0.1)
				EffectsController.Shake(0.3, 0.25)
			end
			HUD.BumpBag()
			return
		end
		if reason == "BagFull" then
			HUD.Banner("BAG FULL!", "Sell your water at a Sell Station \u{1F4B0}")
			EffectsController.PlaySound("NotInWater")
			HUD.BumpBag()
			return
		end
		if position and reason ~= "Auto" then
			EffectsController.CoinPopup(amount, position, reason == "Mega")
		end
		if reason == "Mega" then
			EffectsController.PlaySound("Milestone", nil, 0.1)
			EffectsController.Shake(0.3, 0.25)
		end
		if reason ~= "Auto" then
			EffectsController.PlaySound("Coin", nil, 0.1)
		end
		if reason == "Sell" then
			HUD.Banner("SOLD!", `+{Economy.Short(amount)} coins`)
			EffectsController.PlaySound("Treasure")
		end
		-- Coins you can see fly into the counter, which pops when they land.
		local from = if position and reason ~= "Auto" then Juice.WorldToScreen(position + Vector3.new(0, 2.5, 0)) else nil
		if from then
			Juice.FlyGain(from, amount)
		else
			HUD.BumpCoins()
		end
	end)

	-- A Super Plunge / Emergency Drain: giant golden splash for everyone.
	Remotes.Get("SuperPlungeFx").OnClientEvent:Connect(function(who: Player, position: Vector3, key: string)
		EffectsController.Splash(position, 4)
		EffectsController.DrainBurst(position + Vector3.new(0, 1, 0), 10)
		EffectsController.PlaySound("GateBurst", position)
		EffectsController.PlaySound("MilestoneWhoosh")
		EffectsController.Shake(0.8, 0.5)
		Water.Boost(Config.Water.SwirlMilestone)
		local name = if key == "EmergencyDrain" then "EMERGENCY DRAIN!" else "SUPER PLUNGE!"
		HUD.Banner(name, `{who.DisplayName} used it!`)
	end)

	-- Entrance effect for players arriving in a lobby that has one.
	local function playEntrance(character: Model, waitForStyle: number)
		local state = Remotes.GetStateFolder()
		-- When we are the one arriving, the lobby's style may still be on
		-- its way, so give it a moment.
		local deadline = os.clock() + waitForStyle
		local style = state:GetAttribute("Entrance")
		while style ~= "EntranceFlush" and style ~= "EntranceConfetti" and os.clock() < deadline do
			task.wait(0.25)
			style = state:GetAttribute("Entrance")
		end
		if style ~= "EntranceFlush" and style ~= "EntranceConfetti" then
			return
		end
		local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root then
			return
		end
		task.wait(0.3)
		if style == "EntranceFlush" then
			EffectsController.Splash(root.Position, 2)
			EffectsController.DrainBurst(root.Position - Vector3.new(0, 2, 0), 6)
			EffectsController.PlaySound("Flush", root.Position)
		else
			EffectsController.Confetti(root.Position)
			EffectsController.PlaySound("Milestone", root.Position)
		end
	end
	Players.PlayerAdded:Connect(function(other: Player)
		other.CharacterAdded:Once(function(character)
			playEntrance(character, 0)
		end)
	end)
	-- Our own arrival: we see our own entrance too.
	task.spawn(function()
		local me = Players.LocalPlayer
		playEntrance(me.Character or me.CharacterAdded:Wait(), 4)
	end)

	Remotes.Get("PlungeFx").OnClientEvent:Connect(function(_player: Player, position: Vector3)
		EffectsController.Splash(position, 0.8)
		EffectsController.PlaySound("PlungeOther", position, 0.2)
		Water.Boost(Config.Water.SwirlPerPlunge)
	end)

	Remotes.Get("Milestone").OnClientEvent:Connect(function(milestone: number, bonus: number)
		local pct = math.floor(milestone * 100 + 0.5)
		HUD.Banner("CLOG BROKEN!", `{pct}% drained   +{bonus} coins`)
		EffectsController.PlaySound("Milestone")
		EffectsController.PlaySound("MilestoneWhoosh")
		Water.Boost(Config.Water.SwirlMilestone)
		EffectsController.Shake(0.8, 0.35)
		Juice.Flash(Style.UI.Gold, 0.25)
		local center = Water.GetCenter()
		EffectsController.Splash(Vector3.new(center.X, Water.GetWaterY(), center.Z), 3)
	end)

	Remotes.Get("StageCleared").OnClientEvent:Connect(function(stage: number, bonus: number, gatePos: Vector3, nextName: string?)
		local name = Config.Stages[stage] and Config.Stages[stage].Name or "Stage"
		if nextName then
			HUD.Banner(`{string.upper(name)} CLEARED!`, `+{bonus} coins   The drain is giving way...`)
		end
		EffectsController.PlaySound("Flush")
		EffectsController.PlaySound("MilestoneWhoosh")
		Water.Boost(Config.Water.SwirlMax)
		if not nextName then
			EffectsController.Shake(1.2, 0.5)
			return
		end
		-- Anticipation, then the reveal: the screen edges close in and the
		-- rumble grows until the gate bursts, then everything lets go.
		Juice.BuildUp(Config.Drain.GateOpenDelay)
		task.spawn(function()
			local steps = 4
			for i = 1, steps do
				EffectsController.Shake(Config.Drain.GateOpenDelay / steps, 0.15 + 0.2 * i)
				task.wait(Config.Drain.GateOpenDelay / steps)
			end
		end)
		-- The gate bursts, then the water rushes down to the next stage.
		task.delay(Config.Drain.GateOpenDelay, function()
			Juice.Flash(nil, 0.6)
			Juice.Confetti()
			EffectsController.PlaySound("GateBurst", gatePos)
			EffectsController.PlaySound("MetalCrash")
			EffectsController.PlaySound("Rush")
			EffectsController.DrainBurst(gatePos + Vector3.new(0, 1, 0), Config.Underground.DrainPipeRadius)
			HUD.Banner("THE DRAIN BURST!", `Follow the water down to {nextName}!`)
		end)
	end)

	Remotes.Get("Drained").OnClientEvent:Connect(function(bonus: number)
		HUD.Banner("THE TOILET IS DRAINED!", `+{bonus} coins   The Throne Vault is opening...`)
		EffectsController.PlaySound("Flush")
		EffectsController.PlaySound("MetalCrash")
		EffectsController.PlaySound("Milestone")
		EffectsController.PlaySound("MilestoneWhoosh")
		Water.Boost(Config.Water.SwirlMax)
		EffectsController.Shake(1.6, 0.6)
		Juice.Flash(Style.UI.Gold, 0.5)
		Juice.Confetti(120)
	end)

	Remotes.Get("FinalReward").OnClientEvent:Connect(function(coins: number, plunger: string, kingName: string?, pickups: number?, needPickups: number?, finishes: number?, needFinishes: number?, ownsKing: boolean?)
		if kingName then
			-- Someone else in the server claimed it.
			HUD.Banner("\u{1F451} A NEW TOILET KING!", `{kingName} claimed the Throne`)
			EffectsController.PlaySound("Milestone")
			Juice.Confetti(40)
			return
		end
		local def = Config.Plungers[plunger]
		EffectsController.PlaySound("Treasure")
		EffectsController.PlaySound("Milestone")
		EffectsController.PlaySound("MilestoneWhoosh")
		EffectsController.Shake(1, 0.6)
		Juice.Flash(Style.UI.Gold, 0.8)
		Juice.Confetti(150)
		local line: string
		if def then
			line = `{def.DisplayName} is yours forever! It has its own hotbar slot.   +{coins} coins`
		elseif ownsKing then
			line = `+{coins} coins`
		else
			line = `King Plunger: {pickups or 0}/{needPickups or 3} claims, {finishes or 0}/{needFinishes or 3} games finished   +{coins} coins`
		end
		HUD.Banner("\u{1F451} YOU ARE THE TOILET KING!", line)
		-- A slow victory sweep in front of the throne, then back to the
		-- player. The throne hall is only 56 studs wide, so the camera stays
		-- in a front arc well inside its walls and under its roof.
		local throne = workspace:FindFirstChild("GoldenThrone", true)
		local camera = workspace.CurrentCamera
		-- The pedestal steps share the throne's facing (built from its base),
		-- whether the throne itself is parts or the mesh model.
		local step: BasePart? = nil
		if throne then
			for _, d in throne:GetChildren() do
				if d.Name == "Step" and d:IsA("BasePart") and (step == nil or d.Position.Y > step.Position.Y) then
					step = d
				end
			end
		end
		if step then
			EffectsController.ThroneConfetti(step.Position + Vector3.new(0, 26, 0))
		end
		if step and camera and not Comfort.ReducedMotion() then
			local look = step.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			local forward = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
			local right = forward:Cross(Vector3.yAxis)
			local center = step.Position + Vector3.new(0, 10, 0)
			local oldType = camera.CameraType
			camera.CameraType = Enum.CameraType.Scriptable
			local start = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = os.clock() - start
				if t > 5 then
					conn:Disconnect()
					camera.CameraType = oldType
					return
				end
				local k = t / 5
				local eased = k * k * (3 - 2 * k)
				local a = math.rad(-45 + 90 * eased)
				local r = 30 - 8 * eased
				local eye = center + forward * (math.cos(a) * r) + right * (math.sin(a) * r) + Vector3.new(0, 5 + 3 * eased, 0)
				camera.CFrame = CFrame.lookAt(eye, center + Vector3.new(0, 4, 0))
			end)
			task.delay(1.2, function()
				Juice.Confetti(120)
				EffectsController.PlaySound("Coin", nil, 0.1)
			end)
		end
	end)

	Remotes.Get("TreasureFound").OnClientEvent:Connect(function(id: string, coins: number)
		TreasureReveal.Show(id, coins)
		HUD.BumpTreasures()
		Juice.Flash(Style.UI.Gold, 0.3)
		Juice.Confetti(40)
		EffectsController.PlaySound("Treasure")
		EffectsController.PlaySound("Coin", nil, 0.1)
	end)
end

return EffectsController
