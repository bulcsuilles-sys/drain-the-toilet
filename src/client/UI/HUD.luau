--!strict
-- The on-screen UI, built in code:
--   top centre   drain progress bar with 10% clog markers
--   left middle  coins, plunge count and treasures found
--   bottom       a context hint ("Jump into the water...")
--   right        Climb Out button when you're down in the bowl
--   centre       big banners for clog breaks and the full drain

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local Icons = require(ReplicatedStorage.Shared.Icons)

local HUD = {}

local player = Players.LocalPlayer
local UI = Style.UI

local Water: any
local Plunger: any

local gui: ScreenGui
local barFill: Frame
local animClock = 0
local percentLabel: TextLabel
local titleLabel: TextLabel
local subLabel: TextLabel
local coinsLabel: TextLabel
local coinsScale: UIScale
local coinPanel: Frame
local plungesLabel: TextLabel
local treasureLabel: TextLabel
local treasureScale: UIScale
local hintLabel: TextLabel
local hintScale: UIScale
local climbButton: TextButton
local bannerFrame: Frame
local bannerTitle: TextLabel
local bannerSub: TextLabel
local bannerScale: UIScale

local shownProgress = 0
local shownCoins = 0

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number, color: Color3, mode: Enum.ApplyStrokeMode?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

local function label(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Style.Font
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color or UI.Text
	l.Parent = parent
	stroke(l, math.max(1.5, size / 12), UI.TextStroke)
	return l
end

-- A HUD panel. With a colour it's a bold, saturated panel (bright on top,
-- deeper underneath) with a chunky outline, so every stat has its own
-- colour; without one it's the dark navy panel.
local function panel(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position
	f.AnchorPoint = anchor
	f.BackgroundColor3 = if color then Color3.new(1, 1, 1) else UI.Panel
	f.BackgroundTransparency = if color then 0 else 0.12
	f.Parent = parent
	corner(f, 18)
	stroke(f, if color then 3.5 else 3, UI.PanelStroke, Enum.ApplyStrokeMode.Border)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = if color
		then ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.18), color:Lerp(Color3.new(0, 0, 0), 0.32))
		else ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 200, 220))
	g.Parent = f
	return f
end

-- A big picture icon hanging over the left edge of a panel. Returns nil
-- when there is no image yet.
local function bigIcon(parent: GuiObject, image: string, size: number, position: UDim2): ImageLabel?
	if image == "" then
		return nil
	end
	local i = Instance.new("ImageLabel")
	i.Name = "BigIcon"
	i.BackgroundTransparency = 1
	i.Image = image
	i.ScaleType = Enum.ScaleType.Fit
	i.Size = UDim2.fromOffset(size, size)
	i.AnchorPoint = Vector2.new(0, 0.5)
	i.Position = position
	i.ZIndex = 4
	i.Parent = parent
	return i
