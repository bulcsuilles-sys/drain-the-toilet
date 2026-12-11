--!strict
-- The menu buttons on the left and the windows they open:
--   SHOP      Robux shop: Gamepasses, Boosts, Coins, Plungers, Cosmetics, Lobby
--   UPGRADES  coin shop: plungers, upgrades, gear
--   QUESTS    quests, daily reward, achievements, titles
--   LOBBY     who's here, invite friends, go home / join friends
-- Everything is redrawn from the profile whenever it changes.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Kit = require(script.Parent.Kit)
local Comfort = require(script.Parent.Parent.Controllers.Comfort)

local Menus = {}

local player = Players.LocalPlayer
local K = Kit.Colors
local Profile: any

local window: Frame
local titleLabel: TextLabel
local titleIcon: ImageLabel
local tabRow: Frame
local content: ScrollingFrame
local openKind: string? = nil
local openTab: string? = nil
local lobbyInfo: { [string]: any } = { Mode = "Studio", Players = {} }
local livePrices: { [string]: number } = {}
local drawToken = 0
local friendsCache: { any } = {}
local friendsAt = -100
local shopBadge: Frame? = nil
local freeButton: TextButton? = nil

local TABS = {
	Shop = Shop.Categories,
	Upgrades = { "Plungers", "Upgrades", "Gear" },
	Quests = { "Quests", "Daily", "Achievements", "Titles" },
	Lobby = { "Lobby" },
	Settings = { "Settings" },
	Booth = { "Booth" },
	Support = { "Support" },
}
local TITLES = {
	Shop = "\u{1F6D2} SHOP",
	Upgrades = "\u{1F527} UPGRADES",
	Quests = "\u{1F4DC} QUESTS",
	Lobby = "\u{1F465} LOBBY",
	Settings = "\u{2699} SETTINGS",
	Booth = "\u{1FAA0} PLUNGER BOOTH",
	Support = "\u{1F381} FREE REWARDS",
}
local TAB_NAMES: { [string]: string } = {
	Featured = "\u{2B50} Featured",
	Booth = "\u{1FAA0} Starting plunger",
	Settings = "\u{2699} Comfort",
	Gamepasses = "\u{1F451} Passes",
	Boosts = "\u{26A1} Boosts",
	Coins = "\u{1F4B0} Coins",
	Plungers = "\u{1F6BD} Plungers",
	Cosmetics = "\u{2728} Cosmetics",
	Lobby = "\u{1F6BD} Lobby",
	Upgrades = "\u{1F4AA} Upgrades",
	Gear = "\u{1F392} Gear",
	Quests = "\u{1F4DC} Quests",
	Daily = "\u{1F381} Daily",
	Achievements = "\u{1F3C6} Achievements",
	Titles = "\u{1F3F7} Titles",
	Support = "\u{1F381} Free Plunger",
}

local function short(n: number): string
	return Economy.Short(n)
end

local function maxStage(p: any): number
	local state = Remotes.GetStateFolder()
	return math.max(p.Stats.MaxStage or 1, (state:GetAttribute("Stage") :: number?) or 1)
end

local function owns(p: any, key: string): boolean
	if p.Unlocks[key] or p.Passes[key] then
		return true
	end
	for _, b in Shop.Bonus do
		if b.Key == key and p.Passes[b.Source] then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Cards
---------------------------------------------------------------------------

local function card(color: Color3, order: number, parent: Instance?): Frame
	-- Bold and saturated: the card's own colour, bright at the top and
	-- deeper at the bottom, with a chunky dark outline.
	local f = Kit.Frame(parent or content, Color3.new(1, 1, 1), 14)
	f.LayoutOrder = order
	Kit.Stroke(f, 4, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Kit.Lighten(color, 0.08), Kit.Darken(color, 0.42))
	g.Parent = f
	return f
end

local function grid(cellX: number, cellY: number)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(cellX, cellY)
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = content
end

local function list()
	local l = Kit.List(content, 8)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

-- Icon, name and description at the top of a card.
local function cardHeader(f: Frame, icon: string, name: string, description: string)
	local iconLabel = Kit.Label(f, icon, 40, nil, Enum.Font.GothamBold)
	iconLabel.Size = UDim2.new(1, 0, 0, 48)
	iconLabel.Position = UDim2.fromOffset(0, 6)
	local nameLabel = Kit.Label(f, name, 19)
	nameLabel.Size = UDim2.new(1, -12, 0, 24)
	nameLabel.Position = UDim2.fromOffset(6, 54)
	nameLabel.TextScaled = true
	local desc = Kit.Label(f, description, 13, K.Text, Enum.Font.GothamBold)
	desc.Size = UDim2.new(1, -16, 0, 58)
	desc.Position = UDim2.fromOffset(8, 80)
	desc.TextYAlignment = Enum.TextYAlignment.Top
end

local function cardButton(f: Frame, text: string, color: Color3, onClick: (() -> ())?): TextButton
	local b = Kit.Button(f, text, color, UDim2.new(1, -20, 0, 40), onClick)
	b.Position = UDim2.new(0, 10, 1, -50)
	if not onClick then
		b.AutoButtonColor = false
	end
	return b
end

---------------------------------------------------------------------------
-- Robux shop
---------------------------------------------------------------------------

local function priceText(item: Shop.ItemDef): string
	return `\u{E002} {livePrices[item.Key] or item.Price}`
end

local IS_STUDIO = game:GetService("RunService"):IsStudio()

local function inHub(): boolean
	return player:GetAttribute("InHub") == true or Remotes.GetStateFolder():GetAttribute("Mode") == "Hub"
end

-- A coloured ribbon across a card's top corner ("BEST VALUE", "+57% BONUS").
local function ribbon(f: Frame, text: string, color: Color3)
	local r = Kit.Frame(f, color, 8)
	r.Size = UDim2.fromOffset(118, 24)
	r.AnchorPoint = Vector2.new(1, 0)
	r.Position = UDim2.new(1, 6, 0, -8)
	r.Rotation = 8
	r.ZIndex = 3
	Kit.Stroke(r, 2, K.Stroke, true)
	local l = Kit.Label(r, text, 14)
	l.Size = UDim2.fromScale(1, 1)
	l.ZIndex = 4
end

-- Top-left pill: is this kept forever or only for the game you're in?
local function lifetimePill(f: Frame, item: Shop.ItemDef)
	local permanent = Shop.Permanent(item.Key)
	local text = if not permanent then "1 GAME" else "FOREVER"
	local r = Kit.Frame(f, if permanent then Color3.fromRGB(40, 190, 100) else Color3.fromRGB(255, 120, 30), 8)
	r.Size = UDim2.fromOffset(76, 22)
	r.Position = UDim2.fromOffset(6, 8)
	r.Rotation = -6
	r.ZIndex = 3
	Kit.Stroke(r, 2, K.Stroke, true)
	local l = Kit.Label(r, text, 14)
	l.Size = UDim2.fromScale(1, 1)
	l.ZIndex = 4
end

-- What the buy button says and does, in one place, so every card shows
-- the same states: BUY / OWNED / EQUIP / COMING SOON (vault: "Pricing and
-- Store Design", card states).
local function buyButton(f: Frame, item: Shop.ItemDef, p: any)
	local owned = owns(p, item.Key)
	if (item.Kind == "Pass" or item.Kind == "Unlock") and owned and not item.Slot then
		cardButton(f, "OWNED \u{2714}", K.Grey)
	elseif item.Kind == "Unlock" and owned and item.Slot then
		local slot = item.Slot :: string
		local equipped = p.Equipped[slot] == item.Key
		cardButton(f, if equipped then "UNEQUIP" else "EQUIP", if equipped then K.Grey else K.Blue, function()
			Profile.Action("Equip", slot, if equipped then "" else item.Key)
		end)
	elseif item.Id == 0 and not IS_STUDIO then
		cardButton(f, "COMING SOON", K.Grey)
	else
		cardButton(f, priceText(item), K.Robux, function()
			Profile.Action("Buy", item.Key)
		end)
	end
end

-- One shop card for an item.
local function shopCard(item: Shop.ItemDef, p: any, order: number, parent: Instance?): Frame
	local f = card(item.Color, order, parent)
	local description = item.Description
	local scale = Economy.StageScale(maxStage(p))
	if Shop.CoinPacks[item.Key] then
		description = `+{short(Shop.CoinPacks[item.Key])} coins. {item.Description}`
		-- Value labels come from the real numbers, never typed by hand.
		local bonus = Shop.CoinBonus(item.Key, livePrices)
		if item.Key == Shop.BestValue(livePrices) and bonus > 0 then
			ribbon(f, `BEST VALUE +{bonus}%`, K.Pink)
		elseif bonus > 0 then
			ribbon(f, `+{bonus}% BONUS`, K.Gold)
		end
	elseif item.Key == "StarterPack" then
		local pack = Shop.StarterPack
		description = `+{short(pack.Coins * scale)} coins now and +{short(pack.StartCoins)} at the start of every game, 2x Coins for {pack.BoostSeconds // 60} min, 1 Super Plunge and the Sparkle Trail.`
		ribbon(f, "ONCE ONLY", K.Pink)
	end
	local art = (Icons.Shop :: any)[item.Key] or ""
	if art ~= "" then
		if item.Key == "StarterPack" then
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			local g = f:FindFirstChildOfClass("UIGradient") :: UIGradient
			g.Color = ColorSequence.new(Color3.fromRGB(255, 110, 190), Color3.fromRGB(110, 50, 170))
		end
		local icon = Kit.Icon(f, art, "", 66)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, -4)
		icon.ZIndex = 2
	end
	cardHeader(f, if art ~= "" then "" else item.Icon, item.Name, description)
	lifetimePill(f, item)
	buyButton(f, item, p)
	-- Live state for boosts: a running timer or how many you have.
	local extra: string? = nil
	if item.Duration then
		local left = Profile.BoostLeft(item.Key)
		if left > 0 then
			extra = `ACTIVE \u{2022} {math.ceil(left / 60)} min left`
		end
	elseif item.Category == "Boosts" then
		local stock = p.Charges[item.Key] or 0
		if stock > 0 then
			extra = `You have {stock}`
		end
	end
	if extra then
		local tag = Kit.Label(f, extra, 14, K.Good)
		tag.Size = UDim2.new(1, -12, 0, 18)
		tag.Position = UDim2.new(0, 6, 1, -70)
	end
	return f
