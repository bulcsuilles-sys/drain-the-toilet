--!strict
-- Bottom-right: Dive, Auto Plunge, Super Plunge and Emergency Drain
-- buttons, with active boost timers above them.
-- Left: the bag (finds carried / bag size).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Kit = require(script.Parent.Kit)

local BoostBar = {}

local player = Players.LocalPlayer
local K = Kit.Colors
local Profile: any
local Menus: any

local timers: Frame
local bagLabel: TextLabel
local autoButton: TextButton
local chargeButtons: { [string]: TextButton } = {}
local timerLabels: { [string]: TextLabel } = {}

local function badge(button: TextButton): TextLabel
	local b = Kit.Label(button, "", 15, K.Text)
	b.Name = "Badge"
	b.Size = UDim2.fromOffset(30, 26)
	b.AnchorPoint = Vector2.new(1, 0)
	b.Position = UDim2.new(1, 6, 0, -8)
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = K.Red
	Kit.Corner(b, 13)
	b.ZIndex = 4
	return b
end

local function refresh()
	local p = Profile.Get()
	if not p then
		return
	end
	-- Auto Plunge toggle
	if p.Passes.AutoPlunge then
		autoButton.Text = if p.AutoPlunge then "\u{1F916}\nAUTO ON" else "\u{1F916}\nAUTO OFF"
		autoButton.BackgroundColor3 = if p.AutoPlunge then K.Good else K.Grey
	else
		autoButton.Text = "\u{1F916}\nAUTO \u{1F512}"
		autoButton.BackgroundColor3 = K.Grey
	end
	for key, button in chargeButtons do
		local count = p.Charges[key] or 0
		local b = button:FindFirstChild("Badge") :: TextLabel
		b.Text = if count > 0 then tostring(count) else "+"
		b.BackgroundColor3 = if count > 0 then K.Red else K.Robux
	end
	local bagSize = Economy.BaseBagSize + 10 * (p.Upgrades.Bag or 0)
	if p.Passes.UnlimitedBag then
		bagLabel.Text = `\u{1F392} Bag: {p.BagCount} (\u{221E})`
	else
		bagLabel.Text = `\u{1F392} Bag: {p.BagCount}/{bagSize}`
		bagLabel.TextColor3 = if p.BagCount >= bagSize then K.Red else K.Text
	end
end

local function updateTimers()
	for _, item in Shop.Items do
		if not item.Duration then
			continue
		end
		local left = Profile.BoostLeft(item.Key)
		local label = timerLabels[item.Key]
		if left > 0 then
			if not label then
				label = Kit.Label(timers, "", 17, item.Color)
				label.Size = UDim2.fromOffset(260, 24)
				label.TextXAlignment = Enum.TextXAlignment.Right
				timerLabels[item.Key] = label
			end
			local l = label :: TextLabel
			l.Text = `{item.Icon} {item.Name}  {math.floor(left / 60)}:{string.format("%02d", math.floor(left % 60))}`
		elseif label then
			label:Destroy()
			timerLabels[item.Key] = nil
		end
	end
end

function BoostBar.Start(gui: ScreenGui, profile: any, menus: any)
	Profile = profile
	Menus = menus

	local bar = Instance.new("Frame")
	bar.Name = "BoostBar"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.fromOffset(4 * 86 + 3 * 8, 80)
	bar.AnchorPoint = Vector2.new(1, 1)
	bar.Position = UDim2.new(1, -16, 1, -16)
	bar.Parent = gui
	local layout = Kit.List(bar, 8, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right

	local dive = Kit.Button(bar, "\u{1F30A}\nDIVE", K.Blue, UDim2.fromOffset(86, 80), function()
		Profile.Action("Dive")
	end)
	dive.LayoutOrder = 1
	dive.TextSize = 17

	autoButton = Kit.Button(bar, "", K.Grey, UDim2.fromOffset(86, 80), function()
		local p = Profile.Get()
		if p and p.Passes.AutoPlunge then
			Profile.Action("ToggleAuto")
		else
			Menus.Open("Shop", "Gamepasses")
		end
	end)
	autoButton.LayoutOrder = 2
	autoButton.TextSize = 15

	for i, def in { { Key = "SuperPlunge", Text = "\u{1F4A5}\nSUPER" }, { Key = "EmergencyDrain", Text = "\u{1F6A8}\nDRAIN" } } do
		local b = Kit.Button(bar, def.Text, K.Gold, UDim2.fromOffset(86, 80), function()
			local p = Profile.Get()
			if p and (p.Charges[def.Key] or 0) > 0 then
				Profile.Action("UseCharge", def.Key)
			else
				Menus.Open("Shop", "Boosts")
			end
		end)
		b.LayoutOrder = 2 + i
		b.TextSize = 17
		badge(b)
		chargeButtons[def.Key] = b
	end

	timers = Instance.new("Frame")
	timers.BackgroundTransparency = 1
	timers.Size = UDim2.fromOffset(260, 100)
	timers.AnchorPoint = Vector2.new(1, 1)
	timers.Position = UDim2.new(1, -16, 1, -104)
	timers.Parent = gui
	local tl = Kit.List(timers, 2)
	tl.VerticalAlignment = Enum.VerticalAlignment.Bottom
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Right

	-- Bag, under the treasure counter on the left.
	local bagPanel = Kit.Frame(gui, K.Panel, 18)
	bagPanel.Size = UDim2.fromOffset(210, 44)
	bagPanel.AnchorPoint = Vector2.new(0, 0.5)
	bagPanel.Position = UDim2.new(0, 16, 0.5, 140)
	bagPanel.BackgroundTransparency = 0.12
	Kit.Stroke(bagPanel, 3, K.Stroke, true)
	bagLabel = Kit.Label(bagPanel, "\u{1F392} Bag: 0/30", 19)
	bagLabel.Size = UDim2.new(1, -24, 1, 0)
	bagLabel.Position = UDim2.fromOffset(14, 0)
	bagLabel.TextXAlignment = Enum.TextXAlignment.Left
	local hint = Kit.Label(bagPanel, "Sell finds at a Scrap Bin", 12, K.Sub, Enum.Font.GothamBold)
	hint.Size = UDim2.new(1, 0, 0, 16)
	hint.Position = UDim2.new(0, 0, 1, 2)

	Profile.Changed:Connect(refresh)
	refresh()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.5 then
			acc = 0
			updateTimers()
		end
	end)
	local _ = player
end

return BoostBar
