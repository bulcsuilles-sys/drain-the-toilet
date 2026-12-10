--!strict
-- The one-time shop offer popup (the Starter Pack). The server decides
-- when it may show (after you clear a stage, capped, see Shop.Offer); this
-- waits until no menu is open (up to 20 s), then shows a card you can buy
-- from or dismiss. Vault: "Pricing and Store Design" (one pop-up gate,
-- shown after a win), "ScreenGui Fundamentals" (modal backdrops must
-- block clicks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Kit = require(script.Parent.Kit)
local Juice = require(script.Parent.Juice)
local Comfort = require(script.Parent.Parent.Controllers.Comfort)

local Offers = {}

local K = Kit.Colors
local gui: ScreenGui
local Profile: any
local Menus: any
local showing: Frame? = nil

local function close()
	local f = showing
	showing = nil
	if f then
		f:Destroy()
	end
end

local function show(key: string)
	local item = Shop.Get(key)
	local p = Profile.Get()
	if not item or showing or (p and p.Unlocks and p.Unlocks[key]) then
		return
	end

	-- Backdrop: a button, so clicks don't fall through to the world.
	local backdrop = Instance.new("TextButton")
	backdrop.Name = "OfferBackdrop"
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Size = UDim2.fromScale(4, 4)
	backdrop.Position = UDim2.fromScale(0.5, 0.5)
	backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	backdrop.ZIndex = 40
	backdrop.Parent = gui
	showing = backdrop

	local panel = Kit.Frame(gui, K.Panel, 22)
	panel.Name = "OfferCard"
	panel.Size = UDim2.fromOffset(620, 350)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.ZIndex = 41
	panel.BackgroundColor3 = Color3.new(1, 1, 1)
	panel.Parent = backdrop -- destroyed with it
	Kit.Stroke(panel, 4, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 25
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 190)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(160, 70, 220)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 110)),
	})
	g.Parent = panel
	local motion = not Comfort.ReducedMotion()

	-- Left: the pack art on a slowly turning glow.
	local glow = Instance.new("Frame")
	glow.BackgroundColor3 = Color3.fromRGB(255, 230, 140)
	glow.Size = UDim2.fromOffset(250, 250)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromOffset(150, 170)
	glow.Parent = panel
	Kit.Corner(glow, 125)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.5, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = glow
	local image = Icons.UI.StarterPack or ""
	local art = Kit.Icon(panel, image, "\u{1F381}", 250)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromOffset(150, 172)
	if motion then
		TweenService:Create(art, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(150, 160), Rotation = 3 }):Play()
		TweenService:Create(gg, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	end

	-- "ONCE ONLY" tag in the corner.
	local tag = Kit.Frame(panel, K.Gold, 10)
	tag.Size = UDim2.fromOffset(130, 32)
	tag.Position = UDim2.fromOffset(12, 12)
	tag.Rotation = -8
	Kit.Stroke(tag, 2, K.Stroke, true)
	local tl = Kit.Label(tag, "ONCE ONLY!", 18, K.Stroke)
	tl.Size = UDim2.fromScale(1, 1)

	-- Right: title, what's inside, buy.
	local title = Kit.Label(panel, "STARTER PACK", 40, K.Gold)
	title.Size = UDim2.fromOffset(320, 46)
	title.Position = UDim2.fromOffset(285, 16)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	local sub = Kit.Label(panel, "Nice drain! A one-time head start:", 16, K.Text, Enum.Font.GothamBold)
	sub.Size = UDim2.fromOffset(320, 22)
	sub.Position = UDim2.fromOffset(285, 62)
	sub.TextXAlignment = Enum.TextXAlignment.Left

	local pack = Shop.StarterPack
	local scale = Economy.StageScale(math.max((p and p.Stats and p.Stats.MaxStage) or 1, 1))
	local lines = {
		{ "\u{1F4B0}", `+{Economy.Short(pack.Coins * scale)} coins`, K.Gold },
		{ "\u{26A1}", `2x Coins for {pack.BoostSeconds // 60} min`, Color3.fromRGB(255, 220, 80) },
		{ "\u{1F4A5}", "1 Super Plunge", Color3.fromRGB(255, 130, 90) },
		{ "\u{2728}", "Sparkle Trail (forever)", Color3.fromRGB(150, 220, 255) },
	}
	for i, line in lines do
		local pill = Kit.Frame(panel, K.CardDark, 12)
		pill.BackgroundTransparency = 0.25
		pill.Size = UDim2.fromOffset(310, 36)
		pill.Position = UDim2.fromOffset(285, 92 + (i - 1) * 42)
		Kit.Stroke(pill, 2, line[3])
		local ic = Kit.Label(pill, line[1], 22, nil, Enum.Font.GothamBold)
		ic.Size = UDim2.fromOffset(40, 36)
		local tx = Kit.Label(pill, line[2], 19, K.Text)
		tx.Size = UDim2.new(1, -48, 1, 0)
		tx.Position = UDim2.fromOffset(44, 0)
		tx.TextXAlignment = Enum.TextXAlignment.Left
		if motion then
			pill.Position += UDim2.fromOffset(40, 0)
			pill.BackgroundTransparency = 1
			task.delay(0.15 + i * 0.09, function()
				TweenService:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(285, 92 + (i - 1) * 42), BackgroundTransparency = 0.25 }):Play()
			end)
		end
	end

	local price = `\u{E002} {item.Price}`
	local buy = Kit.Button(panel, `GET IT  {price}`, K.Robux, UDim2.fromOffset(260, 56), function()
		close()
		Profile.Action("Buy", key)
	end)
	buy.TextSize = 26
	buy.Position = UDim2.fromOffset(300, 262)
	if motion then
		local s = Instance.new("UIScale")
		s.Parent = buy
		TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
	end
	local later = Instance.new("TextButton")
	later.BackgroundTransparency = 1
	later.Text = "Maybe later"
	later.Font = Enum.Font.GothamBold
	later.TextSize = 15
	later.TextColor3 = K.Sub
	later.Size = UDim2.fromOffset(260, 24)
	later.Position = UDim2.fromOffset(300, 320)
	later.Parent = panel
	later.Activated:Connect(close)
	-- Everything above the backdrop.
	for _, d in panel:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 42
		end
	end
	glow.ZIndex = 41
	art.ZIndex = 43

	Kit.Pop(panel)
	Juice.Confetti(40)
end

function Offers.Start(hud: ScreenGui, profile: any, menus: any)
	gui = hud
	Profile = profile
	Menus = menus
	Remotes.Get("Offer").OnClientEvent:Connect(function(key: string)
		if typeof(key) ~= "string" then
			return
		end
		-- Wait out any open menu (up to 20 s) so it never lands on top of one.
		for _ = 1, 40 do
			if not Menus.IsOpen() then
				break
			end
			task.wait(0.5)
		end
		if not Menus.IsOpen() then
			show(key)
		end
	end)
end

return Offers
