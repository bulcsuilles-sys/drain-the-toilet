--!strict
-- Fastest full drains, for everyone, everywhere.
--
-- When a toilet is fully drained, every player in that server gets the run
-- time (LobbyService's run timer) as a result. Their best time is kept in
-- their profile (Stats.BestRun) and in the "FastestRuns_v1" OrderedDataStore
-- (userId -> best seconds), which the hub's board reads, quickest first.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local LeaderboardService = {}

local store: OrderedDataStore? = nil
local names: { [number]: string } = {}

local function getStore(): OrderedDataStore?
	if store then
		return store
	end
	local ok, result = pcall(function()
		local name = Config.Runs.StoreName .. (if RunService:IsStudio() then "_Studio" else "")
		return DataStoreService:GetOrderedDataStore(name)
	end)
	if ok then
		store = result
	else
		warn("[Leaderboard] No DataStore access:", result)
	end
	return store
end

function LeaderboardService.Format(seconds: number): string
	seconds = math.floor(seconds)
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

-- A player finished a full drain in `seconds`.
function LeaderboardService.Record(player: Player, seconds: number)
	local whole = math.max(math.floor(seconds), 1)
	local best = PlayerDataService.Get(player) and (PlayerDataService.Get(player) :: any).Stats.BestRun
	local isBest = not best or best <= 0 or whole < best
	if isBest then
		local d = PlayerDataService.Get(player)
		if d then
			d.Stats.BestRun = whole
			PlayerDataService.Changed(player)
		end
	end
	Remotes.Get("Notify"):FireClient(
		player,
		"Run",
		if isBest then "\u{23F1} NEW BEST TIME!" else "\u{23F1} Run finished",
		`Full drain in {LeaderboardService.Format(whole)}` .. (if best and best > 0 and not isBest then `  (best {LeaderboardService.Format(best)})` else "")
	)
	local s = getStore()
	if not s then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			(s :: OrderedDataStore):UpdateAsync(tostring(player.UserId), function(old)
				if type(old) == "number" and old > 0 and old <= whole then
					return nil -- keep the faster one
				end
				return whole
			end)
		end)
		if not ok then
			warn("[Leaderboard] Saving run failed:", err)
		end
	end)
end

-- The toilet in this server was just fully drained.
function LeaderboardService.RunFinished(seconds: number, timed: boolean)
	if not timed then
		return
	end
	if seconds < Config.Runs.MinSeconds and not RunService:IsStudio() then
		return
	end
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InHub") ~= true then
			LeaderboardService.Record(player, seconds)
		end
	end
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(name) == "string" then
		names[userId] = name
		return name
	end
	return "Plunger" .. userId
end

-- Top runs, quickest first: { { UserId, Name, Seconds } }.
function LeaderboardService.Top(count: number): { { UserId: number, Name: string, Seconds: number } }?
	local s = getStore()
	if not s then
		return nil
	end
	local ok, pages = pcall(function()
		return (s :: OrderedDataStore):GetSortedAsync(true, count, 1)
	end)
	if not ok then
		warn("[Leaderboard] Reading the board failed:", pages)
		return nil
	end
	local out = {}
	for _, entry in (pages :: DataStorePages):GetCurrentPage() do
		local userId = tonumber(entry.key) or 0
		table.insert(out, { UserId = userId, Name = nameOf(userId), Seconds = entry.value })
	end
	return out
end

-- Keep a board's rows up to date (the hub's big sign).
function LeaderboardService.Drive(rows: { TextLabel }, note: TextLabel)
	task.spawn(function()
		while true do
			local top = LeaderboardService.Top(#rows)
			for i, row in rows do
				local e = top and top[i]
				if e then
					row.Text = `{i}.  {e.Name}   <font color="#FFFFFF">\u{2022}</font>   {LeaderboardService.Format(e.Seconds)}`
				else
					row.Text = `{i}.  ---`
				end
			end
			if not top then
				note.Text = "Leaderboard is waking up..."
			elseif #top == 0 then
				note.Text = "Nobody has drained the whole toilet yet. Be the first!"
			else
				note.Text = "Drain the whole toilet to get on the board!"
			end
			task.wait(Config.Runs.RefreshSeconds)
		end
	end)
end

return LeaderboardService