end
HUD.BigIcon = bigIcon

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "DrainHUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Scale the whole UI to the screen so it fits phones and big monitors.
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local camera = workspace.CurrentCamera
		if camera then
			local v = camera.ViewportSize
			scale.Scale = math.clamp(math.min(v.X / 1100, v.Y / 720), 0.55, 1.25)
		end
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	-- Progress card
	local card = panel(gui, UDim2.fromOffset(520, 92), UDim2.new(0.5, 0, 0, 12), Vector2.new(0.5, 0))
	card:SetAttribute("GameOnly", true) -- hidden in the hub (HubController)
	titleLabel = label(card, "DRAIN THE TOILET", 22)
	titleLabel.Size = UDim2.new(1, -120, 0, 28)
	titleLabel.Position = UDim2.fromOffset(18, 8)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	percentLabel = label(card, "0%", 30, UI.BarFillA)
	percentLabel.Size = UDim2.fromOffset(110, 32)
	percentLabel.Position = UDim2.new(1, -18, 0, 6)
	percentLabel.AnchorPoint = Vector2.new(1, 0)
	percentLabel.TextXAlignment = Enum.TextXAlignment.Right

	local barBack = Instance.new("Frame")
	barBack.Size = UDim2.new(1, -36, 0, 32)
	barBack.Position = UDim2.fromOffset(18, 44)
	barBack.BackgroundColor3 = UI.BarBack
	barBack.ClipsDescendants = true
	barBack.Parent = card
	local pipe = Style.ProgressFrame
	if pipe.Id ~= "" then
		-- A glass water pipe with metal end caps; the water fills the tube.
		local h = 50
		local s = h / pipe.Native.Y
		-- Three pieces: left cap, a stretchy slice of tube, right cap.
		local frame = Instance.new("Frame")
		frame.Name = "PipeFrame"
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(1, -12, 0, h)
		frame.Position = UDim2.fromOffset(6, 38)
		frame.ZIndex = 4
		frame.Parent = card
		local cutL, cutR = pipe.Interior.Min.X + 20, pipe.Interior.Max.X - 20
		local function piece(name: string, x0: number, x1: number, position: UDim2, size: UDim2)
			local img = Instance.new("ImageLabel")
			img.Name = name
			img.BackgroundTransparency = 1
			img.Image = pipe.Id
			img.ImageRectOffset = Vector2.new(x0, 0)
			img.ImageRectSize = Vector2.new(x1 - x0, pipe.Native.Y)
			img.ScaleType = Enum.ScaleType.Stretch
			img.Position = position
			img.Size = size
			img.ZIndex = 4
			img.Parent = frame
		end
		local wl, wr = cutL * s, (pipe.Native.X - cutR) * s
		piece("CapL", 0, cutL, UDim2.new(), UDim2.new(0, wl, 1, 0))
		piece("Tube", cutL, cutR, UDim2.fromOffset(wl, 0), UDim2.new(1, -(wl + wr), 1, 0))
		piece("CapR", cutR, pipe.Native.X, UDim2.new(1, -wr, 0, 0), UDim2.new(0, wr, 1, 0))
		local left, top = pipe.Interior.Min.X * s, pipe.Interior.Min.Y * s
		local right, bottom = (pipe.Native.X - pipe.Interior.Max.X) * s, (pipe.Native.Y - pipe.Interior.Max.Y) * s
		-- The water sits under the glass (a sibling drawn first, not a child).
		barBack.ZIndex = 1
		barBack.Position = UDim2.fromOffset(6 + left - 4, 38 + top)
		barBack.Size = UDim2.new(1, -12 - (left + right) + 8, 0, h - (top + bottom))
		barBack.BackgroundColor3 = Color3.fromRGB(14, 34, 60)
		barBack.BackgroundTransparency = 0.25
		corner(barBack, 6)
	else
		corner(barBack, 16)
		stroke(barBack, 2.5, UI.PanelStroke, Enum.ApplyStrokeMode.Border)
	end

	barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Color3.new(1, 1, 1)
	barFill.Parent = barBack
	corner(barFill, 16)
	local fillGradient = Instance.new("UIGradient")
	fillGradient.Color = ColorSequence.new(UI.BarFillB, UI.BarFillA)
	fillGradient.Parent = barFill
	fillGradient.Rotation = 0
	local shine = Instance.new("Frame")
	shine.Size = UDim2.new(1, -12, 0.32, 0)
	shine.Position = UDim2.new(0, 6, 0, 4)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.6
	shine.Parent = barFill
	corner(shine, 6)
	-- Moving water: a glint sliding along, a bright frothy front edge and
	-- a few bubbles rising through it (animated in update()).
	local glint = Instance.new("Frame")
	glint.Name = "Glint"
	glint.Size = UDim2.fromScale(0.18, 1)
	glint.BackgroundColor3 = Color3.new(1, 1, 1)
	glint.BorderSizePixel = 0
	glint.Parent = barFill
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	gg.Rotation = 20
	gg.Parent = glint
	local front = Instance.new("Frame")
	front.Name = "Front"
	front.Size = UDim2.new(0, 8, 1, 0)
	front.AnchorPoint = Vector2.new(1, 0)
	front.Position = UDim2.fromScale(1, 0)
	front.BackgroundColor3 = Color3.fromRGB(220, 250, 255)
	front.BorderSizePixel = 0
	front.Parent = barFill
	local fg = Instance.new("UIGradient")
	fg.Transparency = NumberSequence.new(1, 0.15)
	fg.Parent = front
	for i = 1, 6 do
		local bubble = Instance.new("Frame")
		bubble.Name = "Bubble"
		bubble:SetAttribute("Seed", i)
		bubble.Size = UDim2.fromOffset(4 + i % 3 * 2, 4 + i % 3 * 2)
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		bubble.BackgroundColor3 = Color3.new(1, 1, 1)
		bubble.BackgroundTransparency = 0.45
		bubble.Parent = barFill
		corner(bubble, 8)
	end

	-- A marker for every clog chunk.
	local step = Config.Drain.MilestoneEvery
	local count = math.floor(1 / step + 0.5)
	for i = 1, count - 1 do
		local marker = Instance.new("Frame")
		marker.Size = UDim2.new(0, 3, 1, -10)
		marker.Position = UDim2.new(i * step, -1, 0, 5)
		marker.BackgroundColor3 = Color3.new(1, 1, 1)
		marker.BackgroundTransparency = 0.7
		marker.BorderSizePixel = 0
		marker.ZIndex = 3
		marker.Parent = barBack
	end

	subLabel = label(gui, "", 18, Color3.fromRGB(220, 240, 255))
	subLabel:SetAttribute("GameOnly", true)
	subLabel.Size = UDim2.fromOffset(520, 24)
	subLabel.Position = UDim2.new(0.5, 0, 0, 110)
	subLabel.AnchorPoint = Vector2.new(0.5, 0)

	-- Coins
	coinPanel = panel(gui, UDim2.fromOffset(210, 62), UDim2.new(0, 16, 0.5, -36), Vector2.new(0, 0.5), Color3.fromRGB(255, 160, 30))
	coinsScale = Instance.new("UIScale")
	coinsScale.Parent = coinPanel
	local coin = Instance.new("Frame")
	coin.Size = UDim2.fromOffset(44, 44)
	coin.Position = UDim2.fromOffset(10, 9)
	coin.BackgroundColor3 = UI.Gold
	coin.Parent = coinPanel
	corner(coin, 22)
	stroke(coin, 3, UI.GoldDark, Enum.ApplyStrokeMode.Border)
	local coinInner = Instance.new("Frame")
	coinInner.Size = UDim2.fromOffset(24, 24)
	coinInner.Position = UDim2.fromScale(0.5, 0.5)
	coinInner.AnchorPoint = Vector2.new(0.5, 0.5)
	coinInner.BackgroundTransparency = 1
	coinInner.Parent = coin
	corner(coinInner, 12)
	stroke(coinInner, 3, UI.GoldDark, Enum.ApplyStrokeMode.Border)
	local coinShine = Instance.new("Frame")
	coinShine.Size = UDim2.fromOffset(9, 9)
	coinShine.Position = UDim2.fromOffset(8, 7)
	coinShine.BackgroundColor3 = Color3.new(1, 1, 1)
	coinShine.BackgroundTransparency = 0.25
	coinShine.Parent = coin
	corner(coinShine, 5)
	if Icons.Get("Coin") ~= "" then
		-- The big picture coin replaces the drawn one.
		coin.Visible = false
		bigIcon(coinPanel, Icons.Get("Coin"), 70, UDim2.new(0, -8, 0.5, 0))
	end
	coinsLabel = label(coinPanel, "0", 32, Color3.new(1, 1, 1))
	coinsLabel.Size = UDim2.new(1, -70, 1, 0)
	coinsLabel.Position = UDim2.fromOffset(62, 0)
	coinsLabel.TextXAlignment = Enum.TextXAlignment.Left
	coinsLabel.TextScaled = true
	local coinsMax = Instance.new("UITextSizeConstraint")
	coinsMax.MaxTextSize = 32
	coinsMax.Parent = coinsLabel

	local plungePanel = panel(gui, UDim2.fromOffset(210, 44), UDim2.new(0, 16, 0.5, 36), Vector2.new(0, 0.5), Color3.fromRGB(40, 140, 255))
	plungePanel:SetAttribute("GameOnly", true)
	plungesLabel = label(plungePanel, "Plunges: 0", 20)
	plungesLabel.Size = UDim2.new(1, -24, 1, 0)
	plungesLabel.Position = UDim2.fromOffset(14, 0)
	plungesLabel.TextXAlignment = Enum.TextXAlignment.Left

	local treasurePanel = panel(gui, UDim2.fromOffset(210, 44), UDim2.new(0, 16, 0.5, 88), Vector2.new(0, 0.5), Color3.fromRGB(160, 70, 235))
	treasurePanel:SetAttribute("GameOnly", true)
	treasureScale = Instance.new("UIScale")
	treasureScale.Parent = treasurePanel
	treasureLabel = label(treasurePanel, "Treasures: 0/0", 20, Color3.fromRGB(255, 226, 110))
	treasureLabel.Size = UDim2.new(1, -24, 1, 0)
	treasureLabel.Position = UDim2.fromOffset(14, 0)
	if bigIcon(treasurePanel, Icons.Get("Treasure"), 58, UDim2.new(0, -12, 0.5, -2)) then
		treasureLabel.Position = UDim2.fromOffset(50, 0)
		treasureLabel.Size = UDim2.new(1, -56, 1, 0)
	end
	treasureLabel.TextXAlignment = Enum.TextXAlignment.Left

	-- Hint
	hintLabel = label(gui, "", 26)
	hintLabel.Size = UDim2.new(0.8, 0, 0, 34)
	hintLabel.Position = UDim2.new(0.5, 0, 1, -104)
	hintLabel.AnchorPoint = Vector2.new(0.5, 1)
	hintLabel:SetAttribute("GameOnly", true)
	hintScale = Instance.new("UIScale")
	hintScale.Parent = hintLabel

	-- Climb out
	climbButton = Instance.new("TextButton")
	climbButton.Size = UDim2.fromOffset(180, 58)
	climbButton.Position = UDim2.new(1, -16, 0.5, 0)
	climbButton.AnchorPoint = Vector2.new(1, 0.5)
	climbButton.BackgroundColor3 = UI.Accent
	climbButton.Font = Style.Font
	climbButton.Text = "CLIMB OUT"
	climbButton.TextSize = 26
	climbButton.TextColor3 = UI.Text
	climbButton.AutoButtonColor = true
	climbButton.Visible = false
	climbButton:SetAttribute("GameOnly", true)
	climbButton.Parent = gui
	corner(climbButton, 18)
	stroke(climbButton, 3, UI.PanelStroke, Enum.ApplyStrokeMode.Border)
	stroke(climbButton, 2, UI.TextStroke)
	climbButton.Activated:Connect(function()
		Remotes.Get("ClimbOut"):FireServer()
	end)

	-- Banner
	bannerFrame = Instance.new("Frame")
	bannerFrame.Size = UDim2.fromOffset(700, 140)
	bannerFrame.Position = UDim2.fromScale(0.5, 0.3)
	bannerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	bannerFrame.BackgroundTransparency = 1
	bannerFrame.Visible = false
	bannerFrame.Parent = gui
	bannerScale = Instance.new("UIScale")
	bannerScale.Parent = bannerFrame
	bannerTitle = label(bannerFrame, "", 72, UI.Gold)
	bannerTitle.Size = UDim2.new(1, 0, 0, 84)
	bannerSub = label(bannerFrame, "", 30)
	bannerSub.Size = UDim2.new(1, 0, 0, 40)
	bannerSub.Position = UDim2.fromOffset(0, 88)
