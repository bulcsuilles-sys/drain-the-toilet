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
local LobbyService = require(Services.LobbyService)
local PlayerDataService = require(Services.PlayerDataService)
local ToolService = require(Services.ToolService)
local PlungeService = require(Services.PlungeService)
local GateService = require(Services.GateService)
local TreasureService = require(Services.TreasureService)
local FinaleService = require(Services.FinaleService)

-- Hold characters back until the toilet exists, so nobody falls into the void.
Players.CharacterAutoLoads = false

Remotes.CreateAll()
LobbyService.Init()
PlayerDataService.Init()

if Config.Debug.RemoveDefaultBaseplate then
	for _, name in { "Baseplate", "SpawnLocation" } do
		local thing = workspace:FindFirstChild(name)
		if thing then
			thing:Destroy()
		end
	end
end

-- The deep levels go far below the default -500 "parts fall out of the
-- world" height. Scripts can't change it, so it's saved in the place.
if workspace.FallenPartsDestroyHeight > Config.World.VoidY - 50 then
	warn(`[{Config.GameName}] Workspace.FallenPartsDestroyHeight is {workspace.FallenPartsDestroyHeight}. Set it to -1500 in Studio (select Workspace, Properties), or players die in the deepest levels.`)
end

LightingSetup.Apply()
BathroomBuilder.Build()
local spawnCFrame = ToiletBuilder.Build()
UndergroundBuilder.Build()

GateService.Init()
ToolService.Init()
PlungeService.Init()
TreasureService.Init()
FinaleService.Init()

Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
	if not player.Character then
		task.spawn(player.LoadCharacter, player)
	end
end

-- Send a player back up to the seat.
local function returnToSeat(player: Player)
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
			if root and root.Position.Y < Config.World.ReturnBelowY and not DrainMath.IsInPlayArea(root.Position) then
				returnToSeat(player)
			end
		end
	end
end)

print(`[{Config.GameName}] Server started. Toilet built, plunging is live!`)
