--!strict
-- Lost treasures: builds them in the world and hands them out when touched.
-- Each player can find each treasure once. What they have found is kept in
-- PlayerDataService (and saved there once saving arrives in Phase 3).
--
-- Clients hide the treasures they already own and make the rest bob and
-- spin (see Client > Controllers > TreasureController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local TreasureBuilder = require(script.Parent.Parent.World.TreasureBuilder)

local TreasureService = {}

local function onTouched(def: Config.TreasureDef, hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	-- You can't reach a stage the water hasn't got to yet.
	if LobbyService.GetStage() < def.Stage then
		return
	end
	if not PlayerDataService.AddTreasure(player, def.Id) then
		return
	end
	PlayerDataService.AddCoins(player, def.Coins)
	Remotes.Get("TreasureFound"):FireClient(player, def.Id, def.Coins)
	if Config.Debug.Verbose then
		print(`[TreasureService] {player.Name} found {def.Name}`)
	end
end

function TreasureService.Init()
	local existing = workspace:FindFirstChild("Treasures")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Treasures"
	folder.Parent = workspace
	for _, def in Config.Treasures do
		local model = TreasureBuilder.Build(def, folder)
		local hitbox = model and model:FindFirstChild("Hitbox") :: BasePart?
		if hitbox then
			hitbox.Touched:Connect(function(hit)
				onTouched(def, hit)
			end)
		end
	end
end

return TreasureService