end

-- The promise at the bottom of every shop tab.
local function fairPlay(order: number)
	local note = Kit.Label(content, "FOREVER: kept in every game (lobby items show in your own 1-4 player lobby).  1 GAME: only for the game you're in.  \u{2696} Everything can be earned by playing; looks never change your power.", 14, K.Sub, Enum.Font.GothamMedium)
	note.LayoutOrder = order
	note.Size = UDim2.new(1, -20, 0, 50)
end

-- Featured: a short, curated first page instead of 40 cards (vault:
-- "Pricing and Store Design", common mistakes). The VIP hero, the Starter
-- Pack while you don't own it, the best-value coins and a popular boost.
local function drawFeatured(p: any)
	local layout = Kit.List(content, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- Hero banner: VIP.
	local vip = Shop.Get("VIP") :: Shop.ItemDef
	local hero = card(K.Gold, 1)
	hero.Size = UDim2.new(1, -20, 0, 170)
	local shine = Instance.new("UIGradient")
	shine.Rotation = 20
	shine.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, K.Gold:Lerp(K.Card, 0.2)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 60, 200)),
		ColorSequenceKeypoint.new(1, K.CardDark),
	})
	local old = hero:FindFirstChildOfClass("UIGradient")
	if old then
		old:Destroy()
	end
	shine.Parent = hero
	local crown = Kit.Icon(hero, Icons.Get("VIP"), "\u{1F451}", 130)
	crown.Position = UDim2.fromOffset(10, 20)
	crown.ZIndex = 4
	local title = Kit.Label(hero, "BECOME A VIP", 34, K.Gold)
	title.Size = UDim2.new(1, -330, 0, 40)
	title.Position = UDim2.fromOffset(140, 12)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local perks = Kit.Label(hero, "\u{2022} Gold name tag and chat colour\n\u{2022} VIP Velvet plunger skin and VIP trail\n\u{2022} +50% daily rewards\n\u{2022} Your own VIP lounge on the tank", 15, K.Text, Enum.Font.GothamBold)
	perks.Size = UDim2.new(1, -330, 0, 100)
	perks.Position = UDim2.fromOffset(140, 56)
	perks.TextXAlignment = Enum.TextXAlignment.Left
	perks.TextYAlignment = Enum.TextYAlignment.Top
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(180, 170)
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -6, 0, 0)
	holder.Parent = hero
	buyButton(holder :: any, vip, p)
	local btn = holder:FindFirstChildOfClass("TextButton")
	if btn then
		btn.Size = UDim2.new(1, -20, 0, 56)
		btn.Position = UDim2.new(0, 10, 0.5, -28)
		btn.TextSize = 24
	end

	-- A row of curated cards.
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.LayoutOrder = 2
	row.Size = UDim2.new(1, -20, 0, 210)
	row.Parent = content
	local rl = Kit.List(row, 10, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	local picks = {}
	local hub = inHub()
	if not owns(p, "StarterPack") and not hub then
		table.insert(picks, "StarterPack")
	end
	if not hub then
		table.insert(picks, Shop.BestValue(livePrices))
	end
	table.insert(picks, "PowerBoost")
	for _, extra in { "LuckyBoost", "SuperPlunge" } do
		if #picks < 3 and Shop.Get(extra) then
			table.insert(picks, extra)
		end
	end
	for i, key in picks do
		local item = Shop.Get(key)
		if item then
			local f = shopCard(item, p, i, row)
			f.Size = UDim2.fromOffset(210, 200)
		end
	end
	fairPlay(3)
end

local function drawShop(tab: string, p: any)
	if tab == "Featured" then
		drawFeatured(p)
		return
	end
	grid(210, 200)
	local order = 0
	for _, item in Shop.Items do
		if item.Category ~= tab then
			continue
		end
		order += 1
		shopCard(item, p, order)
	end
	-- Free skins that come with passes, in the Plungers tab.
	if tab == "Plungers" then
		for _, b in Shop.Bonus do
			if b.Slot ~= "Skin" then
				continue
			end
			order += 1
			local f = card(K.Gold, order)
			local source = Shop.Get(b.Source)
			cardHeader(f, "\u{1F381}", b.Name, `Comes with {if source then source.Name else b.Source}. Fits any plunger you own.`)
			if owns(p, b.Key) then
				local equipped = p.Equipped.Skin == b.Key
				cardButton(f, if equipped then "UNEQUIP" else "EQUIP", if equipped then K.Grey else K.Blue, function()
					Profile.Action("Equip", "Skin", if equipped then "" else b.Key)
				end)
			else
				cardButton(f, "GET PASS", K.Robux, function()
					Profile.Action("Buy", b.Source)
				end)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Settings (comfort)
---------------------------------------------------------------------------

local SETTING_ROWS = {
	{ Flag = "NoShake", Name = "Screen shake", Help = "Camera kicks and rumbles on big moments.", Inverted = true },
	{ Flag = "NoFlash", Name = "Screen flashes", Help = "White and gold flashes (never more than 3 a second).", Inverted = true },
	{ Flag = "ReducedMotion", Name = "Reduced motion", Help = "Fewer bouncing, spinning and flying things.", Inverted = false },
}

local function drawSettings(p: any)
	list()
	for i, row in SETTING_ROWS do
		local set = p.Flags and p.Flags[row.Flag] == true
		local on = if row.Inverted then not set else set
		local f = card(if on then K.Good else K.Grey, i)
		f.Size = UDim2.new(1, -20, 0, 74)
		local name = Kit.Label(f, row.Name, 22)
		name.Size = UDim2.new(1, -180, 0, 28)
		name.Position = UDim2.fromOffset(16, 8)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local help = Kit.Label(f, row.Help, 14, K.Sub, Enum.Font.GothamMedium)
		help.Size = UDim2.new(1, -180, 0, 24)
		help.Position = UDim2.fromOffset(16, 40)
		help.TextXAlignment = Enum.TextXAlignment.Left
		local b = Kit.Button(f, if on then "ON" else "OFF", if on then K.Good else K.Grey, UDim2.fromOffset(130, 46), function()
			local newOn = not on
			Profile.Action("Setting", row.Flag, if row.Inverted then not newOn else newOn)
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -16, 0.5, 0)
	end
end


---------------------------------------------------------------------------
-- Coin shop
---------------------------------------------------------------------------

local function bestOrder(p: any): number
	local best = 0
	for id in p.Plungers do
		local def = Config.Plungers[id]
		if def and def.Order and def.Order > best then
			best = def.Order
		end
	end
	return best
end

local function drawPlungers(p: any)
	grid(210, 200)
	local ids = {}
	for id in Config.Plungers do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		local da, db = Config.Plungers[a], Config.Plungers[b]
		return (da.Order or 99) * 1e9 + da.Power < (db.Order or 99) * 1e9 + db.Power
	end)
	local best = bestOrder(p)
	for i, id in ids do
		local def = Config.Plungers[id]
		local f = card(def.CupColor, i)
		local image = Icons.Plungers[id]
		if image and image ~= "" then
			local icon = Kit.Icon(f, image, "", 56)
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, 2)
			icon.Rotation = -8
		end
		cardHeader(f, if image and image ~= "" then "" else "\u{1F6BD}", def.DisplayName, `Power {def.Power}  \u{2022}  {string.format("%.1f", 1 / def.Cooldown)}/s  \u{2022}  {def.Description or ""}`)
		if id == Config.King.Plunger then
			-- Never the main plunger: it has its own hotbar slot.
			local king = Config.King
			local s = p.Stats or {}
			if p.Plungers[id] then
				cardButton(f, if p.Passes.VIP then "IN HOTBAR SLOT 3" else "IN HOTBAR SLOT 2", K.Grey)
			else
				cardButton(f, `\u{1F451} {math.min(s.KingPickups or 0, king.Pickups)}/{king.Pickups} claims  {math.min(s.Drains or 0, king.Finishes)}/{king.Finishes} wins`, K.Grey)
			end
		elseif p.Plungers[id] then
			local equipped = p.EquippedPlunger == id
			cardButton(f, if equipped then "EQUIPPED" else "EQUIP", if equipped then K.Grey else K.Blue, if equipped then nil else function()
				Profile.Action("EquipPlunger", id)
			end)
		elseif not def.Order or def.Cost <= 0 then
			cardButton(f, "\u{1F512} EARN IT", K.Grey)
		elseif best < def.Order - 1 then
			cardButton(f, `\u{1F512} {short(Economy.PlungerCost(id, Economy.StartOrder(p.Unlocks, Shop.StartPlungers)))}`, K.Grey)
		else
			local cost = Economy.PlungerCost(id, Economy.StartOrder(p.Unlocks, Shop.StartPlungers))
			cardButton(f, `\u{1F4B0} {short(cost)}`, if p.Coins >= cost then K.Gold else K.Grey, function()
				Profile.Action("BuyPlunger", id)
			end)
		end
	end
