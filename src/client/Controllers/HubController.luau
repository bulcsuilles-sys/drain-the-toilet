--!strict
-- The hub on the client: the "how many players?" picker, the portal queue
-- panel, the flush transition, the booths, spinning hub decor, hiding the
-- game-only HUD while you're in the hub, and the run timer in a game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local LoadingScreen = require(game:GetService("ReplicatedFirst"):WaitForChild("LoadingScreen")) :: any
local Kit = require(script.Parent.Parent.UI.Kit)

local K = Kit.Colors
local player = Players.LocalPlayer

local HubController = {}

local gui: ScreenGui
local picker: Frame
local queue: Frame
local queueText: TextLabel
local goButton: TextButton
local flash: Frame
local timer: Frame
local timerLabel: TextLabel
local hubBanner: Frame

local function act(action: string, arg: any?)
	task.spawn(function()
		local ok, err = pcall(function()
			return Remotes.GetFunction("HubAction"):InvokeServer(action, arg)
		end)
		if not ok then
			warn("[Hub]", err)
		end
	end)
end

local function isInHub(): boolean
	return player:GetAttribute("InHub") == true or Remotes.GetStateFolder():GetAttribute("Mode") == "Hub"
end

-- Game-only HUD bits (attribute GameOnly) stay hidden while in the hub.
local hidden: { [GuiObject]: boolean } = {}
local function applyHub()
	local inHub = isInHub()
	for _, d in gui:GetDescendants() do
		if d:IsA("GuiObject") and d:GetAttribute("GameOnly") == true then
			if inHub then
				if d.Visible then
					hidden[d] = true
					d.Visible = false
				end
			elseif hidden[d] then
				hidden[d] = nil
				d.Visible = true
			end
		end
	end
	timer.Visible = not inHub
	hubBanner.Visible = inHub and not queue.Visible and not picker.Visible
end

-- "Step on a flush pipe" banner across the top while in the hub.
local function buildBanner()
	hubBanner = Kit.Frame(gui, K.Panel, 16)
	hubBanner.Name = "HubBanner"
	hubBanner.Size = UDim2.fromOffset(460, 62)
	hubBanner.AnchorPoint = Vector2.new(0.5, 0)
	hubBanner.Position = UDim2.new(0.5, 0, 0, 12)
	hubBanner.BackgroundTransparency = 0.1
	Kit.Stroke(hubBanner, 3, K.Stroke, true)
	local title = Kit.Label(hubBanner, "\u{1F6BD} STEP ON A FLUSH PIPE TO PLAY!", 24, K.Gold)
	title.Size = UDim2.new(1, -20, 0, 32)
	title.Position = UDim2.fromOffset(10, 4)
	local sub = Kit.Label(hubBanner, "Pick 1-4 players. Friends join on the same pad.", 15, K.Sub, Enum.Font.GothamBold)
	sub.Size = UDim2.new(1, -20, 0, 20)
	sub.Position = UDim2.fromOffset(10, 36)
end

local function buildPicker()
	picker = Kit.Frame(gui, K.Panel, 22)
	picker.Name = "PortalPicker"
	picker.Size = UDim2.fromOffset(460, 250)
	picker.AnchorPoint = Vector2.new(0.5, 0.5)
	picker.Position = UDim2.fromScale(0.5, 0.5)
	picker.Visible = false
	picker.ZIndex = 20
	Kit.Stroke(picker, 4, K.Stroke, true)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(70, 150, 230), Color3.fromRGB(30, 60, 130))
	grad.Parent = picker
	local title = Kit.Label(picker, "HOW MANY PLAYERS?", 32, K.Gold)
	title.Size = UDim2.new(1, 0, 0, 44)
	title.Position = UDim2.fromOffset(0, 14)
	local sub = Kit.Label(picker, "Your friends step onto the same pad to join you.", 15, K.Sub, Enum.Font.GothamBold)
	sub.Size = UDim2.new(1, 0, 0, 20)
	sub.Position = UDim2.fromOffset(0, 58)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -30, 0, 92)
	row.Position = UDim2.fromOffset(15, 88)
	row.Parent = picker
	local list = Kit.List(row, 12, true)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local colors = { K.Good, K.Blue, K.Gold, K.Pink }
	local faces = { "\u{1F464}", "\u{1F465}", "\u{1F465}", "\u{1F46A}" }
	for n = 1, 4 do
		local b = Kit.Button(row, `{n}\n{faces[n]}`, colors[n], UDim2.fromOffset(92, 92), function()
			picker.Visible = false
			act("Pick", n)
		end)
		b.TextSize = 30
		b.LayoutOrder = n
	end
	local cancel = Kit.Button(picker, "NOT NOW", K.Grey, UDim2.fromOffset(150, 40), function()
		picker.Visible = false
		act("Leave")
	end)
	cancel.AnchorPoint = Vector2.new(0.5, 1)
	cancel.Position = UDim2.new(0.5, 0, 1, -14)
