--!strict
-- Makes the lost treasures bob and turn slowly so they catch the eye, and
-- hides the ones this player has already found (the server keeps the list
-- in the player's "Treasures" attribute).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TreasureController = {}

local player = Players.LocalPlayer

type Entry = { Model: Model, Base: CFrame, Phase: number, Hidden: boolean }
local entries: { [string]: Entry } = {}
local clock = 0

local function found(): { [string]: boolean }
	local list = (player:GetAttribute("Treasures") :: string?) or ""
	local set = {}
	for id in string.gmatch(list, "[^,]+") do
		set[id] = true
	end
	return set
end

local function setHidden(entry: Entry, hidden: boolean)
	if entry.Hidden == hidden then
		return
	end
	entry.Hidden = hidden
	for _, d in entry.Model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if hidden then 1 else 0
		elseif d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d.Enabled = not hidden
		end
	end
end

local function refresh()
	local set = found()
	for id, entry in entries do
		setHidden(entry, set[id] == true)
	end
end

local function track(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("TreasureId")
	if typeof(id) ~= "string" then
		return
	end
	-- Wait until all its parts have streamed in.
	task.wait(0.5)
	entries[id] = { Model = model, Base = model:GetPivot(), Phase = math.random() * math.pi * 2, Hidden = false }
	refresh()
end

function TreasureController.Start()
	local folder = workspace:WaitForChild("Treasures")
	for _, child in folder:GetChildren() do
		task.spawn(track, child)
	end
	folder.ChildAdded:Connect(track)
	player:GetAttributeChangedSignal("Treasures"):Connect(refresh)

	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		for _, entry in entries do
			if entry.Hidden or not entry.Model.Parent then
				continue
			end
			local t = clock + entry.Phase
			entry.Model:PivotTo(entry.Base * CFrame.new(0, 1.2 + math.sin(t * 1.6) * 0.5, 0) * CFrame.Angles(0, math.sin(t * 0.5) * 0.6, 0))
		end
	end)
end

return TreasureController