end

-- The hub's Plunger Booth: Robux plungers you start every game with.
local function drawBooth(p: any)
	grid(210, 200)
	local items = {}
	for _, item in Shop.Items do
		if item.Category == "Booth" then
			table.insert(items, item)
		end
	end
	table.sort(items, function(a, b)
		return a.Price < b.Price
	end)
	local start = Economy.StartOrder(p.Unlocks, Shop.StartPlungers)
	for i, item in items do
		local id = Shop.StartPlungers[item.Key]
		local def = Config.Plungers[id]
		local f = card(def.CupColor, i)
		local extra = if def.CritChance then `  \u{2022}  {math.floor(def.CritChance * 100)}% MEGA` else ""
		local boothArt = (Icons.Shop :: any)[item.Key] or ""
		local image = if boothArt ~= "" then boothArt else Icons.Plungers[id]
		if image and image ~= "" then
			local icon = Kit.Icon(f, image, "", if boothArt ~= "" then 62 else 56)
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, 2)
			icon.Rotation = if boothArt ~= "" then 0 else -8
		end
		cardHeader(f, if image and image ~= "" then "" else "\u{1F6BD}", def.DisplayName, `Power {def.Power}  \u{2022}  {string.format("%.1f", 1 / def.Cooldown)} plunges/s  \u{2022}  x{def.CoinMultiplier} coins{extra}. You start every game with it.`)
		if p.Unlocks[item.Key] then
			cardButton(f, "OWNED \u{2714}", K.Grey)
		elseif def.Order and def.Order <= start then
			cardButton(f, "INCLUDED", K.Grey)
		else
			buyButton(f, item, p)
		end
	end
end

local function drawUpgrades(p: any)
	list()
	for i, def in Economy.Upgrades do
		local f = card(K.Blue, i)
		f.Size = UDim2.new(1, -16, 0, 76)
		local level = p.Upgrades[def.Id] or 0
		local upArt = (Icons.Upgrades :: any)[def.Id] or ""
		if upArt ~= "" then
			local icon = Kit.Icon(f, upArt, "", 58)
			icon.Position = UDim2.fromOffset(4, 9)
		else
			local icon = Kit.Label(f, def.Icon, 34, nil, Enum.Font.GothamBold)
			icon.Size = UDim2.fromOffset(60, 76)
		end
		local name = Kit.Label(f, `{def.Name}   Lv {level}/{def.MaxLevel}`, 20)
		name.Size = UDim2.new(1, -260, 0, 26)
		name.Position = UDim2.fromOffset(64, 10)
		name.TextXAlignment = Enum.TextXAlignment.Left
		-- Show what it does right now with your plunger, and after the next level.
		local text = def.Description
		local pdef = Config.Plungers[p.EquippedPlunger] or Config.Plungers[Config.DefaultPlunger]
		local maxed = level >= def.MaxLevel
		if def.Id == "Power" then
			local now = pdef.Power * (1 + def.PerLevel * level)
			local nxt = pdef.Power * (1 + def.PerLevel * (level + 1))
			text = if maxed then `Power {string.format("%.1f", now)} per plunge` else `Power {string.format("%.1f", now)} \u{2192} {string.format("%.1f", nxt)} per plunge`
		elseif def.Id == "Speed" then
			local now = 1 / Economy.Cooldown(pdef.Cooldown, level)
			local nxt = 1 / Economy.Cooldown(pdef.Cooldown, level + 1)
			text = if maxed then `{string.format("%.2f", now)} plunges a second` else `{string.format("%.2f", now)} \u{2192} {string.format("%.2f", nxt)} plunges a second`
		end
		local desc = Kit.Label(f, text, 14, K.Sub, Enum.Font.GothamMedium)
		desc.Size = UDim2.new(1, -260, 0, 20)
		desc.Position = UDim2.fromOffset(64, 40)
		desc.TextXAlignment = Enum.TextXAlignment.Left
		local cost = Economy.UpgradeCost(def.Id, level)
		local b = Kit.Button(f, if cost then `\u{1F4B0} {short(cost)}` else "MAX", if cost and p.Coins >= cost then K.Gold else K.Grey, UDim2.fromOffset(170, 48), function()
			Profile.Action("BuyUpgrade", def.Id)
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -14, 0.5, 0)
	end
end

local function drawGear(p: any)
	grid(210, 200)
	local slots = Economy.GearSlots + (if p.Passes.ExtraSlot then Economy.ExtraGearSlots else 0)
	for i, def in Economy.Gear do
		local f = card(K.Good, i)
		local gearArt = (Icons.Gear :: any)[def.Id] or ""
		if gearArt ~= "" then
			local icon = Kit.Icon(f, gearArt, "", 66)
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, -4)
			icon.ZIndex = 2
		end
		cardHeader(f, if gearArt ~= "" then "" else def.Icon, def.Name, def.Description)
		if p.Gear[def.Id] then
			local on = table.find(p.EquippedGear, def.Id) ~= nil
			cardButton(f, if on then "UNEQUIP" else "EQUIP", if on then K.Grey else K.Blue, function()
				Profile.Action("ToggleGear", def.Id)
			end)
		else
			cardButton(f, `\u{1F4B0} {short(def.Cost)}`, if p.Coins >= def.Cost then K.Gold else K.Grey, function()
				Profile.Action("BuyGear", def.Id)
			end)
		end
	end
	local note = Kit.Label(content, `Gear slots: {#p.EquippedGear}/{slots}` .. (if p.Passes.ExtraSlot then "" else "   (get a 2nd slot with the Extra Gear Slot pass)"), 15, K.Sub, Enum.Font.GothamBold)
	note.LayoutOrder = 100
	note.Size = UDim2.new(0, 650, 0, 24)
end

---------------------------------------------------------------------------
-- Quests, daily, achievements, titles
---------------------------------------------------------------------------