end

local function buildQueue()
	queue = Kit.Frame(gui, K.Panel, 18)
	queue.Name = "PortalQueue"
	queue.Size = UDim2.fromOffset(480, 74)
	queue.AnchorPoint = Vector2.new(0.5, 1)
	queue.Position = UDim2.new(0.5, 0, 1, -24)
	queue.Visible = false
	queue.ZIndex = 20
	Kit.Stroke(queue, 3, K.Stroke, true)
	queueText = Kit.Label(queue, "", 22)
	queueText.Size = UDim2.new(1, -250, 1, 0)
	queueText.Position = UDim2.fromOffset(16, 0)
	queueText.TextXAlignment = Enum.TextXAlignment.Left
	goButton = Kit.Button(queue, "GO!", K.Good, UDim2.fromOffset(100, 52), function()
		act("Go")
	end)
	goButton.AnchorPoint = Vector2.new(1, 0.5)
	goButton.Position = UDim2.new(1, -124, 0.5, 0)
	local leave = Kit.Button(queue, "LEAVE", K.Red, UDim2.fromOffset(100, 52), function()
		act("Leave")
	end)
	leave.AnchorPoint = Vector2.new(1, 0.5)
	leave.Position = UDim2.new(1, -12, 0.5, 0)
end

local function buildFlash()
	flash = Instance.new("Frame")
	flash.Name = "FlushTransition"
	flash.Size = UDim2.fromScale(1.2, 1.2)
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.BackgroundColor3 = Color3.fromRGB(40, 150, 220)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 50
	flash.Visible = false
	flash.Parent = gui
	local label = Kit.Label(flash, "FLUSHING...", 60, Color3.new(1, 1, 1))
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 0.2)
	label.Position = UDim2.fromScale(0, 0.4)
	label.ZIndex = 51
	label.TextTransparency = 1
end

local function flushTransition()
	flash.Visible = true
	flash.Rotation = 0
	local label = flash:FindFirstChild("Text") :: TextLabel
	TweenService:Create(flash, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { BackgroundTransparency = 0, Rotation = 20 }):Play()
	TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 0 }):Play()
	-- The full-screen loading screen covers the trip (it rides along
	-- through the teleport). If the trip never happens, take it down.
	task.delay(0.8, function()
		LoadingScreen.Show()
		LoadingScreen.SetProgress(0.1)
		task.delay(20, function()
			if player:GetAttribute("InHub") ~= false then
				LoadingScreen.Hide()
			end
		end)
	end)
	task.delay(2.4, function()
		TweenService:Create(flash, TweenInfo.new(0.8), { BackgroundTransparency = 1, Rotation = 0 }):Play()
		TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		task.delay(0.8, function()
			flash.Visible = false
		end)
	end)
end

