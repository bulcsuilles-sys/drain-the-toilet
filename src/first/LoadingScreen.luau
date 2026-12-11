--!strict
-- The full-screen loading screen. Shown when you flush down from the hub,
-- carried through the teleport (TeleportService:SetTeleportGui), and kept
-- up in the toilet server until the world and the client are ready.
-- Lives in ReplicatedFirst so it can show before anything else loads.
-- Layout: the big game logo, "Loading." with ticking dots, a rounded
-- yellow bar with the percentage, a "Loading the world... X / Y" counter
-- and a tip line, over a deep blue gradient with bubbles drifting up.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LoadingScreen = {}

local NAME = "DTT_Loading"
-- The ForgeGUI logo (uploaded privately). Empty = draw the title as text.
local LOGO = "rbxassetid://86815185215270"
local NAVY = Color3.fromRGB(10, 26, 66)
local YELLOW = Color3.fromRGB(255, 222, 92)
local FONT = Enum.Font.FredokaOne

local TIPS = {
	"Plunge near the swirl in the middle to drain faster!",
	"Every level has a grate. Drain it and it bursts open!",
	"Sell your bag at the bins, then buy a better plunger.",
	"Treasures hide in every level. Look for the glint!",
	"Bring friends: everyone's plunges drain the same toilet.",
	"VIPs get a lounge on top of the tank. Try the hot tub!",
	"Upgrades make every plunge count for more. Upgrade whenever you can!",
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
	t.Font = FONT
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = s
	t.TextColor3 = color
	t.ZIndex = 5
	local st = Instance.new("UIStroke")
	st.Thickness = strokeT
	st.Color = NAVY
	st.Parent = t
	t.Parent = parent
	return t
end

-- Build the screen (not parented). Progress lives in the "Progress"
-- attribute (0 to 1) and the world counter in "Total"; the animation
-- reads them every frame.
function LoadingScreen.Create(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = NAME
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui:SetAttribute("Progress", 0)
	gui:SetAttribute("Total", 2400)

	local bg = Instance.new("Frame")
	bg.Name = "Background"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 90
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 58, 140)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 104, 186)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 150, 214)),
	})
	bgGrad.Parent = bg

	-- A wavy darker band along the top, like looking up at the surface.
	local waves = Instance.new("Frame")
	waves.Name = "Waves"
	waves.BackgroundTransparency = 1
	waves.Size = UDim2.new(1, 0, 0, 36)
	waves.Position = UDim2.new(0, 0, 0, 0)
	waves.ZIndex = 2
	waves.Parent = bg
	for i = 0, 31 do
		local w = Instance.new("Frame")
		w.Name = "Wave"
		w.AnchorPoint = Vector2.new(0.5, 0.5)
		w.Size = UDim2.new(1 / 14, 0, 0, 40)
		w.Position = UDim2.new((i + 0.5) / 32, 0, 0, 0)
		w.BackgroundColor3 = Color3.fromRGB(14, 46, 118)
		w.BorderSizePixel = 0
		w.ZIndex = 2
		w:SetAttribute("Phase", i * 0.7)
		corner(w, 20)
		w.Parent = waves
	end

	-- Bubbles drifting up across the whole screen.
	local bubbles = Instance.new("Frame")
	bubbles.Name = "Bubbles"
	bubbles.BackgroundTransparency = 1
	bubbles.Size = UDim2.fromScale(1, 1)
	bubbles.ZIndex = 3
	bubbles.Parent = bg
	for i = 1, 22 do
		local b = Instance.new("Frame")
		b.Name = "Bubble"
		local s = 8 + (i * 7) % 20
		b.Size = UDim2.fromOffset(s, s)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.BackgroundColor3 = Color3.fromRGB(170, 220, 255)
		b.BackgroundTransparency = 0.55
		b.BorderSizePixel = 0
		b.ZIndex = 3
		b:SetAttribute("X", (i * 0.137 + 0.03) % 1)
		b:SetAttribute("Speed", 0.04 + (i % 5) * 0.015)
		b:SetAttribute("Offset", (i * 0.29) % 1)
		corner(b, 999)
		b.Parent = bubbles
	end

	local center = Instance.new("Frame")
	center.Name = "Center"
	center.BackgroundTransparency = 1
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.47)
	center.Size = UDim2.fromScale(0.9, 0.86)
	center.ZIndex = 5
	center.Parent = bg
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1.6
	ratio.Parent = center

	if LOGO ~= "" and not LOGO:find("__") then
		local logo = Instance.new("ImageLabel")
		logo.Name = "Logo"
		logo.BackgroundTransparency = 1
		logo.AnchorPoint = Vector2.new(0.5, 0.5)
		logo.Position = UDim2.fromScale(0.5, 0.3)
		logo.Size = UDim2.fromScale(0.86, 0.6)
		logo.Image = LOGO
		logo.ScaleType = Enum.ScaleType.Fit
		logo.ZIndex = 5
		logo.Parent = center
	else
		local title = text(center, "Logo", "DRAIN THE TOILET", UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.5, 0.3), Color3.new(1, 1, 1), 6)
		local tg = Instance.new("UIGradient")
		tg.Rotation = 90
		tg.Color = ColorSequence.new(Color3.fromRGB(220, 250, 255), Color3.fromRGB(40, 190, 255))
		tg.Parent = title
	end

	text(center, "Loading", "Loading.", UDim2.fromScale(0.3, 0.09), UDim2.fromScale(0.5, 0.67), Color3.new(1, 1, 1), 5)

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.765)
	bar.Size = UDim2.fromScale(0.62, 0.055)
	bar.BackgroundColor3 = Color3.fromRGB(14, 52, 110)
	bar.ZIndex = 5
	bar.Parent = center
	corner(bar, 999)
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = NAVY
	barStroke.Thickness = 5
	barStroke.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.ZIndex = 6
	fill.Parent = bar
	corner(fill, 999)
	local fg = Instance.new("UIGradient")
	fg.Rotation = 90
	fg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 190)),
		ColorSequenceKeypoint.new(0.35, YELLOW),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(246, 196, 60)),
	})
	fg.Parent = fill
	local pct = text(bar, "Percent", "0%", UDim2.fromScale(0.2, 0.9), UDim2.fromScale(0.5, 0.5), Color3.new(1, 1, 1), 3)
	pct.ZIndex = 7

	text(center, "Count", "Loading the world... 0 / 0", UDim2.fromScale(0.5, 0.055), UDim2.fromScale(0.5, 0.84), Color3.fromRGB(225, 245, 255), 3)
	local tip = text(bg, "Tip", "Tip: " .. TIPS[math.random(1, #TIPS)], UDim2.fromScale(0.72, 0.1), UDim2.fromScale(0.5, 0.9), Color3.new(1, 1, 1), 3)
	tip.ZIndex = 6
	return gui
end

-- Animate a screen until it's gone.
function LoadingScreen.Animate(gui: ScreenGui)
	local bg = gui:WaitForChild("Background") :: Frame
	local center = bg:WaitForChild("Center") :: Frame
	local bar = center:WaitForChild("Bar") :: Frame
	local fill = bar:WaitForChild("Fill") :: Frame
	local pct = bar:WaitForChild("Percent") :: TextLabel
	local loading = center:WaitForChild("Loading") :: TextLabel
	local count = center:WaitForChild("Count") :: TextLabel
	local logo = center:WaitForChild("Logo") :: GuiObject
	local tip = bg:WaitForChild("Tip") :: TextLabel
	local waves = bg:WaitForChild("Waves") :: Frame
	local bubbles = bg:WaitForChild("Bubbles") :: Frame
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
		fill.Size = UDim2.fromScale(math.max(shown, 0.05), 1)
		pct.Text = `{math.floor(shown * 100 + 0.5)}%`
		local total = (gui:GetAttribute("Total") :: number?) or 2400
		count.Text = `Loading the world... {math.floor(total * shown + 0.5)} / {total}`
		loading.Text = "Loading" .. string.rep(".", 1 + math.floor(clock * 2.5) % 3)
		logo.Position = UDim2.fromScale(0.5, 0.3 + math.sin(clock * 1.8) * 0.012)
		logo.Rotation = math.sin(clock * 1.2) * 1.5
		for _, w in waves:GetChildren() do
			if w:IsA("Frame") then
				local ph = (w:GetAttribute("Phase") :: number?) or 0
				w.Position = UDim2.new(w.Position.X.Scale, 0, 0, math.sin(clock * 2 + ph) * 6)
			end
		end
		for _, b in bubbles:GetChildren() do
			if b:IsA("Frame") then
				local speed = (b:GetAttribute("Speed") :: number?) or 0.05
				local t = ((b:GetAttribute("Offset") :: number?) or 0) + clock * speed
				local y = 1.05 - (t % 1.1)
				local x = ((b:GetAttribute("X") :: number?) or 0.5) + math.sin(clock * 1.3 + speed * 60) * 0.008
				b.Position = UDim2.fromScale(x, y)
			end
		end
		if clock - tipAt > 4.5 then
			tipAt = clock
			tipIndex = tipIndex % #TIPS + 1
			tip.Text = "Tip: " .. TIPS[tipIndex]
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
		elseif d:IsA("ImageLabel") then
			TweenService:Create(d, TweenInfo.new(t), { ImageTransparency = 1 }):Play()
		elseif d:IsA("UIStroke") then
			TweenService:Create(d, TweenInfo.new(t), { Transparency = 1 }):Play()
		end
	end
	task.delay(t + 0.1, function()
		g:Destroy()
	end)
end

return LoadingScreen
