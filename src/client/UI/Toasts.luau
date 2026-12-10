--!strict
-- Little pop-up cards on the right: achievements, quests, purchases, finds,
-- and the server's answers ("Not enough coins"). They stack and fade out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Kit = require(script.Parent.Kit)

local Toasts = {}

local K = Kit.Colors
local holder: Frame

local KINDS: { [string]: { Icon: string, Color: Color3 } } = {
	Achievement = { Icon = "\u{1F3C6}", Color = K.Gold },
	Quest = { Icon = "\u{1F4DC}", Color = K.Pink },
	Purchase = { Icon = "\u{1F381}", Color = K.Robux },
	Unlock = { Icon = "\u{1F513}", Color = K.Gold },
	Sell = { Icon = "\u{1F4B0}", Color = K.Gold },
	Lobby = { Icon = "\u{1F465}", Color = K.Blue },
	Find = { Icon = "\u{1F50D}", Color = K.Good },
	Error = { Icon = "\u{26A0}", Color = K.Red },
	Info = { Icon = "\u{1F4AC}", Color = K.Blue },
}

local order = 0
function Toasts.Show(kind: string, title: string, text: string, color: Color3?)
	local def = KINDS[kind] or KINDS.Info
	order += 1
	local f = Kit.Frame(holder, K.Panel, 14)
	f.LayoutOrder = -order -- newest on top
	f.Size = UDim2.fromOffset(330, if title ~= "" then 70 else 48)
	f.BackgroundTransparency = 0.08
	local s = Kit.Stroke(f, 3, color or def.Color, true)
	local icon = Kit.Label(f, def.Icon, 26, nil, Enum.Font.GothamBold)
	icon.Size = UDim2.new(0, 46, 1, 0)
	local y = 6
	if title ~= "" then
		local t = Kit.Label(f, title, 19, color or def.Color)
		t.Size = UDim2.new(1, -56, 0, 24)
		t.Position = UDim2.fromOffset(48, 6)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextTruncate = Enum.TextTruncate.AtEnd
		y = 30
	end
	local body = Kit.Label(f, text, 14, K.Text, Enum.Font.GothamBold)
	body.Size = UDim2.new(1, -56, 1, -y - 4)
	body.Position = UDim2.fromOffset(48, y)
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = if title ~= "" then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	body.TextScaled = #text > 60
	Kit.Pop(f)
	task.delay(if kind == "Achievement" then 6 else 4, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(f, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(s, info, { Transparency = 1 }):Play()
		for _, d in f:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, info, { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, info, { Transparency = 1 }):Play()
			end
		end
		task.wait(0.45)
		f:Destroy()
	end)
	-- Never more than 5 at once.
	local cards = {}
	for _, c in holder:GetChildren() do
		if c:IsA("Frame") then
			table.insert(cards, c)
		end
	end
	if #cards > 5 then
		table.sort(cards, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		cards[1]:Destroy()
	end
end

function Toasts.Start(gui: ScreenGui)
	holder = Instance.new("Frame")
	holder.Name = "Toasts"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(330, 420)
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -16, 0, 70)
	holder.Parent = gui
	local layout = Kit.List(holder, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right

	Remotes.Get("Notify").OnClientEvent:Connect(function(kind: string, title: string, text: string)
		Toasts.Show(kind, title, text)
	end)
	Remotes.Get("Find").OnClientEvent:Connect(function(id: string, bagFull: boolean, value: number?, first: boolean?)
		if bagFull then
			Toasts.Show("Error", "Bag full!", "Sell your water at a Sell Station to keep plunging.")
			return
		end
		local def = Economy.GetFind(id)
		if not def then
			return
		end
		local color = Economy.RarityColor(def.Rarity)
		Toasts.Show("Find", (if first then "NEW! " else "") .. def.Name, `{def.Rarity} find, worth {Economy.Short(value or def.Value)} coins. Into the bag!`, color)
	end)
end

return Toasts
