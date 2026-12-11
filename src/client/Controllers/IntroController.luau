--!strict
-- The toilet intro, played when you arrive in a toilet: the camera rides
-- the water up from The Bottom through every level (each one's name pops
-- up as the water passes through), the water bursts out of the bowl in a
-- geyser, and the camera swoops down to you standing on the seat.
-- Only on this client: the real water level is untouched.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)

local IntroController = {}

local player = Players.LocalPlayer
local W = Config.World
local U = Config.Underground

local BOWL_TOP = Config.Stages[1].TopY
local START_Y = U.Bottom.FloorY + 4
local CAM_ABOVE = 16 -- how high the camera rides over the water

-- Rise speed in studs per second: slower in the big rooms (to show them
-- off), quick through the narrow shafts between them.
local function riseSpeed(zone: DrainMath.Zone): number
	if zone.Name:find("Shaft") or zone.Name == "DrainPipe" then
		return 150
	elseif zone.Kind == "Bowl" then
		return 45
	end
	return 72
end

-- The ceiling of the room the water is in (keeps the camera inside it).
local function ceilingFor(zone: DrainMath.Zone): number
	local n = zone.Name
	if n == "Bottom" then
		return U.Bottom.CeilingY
	elseif n == "Deep" then
		return U.Deep.CeilingY
	elseif n == "Caverns" then
		return U.Caverns.CeilingY
	elseif n == "Sewer" then
		return U.Sewer.WallTopY + U.Sewer.HalfWidth
	elseif n == "Junction" then
		return U.Junction.CeilingY
	end
	return math.huge
end

-- Where the camera should sit for water at height y.
local function cameraFor(zone: DrainMath.Zone, y: number): (Vector3, Vector3)
	local c = zone.Center
	if zone.Kind == "Box" then
		-- The Sewer: slide along the tunnel from its drain (east, where the
		-- water comes up) to the shaft under the bowl as the water rises.
		local t = math.clamp((y - U.Sewer.FloorY) / (U.Sewer.WallTopY + U.Sewer.HalfWidth - U.Sewer.FloorY), 0, 1)
		c = Vector3.new(U.Sewer.DrainX + (W.BowlCenter.X - U.Sewer.DrainX) * t, c.Y, c.Z)
	end
	local r = if zone.Kind == "Box" then U.Sewer.HalfWidth else DrainMath.RadiusAt(zone, y)
	local camY = math.min(y + CAM_ABOVE, ceilingFor(zone) - 5)
	if r < 20 then
		-- A narrow shaft: look down the shaft at the water coming up.
		return Vector3.new(c.X, camY, c.Z - r * 0.3), Vector3.new(c.X, y - 12, c.Z + 1)
	end
	-- A room: sit just above the water near one side and look across it,
	-- so you see the room's walls and the water climbing them.
	local back = math.clamp(r * 0.4, 6, 50)
	return Vector3.new(c.X, camY, c.Z - back), Vector3.new(c.X, y + 3, c.Z + r * 0.7)
end