local function drawQuests(p: any)
	list()
	-- The King Plunger quest is pinned on top until it's done.
	local king = Config.King
	local claims = math.min(p.Stats.KingPickups or 0, king.Pickups)
	local wins = math.min(p.Stats.Drains or 0, king.Finishes)
	local owned = p.Plungers[king.Plunger] == true
	do
		local f = card(K.Gold, 0)
		f.Size = UDim2.new(1, -16, 0, 112)
		local text = Kit.Label(f, if owned then "\u{1F451} King Plunger: yours forever!" else "\u{1F451} King Plunger quest", 20)
		text.Size = UDim2.new(1, -24, 0, 26)
		text.Position = UDim2.fromOffset(12, 8)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local r = Kit.Label(f, "Reward: King Plunger, forever", 16, K.Text, Enum.Font.GothamBold)
		r.Size = UDim2.new(1, -24, 0, 20)
		r.Position = UDim2.fromOffset(12, 34)
		r.TextXAlignment = Enum.TextXAlignment.Left
		local rows = { { "Finish the game", wins, king.Finishes }, { "Claim it at the Throne", claims, king.Pickups } }
		for n, row in rows do
			local bar, set = Kit.Bar(f, K.Good, 22)
			bar.Size = UDim2.new(0.5, -18, 0, 22)
			bar.Position = UDim2.new((n - 1) * 0.5, 12, 0, 80)
			set(row[2] / row[3])
			local count = Kit.Label(bar, `{row[1]}: {row[2]}/{row[3]}`, 13)
			count.Size = UDim2.fromScale(1, 1)
			count.ZIndex = 3
		end
	end
	for i, q in p.Quests do
		local f = card(K.Pink, i)
		f.Size = UDim2.new(1, -16, 0, 84)
		local text = Kit.Label(f, q.Text, 20)
		text.Size = UDim2.new(1, -24, 0, 26)
		text.Position = UDim2.fromOffset(12, 8)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local reward = math.floor(q.Reward * Economy.StageScale(maxStage(p)))
		local r = Kit.Label(f, `+{short(reward)} \u{1F4B0}`, 18, K.Gold)
		r.Size = UDim2.fromOffset(120, 26)
		r.AnchorPoint = Vector2.new(1, 0)
		r.Position = UDim2.new(1, -12, 0, 8)
		r.TextXAlignment = Enum.TextXAlignment.Right
		local bar, set = Kit.Bar(f, K.Good, 22)
		bar.Size = UDim2.new(1, -24, 0, 22)
		bar.Position = UDim2.fromOffset(12, 46)
		set(q.Progress / q.Target)
		local count = Kit.Label(bar, `{q.Progress}/{q.Target}`, 14)
		count.Size = UDim2.fromScale(1, 1)
		count.ZIndex = 3
	end
	local note = Kit.Label(content, "Finish a quest and a new one appears. Rewards grow the deeper you get!", 14, K.Sub, Enum.Font.GothamBold)
	note.LayoutOrder = 10
	note.Size = UDim2.new(1, -16, 0, 24)
end

local function today(): number
	return math.floor(workspace:GetServerTimeNow() / 86400)
end

function Menus.DailyAvailable(): boolean
	local p = Profile and Profile.Get()
	return p ~= nil and p.Daily.Day < today()
end

local function drawDaily(p: any)
	list()
	local available = p.Daily.Day < today()
	local streak = p.Daily.Streak
	local nextDay = if p.Daily.Day == today() - 1 then streak % #Economy.DailyCoins + 1 elseif available then 1 else streak
	local scale = Economy.StageScale(maxStage(p)) * (if p.Passes.VIP then Economy.VIPDailyMultiplier else 1)
	local motion = not Comfort.ReducedMotion()
	local chestImage = Icons.UI.DailyChest or ""

	-- The hero banner: a big treasure chest, today's prize and the claim button.
	local hero = card(K.Gold, 1)
	hero.Size = UDim2.new(1, -24, 0, 176)
	hero.BackgroundColor3 = Color3.new(1, 1, 1)
	local hg = hero:FindFirstChildOfClass("UIGradient") :: UIGradient
	hg.Rotation = 15
	hg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 60)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(230, 110, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 50, 120)),
	})
	-- Sun rays behind the chest.
	local rays = Kit.Label(hero, "\u{2728}", 30)
	rays.Size = UDim2.fromOffset(40, 40)
	rays.Position = UDim2.fromOffset(150, 10)
	local chest = Kit.Icon(hero, chestImage, "\u{1F4B0}", 168)
	chest.AnchorPoint = Vector2.new(0, 0.5)
	chest.Position = UDim2.new(0, 6, 0.5, 0)
	chest.ZIndex = 3
	if available and motion then
		TweenService:Create(chest, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0, 6, 0.5, -8), Rotation = 4 }):Play()
	end
	local title = Kit.Label(hero, "DAILY REWARDS", 34, K.Text)
	title.Size = UDim2.new(1, -200, 0, 40)
	title.Position = UDim2.fromOffset(186, 12)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	local prize = Economy.DailyCoins[nextDay] * scale
	local sub = Kit.Label(hero, if available
		then `Day {nextDay} is ready: +{short(prize)} coins{if nextDay == Economy.DailyBoostDay then " + Lucky boost" else ""}!`
		else "Today's reward is claimed. Come back tomorrow!", 18, K.Text, Enum.Font.GothamBold)
	sub.Size = UDim2.new(1, -200, 0, 26)
	sub.Position = UDim2.fromOffset(186, 54)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextScaled = true
	local b = Kit.Button(hero, if available then "\u{1F381} CLAIM!" else "\u{23F0} Tomorrow", if available then K.Good else K.Grey, UDim2.fromOffset(250, 58), function()
		if Profile.Action("ClaimDaily") then
			Menus.Refresh()
		end
	end)
	b.Position = UDim2.fromOffset(186, 92)
	b.TextSize = 26
	if not available then
		b.AutoButtonColor = false
	elseif motion then
		local s = Instance.new("UIScale")
		s.Parent = b
		TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.07 }):Play()
	end
	local streakBox = Kit.Frame(hero, K.CardDark, 12)
	streakBox.Size = UDim2.fromOffset(130, 58)
	streakBox.Position = UDim2.fromOffset(450, 92)
	Kit.Stroke(streakBox, 2, K.Stroke, true)
	local sl = Kit.Label(streakBox, "\u{1F525} STREAK", 14, K.Sub)
	sl.Size = UDim2.new(1, 0, 0, 20)
	sl.Position = UDim2.fromOffset(0, 6)
	local sv = Kit.Label(streakBox, `{if available then nextDay - 1 else streak} / {#Economy.DailyCoins}`, 24, K.Gold)
	sv.Size = UDim2.new(1, 0, 0, 28)
	sv.Position = UDim2.fromOffset(0, 26)

	-- The week: claimed days ticked, today glowing, day 7 the golden prize.
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -16, 0, 128)
	row.LayoutOrder = 2
	row.Parent = content
	local rl = Kit.List(row, 7, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	for day, coins in Economy.DailyCoins do
		local claimed = (not available and day <= streak) or (available and day < nextDay)
		local isToday = available and day == nextDay
		local big = day == Economy.DailyBoostDay
		local f = card(if big then K.Gold elseif isToday then K.Good else K.Blue, day)
		f.Parent = row
		f.Size = UDim2.fromOffset(if big then 104 else 78, if big then 124 else 112)
		if big then
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			local g = f:FindFirstChildOfClass("UIGradient") :: UIGradient
			g.Color = ColorSequence.new(Color3.fromRGB(255, 215, 80), Color3.fromRGB(200, 110, 30))
		end
		local d = Kit.Label(f, `DAY {day}`, 15)
		d.Size = UDim2.new(1, 0, 0, 20)
		d.Position = UDim2.fromOffset(0, 6)
		local iconSize = if big then 62 else 44
		local icon: GuiObject
		if big and chestImage ~= "" then
			icon = Kit.Icon(f, chestImage, "\u{1F340}", iconSize)
		elseif day >= 5 then
			icon = Kit.Label(f, "\u{1F4B0}", 34, nil, Enum.Font.GothamBold)
			icon.Size = UDim2.fromOffset(iconSize, iconSize)
		else
			-- The coin icon, a bit bigger each day.
			icon = Kit.Icon(f, Icons.UI.Coin or "", "\u{1F4B0}", 28 + day * 4)
		end
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 26)
		local c = Kit.Label(f, short(coins * scale), 16, if big then K.Text else K.Gold)
		c.Size = UDim2.new(1, 0, 0, 20)
		c.Position = UDim2.new(0, 0, 1, -26)
		if claimed then
			f.BackgroundTransparency = 0.35
			local shade = Kit.Frame(f, Color3.new(0, 0, 0), 14)
			shade.BackgroundTransparency = 0.45
			shade.Size = UDim2.fromScale(1, 1)
			shade.ZIndex = 5
			local tick = Kit.Label(shade, "\u{2714}", 40, K.Good)
			tick.Size = UDim2.fromScale(1, 1)
			tick.ZIndex = 6
		elseif isToday then
			local glow = Kit.Stroke(f, 4, K.Good)
			if motion then
				TweenService:Create(glow, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.7 }):Play()
			end
		end
	end
	local note = Kit.Label(content, "Claim every day to keep your streak. Day 7 gives a free Lucky Discovery boost. VIPs get +50%.", 14, K.Sub, Enum.Font.GothamBold)
	note.LayoutOrder = 51
	note.Size = UDim2.fromOffset(620, 30)
end

---------------------------------------------------------------------------
-- Free rewards: join the group for the Supporter Plunger, like/favourite
---------------------------------------------------------------------------

local GroupService = game:GetService("GroupService")
local AvatarEditorService = game:GetService("AvatarEditorService")

