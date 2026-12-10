--!strict
-- The big "TREASURE FOUND!" moment. Treasures are rare (one per level plus
-- two secrets), so finding one gets a proper reveal: the screen dims,
-- light rays spin up behind a 3D view of the treasure turning, the name
-- drops in, the coins count up, then it all shrinks away. Click or tap to
-- skip. Reduced motion: a short, still version.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Style = require(ReplicatedStorage.Shared.Style)
local Kit = require(script.Parent.Kit)
local Comfort = require(script.Parent.Parent.Controllers.Comfort)

local TreasureReveal = {}

local gui: ScreenGui
local busy = false
local queue: { { Id: string, Coins: number } } = {}

local function tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	t:Play()
	return t
end

local function defFor(id: string): Config.TreasureDef?
	for _, def in Config.Treasures do
		if def.Id == id then
			return def
		end
	end
	return nil
end

-- A spinning copy of the treasure model in a ViewportFrame.
local function viewport(parent: Instance, id: string): (ViewportFrame, () -> ())
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(200, 190, 170)
	vp.LightColor = Color3.fromRGB(255, 240, 210)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	vp.Parent = parent
	local folder = workspace:FindFirstChild("Treasures")
	local source = folder and folder:FindFirstChild(id)
	if not source or not source:IsA("Model") then
		return vp, function() end
	end
	local copy = source:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
			if d.Name == "Hitbox" or d.Transparency >= 1 then
				d:Destroy()
			end
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	local cf, size = copy:GetBoundingBox()
	-- Centre it on the origin so the camera can circle it.
	copy:PivotTo(copy:GetPivot() - cf.Position)
	copy.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	vp.CurrentCamera = camera
	camera.Parent = vp
	local radius = math.max(size.X, size.Y, size.Z) * 0.5
	local dist = radius / math.tan(math.rad(20)) * 1.25
	local angle = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 1.6
		local eye = Vector3.new(math.sin(angle) * dist, radius * 0.45, math.cos(angle) * dist)
		camera.CFrame = CFrame.lookAt(eye, Vector3.zero)
	end)
	return vp, function()
		conn:Disconnect()
	end
end

local function play(id: string, coins: number)
	local def = defFor(id)
	local name = if def then def.Name else id
	local secret = def ~= nil and def.Secret
	local still = Comfort.ReducedMotion()

	local root = Instance.new("TextButton") -- click anywhere to skip
	root.Text = ""
	root.AutoButtonColor = false
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 1
	root.ZIndex = 50
	root.Parent = gui
	tween(root, 0.25, { BackgroundTransparency = 0.45 })

	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.46)
	holder.Size = UDim2.fromOffset(420, 420)
	holder.ZIndex = 51
	holder.Parent = root
	local scale = Instance.new("UIScale")
	scale.Scale = if still then 1 else 0.3
	scale.Parent = holder

	-- Light rays: thin gradient wedges round the middle, slowly turning.
	local rays = Instance.new("Frame")
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1.6, 1.6)
	rays.Parent = holder
	local rayColor = if secret then Color3.fromRGB(210, 140, 255) else Style.UI.Gold
	-- GUI rotation turns a frame about its own centre, so each ray is a full
	-- bar through the middle (two opposite spokes), faded out at both tips.
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = rayColor
		ray.BackgroundTransparency = 0.3
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.new(0, 44, 1, 0)
		ray.Rotation = i * 30
		ray.Parent = rays
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = ray
	end
	local glow = Kit.Frame(holder, rayColor, 200)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(0.62, 0.62)
	glow.BackgroundTransparency = 0.55

	local vpHolder = Instance.new("Frame")
	vpHolder.BackgroundTransparency = 1
	vpHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	vpHolder.Position = UDim2.fromScale(0.5, 0.5)
	vpHolder.Size = UDim2.fromScale(0.62, 0.62)
	vpHolder.Parent = holder
	local _, stopSpin = viewport(vpHolder, id)

	local title = Kit.Label(holder, if secret then "\u{2728} SECRET TREASURE! \u{2728}" else "TREASURE FOUND!", 42, rayColor)
	title.AnchorPoint = Vector2.new(0.5, 1)
	title.Position = UDim2.new(0.5, 0, 0, 0)
	title.Size = UDim2.new(1.6, 0, 0, 52)
	local nameLabel = Kit.Label(holder, name, 30, Color3.new(1, 1, 1))
	nameLabel.AnchorPoint = Vector2.new(0.5, 0)
	nameLabel.Position = UDim2.new(0.5, 0, 1, -24)
	nameLabel.Size = UDim2.new(1.4, 0, 0, 36)
	local coinLabel = Kit.Label(holder, "+0 coins", 34, Style.UI.Gold)
	coinLabel.AnchorPoint = Vector2.new(0.5, 0)
	coinLabel.Position = UDim2.new(0.5, 0, 1, 14)
	coinLabel.Size = UDim2.new(1.4, 0, 0, 42)
	local skip = Kit.Label(holder, "tap to continue", 14, Color3.fromRGB(200, 210, 230), Enum.Font.GothamBold)
	skip.AnchorPoint = Vector2.new(0.5, 0)
	skip.Position = UDim2.new(0.5, 0, 1, 60)
	skip.Size = UDim2.new(1, 0, 0, 18)

	if not still then
		tween(scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	-- Count the coins up.
	local start = os.clock()
	local done = false
	local spinConn = RunService.RenderStepped:Connect(function(dt)
		if not still then
			rays.Rotation += dt * 25
		end
		local t = math.clamp((os.clock() - start - 0.35) / 1.1, 0, 1)
		local eased = 1 - (1 - t) ^ 3
		coinLabel.Text = `+{Economy.Short(math.floor(coins * eased + 0.5))} coins`
	end)
	local finished = Instance.new("BindableEvent")
	root.Activated:Connect(function()
		if os.clock() - start > 0.6 then
			finished:Fire()
		end
	end)
	task.delay(if still then 2.2 else 3.4, function()
		finished:Fire()
	end)
	finished.Event:Wait()
	if done then
		return
	end
	done = true
	coinLabel.Text = `+{Economy.Short(coins)} coins`
	tween(root, 0.3, { BackgroundTransparency = 1 })
	if not still then
		tween(scale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	task.wait(0.32)
	spinConn:Disconnect()
	stopSpin()
	finished:Destroy()
	root:Destroy()
end

function TreasureReveal.Show(id: string, coins: number)
	table.insert(queue, { Id = id, Coins = coins })
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1) :: { Id: string, Coins: number }
			play(item.Id, item.Coins)
		end
		busy = false
	end)
end

function TreasureReveal.Start(hudGui: ScreenGui)
	gui = Instance.new("ScreenGui")
	gui.Name = "TreasureReveal"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Parent = hudGui.Parent
end

return TreasureReveal
