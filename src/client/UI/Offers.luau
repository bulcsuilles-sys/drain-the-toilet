--!strict
-- The one-time shop offer popup (the Starter Pack). The server decides
-- when it may show (after you clear a stage, capped, see Shop.Offer); this
-- waits until no menu is open (up to 20 s), then shows a card you can buy
-- from or dismiss. Vault: "Pricing and Store Design" (one pop-up gate,
-- shown after a win), "ScreenGui Fundamentals" (modal backdrops must
-- block clicks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Kit = require(script.Parent.Kit)
local Juice = require(script.Parent.Juice)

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
	panel.Size = UDim2.fromOffset(460, 330)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.ZIndex = 41
	panel.Parent = backdrop -- destroyed with it
	Kit.Stroke(panel, 4, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(K.Pink:Lerp(K.Panel, 0.35), K.Panel)
	g.Parent = panel

	local function lift(inst: GuiObject)
		inst.ZIndex = 42
		for _, d in inst:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 43
			end
		end
	end

	local title = Kit.Label(panel, "\u{1F381} STARTER PACK", 36, K.Gold)
	title.Size = UDim2.new(1, -20, 0, 44)
	title.Position = UDim2.fromOffset(10, 14)
	lift(title)
	local sub = Kit.Label(panel, "Nice drain! Here's a one-time head start:", 17, K.Sub, Enum.Font.GothamBold)
	sub.Size = UDim2.new(1, -20, 0, 22)
	sub.Position = UDim2.fromOffset(10, 60)
	lift(sub)

	local pack = Shop.StarterPack
	local scale = Economy.StageScale(math.max((p and p.Stats and p.Stats.MaxStage) or 1, 1))
	local lines = {
		`\u{1F4B0}  +{Economy.Short(pack.Coins * scale)} coins`,
		`\u{26A1}  2x Coins for {pack.BoostSeconds // 60} minutes`,
		"\u{1F4A5}  1 Super Plunge",
		"\u{2728}  Sparkle Trail (yours forever)",
	}
	for i, text in lines do
		local l = Kit.Label(panel, text, 20)
		l.Size = UDim2.new(1, -60, 0, 28)
		l.Position = UDim2.fromOffset(40, 92 + (i - 1) * 32)
		l.TextXAlignment = Enum.TextXAlignment.Left
		lift(l)
	end

	local price = `\u{E002} {item.Price}`
	local buy = Kit.Button(panel, `GET IT  {price}`, K.Robux, UDim2.fromOffset(250, 56), function()
		close()
		Profile.Action("Buy", key)
	end)
	buy.TextSize = 24
	buy.AnchorPoint = Vector2.new(0.5, 1)
	buy.Position = UDim2.new(0.5, 0, 1, -48)
	lift(buy)
	local later = Instance.new("TextButton")
	later.BackgroundTransparency = 1
	later.Text = "Maybe later"
	later.Font = Enum.Font.GothamBold
	later.TextSize = 16
	later.TextColor3 = K.Sub
	later.Size = UDim2.fromOffset(200, 30)
	later.AnchorPoint = Vector2.new(0.5, 1)
	later.Position = UDim2.new(0.5, 0, 1, -12)
	later.Parent = panel
	later.Activated:Connect(close)
	lift(later)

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
