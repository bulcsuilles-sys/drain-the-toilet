-- Server entry point. Lives in ServerScriptService > Server > Main.
-- Builds the world, then starts each service in order.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DrainMath = require(ReplicatedStorage.Shared.DrainMath)

local World = script.Parent.World
local Services = script.Parent.Services
local LightingSetup = require(World.LightingSetup)
local BathroomBuilder = require(World.BathroomBuilder)
local ToiletBuilder = require(World.ToiletBuilder)
local UndergroundBuilder = require(World.UndergroundBuilder)
local ExtrasBuilder = require(World.ExtrasBuilder)
local ZFight = require(World.ZFight)
local SellDock = require(World.SellDock)
local LobbyService = require(Services.LobbyService)
local PlayerDataService = require(Services.PlayerDataService)
local ToolService = require(Services.ToolService)
local PlungeService = require(Services.PlungeService)
local GateService = require(Services.GateService)
local TreasureService = require(Services.TreasureService)
local FinaleService = require(Services.FinaleService)
local EconomyService = require(Services.EconomyService)
local ShopService = require(Services.ShopService)
local CosmeticsService = require(Services.CosmeticsService)
local PartyService = require(Services.PartyService)
local HubService = require(Services.HubService)
local LeaderboardService = require(Services.LeaderboardService)
local HubBuilder = require(World.HubBuilder)
local LobbyStyleService = require(Services.LobbyStyleService)

-- Hold characters back until the toilet exists, so nobody falls into the void.
Players.CharacterAutoLoads = false

Remotes.CreateAll()
local mode = PartyService.DetectMode()
LobbyService.Init()
PlayerDataService.Init()

-- A public server is the hub: only the hub is built, and players leave
-- through its portals to their own toilet servers.
if mode == "Hub" then
	for _, name in { "Baseplate", "SpawnLocation" } do
		local thing = workspace:FindFirstChild(name)
		if thing then
			thing:Destroy()
		end
	end
	LightingSetup.Apply()
	local hub = HubBuilder.Build(true)
	EconomyService.Init()
	ShopService.Init()
	CosmeticsService.Init()
	PartyService.Init()
	HubService.Init(hub, nil)
	LeaderboardService.Drive(hub.BoardRows, hub.BoardNote)
	ZFight.FixWorld()
	Players.CharacterAutoLoads = true
	for _, player in Players:GetPlayers() do
		if not player.Character then
			task.spawn(player.LoadCharacter, player)
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				HubService.ReturnIfLost(player)
			end
		end
	end)
	print(`[{Config.GameName}] Hub server started.`)
	return
end

if Config.Debug.RemoveDefaultBaseplate then
	for _, name in { "Baseplate", "SpawnLocation" } do
		local thing = workspace:FindFirstChild(name)
		if thing then
			thing:Destroy()
		end
	end
end

-- The deep levels go far below the default -500 "parts fall out of the
-- world" height (a fresh Baseplate kills you in Deep Drainage). Lower it
-- at startup; if the engine refuses, it must be saved in the place.
if workspace.FallenPartsDestroyHeight > Config.World.VoidY - 50 then
	pcall(function()
		workspace.FallenPartsDestroyHeight = -1500
	end)
end
if workspace.FallenPartsDestroyHeight > Config.World.VoidY - 50 then
	warn(`[{Config.GameName}] Workspace.FallenPartsDestroyHeight is {workspace.FallenPartsDestroyHeight}. Set it to -1500 in Studio (select Workspace, Properties), or players die in the deepest levels.`)
end

LightingSetup.Apply()
BathroomBuilder.Build()
local spawnCFrame = ToiletBuilder.Build()
UndergroundBuilder.Build()
local extras = ExtrasBuilder.Build()
-- Studio: the hub is built next to the toilet so both can be tested at once.
local studioHub = if mode == "Studio" then HubBuilder.Build(false) else nil

GateService.Init()
EconomyService.Init() -- before the services that register actions
ShopService.Init()
CosmeticsService.Init()
ToolService.Init()
PlungeService.Init()
TreasureService.Init()
FinaleService.Init()
PartyService.Init()
LobbyStyleService.Init(extras.VIPPad, extras.LoungeCFrame, spawnCFrame)
if studioHub then
	HubService.Init(studioHub, spawnCFrame)
	LeaderboardService.Drive(studioHub.BoardRows, studioHub.BoardNote)
end
-- A full drain finishes the timed run (fastest-drain leaderboard).
LobbyService.OnDrained(function()
	LeaderboardService.RunFinished(LobbyService.GetRunTime(), LobbyService.IsTimed())
end)

