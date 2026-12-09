--!strict
-- The lobby's shared drain progress. One server = one lobby = one toilet.
--
-- Everything the clients need to know is mirrored onto attributes of
-- ReplicatedStorage.LobbyState, so every player in the server always sees the
-- same water level.
--
-- Later phases slot in here:
--   Phase 3: each 1-4 player lobby gets its own reserved server, and this
--            state is loaded from / saved to a DataStore keyed by lobby id
--            (see Serialize / Load below).
--   Phase 2: "Work" keeps counting past the bowl into the drainage stages.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type Phase = "Draining" | "Drained" | "Refilling"

local LobbyService = {}

local state = {
	Work = 0,
	WorkRequired = Config.Drain.WorkRequired,
	Round = 1,
	Phase = "Draining" :: Phase,
}
-- Plunges per player this round (for contribution stats).
local contributions: { [number]: number } = {}

local milestoneListeners: { (milestone: number) -> () } = {}
local drainedListeners: { () -> () } = {}

local stateFolder: Folder

local function publish()
	stateFolder:SetAttribute("Work", state.Work)
	stateFolder:SetAttribute("WorkRequired", state.WorkRequired)
	stateFolder:SetAttribute("Round", state.Round)
	stateFolder:SetAttribute("Phase", state.Phase)
end

function LobbyService.Init()
	stateFolder = Remotes.GetStateFolder()
	publish()
end

function LobbyService.GetProgress(): number
	return math.clamp(state.Work / state.WorkRequired, 0, 1)
end

function LobbyService.GetPhase(): Phase
	return state.Phase
end

function LobbyService.OnMilestone(callback: (milestone: number) -> ())
	table.insert(milestoneListeners, callback)
end

function LobbyService.OnDrained(callback: () -> ())
	table.insert(drainedListeners, callback)
end

function LobbyService.GetContribution(player: Player): number
	return contributions[player.UserId] or 0
end

local function refill()
	state.Phase = "Refilling"
	state.Work = 0
	state.Round += 1
	table.clear(contributions)
	publish()
	-- Give the water a moment to rise before plunging starts again.
	task.wait(8)
	state.Phase = "Draining"
	publish()
end

-- Adds plunging work. Returns true if it counted.
function LobbyService.AddWork(amount: number, player: Player?): boolean
	if state.Phase ~= "Draining" or amount <= 0 then
		return false
	end
	local before = LobbyService.GetProgress()
	state.Work = math.min(state.Work + amount, state.WorkRequired)
	if player then
		contributions[player.UserId] = (contributions[player.UserId] or 0) + 1
	end
	local after = LobbyService.GetProgress()

	local step = Config.Drain.MilestoneEvery
	local crossedBefore = math.floor(before / step + 1e-6)
	local crossedAfter = math.floor(after / step + 1e-6)

	if after >= 1 then
		state.Phase = "Drained"
		publish()
		for _, callback in drainedListeners do
			task.spawn(callback)
		end
		task.delay(Config.Drain.RefillDelay, refill)
	else
		publish()
		if crossedAfter > crossedBefore then
			for _, callback in milestoneListeners do
				task.spawn(callback, crossedAfter * step)
			end
		end
	end
	return true
end

-- For Phase 3 saving. Keep this table plain so it fits in a DataStore.
function LobbyService.Serialize(): { [string]: any }
	return { Work = state.Work, Round = state.Round }
end

function LobbyService.Load(data: { [string]: any })
	state.Work = math.clamp(tonumber(data.Work) or 0, 0, state.WorkRequired)
	state.Round = tonumber(data.Round) or 1
	state.Phase = if state.Work >= state.WorkRequired then "Drained" else "Draining"
	publish()
end

return LobbyService
