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

-- A chunky button. Returns the button; set .Text later as needed.
function Kit.Button(parent: Instance, text: string, color: Color3, size: UDim2, onClick: (() -> ())?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.BackgroundColor3 = color
	b.Font = Style.Font
	b.Text = text
	b.TextSize = 20
	b.TextColor3 = UI.Text
	b.AutoButtonColor = true
	b.TextWrapped = true
	b.Parent = parent
	Kit.Corner(b, 12)
	Kit.Stroke(b, 2.5, UI.PanelStroke, true)
	Kit.Stroke(b, 1.6, UI.TextStroke)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 210))
	g.Parent = b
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
