--!strict
-- Handles "I plunged" from clients. The server never trusts the client:
-- it checks the plunger is equipped, the cooldown has passed and the player
-- really is standing in the water, then adds work and pays coins.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ToolService = require(script.Parent.ToolService)
local GateService = require(script.Parent.GateService)

local PlungeService = {}

local lastPlunge: { [Player]: number } = {}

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

local function onPlunge(player: Player)
	if LobbyService.GetPhase() ~= "Draining" then
		return
	end
	local tool = ToolService.GetEquipped(player)
	local root = rootOf(player)
	if not tool or not root then
		return
	end

	local def = PlayerDataService.GetPlunger(player)
	local now = os.clock()
	-- Allow a little network jitter, but no faster than the plunger allows.
	if now - (lastPlunge[player] or 0) < def.Cooldown * 0.8 then
		return
	end

	local waterY = currentWaterY()
	if not DrainMath.IsInPlungeZone(root.Position, waterY, Config.Plunge.ServerSlack) then
		return
	end
	lastPlunge[player] = now

	local power = def.Power
	if RunService:IsStudio() then
		power *= Config.Debug.StudioPowerMultiplier
	end
	if not LobbyService.AddWork(power, player) then
		return
	end
	PlayerDataService.AddPlunge(player)
	local coins = Config.Rewards.CoinsPerPlunge * def.CoinMultiplier
	PlayerDataService.AddCoins(player, coins)

	local fxPosition = Vector3.new(root.Position.X, waterY, root.Position.Z) + root.CFrame.LookVector * 3
	Remotes.Get("Reward"):FireClient(player, coins, "Plunge", fxPosition)
	local fx = Remotes.Get("PlungeFx")
	for _, other in Players:GetPlayers() do
		if other ~= player then
			fx:FireClient(other, player, fxPosition)
		end
	end
end

function PlungeService.Init()
	Remotes.Get("Plunge").OnServerEvent:Connect(onPlunge)
	Players.PlayerRemoving:Connect(function(player)
		lastPlunge[player] = nil
	end)

	LobbyService.OnMilestone(function(milestone)
		local bonus = Config.Rewards.MilestoneBonus
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, bonus)
		end
		Remotes.Get("Milestone"):FireAllClients(milestone, bonus)
	end)

	LobbyService.OnStageCleared(function(stage)
		local bonus = Config.Rewards.StageBonus
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, bonus)
		end
		local nextStage = Config.Stages[stage + 1]
		local gatePos = GateService.GetPosition(stage) or Vector3.new(Config.World.BowlCenter.X, Config.Stages[stage].EndY, Config.World.BowlCenter.Z)
		Remotes.Get("StageCleared"):FireAllClients(stage, bonus, gatePos, if nextStage then nextStage.Name else nil)
	end)

	LobbyService.OnDrained(function()
		local bonus = Config.Rewards.DrainedBonus
		for _, player in Players:GetPlayers() do
			PlayerDataService.AddCoins(player, bonus)
		end
		Remotes.Get("Drained"):FireAllClients(bonus, Config.Drain.RefillDelay)
	end)
end

return PlungeService
