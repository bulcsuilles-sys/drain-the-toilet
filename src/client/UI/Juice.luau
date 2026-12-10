--!strict
-- Screen-space juice: the stuff that makes every plunge feel good.
--   Burst       a white ring with spokes where you clicked or tapped
--   Combo       "x12 COMBO" that heats up the longer you keep plunging
--   FlyGain     "+25" coins that fly from the splash into your coin counter
--   Flash       a quick full-screen flash (respects the Flashes setting)
--   BuildUp     the screen edges darken before a drain bursts open
--   Confetti    paper confetti raining down the screen for big wins
--
-- All of it is client-only feedback; the server still decides every coin.
-- Pooled and capped so holding the button never piles up instances.
-- Vault: "Game Feel and Juice" (UI juice, click bursts, floating gains,
-- reward moments), "Comfort Toggles - Flashes Damage Numbers and Hit-Stop".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared.Style)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Comfort = require(script.Parent.Parent.Controllers.Comfort)

local Juice = {}

local player = Players.LocalPlayer
local UI = Style.UI

local layer: ScreenGui
local comboFrame: Frame
local comboLabel: TextLabel
local comboSub: TextLabel
local comboScale: UIScale
local comboBar: Frame
local coinTarget: GuiObject? = nil
local onCoinArrive: (() -> ())? = nil
local edges: { Frame } = {}

local COMBO_WINDOW = 1.1 -- seconds between plunges before the combo drops
local MAX_BURSTS = 10
local MAX_GAINS = 12
local MERGE_TIME = 0.55

local combo = 0
local lastHit = 0
local comboToken = 0
local bursts = 0
local gainsOnScreen = 0
local pending = 0
local pendingFrom: Vector2? = nil
local pendingToken = 0

local function tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or UI.TextStroke
	s.Parent = parent
	return s
end

---------------------------------------------------------------------------
-- Click burst
---------------------------------------------------------------------------

function Juice.Burst(pos: Vector2, color: Color3?)
	if bursts >= MAX_BURSTS then
		return
	end
	bursts += 1
	local tint = color or Color3.new(1, 1, 1)
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(pos.X, pos.Y)
	ring.Size = UDim2.fromOffset(12, 12)
	ring.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local rs = stroke(ring, 4, tint)
	ring.Parent = layer
	TweenService:Create(ring, info, { Size = UDim2.fromOffset(64, 64) }):Play()
	TweenService:Create(rs, info, { Transparency = 1, Thickness = 1 }):Play()

	local spokes: { Frame } = {}
	if not Comfort.ReducedMotion() then
		local n = 8
		for i = 1, n do
			local angle = (i / n) * math.pi * 2 + math.random() * 0.3
			local dir = Vector2.new(math.cos(angle), math.sin(angle))
			local spoke = Instance.new("Frame")
			spoke.AnchorPoint = Vector2.new(0.5, 0.5)
			spoke.BackgroundColor3 = tint
			spoke.BorderSizePixel = 0
			spoke.Size = UDim2.fromOffset(12, 4)
			spoke.Rotation = math.deg(angle)
			local a = pos + dir * 12
			local b = pos + dir * (34 + math.random() * 10)
			spoke.Position = UDim2.fromOffset(a.X, a.Y)
			spoke.Parent = layer
			TweenService:Create(spoke, info, {
				Position = UDim2.fromOffset(b.X, b.Y),
				Size = UDim2.fromOffset(4, 2),
				BackgroundTransparency = 1,
			}):Play()
			table.insert(spokes, spoke)
		end
	end
	task.delay(0.4, function()
		ring:Destroy()
		for _, s in spokes do
			s:Destroy()
		end
		bursts -= 1
	end)
end

---------------------------------------------------------------------------
-- Combo meter
---------------------------------------------------------------------------

-- Colour heats up: white, gold, orange, hot pink.
local HEAT: { { any } } = {
	{ 0, Color3.fromRGB(255, 255, 255) },
	{ 10, UI.Gold },
	{ 25, Color3.fromRGB(255, 140, 50) },
	{ 50, Color3.fromRGB(255, 80, 160) },
	{ 100, Color3.fromRGB(170, 110, 255) },
}
local function heat(n: number): Color3
	for i = #HEAT, 1, -1 do
		local a = HEAT[i]
		if n >= a[1] then
			local b = HEAT[i + 1]
			if not b then
				return a[2]
			end
			return a[2]:Lerp(b[2], (n - a[1]) / (b[1] - a[1]))
		end
	end
	return HEAT[1][2]
end

local CHEERS: { [number]: string } = {
	[10] = "NICE!",
	[25] = "ON FIRE!",
	[50] = "UNSTOPPABLE!",
	[100] = "PLUNGE LEGEND!",
	[200] = "ARE YOU EVEN HUMAN?!",
}

