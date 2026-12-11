--!strict
-- Bottom-right: Dive, Auto Plunge, Super Plunge and Emergency Drain
-- buttons, with active boost timers above them.
-- Left: the bag (litres of water carried / bag size, plus finds).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Kit = require(script.Parent.Kit)
local HUD = require(script.Parent.HUD)

local BoostBar = {}

local player = Players.LocalPlayer
local K = Kit.Colors
local Profile: any
local Menus: any

local timers: Frame
local bagLabel: TextLabel
local hasBagIcon = false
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

-- The bag: litres of water (filled by plunging) out of what it holds.
local bagFill: Frame
local bagScale: UIScale
local function updateBag()
	local p = Profile.Get()
	if not p or not bagLabel then
		return
	end
	local cap = (player:GetAttribute("BagCap") :: number?) or Economy.BagCapacity(p.Upgrades.Bag or 0, p.Passes.VIP == true, p.Passes.UnlimitedBag == true)
	local water = (player:GetAttribute("BagWater") :: number?) or 0
	local full = water >= cap
	bagLabel.Text = (if hasBagIcon then "" else "\u{1F392} ") .. `{Economy.Short(water)} / {Economy.Short(cap)} L` .. (if (p.BagCount or 0) > 0 then `  +{p.BagCount}\u{1F48E}` else "")
	bagLabel.TextColor3 = if full then Color3.fromRGB(255, 220, 220) else K.Text
	bagFill.Size = UDim2.fromScale(math.clamp(water / math.max(cap, 1), 0, 1), 1)
	bagFill.BackgroundColor3 = if full then K.Red else Color3.fromRGB(60, 170, 255)
end

-- "Next goal": always show the nearest new thing to buy (a plunger,
-- gear or an upgrade) and how close you are, so there is always something
-- to aim for.
local goalLabel: TextLabel
local goalFill: Frame
local function nextGoal(p: any): (string?, number)
	local best: string?, bestCost = nil, math.huge
	local nextPlunger, nextOrder = nil, math.huge
	for id, def in Config.Plungers do
		if def.Cost > 0 and not p.Plungers[id] and def.Order < nextOrder then
			nextPlunger, nextOrder = id, def.Order
		end
	end
	if nextPlunger then
		local def = Config.Plungers[nextPlunger]
		best, bestCost = def.DisplayName, def.Cost
	end
	for _, def in Economy.Gear do
		if not p.Gear[def.Id] and def.Cost < bestCost then
			best, bestCost = `{def.Icon} {def.Name}`, def.Cost
		end
	end
	-- An upgrade is the goal only when nothing new is close.
	if bestCost > (p.Coins or 0) * 4 then
		for _, def in Economy.Upgrades do
			local cost = Economy.UpgradeCost(def.Id, p.Upgrades[def.Id] or 0)
			if cost and cost < bestCost then
				best, bestCost = `{def.Icon} {def.Name}`, cost
			end
		end
	end
	return best, bestCost
end

