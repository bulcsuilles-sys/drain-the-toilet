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

-- Whoever claimed the Throne wears a golden crown from then on (every
-- spawn), so everyone in the server can see who the Toilet King is.
local function giveCrown(character: Model)
	local head = character:WaitForChild("Head", 10) :: BasePart?
	if not head or character:FindFirstChild("ThroneCrown") then
		return
	end
	local crown = Instance.new("Model")
	crown.Name = "ThroneCrown"
	local gold = Color3.fromRGB(255, 200, 60)
	local top = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.25, 0)
	local function piece(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = top * cf
		p.Color = color
		p.Material = material
		p.Reflectance = if material == Enum.Material.Foil then 0.25 else 0
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Parent = crown
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = p
		weld.Parent = p
		return p
	end
	piece(Vector3.new(0.45, 1.5, 1.5), CFrame.Angles(0, 0, math.pi / 2), gold, Enum.Material.Foil, Enum.PartType.Cylinder)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local spike = piece(Vector3.new(0.22, 0.55, 0.22), CFrame.new(math.cos(a) * 0.62, 0.42, math.sin(a) * 0.62) * CFrame.Angles(0, -a, math.rad(10)), gold, Enum.Material.Foil)
		spike.Name = "Spike"
		piece(Vector3.one * 0.2, CFrame.new(math.cos(a) * 0.64, 0.75, math.sin(a) * 0.64), if k % 2 == 0 then Color3.fromRGB(255, 60, 120) else Color3.fromRGB(80, 200, 255), Enum.Material.Neon, Enum.PartType.Ball)
	end
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = gold
	sparkle.Parent = crown:FindFirstChildWhichIsA("BasePart")
	crown.Parent = character
end

local function watchCrown(player: Player)
	local function check(character: Model)
		local d = PlayerDataService.WaitFor(player, 30)
		if d and d.Flags.Finale then
			giveCrown(character)
		end
	end
	player.CharacterAdded:Connect(check)
	if player.Character then
		task.spawn(check, player.Character)
	end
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
	-- Once per game. Each claim counts towards the King Plunger, which is
	-- kept forever after Config.King.Pickups claims and Finishes drains.
	local d = PlayerDataService.Get(player)
	if not d or d.KingRun == d.RunId then
		return -- already claimed in this game
	end
	d.KingRun = d.RunId
	PlayerDataService.SetFlag(player, "Finale") -- the Golden Crown
	PlayerDataService.AddStat(player, "KingPickups", 1)
	local king = Config.King
	local pickups = d.Stats.KingPickups or 0
	local finishes = d.Stats.Drains or 0
	local unlocked = false
	if not d.Plungers[king.Plunger] and pickups >= king.Pickups and finishes >= king.Finishes then
		PlayerDataService.GrantPlunger(player, king.Plunger)
		unlocked = true
	end
	local coins = Config.Rewards.FinaleCoins
	PlayerDataService.AddCoins(player, coins)
	PlayerDataService.Changed(player)
	Remotes.Get("FinalReward"):FireClient(player, coins, if unlocked then king.Plunger else "", nil, math.min(pickups, king.Pickups), king.Pickups, math.min(finishes, king.Finishes), king.Finishes, d.Plungers[king.Plunger] == true)
	if player.Character then
		giveCrown(player.Character)
	end
	-- Tell everyone else too: a new Toilet King!
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Remotes.Get("FinalReward"):FireClient(other, 0, "", player.DisplayName)
		end
	end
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

	Players.PlayerAdded:Connect(watchCrown)
	for _, p in Players:GetPlayers() do
		task.spawn(watchCrown, p)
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
