--!strict
-- The gates between stages: the grate in the bottom of the bowl, and the
-- grate in the Pipe Junction floor. A gate stays shut while its stage is
-- draining, then bursts open (bars flying down the hole) once the stage is
-- cleared, so players can follow the water down.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local LobbyService = require(script.Parent.LobbyService)

local GateService = {}

type GateInfo = { Model: Model, Parts: { BasePart }, Transparency: { [BasePart]: number }, Open: boolean }
local gates: { [number]: GateInfo } = {}

local function find(stage: number): GateInfo?
	local name = Config.Stages[stage] and Config.Stages[stage].Gate
	if not name then
		return nil
	end
	local existing = gates[stage]
	if existing and existing.Model.Parent then
		return existing
	end
	local model = workspace:FindFirstChild(name, true)
	if not model or not model:IsA("Model") then
		warn(`[GateService] No gate model called {name} for stage {stage}`)
		return nil
	end
	local info: GateInfo = { Model = model, Parts = {}, Transparency = {}, Open = false }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(info.Parts, part)
			info.Transparency[part] = part.Transparency
		end
	end
	gates[stage] = info
	return info
end

-- Where a stage's gate is (for effects). nil if it has none.
function GateService.GetPosition(stage: number): Vector3?
	local info = find(stage)
	return if info then info.Model:GetPivot().Position else nil
end

function GateService.SetOpen(stage: number, open: boolean, burst: boolean?)
	local info = find(stage)
	if not info or info.Open == open then
		return
	end
	info.Open = open
	for _, part in info.Parts do
		if open and burst and part.Transparency < 1 then
			-- A loose copy goes tumbling down the hole.
			local debris = part:Clone()
			debris.Anchored = false
			debris.CanCollide = true
			debris.CanQuery = false
			debris.Parent = workspace
			debris.AssemblyLinearVelocity = Vector3.new(math.random(-14, 14), -math.random(20, 50), math.random(-14, 14))
			debris.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
			Debris:AddItem(debris, 6)
		end
		part.Transparency = if open then 1 else info.Transparency[part]
		part.CanCollide = not open
		part.CanQuery = not open
		part.CanTouch = not open
	end
end

function GateService.Init()
	for stage = 1, #Config.Stages do
		find(stage)
	end
	LobbyService.OnGateOpen(function(stage)
		GateService.SetOpen(stage, true, true)
	end)
	LobbyService.OnStageSet(function(current)
		for stage = 1, #Config.Stages do
			GateService.SetOpen(stage, stage < current, false)
		end
	end)
end

return GateService
