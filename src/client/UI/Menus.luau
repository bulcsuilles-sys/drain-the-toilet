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
local Kit = require(script.Parent.Kit)

local Menus = {}

local player = Players.LocalPlayer
local K = Kit.Colors
local Profile: any

local window: Frame
local titleLabel: TextLabel
local tabRow: Frame
local content: ScrollingFrame
local openKind: string? = nil
local openTab: string? = nil
local lobbyInfo: { [string]: any } = { Mode = "Studio", Players = {} }
local livePrices: { [string]: number } = {}
local drawToken = 0
local friendsCache: { any } = {}
local friendsAt = -100

local TABS = {
	Shop = Shop.Categories,
	Upgrades = { "Plungers", "Upgrades", "Gear" },
	Quests = { "Quests", "Daily", "Achievements", "Titles" },
	Lobby = { "Lobby" },
}
local TITLES = {
	Shop = "\u{1F6D2} SHOP",
	Upgrades = "\u{1F527} UPGRADES",
	Quests = "\u{1F4DC} QUESTS",
	Lobby = "\u{1F465} LOBBY",
}
local TAB_NAMES: { [string]: string } = {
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

local function card(color: Color3, order: number): Frame
	local f = Kit.Frame(content, K.Card, 14)
	f.LayoutOrder = order
	Kit.Stroke(f, 3, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(color:Lerp(K.Card, 0.55), K.CardDark)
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
	local desc = Kit.Label(f, description, 13, K.Sub, Enum.Font.GothamMedium)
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

local function drawShop(tab: string, p: any)
	grid(210, 200)
	local order = 0
	local scale = Economy.StageScale(maxStage(p))
	for _, item in Shop.Items do
		if item.Category ~= tab then
			continue
		end
		order += 1
		local f = card(item.Color, order)
		local description = item.Description
		if Shop.CoinPacks[item.Key] then
			description = `+{short(Shop.CoinPacks[item.Key] * scale)} coins. {item.Description}`
		end
		cardHeader(f, item.Icon, item.Name, description)
		local owned = owns(p, item.Key)
		if item.Kind == "Pass" and owned then
			cardButton(f, "OWNED \u{2714}", K.Grey)
		elseif item.Kind == "Unlock" and owned and item.Slot then
			local slot = item.Slot :: string
			local equipped = p.Equipped[slot] == item.Key
			cardButton(f, if equipped then "EQUIPPED" else "EQUIP", if equipped then K.Grey else K.Blue, function()
				Profile.Action("Equip", slot, if equipped then "" else item.Key)
			end)
		else
			cardButton(f, priceText(item), K.Robux, function()
				Profile.Action("Buy", item.Key)
			end)
		end
		-- Stock and timers for boosts.
		local extra: string? = nil
		if item.Duration then
			local left = Profile.BoostLeft(item.Key)
			if left > 0 then
				extra = `Active: {math.ceil(left / 60)} min left`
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
			cardHeader(f, "\u{1F381}", b.Name, `Comes with {if source then source.Name else b.Source}.`)
			if owns(p, b.Key) then
				local equipped = p.Equipped.Skin == b.Key
				cardButton(f, if equipped then "EQUIPPED" else "EQUIP", if equipped then K.Grey else K.Blue, function()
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
		cardHeader(f, "\u{1F6BD}", def.DisplayName, `Power {def.Power}  \u{2022}  {def.Description or ""}`)
		if p.Plungers[id] then
			local equipped = p.EquippedPlunger == id
			cardButton(f, if equipped then "EQUIPPED" else "EQUIP", if equipped then K.Grey else K.Blue, if equipped then nil else function()
				Profile.Action("EquipPlunger", id)
			end)
		elseif not def.Order or def.Cost <= 0 then
			cardButton(f, "\u{1F512} EARN IT", K.Grey)
		elseif best < def.Order - 1 then
			cardButton(f, `\u{1F512} {short(def.Cost)}`, K.Grey)
		else
			cardButton(f, `\u{1F4B0} {short(def.Cost)}`, if p.Coins >= def.Cost then K.Gold else K.Grey, function()
				Profile.Action("BuyPlunger", id)
			end)
		end
	end
end

local function drawUpgrades(p: any)
	list()
	for i, def in Economy.Upgrades do
		local f = card(K.Blue, i)
		f.Size = UDim2.new(1, -16, 0, 76)
		local level = p.Upgrades[def.Id] or 0
		local icon = Kit.Label(f, def.Icon, 34, nil, Enum.Font.GothamBold)
		icon.Size = UDim2.fromOffset(60, 76)
		local name = Kit.Label(f, `{def.Name}   Lv {level}/{def.MaxLevel}`, 20)
		name.Size = UDim2.new(1, -260, 0, 26)
		name.Position = UDim2.fromOffset(64, 10)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local desc = Kit.Label(f, def.Description, 14, K.Sub, Enum.Font.GothamMedium)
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
		cardHeader(f, def.Icon, def.Name, def.Description)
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
	local note = Kit.Label(content, `Gear slots: {#p.EquippedGear}/{slots}` .. (if p.Passes.ExtraSlot then "" else "   (get a 2nd slot with the Extra Equipment Slot pass)"), 15, K.Sub, Enum.Font.GothamBold)
	note.LayoutOrder = 100
	note.Size = UDim2.new(0, 650, 0, 24)
end

---------------------------------------------------------------------------
-- Quests, daily, achievements, titles
---------------------------------------------------------------------------

local function drawQuests(p: any)
	list()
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
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -16, 0, 116)
	row.LayoutOrder = 1
	row.Parent = content
	local rl = Kit.List(row, 8, true)
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	for day, coins in Economy.DailyCoins do
		local claimed = (not available and day <= streak) or (available and day < nextDay)
		local f = card(if day == nextDay and available then K.Gold else K.Blue, day)
		f.Parent = row
		f.Size = UDim2.fromOffset(86, 110)
		local d = Kit.Label(f, `DAY {day}`, 16)
		d.Position = UDim2.fromOffset(0, 8)
		local icon = Kit.Label(f, if claimed then "\u{2705}" elseif day == Economy.DailyBoostDay then "\u{1F340}" else "\u{1F4B0}", 28, nil, Enum.Font.GothamBold)
		icon.Position = UDim2.fromOffset(0, 34)
		local c = Kit.Label(f, short(coins * scale), 16, K.Gold)
		c.Position = UDim2.fromOffset(0, 76)
	end
	local b = Kit.Button(content, if available then "CLAIM DAILY REWARD!" else "Come back tomorrow!", if available then K.Good else K.Grey, UDim2.fromOffset(340, 56), function()
		if Profile.Action("ClaimDaily") then
			Menus.Refresh()
		end
	end)
	b.LayoutOrder = 50
	b.TextSize = 24
	local note = Kit.Label(content, "7-day streak: day 7 gives a free Lucky Discovery boost. VIPs get +50%.", 14, K.Sub, Enum.Font.GothamBold)
	note.LayoutOrder = 51
	note.Size = UDim2.fromOffset(600, 40)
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
	if mode == "Hub" then
		head = "Taking you to your own giant toilet..."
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
	if mode == "Hub" then
		Kit.Button(row, "\u{25B6} PLAY NOW", K.Good, UDim2.fromOffset(220, 52), function()
			Profile.Party("Play")
		end)
	else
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
	end
end

local function drawTabs()
	Kit.Clear(tabRow)
	local tabs = TABS[openKind or "Shop"]
	for i, tab in tabs do
		local selected = tab == openTab
		local b = Kit.Button(tabRow, TAB_NAMES[tab] or tab, if selected then K.Gold else K.CardDark, UDim2.fromOffset(if #tabs > 4 then 112 else 150, 38), function()
			openTab = tab
			content.CanvasPosition = Vector2.zero
			drawTabs()
			draw()
		end)
		b.TextSize = 15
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
	titleLabel.Text = TITLES[kind] or kind
	window.Visible = true
	Kit.Pop(window)
	content.CanvasPosition = Vector2.zero
	drawTabs()
	draw()
end

function Menus.Close()
	window.Visible = false
	openKind = nil
end

local function buildWindow(gui: ScreenGui)
	window = Kit.Frame(gui, K.Panel, 22)
	window.Name = "MenuWindow"
	window.Size = UDim2.fromOffset(740, 500)
	window.Position = UDim2.fromScale(0.5, 0.52)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Visible = false
	window.ZIndex = 5
	Kit.Stroke(window, 4, K.Stroke, true)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.fromRGB(60, 84, 140), K.Panel)
	g.Parent = window

	titleLabel = Kit.Label(window, "", 32, K.Gold)
	titleLabel.Size = UDim2.new(1, -120, 0, 42)
	titleLabel.Position = UDim2.fromOffset(20, 8)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left

	local close = Kit.Button(window, "X", K.Red, UDim2.fromOffset(46, 46), Menus.Close)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.TextSize = 26

	tabRow = Instance.new("Frame")
	tabRow.BackgroundTransparency = 1
	tabRow.Size = UDim2.new(1, -24, 0, 42)
	tabRow.Position = UDim2.fromOffset(12, 58)
	tabRow.Parent = window
	local tl = Kit.List(tabRow, 6, true)
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local inner = Kit.Frame(window, K.CardDark, 16)
	inner.Size = UDim2.new(1, -24, 1, -116)
	inner.Position = UDim2.fromOffset(12, 106)
	inner.BackgroundTransparency = 0.3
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
	holder.Size = UDim2.fromOffset(210, 184)
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.new(0, 16, 0.5, -76)
	holder.Parent = gui
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(101, 88)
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
		if def.Kind == "Shop" then
			-- A gentle pulse so the shop is easy to find.
			local scale = Instance.new("UIScale")
			scale.Parent = b
			task.spawn(function()
				while b.Parent do
					TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Sine), { Scale = 1.06 }):Play()
					task.wait(0.6)
					TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Sine), { Scale = 1 }):Play()
					task.wait(2.4)
				end
			end)
		end
	end
	return holder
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
	end)
	Remotes.Get("LobbyInfo").OnClientEvent:Connect(function(info)
		local first = lobbyInfo.Mode ~= info.Mode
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
		if first and info.Mode == "Hub" then
			Menus.Open("Lobby")
		elseif openTab == "Lobby" and window.Visible and signature(lobbyInfo) ~= before then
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
