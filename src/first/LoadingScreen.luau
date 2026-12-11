--!strict
-- The full-screen loading screen. Shown when you flush down from the hub,
-- carried through the teleport (TeleportService:SetTeleportGui), and kept
-- up in the toilet server until the world and the client are ready.
-- Lives in ReplicatedFirst so it can show before anything else loads.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LoadingScreen = {}

local NAME = "DTT_Loading"
local WATER_TOP = Color3.fromRGB(90, 210, 255)
local WATER_DEEP = Color3.fromRGB(20, 100, 200)
local GOLD = Color3.fromRGB(255, 214, 90)

local TIPS = {
	"Plunge faster near the swirl in the middle!",
	"Each level has a grate. Drain it and it bursts open!",
	"Sell your bag at the bins to buy better plungers.",
	"Treasures hide in every level. Look for the glint!",
	"Play with friends: everyone's plunges drain the same toilet.",
	"VIPs get a lounge on top of the tank. Try the hot tub!",
}

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function text(parent: Instance, name: string, s: string, size: UDim2, pos: UDim2, color: Color3, strokeT: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = size
	t.Position = pos
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = s
	t.TextColor3 = color
	t.ZIndex = 5
	local st = Instance.new("UIStroke")
	st.Thickness = strokeT
	st.Color = Color3.fromRGB(8, 20, 50)
	st.Parent = t
	t.Parent = parent
	return t
end

-- Build the screen (not parented). Progress lives in the "Progress"
-- attribute (0 to 1); the animation reads it every frame.
function LoadingScreen.Create(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = NAME
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui:SetAttribute("Progress", 0)

	local bg = Instance.new("Frame")
	bg.Name = "Background"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1) -- the gradient gives the colour
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 90
	bgGrad.Color = ColorSequence.new(Color3.fromRGB(28, 52, 104), Color3.fromRGB(6, 14, 34))
	bgGrad.Parent = bg

	-- Water filling up from the bottom with a wavy top edge.
	local water = Instance.new("Frame")
	water.Name = "Water"
	water.AnchorPoint = Vector2.new(0, 1)
	water.Position = UDim2.fromScale(0, 1)
	water.Size = UDim2.fromScale(1, 0)
	water.BackgroundColor3 = Color3.new(1, 1, 1)
	water.BorderSizePixel = 0
	water.ZIndex = 2
	water.Parent = bg
	local wg = Instance.new("UIGradient")
	wg.Rotation = 90
	wg.Color = ColorSequence.new(WATER_TOP, WATER_DEEP)
	wg.Parent = water
	local waves = Instance.new("Frame")
	waves.Name = "Waves"
	waves.BackgroundTransparency = 1
	waves.Size = UDim2.new(1, 0, 0, 30)
	waves.Position = UDim2.new(0, 0, 0, -15)
	waves.ZIndex = 2
	waves.Parent = water
	for i = 0, 23 do
		local w = Instance.new("Frame")
		w.Name = "Wave"
		w.AnchorPoint = Vector2.new(0.5, 0.5)
		w.Size = UDim2.new(1 / 12, 0, 0, 30)
		w.Position = UDim2.new((i + 0.5) / 24, 0, 0.5, 0)
		w.BackgroundColor3 = WATER_TOP
		w.BorderSizePixel = 0
		w.ZIndex = 2
		w:SetAttribute("Phase", i * 0.8)
		corner(w, 15)
		w.Parent = waves
	end
	-- Bubbles drifting up through the water.
	for i = 1, 14 do
		local b = Instance.new("Frame")
		b.Name = "Bubble"
		local s = 8 + (i * 7) % 18
		b.Size = UDim2.fromOffset(s, s)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.BackgroundTransparency = 0.6
		b.BorderSizePixel = 0
		b.ZIndex = 3
		b:SetAttribute("X", (i * 0.137) % 1)
		b:SetAttribute("Speed", 0.08 + (i % 5) * 0.03)
		b:SetAttribute("Offset", (i * 0.29) % 1)
		corner(b, 999)
		local st = Instance.new("UIStroke")
		st.Color = Color3.new(1, 1, 1)
		st.Transparency = 0.3
		st.Thickness = 1.5
		st.Parent = b
		b.Parent = water
	end

	local center = Instance.new("Frame")
	center.Name = "Center"
	center.BackgroundTransparency = 1
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.45)
	center.Size = UDim2.fromScale(0.8, 0.6)
	center.ZIndex = 5
	center.Parent = bg
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.8
	ratio.Parent = center

	local icon = text(center, "Icon", "\u{1F6BD}", UDim2.fromScale(0.3, 0.3), UDim2.fromScale(0.5, 0.17), Color3.new(1, 1, 1), 0)
	icon:SetAttribute("Bob", true)
	local title = text(center, "Title", "DRAIN THE TOILET", UDim2.fromScale(1, 0.26), UDim2.fromScale(0.5, 0.47), Color3.new(1, 1, 1), 6)
	local tg = Instance.new("UIGradient")
	tg.Rotation = 90
	tg.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150), GOLD)
	tg.Parent = title

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.74)
	bar.Size = UDim2.fromScale(0.62, 0.075)
	bar.BackgroundColor3 = Color3.fromRGB(8, 20, 50)
	bar.BackgroundTransparency = 0.2
	bar.ZIndex = 5
	bar.Parent = center
	corner(bar, 999)
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = Color3.new(1, 1, 1)
	barStroke.Thickness = 3
	barStroke.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.ZIndex = 6
	fill.Parent = bar
	corner(fill, 999)
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(WATER_TOP, Color3.fromRGB(60, 160, 255))
	fg.Parent = fill
	local pct = text(bar, "Percent", "0%", UDim2.fromScale(1, 0.8), UDim2.fromScale(0.5, 0.5), Color3.new(1, 1, 1), 2)
	pct.ZIndex = 7

	text(center, "Status", "Filling up the toilet...", UDim2.fromScale(0.6, 0.07), UDim2.fromScale(0.5, 0.86), Color3.fromRGB(200, 235, 255), 2)
	local tip = text(bg, "Tip", TIPS[math.random(1, #TIPS)], UDim2.fromScale(0.8, 0.04), UDim2.fromScale(0.5, 0.92), Color3.new(1, 1, 1), 2)
	tip:SetAttribute("Next", 0)
	return gui
end

-- Animate a screen until it's gone: water level follows progress, waves
-- wobble, bubbles rise, the icon bobs and tips rotate.
function LoadingScreen.Animate(gui: ScreenGui)
	local bg = gui:WaitForChild("Background") :: Frame
	local water = bg:WaitForChild("Water") :: Frame
	local center = bg:WaitForChild("Center") :: Frame
	local fill = center:WaitForChild("Bar"):WaitForChild("Fill") :: Frame
	local pct = center.Bar:WaitForChild("Percent") :: TextLabel
	local icon = center:WaitForChild("Icon") :: TextLabel
	local tip = bg:WaitForChild("Tip") :: TextLabel
	local shown = 0
	local clock = 0
	local tipAt = 0
	local tipIndex = math.random(1, #TIPS)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		if not gui.Parent then
			conn:Disconnect()
			return
		end
		clock += dt
		local target = (gui:GetAttribute("Progress") :: number?) or 0
		shown += (target - shown) * (1 - math.exp(-4 * dt))
		water.Size = UDim2.fromScale(1, 0.12 + shown * 0.33)
		fill.Size = UDim2.fromScale(math.max(shown, 0.06), 1)
		pct.Text = `{math.floor(shown * 100 + 0.5)}%`
		icon.Position = UDim2.fromScale(0.5, 0.17 + math.sin(clock * 2.2) * 0.02)
		icon.Rotation = math.sin(clock * 1.6) * 6
		for _, w in water.Waves:GetChildren() do
			if w:IsA("Frame") then
				local ph = (w:GetAttribute("Phase") :: number?) or 0
				w.Position = UDim2.new(w.Position.X.Scale, 0, 0.5, math.sin(clock * 2.4 + ph) * 6)
			end
		end
		for _, b in water:GetChildren() do
			if b.Name == "Bubble" and b:IsA("Frame") then
				local speed = (b:GetAttribute("Speed") :: number?) or 0.1
				local t = ((b:GetAttribute("Offset") :: number?) or 0) + clock * speed
				local y = 1 - (t % 1)
				local x = ((b:GetAttribute("X") :: number?) or 0.5) + math.sin(clock * 1.5 + speed * 40) * 0.01
				b.Position = UDim2.fromScale(x, y)
			end
		end
		if clock - tipAt > 4 then
			tipAt = clock
			tipIndex = tipIndex % #TIPS + 1
			tip.Text = TIPS[tipIndex]
		end
	end)
end

-- The screen currently up, if any.
function LoadingScreen.Get(): ScreenGui?
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return pg and pg:FindFirstChild(NAME) :: ScreenGui?
end

-- Put a screen up (or return the one already up).
function LoadingScreen.Show(gui: ScreenGui?): ScreenGui
	local existing = LoadingScreen.Get()
	if existing then
		return existing
	end
	local g = gui or LoadingScreen.Create()
	g.Name = NAME
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	LoadingScreen.Animate(g)
	return g
end

function LoadingScreen.SetProgress(p: number)
	local g = LoadingScreen.Get()
	if g then
		g:SetAttribute("Progress", math.clamp(p, 0, 1))
	end
end

-- Fill to 100%, then fade the whole screen away.
function LoadingScreen.Hide(fade: number?)
	local g = LoadingScreen.Get()
	if not g then
		return
	end
	g:SetAttribute("Progress", 1)
	g.Name = NAME .. "_Leaving"
	local t = fade or 0.6
	for _, d in g:GetDescendants() do
		if d:IsA("Frame") then
			TweenService:Create(d, TweenInfo.new(t), { BackgroundTransparency = 1 }):Play()
		elseif d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(t), { TextTransparency = 1 }):Play()
		elseif d:IsA("UIStroke") then
			TweenService:Create(d, TweenInfo.new(t), { Transparency = 1 }):Play()
		end
	end
	task.delay(t + 0.1, function()
		g:Destroy()
	end)
end

return LoadingScreen