end

local function isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function currentHint(phase: string?, root: BasePart?): string
	if phase == "Drained" then
		return "The toilet is drained! The Throne Vault at the very bottom is open..."
	elseif phase == "Refilling" then
		return "Here comes the water!"
	elseif phase == "Cleared" then
		return "The drain is bursting open!"
	end
	local waterY = Water.GetWaterY()
	if root and root.Position.Y > waterY + 14 and DrainMath.ZoneAt(root.Position.Y).Name ~= DrainMath.ZoneAt(waterY).Name then
		return "Jump down the drain to follow the water!"
	end
	if not Plunger.IsEquipped() then
		return if isTouch() then "Tap the plunger below to hold it" else "Press 1 to hold your plunger"
	end
	if root and not Water.IsInPlungeZone(root.Position) then
		return "Jump into the water to start plunging!"
	end
	return if isTouch() then "Tap to plunge! Hold to keep going" else "Click to plunge! Hold to keep going"
end

-- 1234567 -> "1,234,567" (easier to read while it counts up).
local function withCommas(n: number): string
	local s = tostring(n)
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return out
end

local function update(dt: number)
	local state = Remotes.GetStateFolder()
	local stage = (state:GetAttribute("Stage") :: number?) or 1
	local stageCount = #Config.Stages
	local work = (state:GetAttribute("Work") :: number?) or 0
	local required = (state:GetAttribute("WorkRequired") :: number?) or Config.Stages[1].Work
	local phase = state:GetAttribute("Phase") :: string?
	local progress = math.clamp(work / math.max(required, 1), 0, 1)
	if phase == "Cleared" or phase == "Drained" then
		progress = 1
	end
	local stageDef = Config.Stages[math.clamp(stage, 1, stageCount)]

	-- Snap the bar back to empty when a new stage starts.
	if progress < shownProgress - 0.5 then
		shownProgress = 0
	end
	shownProgress += (progress - shownProgress) * (1 - math.exp(-8 * dt))
	barFill.Size = UDim2.fromScale(shownProgress, 1)
	animClock += dt
	local glint = barFill:FindFirstChild("Glint") :: Frame?
	if glint then
		glint.Position = UDim2.fromScale((animClock * 0.35) % 1.4 - 0.2, 0)
	end
	for _, b in barFill:GetChildren() do
		local seed = b:GetAttribute("Seed") :: number?
		if seed then
			local t = (animClock * (0.45 + seed * 0.07) + seed * 0.37) % 1
			b.Position = UDim2.fromScale((seed * 0.161 + animClock * 0.02) % 1, 1 - t)
			b.BackgroundTransparency = 0.35 + 0.6 * t
		end
	end
	-- One decimal while it is small, so every plunge visibly moves it.
	local pct = shownProgress * 100
	percentLabel.Text = if pct < 10 and pct > 0 then string.format("%.1f%%", math.floor(pct * 10) / 10) else `{math.floor(pct + 0.5)}%`

	-- Where the player is actually standing. If the water has already moved
	-- on to a deeper stage, name this level instead of the water's stage.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local here = if root and DrainMath.IsInPlayArea(root.Position) then DrainMath.LevelAt(root.Position) else stage
	local hereDef = Config.Stages[math.clamp(here, 1, stageCount)]

	if phase ~= "Drained" and phase ~= "Refilling" and here < stage then
		titleLabel.Text = `LEVEL {here}: {string.upper(hereDef.Name)} (DRAINED)`
		subLabel.Text = `The water is now in Stage {stage}: {stageDef.Name}. Head down!`
	elseif phase == "Drained" then
		titleLabel.Text = "THE TOILET IS DRAINED!"
		subLabel.Text = "Explore every level and claim the Throne"

	elseif phase == "Refilling" then
		titleLabel.Text = "FLUSHING..."
		subLabel.Text = "Get ready to plunge again"
	elseif phase == "Cleared" then
		titleLabel.Text = `{string.upper(stageDef.Name)} CLEARED!`
		subLabel.Text = "Follow the water down!"
	else
		titleLabel.Text = `STAGE {stage}/{stageCount}: {string.upper(stageDef.Name)}`
		local step = Config.Drain.MilestoneEvery
		local nextMilestone = math.min(1, (math.floor(progress / step + 1e-6) + 1) * step)
		subLabel.Text = `Next clog breaks at {math.floor(nextMilestone * 100 + 0.5)}%`
	end

	local coins = (player:GetAttribute("Coins") :: number?) or 0
	shownCoins += (coins - shownCoins) * (1 - math.exp(-10 * dt))
	if math.abs(coins - shownCoins) < 0.5 then
		shownCoins = coins
	end
	coinsLabel.Text = withCommas(math.floor(shownCoins + 0.5))
	plungesLabel.Text = `Plunges: {(player:GetAttribute("Plunges") :: number?) or 0}`
	treasureLabel.Text = `Treasures: {(player:GetAttribute("TreasureCount") :: number?) or 0}/{#Config.Treasures}`

	hintLabel.Text = currentHint(phase, root)
	local seatY = Config.World.BowlCenter.Y
	climbButton.Visible = root ~= nil and DrainMath.IsInPlayArea(root.Position) and root.Position.Y < seatY - 6