local function notify(kind: string, title: string, text: string)
	Profile.Notify(kind, title, text)
end

-- Roblox's own join-group prompt, then the reward check on the server.
-- Whether we're in the supporter group (nil = not checked yet).
local inGroup: boolean? = nil
local checkingGroup = false

local function checkGroup()
	local S = Config.Supporter
	if S.GroupId == 0 or checkingGroup then
		return
	end
	checkingGroup = true
	task.spawn(function()
		local me = Players.LocalPlayer
		local ok, member = pcall(me.IsInGroupAsync, me, S.GroupId)
		checkingGroup = false
		if ok and member ~= inGroup then
			inGroup = member
			Menus.Refresh()
		end
	end)
end

local function claimSupporter()
	if Profile.Action("ClaimSupporter") then
		Menus.Refresh()
	end
end

local function joinGroup()
	local S = Config.Supporter
	if S.GroupId == 0 then
		Profile.Action("ClaimSupporter") -- says the group opens soon
		return
	end
	local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, S.GroupId)
	if ok and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember) then
		inGroup = true
		claimSupporter()
	elseif ok and status == Enum.GroupMembershipStatus.JoinRequestPending then
		notify("Info", "", "Your join request is waiting. Come back and claim once you're in!")
	end
end

local function favourite()
	local ok = pcall(AvatarEditorService.PromptSetFavorite, AvatarEditorService, game.PlaceId, Enum.AvatarItemType.Asset, true)
	if not ok then
		notify("Info", "", "Tap \u{2B50} and \u{1F44D} on the game's page. Thank you!")
	end
end

-- One numbered step inside the hero card.
local function stepPanel(hero: Frame, n: number, heading: string, sub: string, position: UDim2): Frame
	local f = Kit.Frame(hero, Color3.fromRGB(30, 18, 60), 12)
	f.BackgroundTransparency = 0.35
	f.Size = UDim2.new(0.5, -91, 0, 96)
	f.Position = position
	f.ZIndex = 2
	Kit.Stroke(f, 2, Color3.fromRGB(255, 255, 255), true).Transparency = 0.6
	local badge = Kit.Frame(f, K.Gold, 16)
	badge.Size = UDim2.fromOffset(32, 32)
	badge.Position = UDim2.fromOffset(8, 8)
	badge.ZIndex = 3
	Kit.Stroke(badge, 2, K.Stroke, true)
	local num = Kit.Label(badge, tostring(n), 20, K.Text)
	num.Size = UDim2.fromScale(1, 1)
	num.ZIndex = 4
	local h = Kit.Label(f, heading, 17, K.Text)
	h.Size = UDim2.new(1, -52, 0, 22)
	h.Position = UDim2.fromOffset(46, 6)
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.TextScaled = true
	h.ZIndex = 3
	local sl = Kit.Label(f, sub, 12, K.Sub, Enum.Font.GothamBold)
	sl.Size = UDim2.new(1, -52, 0, 14)
	sl.Position = UDim2.fromOffset(46, 28)
	sl.TextXAlignment = Enum.TextXAlignment.Left
	sl.ZIndex = 3
	return f
end

local function stepButton(f: Frame, text: string, color: Color3, onClick: (() -> ())?): TextButton
	local b = Kit.Button(f, text, color, UDim2.new(1, -16, 0, 40), onClick)
	b.Position = UDim2.new(0, 8, 1, -48)
	b.TextSize = 18
	b.ZIndex = 3
	if not onClick then
		b.AutoButtonColor = false
	end
	return b
end

local function drawSupport(p: any)
	list()
	local S = Config.Supporter
	local def = Config.Plungers[S.Plunger]
	local basic = Config.Plungers[Config.DefaultPlunger]
	local claimed = p.Unlocks[S.Unlock] == true
	if not claimed then
		checkGroup()
	end
	local member = claimed or inGroup == true

	-- The hero card: the plunger, what you get, the steps and the claim.
	local hero = card(Color3.fromRGB(255, 80, 170), 1)
	hero.Size = UDim2.new(1, -24, 0, if claimed then 214 else 300)
	hero.BackgroundColor3 = Color3.new(1, 1, 1) -- let the gradient show its real colours
	local hg = hero:FindFirstChildOfClass("UIGradient") :: UIGradient
	hg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 96, 176)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(150, 70, 220)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 50, 140)),
	})
	hg.Rotation = 20
	local own = Icons.Plungers[S.Plunger]
	local image = if own and own ~= "" then own else (Icons.Plungers[Config.DefaultPlunger] or "")
	local icon = Kit.Icon(hero, image, "\u{1FAA0}", 130)
	if (not own or own == "") and icon:IsA("ImageLabel") then
		icon.ImageColor3 = Color3.fromRGB(255, 150, 210)
	end
	icon.Position = UDim2.fromOffset(14, 44)
	icon.Rotation = -6
	if not claimed and not Comfort.ReducedMotion() then
		TweenService:Create(icon, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()
	end
	local free = Kit.Frame(hero, K.Gold, 10)
	free.Size = UDim2.fromOffset(86, 30)
	free.Position = UDim2.fromOffset(10, 8)
	free.Rotation = -10
	free.ZIndex = 4
	Kit.Stroke(free, 2, K.Stroke, true)
	local fl = Kit.Label(free, "FREE!", 20, K.Text)
	fl.Size = UDim2.fromScale(1, 1)
	fl.ZIndex = 5
	local title = Kit.Label(hero, if claimed then "SUPPORTER PLUNGER \u{2714}" else "FREE SUPPORTER PLUNGER!", 28, K.Text)
	title.Size = UDim2.new(1, -170, 0, 36)
	title.Position = UDim2.fromOffset(158, 12)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	local rate = function(d: any) return string.format("%.2f", 1 / d.Cooldown) end
	local stats = Kit.Label(hero, `Power {def.Power} (Basic {basic.Power})   \u{2022}   {rate(def)} plunges/s (Basic {rate(basic)})\n+{S.StartCoins} coins at the start of EVERY game: your first 2-3 upgrades are free`, 15, K.Text, Enum.Font.GothamBold)
	stats.Size = UDim2.new(1, -170, 0, 44)
	stats.Position = UDim2.fromOffset(158, 50)
	stats.TextXAlignment = Enum.TextXAlignment.Left
	stats.TextWrapped = true

	if claimed then
		local thanks = Kit.Label(hero, "Thanks for supporting the game! It's yours in every game.", 14, K.Sub, Enum.Font.GothamBold)
		thanks.Size = UDim2.new(1, -170, 0, 22)
		thanks.Position = UDim2.fromOffset(158, 98)
		thanks.TextXAlignment = Enum.TextXAlignment.Left
		local b = Kit.Button(hero, "CLAIMED \u{2714}", K.Grey, UDim2.fromOffset(300, 56), nil)
		b.AutoButtonColor = false
		b.Position = UDim2.fromOffset(158, 132)
		b.TextSize = 24
	else
		-- Step 1: the group (this is what unlocks the plunger).
		local s1 = stepPanel(hero, 1, "JOIN THE GROUP", if S.GroupId == 0 then "Group opening soon!" else "Unlocks your plunger", UDim2.fromOffset(158, 100))
		if member then
			stepButton(s1, "JOINED \u{2714}", Color3.fromRGB(60, 170, 90), nil)
		else
			stepButton(s1, "\u{1F465} JOIN GROUP", K.Good, joinGroup)
		end
		-- Step 2: a like and a favourite. Roblox doesn't allow rewards
		-- for likes or favourites, so this asks nicely and never gates.
		local s2 = stepPanel(hero, 2, "LIKE + FAVOURITE", "Tap \u{1F44D} on the game page, \u{2B50} here", UDim2.new(0.5, 79, 0, 100))
		stepButton(s2, "\u{2B50} FAVOURITE", K.Gold, favourite)

		-- The claim: ready as soon as they're in the group.
		local ready = member
		local b = Kit.Button(hero, if ready then "\u{1F381} CLAIM MY PLUNGER" else "\u{1F512} JOIN THE GROUP TO CLAIM", if ready then K.Good else K.Grey, UDim2.new(1, -170, 0, 60), if ready then claimSupporter else joinGroup)
		b.Position = UDim2.fromOffset(158, 222)
		b.TextSize = 24
		if ready and not Comfort.ReducedMotion() then
			local sc = Instance.new("UIScale")
			sc.Parent = b
			TweenService:Create(sc, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.04 }):Play()
		end
	end
end

local function statValue(p: any, stat: string): number
	if stat == "Discovered" then
		local n = 0
		for _ in p.Discovered do
			n += 1
		end
		return n
	elseif stat == "PlungerOrder" then
		return bestOrder(p)
	elseif stat == "Plunges" then
		return p.Plunges
	end
	return p.Stats[stat] or 0
