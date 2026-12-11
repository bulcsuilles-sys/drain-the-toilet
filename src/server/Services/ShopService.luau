--!strict
-- Robux purchases, done the safe way:
--   * gamepasses: ownership is checked with Roblox when you join, and
--     granted when Roblox says a purchase finished
--   * developer products: granted only inside ProcessReceipt (Roblox's
--     confirmation), each receipt id at most once, and saved straight away;
--     if the save fails Roblox is told "not yet" and asks again later
--   * nothing is ever granted on the client's say-so
--
-- Items with Id = 0 (not set up on the dashboard yet) can't be bought.
-- In Studio they can be "test bought" for free so every item can be tried.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local LobbyService = require(script.Parent.LobbyService)

local ShopService = {}

local grantListeners: { (player: Player, item: Shop.ItemDef) -> () } = {}

local function notify(player: Player, title: string, text: string)
	Remotes.Get("Notify"):FireClient(player, "Purchase", title, text)
end

-- Gives a player what an item contains. Returns false if it couldn't.
local function grant(player: Player, item: Shop.ItemDef): boolean
	local d = PlayerDataService.Get(player)
	if not d then
		return false
	end
	if item.Kind == "Pass" then
		d.Passes[item.Key] = true
		if item.Key == "VIP" then
			-- VIP comes with the VIP plunger (its own hotbar slot) and a
			-- trail; put the trail on if nothing is.
			d.Equipped.Trail = d.Equipped.Trail or "TrailVIP"
		end
	elseif item.Key == "StarterPack" then
		-- A bundle: everything inside is given at once, and the pack itself is
		-- kept as an unlock so it can only be bought once.
		local pack = Shop.StarterPack
		d.Unlocks.StarterPack = true
		PlayerDataService.AddCoins(player, pack.Coins * EconomyService.StageScale(player))
		PlayerDataService.AddBoost(player, pack.Boost, pack.BoostSeconds)
		d.Charges.SuperPlunge = (d.Charges.SuperPlunge or 0) + pack.SuperPlunges
		d.Unlocks[pack.Trail] = true
		d.Equipped.Trail = d.Equipped.Trail or pack.Trail
	elseif Shop.StartPlungers[item.Key] then
		-- Plunger Booth: own this plunger and every one below it, and use it.
		d.Unlocks[item.Key] = true
		local start = Config.Plungers[Shop.StartPlungers[item.Key]]
		for id, def in Config.Plungers do
			if def.Order and start.Order and def.Order <= start.Order then
				d.Plungers[id] = true
			end
		end
		-- A plunger you buy goes straight into your hand, as it looks.
		d.EquippedPlunger = Shop.StartPlungers[item.Key]
		d.Equipped.Skin = nil
	elseif item.Kind == "Unlock" then
		d.Unlocks[item.Key] = true
		if item.Slot and not d.Equipped[item.Slot] then
			d.Equipped[item.Slot] = item.Key
		end
	elseif item.Duration then
		PlayerDataService.AddBoost(player, item.Key, item.Duration)
	elseif item.Key == "SuperPlunge" or item.Key == "EmergencyDrain" then
		d.Charges[item.Key] = (d.Charges[item.Key] or 0) + 1
	elseif Shop.CoinPacks[item.Key] then
		local coins = Shop.CoinPacks[item.Key] * EconomyService.StageScale(player)
		PlayerDataService.AddCoins(player, coins)
	else
		warn(`[ShopService] Don't know how to grant {item.Key}`)
		return false
	end
	PlayerDataService.Changed(player)
	for _, callback in grantListeners do
		task.spawn(callback, player, item)
	end
	return true
end

local function thanks(player: Player, item: Shop.ItemDef)
	local text = item.Description
	if Shop.CoinPacks[item.Key] then
		text = `+{Economy.Short(Shop.CoinPacks[item.Key] * EconomyService.StageScale(player))} coins`
	elseif item.Key == "SuperPlunge" or item.Key == "EmergencyDrain" then
		text = "Use it from the boosts bar while you're in the water."
	elseif item.Key == "StarterPack" then
		local pack = Shop.StarterPack
		text = `+{Economy.Short(pack.Coins * EconomyService.StageScale(player))} coins now and +{Economy.Short(pack.StartCoins)} at the start of every game, 2x Coins for {pack.BoostSeconds // 60} min, a Super Plunge and the Sparkle Trail!`
	end
	notify(player, `Thank you! {item.Name}`, text)
end