-- Big level-name caption.
local function caption(gui: ScreenGui, number: number, name: string)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.78)
	frame.Size = UDim2.fromScale(0.7, 0.16)
	frame.Parent = gui
	local function label(t: string, y: number, h: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, h)
		l.Position = UDim2.fromScale(0, y)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = color
		l.TextTransparency = 1
		local s = Instance.new("UIStroke")
		s.Thickness = 4
		s.Color = Color3.fromRGB(8, 20, 50)
		s.Transparency = 1
		s.Parent = l
		l.Parent = frame
		return l
	end
	local small = label(`LEVEL {number}`, 0, 0.35, Color3.fromRGB(150, 220, 255))
	local big = label(string.upper(name), 0.35, 0.65, Color3.fromRGB(255, 224, 110))
	for _, l in { small, big } do
		TweenService:Create(l, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
		TweenService:Create(l:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.35), { Transparency = 0 }):Play()
	end
	frame.Position = UDim2.fromScale(0.5, 0.82)
	TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.78) }):Play()
	task.delay(1.3, function()
		for _, l in { small, big } do
			TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(l:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
		task.delay(0.5, function()
			frame:Destroy()
		end)
	end)
end

-- The geyser: a column of water shooting out of the bowl, spray and a
-- shockwave ring, all local and cleaned up after.
local function geyser(): () -> ()
	local folder = Instance.new("Folder")
	folder.Name = "IntroGeyser"
	folder.Parent = workspace
	local base = Vector3.new(W.BowlCenter.X, BOWL_TOP, W.BowlCenter.Z)
	local column = Instance.new("Part")
	column.Anchored = true
	column.CanCollide = false
	column.CanQuery = false
	column.CastShadow = false
	column.Shape = Enum.PartType.Cylinder
	column.Material = Enum.Material.Glass
	column.Color = Color3.fromRGB(120, 215, 255)
	column.Transparency = 0.25
	column.Size = Vector3.new(1, 40, 40)
	column.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.pi / 2)
	column.Parent = folder
	local top = 150
	TweenService:Create(column, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(top, 34, 34),
		CFrame = CFrame.new(base + Vector3.new(0, top / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}):Play()
	local spray = Instance.new("Part")
	spray.Anchored = true
	spray.CanCollide = false
	spray.CanQuery = false
	spray.Transparency = 1
	spray.Size = Vector3.new(30, 1, 30)
	spray.CFrame = CFrame.new(base + Vector3.new(0, 8, 0))
	spray.Parent = folder
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
	drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 1.5) })
	drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	drops.Lifetime = NumberRange.new(2, 3)
	drops.Speed = NumberRange.new(60, 110)
	drops.SpreadAngle = Vector2.new(35, 35)
	drops.Acceleration = Vector3.new(0, -70, 0)
	drops.Rate = 900
	drops.LightEmission = 0.3
	drops.EmissionDirection = Enum.NormalId.Top
	drops.Parent = spray
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(Color3.new(1, 1, 1))
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 14), NumberSequenceKeypoint.new(1, 40) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime = NumberRange.new(2, 3)
	mist.Speed = NumberRange.new(20, 50)
	mist.SpreadAngle = Vector2.new(60, 60)
	mist.Rate = 60
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Parent = spray
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(190, 240, 255)
	ring.Transparency = 0.3
	ring.Size = Vector3.new(0.6, 20, 20)
	ring.CFrame = CFrame.new(base + Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = folder
	TweenService:Create(ring, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.6, 260, 260), Transparency = 1 }):Play()
	-- Stop the spray, collapse the column, then tidy up.
	return function()
		drops.Rate = 0
		mist.Rate = 0
		TweenService:Create(column, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(1, 30, 30),
			CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.pi / 2),
			Transparency = 1,
		}):Play()
		task.delay(3.5, function()
			folder:Destroy()
		end)
	end
end

local playing = false