end

local function drawAchievements(p: any)
	list()
	local done = 0
	for _, a in Economy.Achievements do
		if p.Achievements[a.Id] then
			done += 1
		end
	end
	local head = Kit.Label(content, `{done}/{#Economy.Achievements} unlocked`, 18, K.Gold)
	head.LayoutOrder = 0
	head.Size = UDim2.new(1, -16, 0, 24)
	for i, a in Economy.Achievements do
		local got = p.Achievements[a.Id] == true
		local f = card(if got then K.Good else K.Grey, i)
		f.Size = UDim2.new(1, -16, 0, 60)
		local name = Kit.Label(f, (if got then "\u{2705} " else "") .. a.Name, 18, if got then K.Good else K.Text)
		name.Size = UDim2.new(1, -200, 0, 24)
		name.Position = UDim2.fromOffset(12, 6)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local desc = Kit.Label(f, a.Description .. (if a.Title then `  (title: {a.Title})` else ""), 13, K.Sub, Enum.Font.GothamMedium)
		desc.Size = UDim2.new(1, -200, 0, 20)
		desc.Position = UDim2.fromOffset(12, 32)
		desc.TextXAlignment = Enum.TextXAlignment.Left
		local right = if got then `+{short(a.Coins)} \u{1F4B0}` else `{short(math.min(statValue(p, a.Stat), a.Target))}/{short(a.Target)}`
		local r = Kit.Label(f, right, 16, K.Gold)
		r.Size = UDim2.fromOffset(170, 24)
		r.AnchorPoint = Vector2.new(1, 0.5)
		r.Position = UDim2.new(1, -12, 0.5, 0)
		r.TextXAlignment = Enum.TextXAlignment.Right
	end
end

local function drawTitles(p: any)
	grid(200, 64)
	local titles = {}
	for t in p.Titles do
		table.insert(titles, t)
	end
	table.sort(titles)
	local none = Kit.Button(content, if p.Title == "" then "\u{2714} No title" else "No title", K.Grey, UDim2.new(), function()
		Profile.Action("SetTitle", "")
	end)
	none.LayoutOrder = 0
	for i, t in titles do
		local b = Kit.Button(content, (if p.Title == t then "\u{2714} " else "") .. t, if p.Title == t then K.Good else K.Blue, UDim2.new(), function()
			Profile.Action("SetTitle", t)
		end)
		b.LayoutOrder = i
	end
	if #titles == 0 then
		local note = Kit.Label(content, "Earn titles from achievements. They show over your head!", 15, K.Sub, Enum.Font.GothamBold)
		note.LayoutOrder = 99
	end
end

---------------------------------------------------------------------------
-- Lobby
---------------------------------------------------------------------------

local function invite()
	local state = Remotes.GetStateFolder()
	local owner = (state:GetAttribute("Owner") :: number?) or player.UserId
	local ok, err = pcall(function()
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = "Help me drain my giant toilet!"
		options.LaunchData = `o={owner}`
		SocialService:PromptGameInvite(player, options)
	end)
	if not ok then
		warn("[Menus] Invite failed:", err)
	end
end

