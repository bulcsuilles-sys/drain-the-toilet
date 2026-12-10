--!strict
-- The hub's portals and booths.
--
-- Portals (the flush pipes): step on a pad and you're asked how many
-- players the game is for (1-4). Pick 1 and you go straight away. Pick more
-- and the portal waits (Config.Hub.QueueSeconds) for others to step in; it
-- leaves when it's full (after a short countdown), when the time runs out,
-- or when the leader presses GO. Everyone goes to the leader's toilet.
-- Stepping off the pad leaves the group.
--
-- Booths: the Plunge Shop opens the normal shop, the Plunger Booth opens the
-- Robux plunger menu, the VIP pedestal opens the VIP offer.
--
-- In Studio the hub and the toilet are in the same place, so "teleporting"
-- just moves your character to the toilet seat. The player attribute InHub
-- says which of the two you're in (the client hides the game HUD in the hub).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PartyService = require(script.Parent.PartyService)

local HubService = {}

type Portal = {
	Index: number,
	Pad: BasePart,
	Status: TextLabel,
	Leader: Player?,
	Size: number, -- 0 while the leader is still choosing
	Members: { Player },
	Deadline: number,
	Launching: boolean,
}

local portals: { Portal } = {}
local hubSpawn: CFrame
local toiletSpawn: CFrame? -- Studio only
local onPad: { [Player]: number } = {} -- player -> portal index they stand on

local function event(player: Player, kind: string, data: any?)
	Remotes.Get("Hub"):FireClient(player, kind, data)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function inHub(player: Player): boolean
	return player:GetAttribute("InHub") == true
end

-- Tell everyone in a portal where it's at, and update its sign.
local function refresh(p: Portal)
	local left = math.max(0, math.ceil(p.Deadline - os.clock()))
	if not p.Leader then
		p.Status.Text = "Step in to play!"
	elseif p.Size == 0 then
		p.Status.Text = `{p.Leader.DisplayName} is choosing...`
	elseif p.Launching then
		p.Status.Text = "FLUSHING!"
	else
		p.Status.Text = `{#p.Members}/{p.Size} players  \u{2022}  {left}s`
	end
	for _, m in p.Members do
		event(m, "Queue", {
			Portal = p.Index,
			Leader = p.Leader and p.Leader.UserId,
			Size = p.Size,
			Count = #p.Members,
			Left = left,
			Launching = p.Launching,
		})
	end
end

local function reset(p: Portal)
	for _, m in p.Members do
		event(m, "Queue", nil)
	end
	p.Leader = nil
	p.Size = 0
	table.clear(p.Members)
	p.Launching = false
	refresh(p)
end

-- Studio: walk into the toilet instead of teleporting.
local function enterToilet(player: Player)
	player:SetAttribute("InHub", false)
	local character = player.Character
	local root = rootOf(player)
	if character and root and toiletSpawn then
		local offset = Vector3.new(math.random(-10, 10), 0, math.random(-3, 3))
		character:PivotTo((toiletSpawn :: CFrame) + offset)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function launch(p: Portal)
	if p.Launching or not p.Leader then
		return
	end
	p.Launching = true
	refresh(p)
	local group = table.clone(p.Members)
	local leader = p.Leader :: Player
	for _, m in group do
		event(m, "Flush", nil)
	end
	task.delay(1.2, function()
		if PartyService.GetMode() == "Hub" then
			local ok, err = PartyService.SendGroup(group, leader.UserId)
			if not ok then
				for _, m in group do
					Remotes.Get("Notify"):FireClient(m, "Lobby", "Couldn't start", err or "Try again in a moment.")
				end
			end
		else
			for _, m in group do
				enterToilet(m)
			end
		end
		task.delay(if PartyService.GetMode() == "Hub" then 8 else 0.5, function()
			reset(p)
		end)
	end)
end

local function leave(player: Player)
	local index = onPad[player]
	onPad[player] = nil
	if not index then
		return
	end
	local p = portals[index]
	if p.Launching then
		return
	end
	local at = table.find(p.Members, player)
	if at then
		table.remove(p.Members, at)
	end
	event(player, "Queue", nil)
	if p.Leader == player then
		if #p.Members > 0 and p.Size > 0 then
			p.Leader = p.Members[1]
			Remotes.Get("Notify"):FireClient(p.Members[1], "Lobby", "You're the leader now", "You'll all go to your toilet.")
		else
			reset(p)
			return
		end
	end
	refresh(p)
end

local function enter(player: Player, index: number)
	local p = portals[index]
	onPad[player] = index
	if p.Launching then
		return
	end
	if not p.Leader then
		p.Leader = player
		p.Size = 0
		p.Members = { player }
		p.Deadline = os.clock() + 999
		event(player, "Pick", { Portal = index })
		refresh(p)
	elseif p.Size == 0 then
		Remotes.Get("Notify"):FireClient(player, "Lobby", "Hang on", `{(p.Leader :: Player).DisplayName} is picking the group size.`)
	elseif #p.Members < p.Size then
		table.insert(p.Members, player)
		if #p.Members >= p.Size then
			p.Deadline = math.min(p.Deadline, os.clock() + Config.Hub.FullCountdown)
		end
		refresh(p)
	else
		Remotes.Get("Notify"):FireClient(player, "Lobby", "This one's full", "Try another flush pipe!")
	end
