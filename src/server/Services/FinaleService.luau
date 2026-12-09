--!strict
-- The Bottom's finale:
--   * the Great Clog sits on the last drain, shrinking as the final stage
--     drains, and blows apart when the toilet is fully drained
--   * the Throne Vault's golden doors slide open at the same moment
--   * touching the Royal Plunger above the Golden Throne gives the final
--     reward (once per player)
-- A lobby that loads already drained shows all of this open, without the
-- fanfare.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local LobbyService = require(script.Parent.LobbyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local FinaleService = {}

local LAST = #Config.Stages
-- How small the clog gets just before it breaks (fraction of full size).
local MIN_CLOG_SCALE = 0.35

local clog: Model?
local clogParts: { BasePart } = {}
local clogTransparency: { [BasePart]: number } = {}
local clogScale = 1
local clogBroken = false

local doors: { { Part: BasePart, Closed: CFrame, Open: CFrame } } = {}
local vaultOpen = false

local rewardListeners: { (player: Player) -> () } = {}

local function setClogScale(scale: number)
	if not clog or math.abs(scale - clogScale) < 0.01 then
		return
	end
	clogScale = scale
	clog:ScaleTo(scale)
end

local function showClog(visible: boolean)
	for _, part in clogParts do
		part.Transparency = if visible then clogTransparency[part] else 1
	end
	local glow = clog and clog:FindFirstChild("ClogGlow", true)
	local light = glow and glow:FindFirstChildOfClass("PointLight")
	if light then
		light.Enabled = visible
	end
end

local function breakClog(burst: boolean)
	if clogBroken or not clog then
		return
	end
	clogBroken = true
	if burst then
		local center = clog:GetPivot().Position
		for _, part in clogParts do
			if part.Transparency >= 1 then
				continue
			end
			local chunk = part:Clone()
			chunk.Anchored = false
			chunk.CanCollide = true
			chunk.Parent = workspace
			local out = part.Position - center
			out = Vector3.new(out.X, 0, out.Z)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(1, 0, 0)
			chunk.AssemblyLinearVelocity = out * math.random(30, 70) + Vector3.new(0, math.random(40, 90), 0)
			chunk.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
			Debris:AddItem(chunk, 8)
		end
	end
	showClog(false)
end

local function restoreClog()
	clogBroken = false
	setClogScale(1)
	showClog(true)
end

local function setVault(open: boolean, animate: boolean)
	if vaultOpen == open then
		return
	end
	vaultOpen = open
	for _, door in doors do
		local goal = if open then door.Open else door.Closed
		if animate then
			TweenService:Create(door.Part, TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = goal }):Play()
		else
			door.Part.CFrame = goal
		end
	end
end

local function updateClogFromProgress()
	if LobbyService.GetStage() < LAST then
		restoreClog()
		return
	end
	if LobbyService.GetPhase() == "Drained" then
		breakClog(false)
		return
	end
	if clogBroken then
		restoreClog()
	end
	setClogScale(1 - (1 - MIN_CLOG_SCALE) * LobbyService.GetProgress())
end

-- Someone claimed the final reward (for achievements and the like).
function FinaleService.OnRewardClaimed(callback: (player: Player) -> ())
	table.insert(rewardListeners, callback)
end

function FinaleService.IsVaultOpen(): boolean
	return vaultOpen
end

local function onRewardTouched(hit: BasePart)
	if not vaultOpen then
		return
	end
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	if not PlayerDataService.SetFlag(player, "Finale") then
		return -- already claimed
	end
	local coins = Config.Rewards.FinaleCoins
	PlayerDataService.AddCoins(player, coins)
	PlayerDataService.GrantPlunger(player, Config.FinalePlunger)
	Remotes.Get("FinalReward"):FireClient(player, coins, Config.FinalePlunger)
	for _, callback in rewardListeners do
		task.spawn(callback, player)
	end
end

function FinaleService.Init()
	clog = workspace:FindFirstChild("GreatClog", true) :: Model?
	if clog then
		for _, d in clog:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(clogParts, d)
				clogTransparency[d] = d.Transparency
			end
		end
	else
		warn("[FinaleService] No GreatClog in the world")
	end

	local vault = workspace:FindFirstChild("ThroneVault", true)
	local left = vault and vault:FindFirstChild("DoorL") :: BasePart?
	local right = vault and vault:FindFirstChild("DoorR") :: BasePart?
	if left and right then
		local across = right.Position - left.Position
		local slide = across.Unit * (across.Magnitude + 0.5)
		table.insert(doors, { Part = left, Closed = left.CFrame, Open = left.CFrame - slide })
		table.insert(doors, { Part = right, Closed = right.CFrame, Open = right.CFrame + slide })
	else
		warn("[FinaleService] No ThroneVault doors in the world")
	end

	local reward = workspace:FindFirstChild("RoyalPlunger", true)
	local hitbox = reward and reward:FindFirstChild("Hitbox") :: BasePart?
	if hitbox then
		hitbox.Touched:Connect(onRewardTouched)
	end

	LobbyService.OnMilestone(function()
		updateClogFromProgress()
	end)
	LobbyService.OnStageSet(function()
		updateClogFromProgress()
		setVault(LobbyService.GetPhase() == "Drained", false)
	end)
	LobbyService.OnDrained(function()
		breakClog(true)
		setVault(true, true)
	end)
	LobbyService.OnRefill(function()
		restoreClog()
		setVault(false, false)
	end)
	updateClogFromProgress()
end

return FinaleService