-- Play the intro. setWaterY moves the visible water (nil hands it back).
function IntroController.Play(setWaterY: (number?) -> ())
	if playing then
		return
	end
	playing = true
	local camera = workspace.CurrentCamera
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	-- Hide the HUD; freeze the controls.
	local hidden: { ScreenGui } = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and not g.Name:find("DTT_Loading") then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	-- Hold the character still on the seat while the camera is away.
	local wasAnchored = root.Anchored
	root.Anchored = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "DTT_Intro"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 900
	gui.Parent = player.PlayerGui
	local bars: { Frame } = {}
	for i, y in { 0, 1 } do
		local b = Instance.new("Frame")
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.BorderSizePixel = 0
		b.AnchorPoint = Vector2.new(0, y)
		b.Position = UDim2.fromScale(0, y)
		b.Size = UDim2.fromScale(1, 0.09)
		b.Parent = gui
		bars[i] = b
	end
	local skipped = false
	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, -24, 1, -18)
	skip.Size = UDim2.fromOffset(130, 44)
	skip.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
	skip.BackgroundTransparency = 0.2
	skip.Font = Enum.Font.FredokaOne
	skip.TextSize = 24
	skip.TextColor3 = Color3.new(1, 1, 1)
	skip.Text = "SKIP \u{23E9}"
	skip.ZIndex = 5
	skip.Parent = gui
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 12)
	sc.Parent = skip
	skip.Activated:Connect(function()
		skipped = true
	end)

	-- A soft light rides along with the camera so the dark levels show.
	local glow = Instance.new("Part")
	glow.Name = "IntroGlow"
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.CanTouch = false
	glow.Transparency = 1
	glow.Size = Vector3.one
	glow.Parent = workspace
	local lamp = Instance.new("PointLight")
	lamp.Range = 60
	lamp.Brightness = 2.2
	lamp.Color = Color3.fromRGB(200, 230, 255)
	lamp.Parent = glow

	-- Start at The Bottom, then drop the loading screen.
	camera.CameraType = Enum.CameraType.Scriptable
	local y = START_Y
	local zone = DrainMath.ZoneAt(y)
	local pos, look = cameraFor(zone, y)
	local camPos, camLook = pos, look
	camera.CFrame = CFrame.lookAt(camPos, camLook)
	setWaterY(y)
	pcall(function()
		player:RequestStreamAroundAsync(camPos)
	end)
	task.wait(0.3)
	local Loading = require(ReplicatedFirst:WaitForChild("LoadingScreen")) :: any
	Loading.Hide(0.8)
	player:SetAttribute("IntroPending", nil)

	-- Ride the water up.
	local captioned: { [number]: boolean } = {}
	local streamAt = os.clock()
	while y < BOWL_TOP and not skipped do
		local dt = RunService.RenderStepped:Wait()
		zone = DrainMath.ZoneAt(y)
		y = math.min(BOWL_TOP, y + riseSpeed(zone) * dt)
		setWaterY(y)
		pos, look = cameraFor(zone, y)
		local a = 1 - math.exp(-3.5 * dt)
		camPos = camPos:Lerp(pos, a)
		camLook = camLook:Lerp(look, a)
		camera.CFrame = CFrame.lookAt(camPos, camLook)
		glow.Position = camPos:Lerp(camLook, 0.4)
		for i, stage in Config.Stages do
			if not captioned[i] and y >= stage.EndY and y <= stage.TopY + 2 then
				captioned[i] = true
				caption(gui, i, stage.Name)
			end
		end
		if os.clock() - streamAt > 1 then
			streamAt = os.clock()
			task.spawn(function()
				pcall(function()
					player:RequestStreamAroundAsync(camPos + Vector3.new(0, 80, 0))
				end)
			end)
		end
	end

	glow:Destroy()

	-- Burst out of the toilet.
	if not skipped then
		setWaterY(BOWL_TOP)
		local burstCam = Vector3.new(W.BowlCenter.X + 120, BOWL_TOP + 110, W.BowlCenter.Z - 300)
		local burstLook = Vector3.new(W.BowlCenter.X, BOWL_TOP + 50, W.BowlCenter.Z)
		TweenService:Create(camera, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(burstCam, burstLook) }):Play()
		task.wait(0.5)
		local stop = geyser()
		local shakeEnd = os.clock() + 1.2
		while os.clock() < shakeEnd and not skipped do
			RunService.RenderStepped:Wait()
			local k = (shakeEnd - os.clock()) / 1.2
			camera.CFrame = CFrame.lookAt(burstCam, burstLook) * CFrame.new((math.random() * 2 - 1) * k * 1.5, (math.random() * 2 - 1) * k * 1.5, 0)
		end
		camera.CFrame = CFrame.lookAt(burstCam, burstLook)
		task.wait(if skipped then 0 else 0.6)
		stop()
	end

	-- Hand the water back (it settles to the real level) and swoop down to
	-- the player on the seat.
	setWaterY(nil)
	for _, b in bars do
		TweenService:Create(b, TweenInfo.new(0.8), { Size = UDim2.fromScale(1, 0) }):Play()
	end
	skip.Visible = false
	local endCF = CFrame.lookAt(root.Position + root.CFrame.LookVector * -14 + Vector3.new(0, 6, 0), root.Position + Vector3.new(0, 2, 0))
	local swoop = TweenService:Create(camera, TweenInfo.new(if skipped then 0.4 else 1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = endCF })
	swoop:Play()
	swoop.Completed:Wait()

	camera.CameraSubject = humanoid
	camera.CameraType = Enum.CameraType.Custom
	if root.Parent then
		root.Anchored = wasAnchored
	end
	for _, g in hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	gui:Destroy()
	playing = false
end

function IntroController.IsPlaying(): boolean
	return playing
end

return IntroController