-- Roblox calls this for every developer product purchase (and again later
-- if we answer NotProcessedYet).
local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- they left; Roblox retries next time they join
	end
	local d = PlayerDataService.WaitFor(player, 20)
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	if PlayerDataService.HasPurchase(player, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already given
	end
	local item = Shop.FindById("Product", receipt.ProductId)
	if not item then
		warn(`[ShopService] Receipt for unknown product {receipt.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not grant(player, item) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	PlayerDataService.RecordPurchase(player, purchaseId)
	if not PlayerDataService.SaveNow(player) then
		-- Keep it in memory (so this server won't give it twice) but let
		-- Roblox ask again: if the save never lands, the next server sees
		-- neither the item nor the receipt and grants it then.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	thanks(player, item)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Checks every gamepass the player might own.
local function refreshPasses(player: Player)
	local d = PlayerDataService.Get(player)
	if not d then
		return
	end
	local changed = false
	for _, item in Shop.Items do
		if item.Kind == "Pass" and item.Id ~= 0 and not d.Passes[item.Key] then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.Id)
			if ok and owns then
				d.Passes[item.Key] = true
				changed = true
			end
		end
	end
	if changed then
		PlayerDataService.Changed(player)
	end
	player:SetAttribute("IsVIP", d.Passes.VIP == true)
end

function ShopService.OnGranted(callback: (player: Player, item: Shop.ItemDef) -> ())
	table.insert(grantListeners, callback)
end

-- Opens Roblox's purchase prompt for an item (or explains why not).
function ShopService.Prompt(player: Player, key: string): (boolean, string?)
	local item = Shop.Get(key)
	if not item then
		return false, "Unknown item"
	end
	if Shop.GameOnly(key) and (player:GetAttribute("InHub") == true or Remotes.GetStateFolder():GetAttribute("Mode") == "Hub") then
		return false, "This is for one game, so it's sold during a game. Jump into a flush pipe first!"
	end
	local d = PlayerDataService.Get(player)
	if not d then
		return false, "Still loading..."
	end
	if item.Kind == "Pass" and d.Passes[key] then
		return false, "You already own this!"
	end
	if item.Kind == "Unlock" and d.Unlocks[key] then
		return false, "You already own this!"
	end
	if item.Id == 0 then
		if RunService:IsStudio() then
			-- Studio only: pretend Roblox said yes, so everything can be tested.
			grant(player, item)
			if item.Kind == "Pass" then
				player:SetAttribute("IsVIP", d.Passes.VIP == true)
			end
			thanks(player, item)
			return true, "(Studio test purchase, free)"
		end
		return false, "Coming soon!"
	end
	if item.Kind == "Pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.Id)
	else
		MarketplaceService:PromptProductPurchase(player, item.Id)
	end
	return true, nil
end

-- Which cosmetics a player may wear: bought ones, plus the ones a pass
-- they own comes with.
function ShopService.Owns(player: Player, key: string): boolean
	local d = PlayerDataService.Get(player)
	if not d then
		return false
	end
	if d.Unlocks[key] then
		return true
	end
	for _, b in Shop.Bonus do
		if b.Key == key and d.Passes[b.Source] then
			return true
		end
	end
	return false
end

-- The one place unprompted offers come from (vault: "Pricing and Store
-- Design": one pop-up gate, after a win, capped, never on join).
local offeredThisServer: { [Player]: boolean } = {}
local function maybeOffer(player: Player)
	local offer = Shop.Offer
	local item = Shop.Get(offer.Key)
	local d = PlayerDataService.Get(player)
	if not item or not d or offeredThisServer[player] or d.Unlocks[offer.Key] then
		return
	end
	-- On the live game only offer what's actually on sale.
	if item.Id == 0 and not RunService:IsStudio() then
		return
	end
	local shows = d.Stats.OfferShows or 0
	local last = d.Stats.OfferAt or 0
	if shows >= offer.MaxShows or os.time() - last < offer.GapHours * 3600 then
		return
	end
	offeredThisServer[player] = true
	d.Stats.OfferShows = shows + 1
	d.Stats.OfferAt = os.time()
	PlayerDataService.Changed(player)
	Remotes.Get("Offer"):FireClient(player, offer.Key)
end

function ShopService.Init()
	for _, problem in Shop.CheckLadder() do
		warn(`[ShopService] Coin ladder: {problem}`)
	end

	LobbyService.OnStageCleared(function()
		task.delay(Shop.Offer.DelayAfterClear, function()
			for _, player in Players:GetPlayers() do
				maybeOffer(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		offeredThisServer[player] = nil
	end)

	-- Comfort settings (screen shake, flashes, reduced motion), saved as
	-- flags so they follow you between lobbies.
	local SETTINGS = { NoShake = true, NoFlash = true, ReducedMotion = true }
	EconomyService.RegisterAction("Setting", function(player, name, on)
		local d = PlayerDataService.Get(player)
		if not d or typeof(name) ~= "string" or typeof(on) ~= "boolean" or not SETTINGS[name] then
			return false, "Bad request"
		end
		d.Flags[name] = if on then true else nil
		PlayerDataService.Changed(player)
		return true, nil
	end)

	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		local item = Shop.FindById("Pass", passId)
		if item and grant(player, item) then
			player:SetAttribute("IsVIP", PlayerDataService.HasPass(player, "VIP"))
			PlayerDataService.SaveNow(player)
			thanks(player, item)
		end
	end)

	PlayerDataService.OnLoaded(function(player)
		refreshPasses(player)
	end)

	EconomyService.RegisterAction("Buy", function(player, key)
		if typeof(key) ~= "string" then
			return false, "Bad request"
		end
		return ShopService.Prompt(player, key)
	end)

	-- Wear a cosmetic or pick a lobby style (key "" takes it off).
	EconomyService.RegisterAction("Equip", function(player, slot, key)
		local d = PlayerDataService.Get(player)
		if not d or typeof(slot) ~= "string" or typeof(key) ~= "string" then
			return false, "Bad request"
		end
		if key == "" then
			d.Equipped[slot] = nil
		else
			if Shop.SlotOf(key) ~= slot then
				return false, "That doesn't go there"
			end
			if not ShopService.Owns(player, key) then
				return false, "You don't own that yet"
			end
			d.Equipped[slot] = key
		end
		PlayerDataService.Changed(player)
		return true, nil
	end)
end

return ShopService
