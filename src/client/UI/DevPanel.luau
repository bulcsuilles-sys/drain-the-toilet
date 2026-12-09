--!strict
-- Studio only: a small DEV panel (bottom left) to look around every level
-- without draining it. Buttons 1-6 jump the water to the start of that
-- stage and drop you in. "Clear" finishes the current stage (gate burst
-- and all). "Drained" empties the whole toilet and opens the Throne Vault.
-- Never shows in the real game.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)

local DevPanel = {}

local function jump(value: string)
	pcall(function()
		Remotes.GetFunction("Action"):InvokeServer("DevJump", value)
	end)
end

function DevPanel.Start(gui: ScreenGui)
	if not RunService:IsStudio() then
		return
	end
	local K = Kit.Colors
	local panel = Kit.Frame(gui, K.Panel, 12)
	panel.Name = "DevPanel"
	panel.Size = UDim2.fromOffset(300, 74)
	panel.AnchorPoint = Vector2.new(0, 1)
	panel.Position = UDim2.new(0, 16, 1, -16)
	panel.BackgroundTransparency = 0.2
	Kit.Stroke(panel, 2, K.Pink, true)
	local title = Kit.Label(panel, "DEV (Studio only)", 13, K.Pink)
	title.Size = UDim2.new(1, 0, 0, 18)
	title.Position = UDim2.fromOffset(0, 2)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -12, 0, 44)
	row.Position = UDim2.fromOffset(6, 24)
	row.Parent = panel
	local layout = Kit.List(row, 4, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	for i = 1, #Config.Stages do
		local b = Kit.Button(row, tostring(i), K.Blue, UDim2.fromOffset(30, 40), function()
			jump(`{i},0`)
		end)
		b.LayoutOrder = i
		b.TextSize = 18
	end
	local clear = Kit.Button(row, "Clear", K.Gold, UDim2.fromOffset(46, 40), function()
		local stage = (Remotes.GetStateFolder():GetAttribute("Stage") :: number?) or 1
		jump(`{stage},1`)
	end)
	clear.LayoutOrder = 20
	clear.TextSize = 13
	local drained = Kit.Button(row, "Drain all", K.Good, UDim2.fromOffset(50, 40), function()
		jump(`{#Config.Stages},1`)
	end)
	drained.LayoutOrder = 21
	drained.TextSize = 12
end

return DevPanel
