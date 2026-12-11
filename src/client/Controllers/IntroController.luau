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

-- Rise speed in studs per second: a bit slower in the big rooms (to show
-- them off) and the Sewer (the camera travels along it), quicker through
-- the narrow shafts. The actual speed eases towards this, never jumps.
local function riseSpeed(zone: DrainMath.Zone): number
	if zone.Name:find("Shaft") or zone.Name == "DrainPipe" then
		return 130
	elseif zone.Kind == "Box" then
		return 15 -- slow, so the camera glides along the tunnel
	elseif zone.Kind == "Bowl" then
		return 45
	end
	return 68
end

-- Every shaft is centred on the room above and below it, so the camera
-- can ride straight up a single column: under the deep levels first, then
-- along the Sewer to the column under the bowl. That keeps the path
-- smooth (no jumps between rooms) and never puts it inside a wall.
local SEWER_TOP = U.Sewer.WallTopY + U.Sewer.HalfWidth
local function columnAt(y: number): Vector3
	local t = math.clamp((y - U.Sewer.FloorY) / (SEWER_TOP - 24 - U.Sewer.FloorY), 0, 1)
	t = t * t * (3 - 2 * t)
	return Vector3.new(U.Sewer.DrainX + (W.BowlCenter.X - U.Sewer.DrainX) * t, 0, W.BowlCenter.Z)
end

-- The ceiling of the room the water is in (math.huge for shafts).
local function ceilingFor(zone: DrainMath.Zone): number
	local n = zone.Name
	if n == "Bottom" then
		return U.Bottom.CeilingY
	elseif n == "Deep" then
		return U.Deep.CeilingY
	elseif n == "Caverns" then
		return U.Caverns.CeilingY
	elseif n == "Junction" then
		return U.Junction.CeilingY
	end
	return math.huge
end

-- The floor of the room the water is in (-math.huge for shafts).
local function floorFor(zone: DrainMath.Zone): number
	local n = zone.Name
	if n == "Bottom" then
		return U.Bottom.FloorY
	elseif n == "Deep" then
		return U.Deep.FloorY
	elseif n == "Caverns" then
		return U.Caverns.FloorY
	elseif n == "Junction" then
		return U.Junction.FloorY
	end
	return -math.huge
end

local LIFT = 16 -- the camera always rides this far above the water

-- Where the camera sits for water at height y, slowly turning (angle) so
-- the rooms drift past. Like the Sewer shot: well above the water, looking
-- along it. In a round room it sits out towards the wall and looks across
-- the whole room; as the water nears the ceiling it glides back to the
-- middle and rides up the shaft. In the bowl it pulls back to show it all.
local function cameraFor(y: number, angle: number): (Vector3, Vector3)
	local zone = DrainMath.ZoneAt(y)
	local col = columnAt(y)
	local back, lift = 7, LIFT
	if zone.Kind == "Circle" then
		local r = DrainMath.RadiusAt(zone, y)
		-- Ease out towards the wall after coming up out of the shaft below,
		-- and back to the middle before going up the shaft above.
		local room = math.clamp((ceilingFor(zone) - 6 - (y + LIFT)) / 60, 0, 1)
			* math.clamp((y - floorFor(zone)) / 50, 0, 1)
		back = math.max(r * 0.6 * room, 4)
	elseif y > U.DrainPipeTopY then
		local k = math.clamp((y - U.DrainPipeTopY) / (BOWL_TOP - U.DrainPipeTopY), 0, 1)
		back = 7 + k * 38
		lift += k * 10
	end
	local dir = Vector3.new(math.sin(angle), 0, -math.cos(angle))
	local pos = col + dir * back + Vector3.new(0, y + lift, 0)
	local look = col - dir * 40 + Vector3.new(0, y + 2, 0)
	return pos, look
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

-- The splash: water spray bursting out of the bowl, mist and a
-- shockwave ring, all local and cleaned up after.
local function geyser(): () -> ()
	local folder = Instance.new("Folder")
	folder.Name = "IntroGeyser"
	folder.Parent = workspace
	local base = Vector3.new(W.BowlCenter.X, BOWL_TOP, W.BowlCenter.Z)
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
	-- Stop the spray, then tidy up.
	return function()
		drops.Rate = 0
		mist.Rate = 0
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
	local angle = 0
	local speed = 0 -- eases up from still, so the start doesn't lurch
	local pos, look = cameraFor(y, angle)
	local camPos, camLook = pos, look
	camera.CFrame = CFrame.lookAt(camPos, camLook)
	setWaterY(y)
	-- Load the first rooms around the camera while the loading screen is
	-- still up (with streaming on they would otherwise pop in on screen),
	-- give them a moment to draw, then fade in on a still shot.
	local startStream = os.clock()
	for _, ahead in { 0, 90, 180 } do
		pcall(function()
			player:RequestStreamAroundAsync(Vector3.new(camPos.X, camPos.Y + ahead, camPos.Z), 4)
		end)
		if os.clock() - startStream > 6 then
			break
		end
	end
	task.wait(0.6)
	local Loading = require(ReplicatedFirst:WaitForChild("LoadingScreen")) :: any
	Loading.Hide(0.8)
	player:SetAttribute("IntroPending", nil)
	task.wait(0.7)

	-- Ride the water up.
	local captioned: { [number]: boolean } = {}
	local streamAt = os.clock()
	while y < BOWL_TOP and not skipped do
		local dt = RunService.RenderStepped:Wait()
		zone = DrainMath.ZoneAt(y)
		-- Look ahead, so the water has already slowed down by the time a
		-- slow part (like the Sewer glide) begins.
		local want = math.min(riseSpeed(zone), riseSpeed(DrainMath.ZoneAt(math.min(y + 45, BOWL_TOP))))
		speed += (want - speed) * (1 - math.exp(-2.5 * dt))
		y = math.min(BOWL_TOP, y + speed * dt)
		angle += dt * 0.22
		setWaterY(y)
		pos, look = cameraFor(y, angle)
		local a = 1 - math.exp(-3.5 * dt)
		-- Smooth sideways moves only: the height follows the water exactly,
		-- so the camera always stays clearly above the surface (lagging
		-- behind fast-rising water used to drag it down into the waterline).
		camPos = Vector3.new(camPos.X + (pos.X - camPos.X) * a, pos.Y, camPos.Z + (pos.Z - camPos.Z) * a)
		camLook = Vector3.new(camLook.X + (look.X - camLook.X) * a, look.Y, camLook.Z + (look.Z - camLook.Z) * a)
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
					player:RequestStreamAroundAsync((cameraFor(math.min(y + 100, BOWL_TOP), angle)))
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
		-- Glide out to the wide shot (the shake only starts once it's there,
		-- so the camera never snaps).
		local glide = TweenService:Create(camera, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = CFrame.lookAt(burstCam, burstLook) })
		glide:Play()
		task.wait(0.6)
		local stop = geyser()
		if glide.PlaybackState == Enum.PlaybackState.Playing then
			glide.Completed:Wait()
		end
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