local function updateGoal()
	local p = Profile.Get()
	if not p or not goalLabel then
		return
	end
	local name, cost = nextGoal(p)
	if not name then
		goalLabel.Text = "\u{1F3AF} Everything bought!"
		goalFill.Size = UDim2.fromScale(1, 1)
		return
	end
	local coins = p.Coins or 0
	local ready = coins >= cost
	goalLabel.Text = if ready then `\u{1F3AF} {name}: buy it now!` else `\u{1F3AF} {name}  {Economy.Short(coins)}/{Economy.Short(cost)}`
	goalFill.Size = UDim2.fromScale(math.clamp(coins / math.max(cost, 1), 0, 1), 1)
	goalFill.BackgroundColor3 = if ready then K.Good else K.Gold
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
	updateBag()
	updateGoal()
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
	bar:SetAttribute("GameOnly", true) -- hidden in the hub (HubController)
	bar.Parent = gui
	local layout = Kit.List(bar, 8, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right

	local dive = Kit.Button(bar, "\u{1F30A}\nDIVE", K.Blue, UDim2.fromOffset(86, 80), function()
		Profile.Action("Dive")
	end)
	dive.LayoutOrder = 1
	dive.TextSize = 17
	Kit.SetIcon(dive, Icons.Get("Dive"))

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
	Kit.SetIcon(autoButton, Icons.Get("Auto"))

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
		Kit.SetIcon(b, Icons.Get(if def.Key == "SuperPlunge" then "Super" else "Drain"))
		badge(b)
		chargeButtons[def.Key] = b
	end

	timers = Instance.new("Frame")
	timers.BackgroundTransparency = 1
	timers.Size = UDim2.fromOffset(260, 100)
	timers.AnchorPoint = Vector2.new(1, 1)
	timers.Position = UDim2.new(1, -16, 1, -104)
	timers:SetAttribute("GameOnly", true)
	timers.Parent = gui
	local tl = Kit.List(timers, 2)
	tl.VerticalAlignment = Enum.VerticalAlignment.Bottom
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Right

	-- Bag, under the treasure counter on the left.
	local bagPanel = Kit.Frame(gui, Color3.fromRGB(205, 50, 75), 18)
	bagPanel.Size = UDim2.fromOffset(210, 44)
	bagPanel.AnchorPoint = Vector2.new(0, 0.5)
	bagPanel.Position = UDim2.new(0, 16, 0.5, 140)
	bagPanel.BackgroundTransparency = 0
	bagPanel:SetAttribute("GameOnly", true)
	Kit.Stroke(bagPanel, 3, K.Stroke, true)
	bagPanel.ClipsDescendants = false
	bagScale = Instance.new("UIScale")
	bagScale.Parent = bagPanel
	-- A water bar fills the panel as the bag fills up.
	local clip = Kit.Frame(bagPanel, Color3.new(0, 0, 0), 15)
	clip.BackgroundTransparency = 1
	clip.Size = UDim2.new(1, -6, 1, -6)
	clip.Position = UDim2.fromOffset(3, 3)
	clip.ClipsDescendants = true
	bagFill = Kit.Frame(clip, Color3.fromRGB(60, 170, 255), 15)
	bagFill.Size = UDim2.fromScale(0, 1)
	bagFill.BackgroundTransparency = 0.25
	local fillGrad = Instance.new("UIGradient")
	fillGrad.Rotation = 90
	fillGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190))
	fillGrad.Parent = bagFill
	bagLabel = Kit.Label(bagPanel, "\u{1F392} 0 / 150 L", 19)
	bagLabel.Size = UDim2.new(1, -24, 1, 0)
	bagLabel.Position = UDim2.fromOffset(14, 0)
	bagLabel.TextXAlignment = Enum.TextXAlignment.Left
	bagLabel.ZIndex = 2
	if HUD.BigIcon(bagPanel, Icons.Get("Bag"), 58, UDim2.new(0, -12, 0.5, -3)) then
		hasBagIcon = true
		bagLabel.Position = UDim2.fromOffset(50, 0)
		bagLabel.Size = UDim2.new(1, -56, 1, 0)
	end
	local hint = Kit.Label(bagPanel, "Sell water at a \u{1F4B0} Sell Station", 12, K.Sub, Enum.Font.GothamBold)
	hint.Size = UDim2.new(1, 0, 0, 16)
	hint.Position = UDim2.new(0, 0, 1, 2)

	-- Next goal, under the bag. Tap it to open the shop.
	local goal = Kit.Frame(gui, K.Panel, 14)
	goal.Size = UDim2.fromOffset(210, 30)
	goal.AnchorPoint = Vector2.new(0, 0.5)
	goal.Position = UDim2.new(0, 16, 0.5, 196)
	goal:SetAttribute("GameOnly", true)
	goal.BackgroundTransparency = 0.12
	Kit.Stroke(goal, 2.5, K.Stroke, true)
	local goalClip = Kit.Frame(goal, Color3.new(0, 0, 0), 11)
	goalClip.BackgroundTransparency = 1
	goalClip.Size = UDim2.new(1, -6, 1, -6)
	goalClip.Position = UDim2.fromOffset(3, 3)
	goalClip.ClipsDescendants = true
	goalFill = Kit.Frame(goalClip, K.Gold, 11)
	goalFill.Size = UDim2.fromScale(0, 1)
	goalFill.BackgroundTransparency = 0.45
	goalLabel = Kit.Label(goal, "", 14)
	goalLabel.Size = UDim2.new(1, -16, 1, 0)
	goalLabel.Position = UDim2.fromOffset(10, 0)
	goalLabel.TextXAlignment = Enum.TextXAlignment.Left
	goalLabel.TextScaled = true
	goalLabel.ZIndex = 2
	local goalButton = Instance.new("TextButton")
	goalButton.BackgroundTransparency = 1
	goalButton.Text = ""
	goalButton.Size = UDim2.fromScale(1, 1)
	goalButton.ZIndex = 3
	goalButton.Parent = goal
	goalButton.Activated:Connect(function()
		Menus.Open("Shop")
	end)
	player:GetAttributeChangedSignal("BagWater"):Connect(updateBag)
	player:GetAttributeChangedSignal("BagCap"):Connect(updateBag)
	HUD.BumpBag = function()
		bagScale.Scale = 1.08
		TweenService:Create(bagScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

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
end

return BoostBar
