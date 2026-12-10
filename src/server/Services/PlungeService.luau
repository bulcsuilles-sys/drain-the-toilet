--!strict
-- Handles "I plunged" from clients. The server never trusts the client:
-- it checks the plunger is equipped, the cooldown has passed and the player
-- really is standing in the water, then adds work and pays coins.
--
-- Also runs Auto Plunge (gamepass) and the Super Plunge / Emergency Drain
-- charges bought in the shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local Shop = require(ReplicatedStorage.Shared.Shop)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local ToolService = require(script.Parent.ToolService)
local GateService = require(script.Parent.GateService)

local PlungeService = {}

local lastPlunge: { [Player]: number } = {}
local rng = Random.new()

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function currentWaterY(): number
	return DrainMath.StageWaterY(LobbyService.GetStage(), LobbyService.GetProgress())
end

local function inWater(root: BasePart): boolean
	return DrainMath.IsInPlungeZone(root.Position, currentWaterY(), Config.Plunge.ServerSlack)
end

-- One plunge that has passed every check. auto = done by Auto Plunge.
local function doPlunge(player: Player, root: BasePart, auto: boolean)
	local stats = EconomyService.Stats(player)
	local power = stats.Power
	if RunService:IsStudio() then
		power *= Config.Debug.StudioPowerMultiplier
	end
	local mega = stats.CritChance > 0 and rng:NextNumber() < stats.CritChance
	if mega then
		power *= stats.CritPower
	end
	if not LobbyService.AddWork(power, player) then
		return
	end
	local liters = EconomyService.OnPlunge(player, stats, mega)
	local waterY = currentWaterY()
	local fxPosition = Vector3.new(root.Position.X, waterY, root.Position.Z) + root.CFrame.LookVector * 3
	-- Water goes in the bag (coins come when you sell it).
	Remotes.Get("Reward"):FireClient(player, liters, if mega then "WaterMega" elseif auto then "WaterAuto" else "Water", fxPosition)
	local fx = Remotes.Get("PlungeFx")
	for _, other in Players:GetPlayers() do
		if other ~= player then
			fx:FireClient(other, player, fxPosition)
		end
	end
end

-- A full bag stops you plunging until you sell. Tell them, but not on
-- every click.
local lastFullNote: { [Player]: number } = {}
local function bagFull(player: Player): boolean
	if not EconomyService.BagFull(player) then
		return false
	end
	local now = os.clock()
	if now - (lastFullNote[player] or 0) > 3 then
		lastFullNote[player] = now
		Remotes.Get("Reward"):FireClient(player, 0, "BagFull", nil)
	end
	return true
end

local function onPlunge(player: Player)
	if LobbyService.GetPhase() ~= "Draining" then
		return
	end
	local tool = ToolService.GetEquipped(player)
	local root = rootOf(player)
	if not tool or not root then
		return
	end
	local stats = EconomyService.Stats(player)
	local now = os.clock()
	-- Allow a little network jitter, but no faster than the plunger allows.
	if now - (lastPlunge[player] or 0) < stats.Cooldown * 0.8 then
		return
	end
	if not inWater(root) then
		return
	end
	if bagFull(player) then
		return
	end
	lastPlunge[player] = now
	doPlunge(player, root, false)
end

-- Auto Plunge: while it's switched on and you're in the water, it plunges
-- for you at a fraction of your normal speed.
local function autoLoop()
	while true do
		task.wait(0.1)
		if LobbyService.GetPhase() ~= "Draining" then
			continue
		end
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local d = PlayerDataService.Get(player)
			if not d or not d.Passes.AutoPlunge or not d.AutoPlunge then
				continue
			end
			local stats = EconomyService.Stats(player)
			if now - (lastPlunge[player] or 0) < stats.Cooldown / Shop.AutoPlungeRate then
				continue
			end
			local root = rootOf(player)
			if root and inWater(root) and not bagFull(player) then
				lastPlunge[player] = now
				doPlunge(player, root, true)
			end
		end
	end
end

-- Super Plunge and Emergency Drain: charges bought in the shop, used from
-- the boosts bar. They work like plunges (you must be in the water).
local function useCharge(player: Player, key: any): (boolean, string?)
	if key ~= "SuperPlunge" and key ~= "EmergencyDrain" then
		return false, "Unknown item"
	end
	local d = PlayerDataService.Get(player)
	if not d or (d.Charges[key] or 0) <= 0 then
		return false, "You don't have any left"
	end
	if LobbyService.GetPhase() ~= "Draining" then
		return false, "Wait until the water is draining"
	end
	local root = rootOf(player)
	if not root or not inWater(root) then
		return false, "Jump into the water first!"
	end
	local stage = Config.Stages[LobbyService.GetStage()]
	local amount
	if key == "SuperPlunge" then
		amount = stage.Work * Shop.SuperPlungeShare
	else
		amount = (stage.Work * (1 - LobbyService.GetProgress())) * Shop.EmergencyDrainShare
	end
	amount = math.max(amount, 1)
	d.Charges[key] -= 1
	PlayerDataService.Changed(player)
	LobbyService.AddWork(amount, player)
	local pos = Vector3.new(root.Position.X, currentWaterY(), root.Position.Z)
	Remotes.Get("SuperPlungeFx"):FireAllClients(player, pos, key)
	return true, nil
end

function PlungeService.Init()
	Remotes.Get("Plunge").OnServerEvent:Connect(onPlunge)
	Players.PlayerRemoving:Connect(function(player)
		lastPlunge[player] = nil
		lastFullNote[player] = nil
	end)
	EconomyService.RegisterAction("UseCharge", useCharge)
	EconomyService.RegisterAction("ToggleAuto", function(player)
		local d = PlayerDataService.Get(player)
		if not d or not d.Passes.AutoPlunge then
			return false, "Auto Plunge is a gamepass in the shop"
		end
		d.AutoPlunge = not d.AutoPlunge
		PlayerDataService.Changed(player)
		return true, if d.AutoPlunge then "Auto Plunge on" else "Auto Plunge off"
	end)
	task.spawn(autoLoop)

	local function bonus(base: number): number
		return base * Config.StageCoinMultiplier[LobbyService.GetStage()] * (1 + Config.Rewards.RoundCoinBonus * (LobbyService.GetRound() - 1))
	end

	LobbyService.OnMilestone(function(milestone)
		local amount = bonus(Config.Rewards.MilestoneBonus)
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, amount)
		end
		Remotes.Get("Milestone"):FireAllClients(milestone, math.floor(amount))
	end)

	LobbyService.OnStageCleared(function(stage)
		local amount = (Config.Rewards.StageBonus[stage] or 0) * (1 + Config.Rewards.RoundCoinBonus * (LobbyService.GetRound() - 1))
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, amount)
		end
		local nextStage = Config.Stages[stage + 1]
		local gatePos = GateService.GetPosition(stage) or Vector3.new(Config.World.BowlCenter.X, Config.Stages[stage].EndY, Config.World.BowlCenter.Z)
		Remotes.Get("StageCleared"):FireAllClients(stage, math.floor(amount), gatePos, if nextStage then nextStage.Name else nil)
	end)

	LobbyService.OnDrained(function()
		local amount = Config.Rewards.DrainedBonus * (1 + Config.Rewards.RoundCoinBonus * (LobbyService.GetRound() - 1))
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, amount)
			PlayerDataService.AddStat(player, "Drains", 1)
		end
		Remotes.Get("Drained"):FireAllClients(math.floor(amount))
	end)
end

return PlungeService
