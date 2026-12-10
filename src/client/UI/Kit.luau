--!strict
-- Building blocks for the menus, so every window looks the same: chunky
-- rounded panels, thick dark outlines, bright buttons with a bounce.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)
local Comfort = require(script.Parent.Parent.Controllers.Comfort)

local Kit = {}

local UI = Style.UI
Kit.Colors = {
	Panel = UI.Panel,
	Card = Color3.fromRGB(40, 56, 96),
	CardDark = Color3.fromRGB(24, 34, 62),
	Stroke = UI.PanelStroke,
	Text = UI.Text,
	Sub = Color3.fromRGB(190, 210, 240),
	Gold = UI.Gold,
	Good = UI.Good,
	Blue = Color3.fromRGB(70, 160, 255),
	Pink = UI.Accent,
	Grey = Color3.fromRGB(110, 120, 140),
	Robux = Color3.fromRGB(60, 200, 110),
	Red = Color3.fromRGB(255, 90, 90),
}

function Kit.Corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function Kit.Stroke(parent: Instance, thickness: number, color: Color3?, border: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or UI.TextStroke
	s.ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

function Kit.Pad(parent: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.Parent = parent
end

function Kit.Label(parent: Instance, text: string, size: number, color: Color3?, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font or Style.Font
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color or UI.Text
	l.TextWrapped = true
	l.Size = UDim2.new(1, 0, 0, size + 6)
	l.Parent = parent
	if not font then
		Kit.Stroke(l, math.max(1.2, size / 14))
	end
	return l
end

function Kit.Frame(parent: Instance, color: Color3, radius: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	if radius then
		Kit.Corner(f, radius)
	end
	return f
end

-- Colour helpers for the depth style.
local function lighten(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), t)
end
local function darken(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), t)
end
Kit.Lighten = lighten
Kit.Darken = darken

local DEPTH = 5 -- px of darker "side" under each button face

-- A chunky 3D button in the style of "Make Your Roblox UI Look 10x Better"
-- (Develuper): a saturated gradient face with the brightest colour at the
-- top, a darker copy underneath for depth, one thick dark outline round
-- both, a light inner edge highlight, a glossy top shine, and Fredoka One
-- text with a thick stroke and its own drop shadow.
--
-- The TextButton itself stays the thing callers use: set .Text,
-- .TextSize, .TextColor3 or .BackgroundColor3 on it as before and the
-- face and label follow.
function Kit.Button(parent: Instance, text: string, color: Color3, size: UDim2, onClick: (() -> ())?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 1
	b.Font = Style.Font
	b.Text = text
	b.TextSize = 20
	b.TextColor3 = UI.Text
	b.TextTransparency = 1
	b.AutoButtonColor = false
	b.TextWrapped = true
	b.Parent = parent
	Kit.Corner(b, 12)
	Kit.Stroke(b, 2.5, UI.PanelStroke, true)

	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BorderSizePixel = 0
	lip.Size = UDim2.fromScale(1, 1)
	lip.Parent = b
	Kit.Corner(lip, 12)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BorderSizePixel = 0
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.Size = UDim2.new(1, 0, 1, -DEPTH)
	face.Parent = b
	Kit.Corner(face, 12)
	local faceGrad = Instance.new("UIGradient")
	faceGrad.Rotation = 90
	faceGrad.Parent = face

	-- Glossy shine across the top of the face.
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.78
	shine.Position = UDim2.fromOffset(3, 3)
	shine.Size = UDim2.new(1, -6, 0.42, -3)
	shine.Parent = face
	Kit.Corner(shine, 9)
	local shineGrad = Instance.new("UIGradient")
	shineGrad.Rotation = 90
	shineGrad.Transparency = NumberSequence.new(0.1, 1)
	shineGrad.Parent = shine

	-- Edge highlight: a thin light line just inside the face.
	local edge = Instance.new("Frame")
	edge.Name = "Edge"
	edge.BackgroundTransparency = 1
	edge.Position = UDim2.fromOffset(2, 2)
	edge.Size = UDim2.new(1, -4, 1, -4)
	edge.Parent = face
	Kit.Corner(edge, 10)
	local edgeStroke = Kit.Stroke(edge, 1.5, Color3.new(1, 1, 1), true)
	edgeStroke.Transparency = 0.55

	-- Text with a drop shadow (the same depth trick as the button).
	local function textLabel(name: string): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -8, 1, 0)
		l.Position = UDim2.fromOffset(4, 0)
		l.Parent = face
		return l
	end
	local shadow = textLabel("TextShadow")
	shadow.Position = UDim2.fromOffset(4, 3)
	shadow.TextTransparency = 0.35
	local label = textLabel("Label")
	Kit.Stroke(label, 2.2, UI.TextStroke)
	local shadowStroke = Kit.Stroke(shadow, 2.2, UI.TextStroke)
	shadowStroke.Transparency = 0.35

	local function syncColor()
		local c = b.BackgroundColor3
		lip.BackgroundColor3 = darken(c, 0.38)
		faceGrad.Color = ColorSequence.new(lighten(c, 0.28), c)
		shadow.TextColor3 = darken(c, 0.55)
	end
	local function syncText()
		-- With an image icon the emoji line is dropped and the name sits
		-- along the bottom, under the icon.
		local hasIcon = b:GetAttribute("HasIcon") == true
		local text = b.Text
		if hasIcon then
			text = string.match(text, "\n(.+)$") or text
		end
		for _, l in { label, shadow } do
			l.Text = text
			l.TextYAlignment = if hasIcon then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Center
			l.Size = if hasIcon then UDim2.new(1, -8, 1, -5) else UDim2.new(1, -8, 1, 0)
			l.Font = b.Font
			l.TextSize = b.TextSize
			l.TextScaled = b.TextScaled
			l.TextWrapped = b.TextWrapped
			l.RichText = b.RichText
			l.TextXAlignment = b.TextXAlignment
		end
		label.TextColor3 = b.TextColor3
	end
	syncColor()
	syncText()
	b:GetAttributeChangedSignal("HasIcon"):Connect(syncText)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(syncColor)
	for _, prop in { "Text", "Font", "TextSize", "TextScaled", "TextWrapped", "RichText", "TextXAlignment", "TextColor3" } do
		b:GetPropertyChangedSignal(prop):Connect(syncText)
	end
	-- Pressing pushes the face down onto its darker side.
	local function press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then DEPTH - 1 else 0)
	end
	b.MouseButton1Down:Connect(function()
		press(true)
	end)
	b.MouseButton1Up:Connect(function()
		press(false)
	end)
	b.MouseLeave:Connect(function()
		press(false)
	end)

	local scale = Instance.new("UIScale")
	scale.Parent = b
	-- Motion from the vault's "Game Feel and Juice" (UI juice): hover 1.06,
	-- press 0.9, release with a Back bounce. Reduced motion: none of it.
	local hovered = false
	local function settle(target: number, time: number, style: Enum.EasingStyle)
		if Comfort.ReducedMotion() then
			scale.Scale = 1
			return
		end
		TweenService:Create(scale, TweenInfo.new(time, style, Enum.EasingDirection.Out), { Scale = target }):Play()
	end
	b.MouseEnter:Connect(function()
		hovered = true
		settle(1.06, 0.15, Enum.EasingStyle.Quad)
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		settle(1, 0.15, Enum.EasingStyle.Quad)
	end)
	b.SelectionGained:Connect(function()
		settle(1.06, 0.15, Enum.EasingStyle.Quad)
	end)
	b.SelectionLost:Connect(function()
		settle(1, 0.15, Enum.EasingStyle.Quad)
	end)
	b.MouseButton1Down:Connect(function()
		settle(0.9, 0.08, Enum.EasingStyle.Quad)
	end)
	b.Activated:Connect(function()
		if not Comfort.ReducedMotion() then
			scale.Scale = 0.9
		end
		settle(if hovered then 1.06 else 1, 0.3, Enum.EasingStyle.Back)
		if onClick then
			onClick()
		end
	end)
	return b
end

-- Put a big image icon on a Kit.Button. It pops out over the top edge
-- like a sticker, and the button's text shows as a name under it. An
-- empty image keeps the plain emoji button.
function Kit.SetIcon(b: TextButton, image: string, scale: number?): ImageLabel?
	if image == "" then
		return nil
	end
	local icon = b:FindFirstChild("Icon") :: ImageLabel?
	if not icon then
		local new = Instance.new("ImageLabel")
		new.Name = "Icon"
		new.BackgroundTransparency = 1
		new.AnchorPoint = Vector2.new(0.5, 0.5)
		new.ScaleType = Enum.ScaleType.Fit
		new.ZIndex = 3
		new.Parent = b
		icon = new
	end
	local s = scale or 0.86
	local i = icon :: ImageLabel
	i.Image = image
	i.Size = UDim2.fromScale(s, s)
	i.Position = UDim2.fromScale(0.5, 0.34)
	i.Rotation = -6
	local ratio = i:FindFirstChildOfClass("UIAspectRatioConstraint") or Instance.new("UIAspectRatioConstraint")
	ratio.Parent = i
	b:SetAttribute("HasIcon", true)
	return i
end

-- A plain image (or the emoji fallback when there is no image yet).
function Kit.Icon(parent: Instance, image: string, fallback: string, size: number): GuiObject
	if image ~= "" then
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Image = image
		i.ScaleType = Enum.ScaleType.Fit
		i.Size = UDim2.fromOffset(size, size)
		i.Parent = parent
		return i
	end
	local l = Kit.Label(parent, fallback, math.floor(size * 0.7))
	l.Size = UDim2.fromOffset(size, size)
	return l
end

function Kit.List(parent: Instance, padding: number, horizontal: boolean?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	l.Parent = parent
	return l
end

function Kit.Scroller(parent: Instance): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.ScrollBarImageColor3 = Color3.fromRGB(150, 180, 230)
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.Parent = parent
	return s
end

function Kit.Clear(container: Instance)
	for _, child in container:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

-- Pop a frame in with a bounce.
function Kit.Pop(inst: GuiObject)
	local scale = inst:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = inst
	if Comfort.ReducedMotion() then
		scale.Scale = 1
		return
	end
	scale.Scale = 0.82
	TweenService:Create(scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- A progress bar. Returns the outer frame and a setter (0..1).
function Kit.Bar(parent: Instance, color: Color3, height: number): (Frame, (number) -> ())
	local back = Kit.Frame(parent, UI.BarBack, height // 2)
	back.Size = UDim2.new(1, 0, 0, height)
	back.ClipsDescendants = true
	local fill = Kit.Frame(back, color, height // 2)
	fill.Size = UDim2.fromScale(0, 1)
	return back, function(p: number)
		fill.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
	end
end

return Kit