local function buildTimer()
	timer = Kit.Frame(gui, K.Panel, 14)
	timer.Name = "RunTimer"
	timer.Size = UDim2.fromOffset(120, 40)
	timer.AnchorPoint = Vector2.new(0, 0)
	timer.Position = UDim2.new(0.5, 268, 0, 12)
	timer.BackgroundTransparency = 0.12
	Kit.Stroke(timer, 3, K.Stroke, true)
	timerLabel = Kit.Label(timer, "\u{23F1} 0:00", 20)
	timerLabel.Size = UDim2.fromScale(1, 1)
	local state = Remotes.GetStateFolder()
	local function update()
		local t = (state:GetAttribute("RunTime") :: number?) or 0
		local h, m, s = t // 3600, (t % 3600) // 60, t % 60
		timerLabel.Text = if h > 0 then string.format("\u{23F1} %d:%02d:%02d", h, m, s) else string.format("\u{23F1} %d:%02d", m, s)
		timerLabel.TextColor3 = if state:GetAttribute("Timed") == false then K.Sub else K.Text
	end
	state:GetAttributeChangedSignal("RunTime"):Connect(update)
	state:GetAttributeChangedSignal("Timed"):Connect(update)
	update()
end

local function onEvent(kind: string, data: any)
	if kind == "Pick" then
		queue.Visible = false
		picker.Visible = true
		hubBanner.Visible = false
		Kit.Pop(picker)
	elseif kind == "Queue" then
		if not data then
			queue.Visible = false
			picker.Visible = false
			return
		end
		if data.Size == 0 then
			return
		end
		picker.Visible = false
		queue.Visible = true
		local leader = data.Leader == player.UserId
		if data.Launching then
			queueText.Text = "\u{1F300} Flushing you down..."
		elseif data.Count >= data.Size then
			queueText.Text = `Full! Leaving in {data.Left}s`
		else
			queueText.Text = `Players {data.Count}/{data.Size}  \u{2022}  {data.Left}s`
		end
		goButton.Visible = leader and not data.Launching
	elseif kind == "Flush" then
		queue.Visible = false
		picker.Visible = false
		flushTransition()
	elseif kind == "Open" then
		local Menus = require(script.Parent.Parent.UI.Menus) :: any
		local Profile = require(script.Parent.ProfileController) :: any
		if data == "Shop" then
			Menus.Open("Shop")
		elseif data == "Booth" then
			Menus.Open("Booth")
		elseif data == "Support" then
			Menus.Open("Support")
		elseif data == "VIP" then
			Profile.Action("Buy", "VIP")
		end
	end
end

-- Hub decor with a Spin attribute turns slowly (portal swirls, the crown).
local function spinDecor()
	local spinning: { { Part: BasePart, Speed: number, Base: CFrame } } = {}
	local function scan()
		table.clear(spinning)
		local hub = workspace:FindFirstChild("Hub")
		if not hub then
			return
		end
		for _, d in hub:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Spin") then
				table.insert(spinning, { Part = d, Speed = d:GetAttribute("Spin") :: number, Base = d.CFrame })
			end
		end
	end
	task.spawn(function()
		workspace:WaitForChild("Hub", 60)
		task.wait(2)
		scan()
	end)
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		for _, s in spinning do
			-- Cylinders run along X, so spin about their own X axis.
			s.Part.CFrame = s.Base * CFrame.Angles(t * s.Speed, 0, 0)
		end
	end)
end

function HubController.Start(hudGui: ScreenGui)
	gui = hudGui
	pcall(function()
		game:GetService("TeleportService"):SetTeleportGui(LoadingScreen.Create())
	end)
	buildPicker()
	buildQueue()
	buildFlash()
	buildTimer()
	buildBanner()
	Remotes.Get("Hub").OnClientEvent:Connect(onEvent)
	player:GetAttributeChangedSignal("InHub"):Connect(function()
		applyHub()
		if not isInHub() then
			queue.Visible = false
			picker.Visible = false
		end
	end)
	-- Things the HUD shows later (or turns back on) get hidden too.
	gui.DescendantAdded:Connect(function(d)
		if d:IsA("GuiObject") and d:GetAttribute("GameOnly") == true and isInHub() then
			task.defer(applyHub)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if isInHub() then
				applyHub()
			end
		end
	end)
	applyHub()
	spinDecor()
end

return HubController