-- Call on every plunge that hits water. Returns the new combo count.
function Juice.ComboHit(): number
	local now = os.clock()
	if now - lastHit > COMBO_WINDOW then
		combo = 0
	end
	lastHit = now
	combo += 1
	comboToken += 1
	local token = comboToken

	if combo >= 3 then
		comboFrame.Visible = true
		comboLabel.Text = `x{combo}`
		local color = heat(combo)
		comboLabel.TextColor3 = color
		comboBar.BackgroundColor3 = color
		local cheer: { any }? = nil
		for at, text in CHEERS do
			if combo >= at and (not cheer or at > cheer[1]) then
				cheer = { at, text }
			end
		end
		comboSub.Text = if cheer then cheer[2] else "COMBO"
		comboLabel.TextTransparency = 0
		comboSub.TextTransparency = 0
		comboBar.BackgroundTransparency = 0
		comboBar.Size = UDim2.new(1, 0, 0, 6)
		tween(comboBar, COMBO_WINDOW, { Size = UDim2.new(0, 0, 0, 6) }, Enum.EasingStyle.Linear)
		if Comfort.ReducedMotion() then
			comboScale.Scale = 1
		else
			local big = CHEERS[combo] ~= nil
			comboScale.Scale = if big then 1.6 else 1.18 + math.min(combo, 60) * 0.004
			comboFrame.Rotation = if big then 0 else (math.random() - 0.5) * math.min(combo, 40) * 0.25
			tween(comboScale, if big then 0.5 else 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(comboFrame, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back)
		end
	end

	task.delay(COMBO_WINDOW, function()
		if token ~= comboToken then
			return
		end
		-- Combo dropped: fade out.
		combo = 0
		tween(comboLabel, 0.3, { TextTransparency = 1 })
		tween(comboSub, 0.3, { TextTransparency = 1 })
		tween(comboBar, 0.3, { BackgroundTransparency = 1 })
		task.delay(0.32, function()
			if token == comboToken then
				comboFrame.Visible = false
			end
		end)
	end)
	return combo
end

function Juice.Combo(): number
	if os.clock() - lastHit > COMBO_WINDOW then
		return 0
	end
	return combo
end

-- True when this combo count just hit a cheer (10, 25, 50...).
function Juice.IsCheer(n: number): boolean
	return CHEERS[n] ~= nil
end

---------------------------------------------------------------------------
-- Coins flying into the counter
---------------------------------------------------------------------------

local function fly(from: Vector2, amount: number)
	local target = coinTarget
	if not target or gainsOnScreen >= MAX_GAINS then
		if onCoinArrive then
			onCoinArrive()
		end
		return
	end
	gainsOnScreen += 1
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.BackgroundTransparency = 1
	l.Font = Style.Font
	l.TextSize = 30
	l.TextColor3 = UI.Gold
	l.Text = `+{Economy.Short(amount)}`
	l.Size = UDim2.fromOffset(160, 36)
	l.Position = UDim2.fromOffset(from.X, from.Y)
	stroke(l, 2.5)
	l.Parent = layer

	-- Rise a little (anticipation), then fly into the counter.
	local rise = from + Vector2.new(math.random(-14, 14), -36)
	local up = tween(l, 0.18, { Position = UDim2.fromOffset(rise.X, rise.Y) })
	up.Completed:Wait()
	local dest = target.AbsolutePosition + target.AbsoluteSize / 2
	-- Both ScreenGuis ignore the top-bar inset differently: layer ignores
	-- it, the HUD does not, so add it back.
	dest += game:GetService("GuiService"):GetGuiInset()
	local away = tween(l, if Comfort.ReducedMotion() then 0.25 else 0.45, {
		Position = UDim2.fromOffset(dest.X, dest.Y),
		TextSize = 16,
	}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	away.Completed:Wait()
	l:Destroy()
	gainsOnScreen -= 1
	if onCoinArrive then
		onCoinArrive()
	end
end

-- Queues "+amount" to fly from a screen point. Gains within MERGE_TIME
-- are merged into one number so holding the button doesn't spam.
function Juice.FlyGain(from: Vector2, amount: number)
	pending += amount
	if pendingFrom then
		return
	end
	pendingFrom = from
	pendingToken += 1
	local token = pendingToken
	task.delay(MERGE_TIME * 0.5, function()
		if token ~= pendingToken then
			return
		end
		local total, start = pending, pendingFrom :: Vector2
		pending, pendingFrom = 0, nil
		fly(start, total)
	end)
end

-- Converts a world point to this layer's screen space. nil when behind you.
function Juice.WorldToScreen(position: Vector3): Vector2?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local p, onScreen = camera:WorldToViewportPoint(position)
	if not onScreen then
		return nil
	end
	return Vector2.new(p.X, p.Y)
end

---------------------------------------------------------------------------
-- Flash, build-up, confetti
---------------------------------------------------------------------------

function Juice.Flash(color: Color3?, strength: number?)
	if not Comfort.TryFlash() then
		return
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color or Color3.new(1, 1, 1)
	f.BackgroundTransparency = 1 - (strength or 0.5)
	f.BorderSizePixel = 0
	f.ZIndex = 50
	f.Parent = layer
	tween(f, 0.5, { BackgroundTransparency = 1 })
	task.delay(0.55, f.Destroy, f)
end

-- Darkens the screen edges over `duration` seconds, then snaps back with
-- a flash: the "something big is coming" moment before a drain bursts.
function Juice.BuildUp(duration: number, color: Color3?)
	local tint = color or Color3.fromRGB(10, 14, 30)
	for _, e in edges do
		e.BackgroundColor3 = tint
		e.BackgroundTransparency = 1
		e.Visible = true
		tween(e, duration, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	task.delay(duration, function()
		for _, e in edges do
			tween(e, 0.6, { BackgroundTransparency = 1 })
		end
		task.delay(0.62, function()
			for _, e in edges do
				e.Visible = false
			end
		end)
	end)
end

local CONFETTI = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 220, 70),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(120, 255, 140),
	Color3.fromRGB(200, 130, 255),
	Color3.new(1, 1, 1),
}
function Juice.Confetti(count: number?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	local n = if Comfort.ReducedMotion() then 16 else (count or 70)
	for _ = 1, n do
		local piece = Instance.new("Frame")
		piece.BorderSizePixel = 0
		piece.BackgroundColor3 = CONFETTI[math.random(1, #CONFETTI)]
		piece.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random() * size.X
		piece.Position = UDim2.fromOffset(x, -30 - math.random() * 200)
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 40
		piece.Parent = layer
		local time = 1.8 + math.random() * 1.6
		tween(piece, time, {
			Position = UDim2.fromOffset(x + math.random(-160, 160), size.Y + 40),
			Rotation = piece.Rotation + math.random(-540, 540),
		}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		task.delay(time, piece.Destroy, piece)
	end
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------

local function buildCombo(hud: ScreenGui)
	-- Under the drain bar, right of centre: where your eyes already are.
	comboFrame = Instance.new("Frame")
	comboFrame.Name = "Combo"
	comboFrame.BackgroundTransparency = 1
	comboFrame.Size = UDim2.fromOffset(180, 86)
	comboFrame.AnchorPoint = Vector2.new(0.5, 0)
	comboFrame.Position = UDim2.new(0.5, 330, 0, 14)
	comboFrame.Visible = false
	comboFrame.Parent = hud
	comboScale = Instance.new("UIScale")
	comboScale.Parent = comboFrame

	comboLabel = Instance.new("TextLabel")
	comboLabel.BackgroundTransparency = 1
	comboLabel.Font = Style.Font
	comboLabel.TextSize = 50
	comboLabel.TextColor3 = Color3.new(1, 1, 1)
	comboLabel.Size = UDim2.new(1, 0, 0, 52)
	comboLabel.Text = "x0"
	comboLabel.Parent = comboFrame
	stroke(comboLabel, 3.5)

	comboSub = Instance.new("TextLabel")
	comboSub.BackgroundTransparency = 1
	comboSub.Font = Style.Font
	comboSub.TextSize = 20
	comboSub.TextColor3 = Color3.new(1, 1, 1)
	comboSub.Size = UDim2.new(1, 0, 0, 22)
	comboSub.Position = UDim2.fromOffset(0, 50)
	comboSub.Text = "COMBO"
	comboSub.Parent = comboFrame
	stroke(comboSub, 2)

	local barBack = Instance.new("Frame")
	barBack.BackgroundColor3 = UI.BarBack
	barBack.BackgroundTransparency = 0.4
	barBack.BorderSizePixel = 0
	barBack.Size = UDim2.new(0.7, 0, 0, 6)
	barBack.Position = UDim2.new(0.15, 0, 0, 76)
	barBack.Parent = comboFrame
	comboBar = Instance.new("Frame")
	comboBar.BorderSizePixel = 0
	comboBar.Size = UDim2.new(1, 0, 0, 6)
	comboBar.Parent = barBack
end

local function buildEdges()
	-- Four edge strips with a gradient that fades towards the middle.
	local specs: { { any } } = {
		{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.72), 270 },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
	}
	for _, s in specs do
		local f = Instance.new("Frame")
		f.Size = s[1]
		f.Position = s[2]
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.Visible = false
		f.ZIndex = 30
		local g = Instance.new("UIGradient")
		g.Rotation = s[3]
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.Parent = layer
		table.insert(edges, f)
	end
end

-- hud: the HUD ScreenGui (for the combo); target: the coin counter panel
-- (coins fly into it); arrive: called when a coin gain lands.
function Juice.Start(hud: ScreenGui, target: GuiObject?, arrive: (() -> ())?)
	coinTarget = target
	onCoinArrive = arrive
	layer = Instance.new("ScreenGui")
	layer.Name = "Juice"
	layer.IgnoreGuiInset = true -- mouse and viewport positions are full-screen
	layer.DisplayOrder = 20 -- over the HUD (0) and menus, under Roblox's own UI
	layer.ResetOnSpawn = false
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Parent = player:WaitForChild("PlayerGui")
	buildCombo(hud)
	buildEdges()
end

return Juice