end

-- Small bounce on the coin counter when coins come in.
function HUD.BumpCoins()
	coinsScale.Scale = 1.15
	TweenService:Create(coinsScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Bag counter pop (BoostBar fills this in when it builds the bag panel).
function HUD.BumpBag() end

function HUD.BumpTreasures()
	treasureScale.Scale = 1.25
	TweenService:Create(treasureScale, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Wiggle the hint when you plunge somewhere that doesn't count.
function HUD.FlashHint()
	hintScale.Scale = 1.2
	TweenService:Create(hintScale, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end


local bannerToken = 0
function HUD.Banner(title: string, sub: string)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text = title
	bannerSub.Text = sub
	bannerTitle.TextTransparency = 0
	bannerSub.TextTransparency = 0
	for _, l in { bannerTitle, bannerSub } do
		local s = l:FindFirstChildOfClass("UIStroke")
		if s then
			s.Transparency = 0
		end
	end
	bannerFrame.Visible = true
	bannerScale.Scale = 0.4
	TweenService:Create(bannerScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.8, function()
		if token ~= bannerToken then
			return
		end
		local info = TweenInfo.new(0.5)
		for _, l in { bannerTitle, bannerSub } do
			TweenService:Create(l, info, { TextTransparency = 1 }):Play()
			local s = l:FindFirstChildOfClass("UIStroke")
			if s then
				TweenService:Create(s, info, { Transparency = 1 }):Play()
			end
		end
		task.wait(0.5)
		if token == bannerToken then
			bannerFrame.Visible = false
		end
	end)
end

-- The coin counter (coins fly into it).
function HUD.GetCoinPanel(): Frame
	return coinPanel
end

-- The ScreenGui the menus are built into (shares the screen scaling).
function HUD.GetGui(): ScreenGui
	return gui
end

function HUD.Start(water: any, plunger: any)
	Water = water
	Plunger = plunger
	build()
	RunService.RenderStepped:Connect(update)
end

return HUD
