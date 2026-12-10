--!strict
-- The lobby's shared drain progress. One server = one lobby = one toilet.
--
-- The water drops through the stages in Config.Stages, one at a time:
--   Draining  -> plunging adds Work to the current stage
--   Cleared   -> the stage is drained; its gate bursts open, then the water
--                rushes down into the next stage (Stage + 1, Draining)
--   Drained   -> the last stage is done: the toilet is empty, the Throne
--                Vault at the bottom is open, and it stays that way
--   Refilling -> only when the lobby owner chooses to flush again (a new
--                round): back to stage 1, everyone flushed up to the seat
--
-- Everything the clients need is mirrored onto attributes of
-- ReplicatedStorage.LobbyState, so every player sees the same water.
--
-- Each 1-4 player lobby is its own server; LobbyStore loads and saves this
-- state (Serialize / Load below) so progress survives everyone leaving.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type Phase = "Draining" | "Cleared" | "Drained" | "Refilling"

local LobbyService = {}

local state = {
	Stage = 1,
	Work = 0,
	Round = 1,
	Phase = "Draining" :: Phase,
	-- The run timer: seconds spent draining this round (only while someone
	-- is in the server). Timed is false for a run that started before
	-- timing existed, so it can't go on the leaderboard.
	RunTime = 0,
	Timed = true,
}
-- Plunges per player this round (for contribution stats).
local contributions: { [number]: number } = {}

local milestoneListeners: { (milestone: number) -> () } = {}
local clearedListeners: { (stage: number) -> () } = {}
local gateListeners: { (stage: number) -> () } = {}
local drainedListeners: { () -> () } = {}
local refillListeners: { () -> () } = {}
local stageSetListeners: { (stage: number) -> () } = {}
local stageChangedListeners: { (stage: number) -> () } = {}
local publishedStage = 0

local stateFolder: Folder

local function required(): number
	return Config.Stages[state.Stage].Work
end