local function drawLobby(_p: any)
	list()
	local mode = lobbyInfo.Mode or "Studio"
	local ownerId = lobbyInfo.Owner or 0
	local head: string
	if mode == "Hub" or player:GetAttribute("InHub") == true then
		head = "Step onto a flush pipe's pad to start a game!"
	elseif ownerId == player.UserId then
		head = `Your toilet  \u{2022}  {#(lobbyInfo.Players or {})}/{lobbyInfo.Max or 4} players`
	else
		head = `{lobbyInfo.OwnerName or "A friend"}'s toilet  \u{2022}  {#(lobbyInfo.Players or {})}/{lobbyInfo.Max or 4} players`
	end
	local h = Kit.Label(content, head, 20, K.Gold)
	h.Size = UDim2.new(1, -16, 0, 28)
	h.LayoutOrder = 0

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -16, 0, 56)
	row.LayoutOrder = 1
	row.Parent = content
	local rl = Kit.List(row, 10, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	if mode == "Hub" or player:GetAttribute("InHub") == true then
		-- Friends join from the portals; invites start once you're in a toilet.
		row.Size = UDim2.new(1, -16, 0, 0)
	else
		Kit.Button(row, "\u{1F3DB} BACK TO HUB", K.Gold, UDim2.fromOffset(210, 52), function()
			if mode == "Studio" then
				Remotes.GetFunction("HubAction"):InvokeServer("Hub")
				Menus.Close()
			else
				Profile.Party("ToHub")
			end
		end)
		Kit.Button(row, "\u{1F48C} INVITE FRIENDS", K.Pink, UDim2.fromOffset(230, 52), invite)
		if ownerId ~= 0 and ownerId ~= player.UserId then
			Kit.Button(row, "\u{1F3E0} MY TOILET", K.Blue, UDim2.fromOffset(200, 52), function()
				Profile.Party("GoHome")
			end)
		end
	end

	-- Players and how much they've drained.
	for i, info in lobbyInfo.Players or {} do
		local f = card(K.Blue, 10 + i)
		f.Size = UDim2.new(1, -16, 0, 54)
		local name = Kit.Label(f, (if info.UserId == ownerId then "\u{1F451} " else "") .. info.Name, 18)
		name.Size = UDim2.new(0.5, 0, 1, 0)
		name.Position = UDim2.fromOffset(14, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local c = Kit.Label(f, `Drained: {short(info.Contribution or 0)}`, 16, K.Sub)
		c.Size = UDim2.new(0.3, 0, 1, 0)
		c.Position = UDim2.new(0.45, 0, 0, 0)
		if ownerId == player.UserId and info.UserId ~= player.UserId then
			local kick = Kit.Button(f, "SEND HOME", K.Red, UDim2.fromOffset(130, 38), function()
				Profile.Party("Kick", info.UserId)
			end)
			kick.TextSize = 16
			kick.AnchorPoint = Vector2.new(1, 0.5)
			kick.Position = UDim2.new(1, -10, 0.5, 0)
		end
	end

	-- Friends who are playing right now.
	local friendsHead = Kit.Label(content, "Friends playing now", 18, K.Sub)
	friendsHead.Size = UDim2.new(1, -16, 0, 26)
	friendsHead.LayoutOrder = 50
	local token = drawToken
	task.spawn(function()
		local ok, friends = true, friendsCache
		if os.clock() - friendsAt > 30 then
			ok, friends = pcall(function()
				return player:GetFriendsOnline(50)
			end)
			if ok then
				friendsCache = friends
				friendsAt = os.clock()
			end
		end
		if not ok or token ~= drawToken then
			return
		end
		local count = 0
		for _, friend in friends do
			if friend.PlaceId == game.PlaceId and not Players:GetPlayerByUserId(friend.VisitorId) then
				count += 1
				local f = card(K.Good, 50 + count)
				f.Size = UDim2.new(1, -16, 0, 50)
				local name = Kit.Label(f, friend.DisplayName or friend.UserName, 17)
				name.Size = UDim2.new(0.6, 0, 1, 0)
				name.Position = UDim2.fromOffset(14, 0)
				name.TextXAlignment = Enum.TextXAlignment.Left
				local join = Kit.Button(f, "JOIN", K.Good, UDim2.fromOffset(110, 38), function()
					Profile.Party("JoinFriend", friend.VisitorId)
				end)
				join.AnchorPoint = Vector2.new(1, 0.5)
				join.Position = UDim2.new(1, -10, 0.5, 0)
			end
		end
		if count == 0 then
			local none = Kit.Label(content, "None of your friends are playing. Invite them!", 14, K.Sub, Enum.Font.GothamBold)
			none.Size = UDim2.new(1, -16, 0, 24)
			none.LayoutOrder = 51
		end
	end)
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local function draw()
	drawToken += 1
	Kit.Clear(content)
	for _, child in content:GetChildren() do
		if child:IsA("UIListLayout") or child:IsA("UIGridLayout") then
			child:Destroy()
		end
	end
	local p = Profile.Get()
	if not openKind or not openTab then
		return
	end
	if not p then
		local l = Kit.Label(content, "Loading your save...", 22)
		l.Size = UDim2.new(1, 0, 0, 40)
		return
	end
	if openKind == "Shop" then
		drawShop(openTab, p)
	elseif openTab == "Booth" then
		drawBooth(p)
	elseif openTab == "Support" then
		drawSupport(p)
	elseif openTab == "Plungers" then
		drawPlungers(p)
	elseif openTab == "Upgrades" then
		drawUpgrades(p)
	elseif openTab == "Gear" then
		drawGear(p)
	elseif openTab == "Quests" then
		drawQuests(p)
	elseif openTab == "Daily" then
		drawDaily(p)
	elseif openTab == "Achievements" then
		drawAchievements(p)
	elseif openTab == "Titles" then
		drawTitles(p)
	elseif openTab == "Lobby" then
		drawLobby(p)
	elseif openTab == "Settings" then
		drawSettings(p)
	end
end

-- Unselected tabs each get their own colour; the open one is gold.
local TAB_COLORS = {
	Color3.fromRGB(150, 70, 235),
	Color3.fromRGB(40, 170, 90),
	Color3.fromRGB(40, 140, 255),
	Color3.fromRGB(255, 110, 60),
	Color3.fromRGB(230, 70, 160),
	Color3.fromRGB(20, 170, 190),
}

local function drawTabs()
	Kit.Clear(tabRow)
	local tabs = TABS[openKind or "Shop"]
	if openKind == "Shop" and inHub() then
		-- No coins in the hub: every game starts at 0 coins.
		tabs = table.clone(tabs)
		local at = table.find(tabs, "Coins")
		if at then
			table.remove(tabs, at)
		end
	end
	for i, tab in tabs do
		local selected = tab == openTab
		local b = Kit.Button(tabRow, TAB_NAMES[tab] or tab, if selected then K.Gold else TAB_COLORS[(i - 1) % #TAB_COLORS + 1], UDim2.fromOffset(if #tabs > 6 then 96 elseif #tabs > 4 then 112 else 150, 38), function()
			openTab = tab
			content.CanvasPosition = Vector2.zero
			drawTabs()
			draw()
		end)
		b.TextSize = if #tabs > 6 then 14 else 15
		b.LayoutOrder = i
	end
end

function Menus.Refresh()
	if window.Visible then
		draw()
	end
end

function Menus.Open(kind: string, tab: string?)
	if openKind == kind and window.Visible and not tab then
		Menus.Close()
		return
	end
	openKind = kind
	openTab = tab or TABS[kind][1]
	local image = Icons.Get(kind)
	titleIcon.Image = image
	titleIcon.Visible = image ~= ""
	local title = TITLES[kind] or kind
	-- With a picture the emoji in front of the name is not needed.
	titleLabel.Text = if image ~= "" then (string.match(title, "^%S+%s+(.+)$") or title) else title
	titleLabel.Position = UDim2.fromOffset(if image ~= "" then 86 else 24, -30)
	window.Visible = true
	Kit.Pop(window)
	content.CanvasPosition = Vector2.zero
	drawTabs()
	draw()
end

function Menus.IsOpen(): boolean
	return window ~= nil and window.Visible
end

function Menus.Close()
	window.Visible = false
	openKind = nil
end

local function buildWindow(gui: ScreenGui)
	window = Kit.Frame(gui, K.Panel, 22)
	window.Name = "MenuWindow"
	window.Size = UDim2.fromOffset(740, 512)
	window.Position = UDim2.fromScale(0.5, 0.52)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Visible = false
	window.ZIndex = 5
	Kit.Stroke(window, 4, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.fromRGB(60, 130, 255), Color3.fromRGB(30, 60, 170))
	g.Parent = window
	window.BackgroundColor3 = Color3.new(1, 1, 1)

	-- A red header band across the top, behind the title.
	local header = Kit.Frame(window, Color3.new(1, 1, 1), 22)
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 40)
	header.ZIndex = 5
	Kit.Stroke(header, 4, K.Stroke, true)
	local hg = Instance.new("UIGradient")
	hg.Rotation = 90
	hg.Color = ColorSequence.new(Color3.fromRGB(255, 92, 92), Color3.fromRGB(196, 30, 52))
	hg.Parent = header

	-- The title sits on the top edge, half outside the window, with a big
	-- picture hanging over the corner (like a sticker on the panel).
	titleIcon = Instance.new("ImageLabel")
	titleIcon.Name = "TitleIcon"
	titleIcon.BackgroundTransparency = 1
	titleIcon.ScaleType = Enum.ScaleType.Fit
	titleIcon.Size = UDim2.fromOffset(104, 104)
	titleIcon.Position = UDim2.fromOffset(-30, -62)
	titleIcon.Rotation = -8
	titleIcon.ZIndex = 8
	titleIcon.Parent = window

	titleLabel = Kit.Label(window, "", 44, K.Text)
	titleLabel.Size = UDim2.new(1, -200, 0, 56)
	titleLabel.Position = UDim2.fromOffset(86, -30)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.ZIndex = 8
	local ts = titleLabel:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	ts.Thickness = 4
	ts.Color = K.Stroke
	ts.Parent = titleLabel

	-- A chunky red X, tilted, sitting on the top-right corner.
	local close = Kit.Button(window, "X", K.Red, UDim2.fromOffset(58, 58), Menus.Close)
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Position = UDim2.new(1, -8, 0, 6)
	close.Rotation = 10
	close.TextSize = 32
	close.ZIndex = 8

	tabRow = Instance.new("Frame")
	tabRow.BackgroundTransparency = 1
	tabRow.Size = UDim2.new(1, -24, 0, 42)
	tabRow.Position = UDim2.fromOffset(12, 54) -- a clear gap under the red header
	tabRow.Parent = window
	local tl = Kit.List(tabRow, 6, true)
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local inner = Kit.Frame(window, Color3.fromRGB(16, 40, 120), 16)
	inner.Size = UDim2.new(1, -24, 1, -112)
	inner.Position = UDim2.fromOffset(12, 102)
	inner.BackgroundTransparency = 0.45
	content = Kit.Scroller(inner)
	content.Size = UDim2.new(1, -8, 1, -12)
	content.Position = UDim2.fromOffset(4, 6)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = content
end

-- The big buttons on the left.
local function buildButtons(gui: ScreenGui): Frame
	local holder = Instance.new("Frame")
	holder.Name = "MenuButtons"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(210, 192)
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.new(0, 16, 0.5, -76)
	holder.Parent = gui
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(101, 92)
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = holder

	local buttons = {
		{ Kind = "Shop", Text = "\u{1F6D2}\nSHOP", Color = K.Robux },
		{ Kind = "Upgrades", Text = "\u{1F527}\nUPGRADES", Color = K.Gold },
		{ Kind = "Quests", Text = "\u{1F4DC}\nQUESTS", Color = K.Pink },
		{ Kind = "Lobby", Text = "\u{1F465}\nLOBBY", Color = K.Blue },
	}
	for i, def in buttons do
		local b = Kit.Button(holder, def.Text, def.Color, UDim2.new(), function()
			Menus.Open(def.Kind)
		end)
		b.LayoutOrder = i
		b.TextSize = 19
		b.Name = def.Kind .. "Button"
		if def.Kind == "Shop" or def.Kind == "Upgrades" then
			b:SetAttribute("GameOnly", true) -- the hub has its own shop booth
		end
		if Kit.SetIcon(b, Icons.Get(def.Kind)) then
			b.TextSize = 18
		end
		if def.Kind == "Shop" then
			-- Easy to find: a shine sweeping across it every few seconds and a
			-- tilt wiggle (not while you're hovering or with reduced motion).
			local sweep = Instance.new("Frame")
			sweep.Name = "Shine"
			sweep.BackgroundColor3 = Color3.new(1, 1, 1)
			sweep.BorderSizePixel = 0
			sweep.Size = UDim2.new(0, 18, 1.6, 0)
			sweep.AnchorPoint = Vector2.new(0.5, 0.5)
			sweep.Rotation = 20
			sweep.BackgroundTransparency = 0.55
			sweep.Position = UDim2.fromScale(-0.3, 0.5)
			local clip = Instance.new("Frame")
			clip.BackgroundTransparency = 1
			clip.Size = UDim2.fromScale(1, 1)
			clip.ClipsDescendants = true
			clip.Parent = b
			sweep.Parent = clip
			shopBadge = Kit.Frame(b, K.Red, 13)
			shopBadge.Size = UDim2.fromOffset(26, 26)
			shopBadge.AnchorPoint = Vector2.new(0.5, 0.5)
			shopBadge.Position = UDim2.new(1, -6, 0, 6)
			local badge = shopBadge :: Frame
			badge.ZIndex = 3
			badge.Visible = false
			Kit.Stroke(badge, 2, K.Stroke, true)
			local bang = Kit.Label(badge, "!", 18)
			bang.Size = UDim2.fromScale(1, 1)
			bang.ZIndex = 4
			task.spawn(function()
				while b.Parent do
					if not Comfort.ReducedMotion() then
						sweep.Position = UDim2.fromScale(-0.3, 0.5)
						TweenService:Create(sweep, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(1.3, 0.5) }):Play()
						TweenService:Create(b, TweenInfo.new(0.12), { Rotation = -4 }):Play()
						task.wait(0.12)
						TweenService:Create(b, TweenInfo.new(0.12), { Rotation = 4 }):Play()
						task.wait(0.12)
						TweenService:Create(b, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Rotation = 0 }):Play()
					end
					task.wait(4)
				end
			end)
		end
	end
	-- The FREE plunger button: big, pink, bouncing and shining, on the right
	-- edge so it's easy to spot (calmer once claimed).
	local fb = Kit.Button(gui, "FREE\nPLUNGER", Color3.fromRGB(255, 80, 170), UDim2.fromOffset(128, 84), function()
		Menus.Open("Support")
	end)
	fb.Name = "FreeButton"
	fb.TextSize = 20
	fb.AnchorPoint = Vector2.new(1, 0.5)
	fb.Position = UDim2.new(1, -16, 0.5, -150)
	local fbs = fb:FindFirstChildOfClass("UIStroke")
	if fbs then
		fbs.Thickness = 3
	end
	local supporterArt = Icons.Plungers.Supporter or ""
	local gift = Kit.Icon(fb, supporterArt, "\u{1F381}", 54)
	if gift:IsA("TextLabel") then
		gift.TextSize = 40
	end
	gift.AnchorPoint = Vector2.new(0.5, 0.5)
	gift.Position = UDim2.new(0, 2, 0, 4)
	gift.Rotation = -14
	gift.ZIndex = 4
	local fclip = Instance.new("Frame")
	fclip.BackgroundTransparency = 1
	fclip.Size = UDim2.fromScale(1, 1)
	fclip.ClipsDescendants = true
	fclip.Parent = fb
	local fsweep = Instance.new("Frame")
	fsweep.BackgroundColor3 = Color3.new(1, 1, 1)
	fsweep.BorderSizePixel = 0
	fsweep.BackgroundTransparency = 0.5
	fsweep.Size = UDim2.new(0, 20, 1.8, 0)
	fsweep.AnchorPoint = Vector2.new(0.5, 0.5)
	fsweep.Rotation = 20
	fsweep.Position = UDim2.fromScale(-0.3, 0.5)
	fsweep.Parent = fclip
	local fscale = Instance.new("UIScale")
	fscale.Parent = fb
	freeButton = fb
	task.spawn(function()
		while fb.Parent do
			local p = Profile.Get()
			local claimed = p ~= nil and p.Unlocks[Config.Supporter.Unlock] == true
			if not claimed and not Comfort.ReducedMotion() then
				fsweep.Position = UDim2.fromScale(-0.3, 0.5)
				TweenService:Create(fsweep, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(1.3, 0.5) }):Play()
				TweenService:Create(fscale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1.12 }):Play()
				task.wait(0.18)
				TweenService:Create(fscale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				TweenService:Create(gift, TweenInfo.new(0.12), { Rotation = 10 }):Play()
				task.wait(0.12)
				TweenService:Create(gift, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Rotation = -14 }):Play()
			end
			task.wait(if claimed then 10 else 2.5)
		end
	end)

	-- Playtime gifts: a gold button above FREE PLUNGER with a countdown to
	-- the next gift. It bounces when one is ready; click to open it.
	local player = Players.LocalPlayer
	local gb = Kit.Button(gui, "", K.Gold, UDim2.fromOffset(128, 70), function()
		Profile.Action("ClaimPlaytime")
	end)
	gb.Name = "PlaytimeButton"
	gb.AnchorPoint = Vector2.new(1, 0.5)
	gb.Position = UDim2.new(1, -16, 0.5, -246)
	local gicon = Kit.Label(gb, "\u{1F381}", 34)
	gicon.Size = UDim2.fromOffset(40, 40)
	gicon.AnchorPoint = Vector2.new(0.5, 0.5)
	gicon.Position = UDim2.new(0, 4, 0, 6)
	gicon.Rotation = -12
	gicon.ZIndex = 4
	local gtitle = Kit.Label(gb, "GIFT", 16, K.Text)
	gtitle.Size = UDim2.new(1, -8, 0, 22)
	gtitle.Position = UDim2.fromOffset(4, 6)
	gtitle.ZIndex = 3
	local gtime = Kit.Label(gb, "", 26, K.Text)
	gtime.Name = "Timer"
	gtime.Size = UDim2.new(1, -8, 0, 32)
	gtime.Position = UDim2.fromOffset(4, 28)
	gtime.ZIndex = 3
	local gscale = Instance.new("UIScale")
	gscale.Parent = gb
	task.spawn(function()
		local tick = 0
		while gb.Parent do
			local claimed = player:GetAttribute("PlayClaimed") or 0
			local played = player:GetAttribute("PlaySeconds") or 0
			local nextGift = Economy.PlaytimeRewards[claimed + 1]
			if not nextGift then
				gtitle.Text = "GIFTS"
				gtime.Text = "Tomorrow!"
				gtime.TextSize = 20
			else
				local left = math.max(0, nextGift.Minutes * 60 - played)
				gtitle.Text = `GIFT {claimed + 1}/{#Economy.PlaytimeRewards}`
				gtime.TextSize = 26
				if left <= 0 then
					gtime.Text = "OPEN!"
					tick += 1
					if tick % 3 == 0 and not Comfort.ReducedMotion() then
						TweenService:Create(gscale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1.12 }):Play()
						task.delay(0.18, function()
							TweenService:Create(gscale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
						end)
					end
				else
					gtime.Text = string.format("%d:%02d", left // 60, left % 60)
				end
			end
			task.wait(1)
		end
	end)

	-- Comfort settings: a small gear above the buttons.
	local gear = Kit.Button(gui, "\u{2699}", K.CardDark, UDim2.fromOffset(46, 46), function()
		Menus.Open("Settings")
	end)
	gear.Name = "SettingsButton"
	gear.TextSize = 26
	if Icons.Get("Settings") ~= "" then
		Kit.SetIcon(gear, Icons.Get("Settings"), 1.15)
		local icon = gear:FindFirstChild("Icon") :: ImageLabel
		icon.Position = UDim2.fromScale(0.5, 0.45)
	end
	gear.AnchorPoint = Vector2.new(0, 1)
	gear.Position = UDim2.new(0, 16, 0.5, -284) -- a clear gap above the SHOP button
	return holder
end

-- The red "!" on the shop button: the Starter Pack is waiting.
local function updateBadge()
	local p = Profile.Get()
	if shopBadge then
		shopBadge.Visible = p ~= nil and not owns(p, "StarterPack") and ((p.Stats and p.Stats.MaxStage) or 1) >= 2
	end
end

-- Ask Roblox for real prices (items with Id = 0 keep the Config price).
local function fetchPrices()
	for _, item in Shop.Items do
		if item.Id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.Id, if item.Kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info and type(info.PriceInRobux) == "number" then
					livePrices[item.Key] = info.PriceInRobux
				end
			end)
		end
	end