-- Stop flickering where built faces overlap in the same plane.
do
	local started = os.clock()
	local left = ZFight.FixWorld()
	if left > 0 then
		warn(`[{Config.GameName}] {left} z-fighting pairs left (run ZFight.Report() to list them)`)
	elseif Config.Debug.Verbose then
		print(`[{Config.GameName}] Z-fighting fixed in {string.format("%.2f", os.clock() - started)} s`)
	end
end

-- The floating Sell Dock rides the water (built after the z-fight pass:
-- it moves, so it never sits still against anything).
SellDock.Start(function()
	if LobbyService.GetPhase() == "Drained" then
		return Config.Underground.Bottom.FloorY + 1
	end
	return DrainMath.StageWaterY(LobbyService.GetStage(), LobbyService.GetProgress())
end)

-- Achievements that come from the finale and treasures.
FinaleService.OnRewardClaimed(function(player)
	PlayerDataService.AddStat(player, "Finales", 1)
	EconomyService.CheckAchievements(player)
end)
task.spawn(function()
	while true do
		task.wait(10)
		for _, player in Players:GetPlayers() do
			EconomyService.CheckAchievements(player)
		end
	end
end)

Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
	if not player.Character then
		task.spawn(player.LoadCharacter, player)
	end
end

-- Send a player back up to the seat.
local function returnToSeat(player: Player)
	if player:GetAttribute("InHub") == true then
		return -- Studio: in the hub, not at the toilet
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local offset = Vector3.new(math.random(-14, 14), 0, math.random(-4, 4))
	character:PivotTo(spawnCFrame + offset)
	root.AssemblyLinearVelocity = Vector3.zero
end

-- "Climb out" button on the HUD.
local lastClimb: { [Player]: number } = {}
Remotes.Get("ClimbOut").OnServerEvent:Connect(function(player)
	local now = os.clock()
	if now - (lastClimb[player] or 0) < 2 then
		return
	end
	lastClimb[player] = now
	returnToSeat(player)
end)
Players.PlayerRemoving:Connect(function(player)
	lastClimb[player] = nil
end)

-- Studio only: the DEV panel's stage buttons. Jumps the water to a stage
-- (same as the DevJump attribute), then dives you there.
if game:GetService("RunService"):IsStudio() then
	EconomyService.RegisterAction("DevJump", function(player, value)
		if typeof(value) ~= "string" then
			return false, nil
		end
		Remotes.GetStateFolder():SetAttribute("DevJump", value)
		task.delay(0.6, function()
			lastClimb[player] = 0
			EconomyService.RunAction(player, "Dive")
		end)
		return true, nil
	end)
end

-- "Dive" button: jump straight to the water, wherever it has got to.
EconomyService.RegisterAction("Dive", function(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return false, nil
	end
	local now = os.clock()
	if now - (lastClimb[player] or 0) < 2 then
		return false, nil
	end
	lastClimb[player] = now
	-- Fully drained: the water is gone, so land on the very bottom.
	local y = math.max(DrainMath.WaterYFromState(Remotes.GetStateFolder()), Config.Underground.Bottom.FloorY + 1)
	local zone = DrainMath.ZoneAt(y)
	local spot: Vector3
	if zone.Kind == "Box" then
		spot = Vector3.new(zone.MinX + 30 + math.random() * 20, y, Config.World.BowlCenter.Z + math.random(-6, 6))
	else
		local radius = math.max(DrainMath.RadiusAt(zone, y) * 0.5, 4)
		local angle = math.random() * math.pi * 2
		spot = Vector3.new(zone.Center.X + math.cos(angle) * radius, y, zone.Center.Z + math.sin(angle) * radius)
	end
	character:PivotTo(CFrame.lookAt(spot + Vector3.new(0, 8, 0), Vector3.new(zone.Center.X, spot.Y + 8, zone.Center.Z)))
	root.AssemblyLinearVelocity = Vector3.zero
	return true, nil
end)

-- When everything floods again, flush everyone back up to the seat.
LobbyService.OnRefill(function()
	for _, player in Players:GetPlayers() do
		returnToSeat(player)
	end
end)

-- Fell off the toilet onto the bathroom floor, or out of the world?
-- Back to the seat. Anywhere in the bowl or underground is fine.
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if studioHub and HubService.ReturnIfLost(player) then
				continue
			end
			if root and root.Position.Y < Config.World.ReturnBelowY and not DrainMath.IsInPlayArea(root.Position) then
				returnToSeat(player)
			end
		end
	end
end)

print(`[{Config.GameName}] Server started. Toilet built, plunging is live!`)