local function publish()
	stateFolder:SetAttribute("Stage", state.Stage)
	stateFolder:SetAttribute("StageCount", #Config.Stages)
	stateFolder:SetAttribute("Work", state.Work)
	stateFolder:SetAttribute("WorkRequired", required())
	stateFolder:SetAttribute("Round", state.Round)
	stateFolder:SetAttribute("Phase", state.Phase)
	stateFolder:SetAttribute("RunTime", math.floor(state.RunTime))
	stateFolder:SetAttribute("Timed", state.Timed)
	if state.Stage ~= publishedStage then
		publishedStage = state.Stage
		for _, callback in stageChangedListeners do
			task.spawn(callback, state.Stage)
		end
	end
end

-- The lobby moved to a different stage (for any reason).
function LobbyService.OnStageChanged(callback: (stage: number) -> ())
	table.insert(stageChangedListeners, callback)
end

local function fire(listeners: { any }, ...)
	for _, callback in listeners do
		task.spawn(callback, ...)
	end
end

function LobbyService.GetProgress(): number
	return math.clamp(state.Work / required(), 0, 1)
end

function LobbyService.GetStage(): number
	return state.Stage
end

function LobbyService.GetPhase(): Phase
	return state.Phase
end

function LobbyService.OnMilestone(callback: (milestone: number) -> ())
	table.insert(milestoneListeners, callback)
end

-- A stage was just drained (its gate opens a moment later).
function LobbyService.OnStageCleared(callback: (stage: number) -> ())
	table.insert(clearedListeners, callback)
end

-- The gate at the bottom of a stage should burst open now.
function LobbyService.OnGateOpen(callback: (stage: number) -> ())
	table.insert(gateListeners, callback)
end

-- The last stage was drained.
function LobbyService.OnDrained(callback: () -> ())
	table.insert(drainedListeners, callback)
end

-- Everything is about to flood again from stage 1.
function LobbyService.OnRefill(callback: () -> ())
	table.insert(refillListeners, callback)
end

-- The stage was set directly (loaded, refilled, or a Studio test jump):
-- gates above it should be open and the rest closed, without fanfare.
function LobbyService.OnStageSet(callback: (stage: number) -> ())
	table.insert(stageSetListeners, callback)
end

function LobbyService.GetContribution(player: Player): number
	return contributions[player.UserId] or 0
end

local function refill()
	state.Phase = "Refilling"
	state.Stage = 1
	state.Work = 0
	state.Round += 1
	state.RunTime = 0
	state.Timed = true
	table.clear(contributions)
	publish()
	fire(refillListeners)
	fire(stageSetListeners, 1)
	-- Give the water a moment to rise before plunging starts again.
	task.wait(10)
	state.Phase = "Draining"
	publish()
end

local function clearStage()
	local cleared = state.Stage
	state.Phase = "Cleared"
	publish()
	fire(clearedListeners, cleared)

	if cleared >= #Config.Stages then
		state.Phase = "Drained"
		publish()
		fire(drainedListeners)
		return
	end

	task.delay(Config.Drain.GateOpenDelay, function()
		if state.Stage == cleared and state.Phase == "Cleared" then
			fire(gateListeners, cleared)
		end
	end)
	task.delay(Config.Drain.NextStageDelay, function()
		if state.Stage == cleared and state.Phase == "Cleared" then
			state.Stage = cleared + 1
			state.Work = 0
			state.Phase = "Draining"
			publish()
		end
	end)
end

-- Adds plunging work. Returns true if it counted.
function LobbyService.AddWork(amount: number, player: Player?): boolean
	if state.Phase ~= "Draining" or amount <= 0 then
		return false
	end
	local before = LobbyService.GetProgress()
	state.Work = math.min(state.Work + amount, required())
	if player then
		contributions[player.UserId] = (contributions[player.UserId] or 0) + 1
	end
	local after = LobbyService.GetProgress()

	if after >= 1 then
		clearStage()
		return true
	end

	publish()
	local step = Config.Drain.MilestoneEvery
	local crossedBefore = math.floor(before / step + 1e-6)
	local crossedAfter = math.floor(after / step + 1e-6)
	if crossedAfter > crossedBefore then
		fire(milestoneListeners, crossedAfter * step)
	end
	return true
end

-- Start a new round from a fully drained toilet (the owner's choice).
function LobbyService.FlushAgain(): boolean
	if state.Phase ~= "Drained" then
		return false
	end
	task.spawn(refill)
	return true
end

function LobbyService.GetRound(): number
	return state.Round
end

-- Overall progress through every stage, 0..1 (for menus and saving).
function LobbyService.GetTotalProgress(): number
	local total, done = 0, 0
	for i, stage in Config.Stages do
		total += stage.Work
		if i < state.Stage or state.Phase == "Drained" then
			done += stage.Work
		elseif i == state.Stage then
			done += state.Work
		end
	end
	return math.clamp(done / math.max(total, 1), 0, 1)
end

-- For saving. Keep this table plain so it fits in a DataStore.
function LobbyService.Serialize(): { [string]: any }
	return { Stage = state.Stage, Work = state.Work, Round = state.Round, Drained = state.Phase == "Drained", RunTime = state.RunTime, Timed = state.Timed }
end

function LobbyService.Load(data: { [string]: any })
	state.Stage = math.clamp(math.floor(tonumber(data.Stage) or 1), 1, #Config.Stages)
	state.Work = math.clamp(tonumber(data.Work) or 0, 0, required())
	state.Round = tonumber(data.Round) or 1
	state.Phase = if data.Drained == true and state.Stage == #Config.Stages then "Drained" else "Draining"
	if type(data.RunTime) == "number" then
		state.RunTime = data.RunTime
		state.Timed = data.Timed ~= false
	else
		-- Saved before runs were timed: only a fresh toilet can be timed.
		state.RunTime = 0
		state.Timed = state.Stage == 1 and state.Work == 0 and state.Phase ~= "Drained"
	end
	publish()
	-- Listeners check GetPhase() to see if it loaded fully drained.
	fire(stageSetListeners, state.Stage)
end

-- Studio-only shortcut for testing: set the attribute DevJump on
-- ReplicatedStorage.LobbyState to "stage,progress" (for example "2,0.5")
-- from the command bar and the water jumps straight there. A progress of
-- 1 (for example "1,1") clears that stage, gate burst and all.
local function listenForDevJump()
	if not RunService:IsStudio() then
		return
	end
	stateFolder:GetAttributeChangedSignal("DevJump"):Connect(function()
		local value = stateFolder:GetAttribute("DevJump")
		if typeof(value) ~= "string" or value == "" then
			return
		end
		local stageText, progressText = string.match(value, "^%s*(%d+)%s*,?%s*([%d%.]*)")
		local stage = math.clamp(tonumber(stageText) or 1, 1, #Config.Stages)
		local progress = tonumber(progressText) or 0
		state.Stage = stage
		state.Work = required() * math.clamp(progress, 0, 0.999)
		state.Phase = "Draining"
		publish()
		fire(stageSetListeners, stage)
		stateFolder:SetAttribute("DevJump", "")
		-- "2,1" clears stage 2 for real: gate burst and all.
		if progress >= 1 then
			state.Work = required()
			clearStage()
		end
	end)
end

-- Seconds this run has taken so far, and whether it counts for the board.
function LobbyService.GetRunTime(): number
	return state.RunTime
end
function LobbyService.IsTimed(): boolean
	return state.Timed
end

function LobbyService.Init()
	stateFolder = Remotes.GetStateFolder()
	publish()
	listenForDevJump()
	-- Run timer: counts while the water is going down and someone is here.
	local Players = game:GetService("Players")
	local shown = -1
	RunService.Heartbeat:Connect(function(dt)
		local playing = false
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("InHub") ~= true then -- (Studio: the hub is in the same server)
				playing = true
				break
			end
		end
		if (state.Phase == "Draining" or state.Phase == "Cleared") and playing then
			state.RunTime += dt
			local whole = math.floor(state.RunTime)
			if whole ~= shown then
				shown = whole
				stateFolder:SetAttribute("RunTime", whole)
			end
		end
	end)
end

return LobbyService