end

function Menus.Start(gui: ScreenGui, profile: any)
	Profile = profile
	buildWindow(gui)
	buildButtons(gui)
	fetchPrices()
	Profile.Changed:Connect(function()
		Menus.Refresh()
		updateBadge()
	end)
	updateBadge()
	Remotes.Get("LobbyInfo").OnClientEvent:Connect(function(info)
		local function signature(i: any): string
			local parts = { tostring(i.Mode), tostring(i.Owner), tostring(i.OwnerName) }
			for _, p in i.Players or {} do
				table.insert(parts, `{p.UserId}:{math.floor((p.Contribution or 0) / 1000)}`)
			end
			return table.concat(parts, ",")
		end
		local before = signature(lobbyInfo)
		for k, v in info do
			lobbyInfo[k] = v
		end
		if openTab == "Lobby" and window.Visible and signature(lobbyInfo) ~= before then
			draw()
		end
	end)
	-- Studio testing: set the player attribute DevMenu to "Shop,Boosts"
	-- (window,tab) to open a window without clicking.
	if game:GetService("RunService"):IsStudio() then
		player:GetAttributeChangedSignal("DevMenu"):Connect(function()
			local value = player:GetAttribute("DevMenu")
			if type(value) == "string" and value ~= "" then
				local kind, tab = string.match(value, "^(%w+),?(%w*)$")
				if kind == "Close" then
					Menus.Close()
				elseif kind and TABS[kind] then
					openKind = nil
					Menus.Open(kind, if tab ~= "" then tab else nil)
				end
			end
		end)
	end
	-- Daily reward waiting? Show it once the save has loaded.
	task.spawn(function()
		for _ = 1, 20 do
			if Profile.Get() then
				break
			end
			task.wait(0.5)
		end
		task.wait(2)
		if Menus.DailyAvailable() and lobbyInfo.Mode ~= "Hub" and not window.Visible then
			Menus.Open("Quests", "Daily")
		end
	end)
end

return Menus