end

-- Who is standing on which pad.
local function scan()
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local found: number? = nil
		if root and inHub(player) then
			for _, p in portals do
				local d = root.Position - p.Pad.Position
				if Vector2.new(d.X, d.Z).Magnitude < Config.Hub.PadRadius and d.Y > -2 and d.Y < 12 then
					found = p.Index
					break
				end
			end
		end
		local was = onPad[player]
		if was ~= found then
			if was then
				leave(player)
			end
			if found then
				enter(player, found)
			end
		end
	end
	for _, p in portals do
		if p.Leader and p.Size > 0 and not p.Launching and os.clock() >= p.Deadline then
			launch(p)
		end
	end
end

local function onAction(player: Player, action: any, arg: any): (boolean, string?)
	if action == "Pick" then
		local index = onPad[player]
		local p = index and portals[index]
		local size = tonumber(arg)
		if not p or p.Leader ~= player or p.Size ~= 0 or not size then
			return false, "Step on a portal first"
		end
		p.Size = math.clamp(math.floor(size), 1, Config.Lobby.MaxPlayers)
		p.Deadline = os.clock() + (if p.Size == 1 then 0 else Config.Hub.QueueSeconds)
		refresh(p)
		if p.Size == 1 then
			launch(p)
		end
		return true, nil
	elseif action == "Go" then
		local index = onPad[player]
		local p = index and portals[index]
		if not p or p.Leader ~= player or p.Size == 0 then
			return false, "Only the leader can start"
		end
		launch(p)
		return true, nil
	elseif action == "Leave" then
		-- Step back off the pad (the client walks you off too).
		local index = onPad[player]
		local p = index and portals[index]
		local root = rootOf(player)
		if p and root then
			local away = (root.Position - p.Pad.Position) * Vector3.new(1, 0, 1)
			if away.Magnitude < 0.5 then
				away = Vector3.new(0, 0, -1)
			end
			local spot = p.Pad.Position + away.Unit * (Config.Hub.PadRadius + 5) + Vector3.new(0, 3, 0)
			local character = player.Character :: Model
			character:PivotTo(CFrame.lookAt(spot, p.Pad.Position * Vector3.new(1, 0, 1) + Vector3.new(0, spot.Y, 0)))
		end
		leave(player)
		return true, nil
	elseif action == "Hub" then
		-- Studio: back to the hub from the toilet.
		if PartyService.GetMode() == "Studio" then
			player:SetAttribute("InHub", true)
			local character = player.Character
			if character then
				character:PivotTo(hubSpawn)
			end
			return true, nil
		end
		return false, "Not here"
	end
	return false, "Unknown action"
end

local function prompt(part: BasePart, text: string, kind: string)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = text
	pp.ObjectText = ""
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Default
	pp.Parent = part
	pp.Triggered:Connect(function(player)
		event(player, "Open", kind)
	end)
end

export type HubParts = {
	SpawnCFrame: CFrame,
	Portals: { { Index: number, Pad: BasePart, Status: TextLabel } },
	ShopBooth: BasePart,
	PlungerBooth: BasePart,
	SupportBooth: BasePart?,
	VIPStand: BasePart,
}

-- `seat` is the toilet's spawn when the toilet is in this server too.
function HubService.Init(hub: HubParts, seat: CFrame?)
	hubSpawn = hub.SpawnCFrame
	toiletSpawn = seat
	for _, built in hub.Portals do
		table.insert(portals, {
			Index = built.Index,
			Pad = built.Pad,
			Status = built.Status,
			Leader = nil,
			Size = 0,
			Members = {},
			Deadline = 0,
			Launching = false,
		})
	end
	prompt(hub.ShopBooth, "Open the Plunge Shop", "Shop")
	prompt(hub.PlungerBooth, "Better starting plungers", "Booth")
	prompt(hub.VIPStand, "Become a VIP", "VIP")
	if hub.SupportBooth then
		prompt(hub.SupportBooth, "Get a FREE plunger", "Support")
	end

	-- Everyone starts in the hub. In Studio, characters spawn on whichever
	-- spawn Roblox picks, so put hub players in the hub ourselves.
	local function onCharacter(player: Player, character: Model)
		if not inHub(player) then
			return
		end
		task.defer(function()
			if character.Parent then
				local offset = Vector3.new(math.random(-6, 6), 0, math.random(-2, 2))
				character:PivotTo(hubSpawn + offset)
			end
		end)
	end
	local function onPlayer(player: Player)
		player:SetAttribute("InHub", true)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
	end)

	Remotes.GetFunction("HubAction").OnServerInvoke = onAction

	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.25)
			scan()
			tick += 1
			if tick % 4 == 0 then
				for _, p in portals do
					if p.Leader and p.Size > 0 then
						refresh(p)
					end
				end
			end
		end
	end)
end

-- Fell out of the hub? Back to its spawn.
function HubService.ReturnIfLost(player: Player): boolean
	local root = rootOf(player)
	if inHub(player) and root and root.Position.Y < Config.Hub.Origin.Y - 30 then
		local character = player.Character :: Model
		character:PivotTo(hubSpawn)
		root.AssemblyLinearVelocity = Vector3.zero
		return true
	end
	return inHub(player)
end

return HubService
