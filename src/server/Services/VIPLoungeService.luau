--!strict
-- The VIP lounge toys on the tank lid. Only VIPs can reach the lounge, but
-- every toy checks again and offers the pass to anyone else.
--   * DJ booth: changes the song and the lounge's light colour for everyone
--   * Hot tub: a button that turns the bubble jets up for a while
--   * Confetti cannon: fires a burst of confetti
--   * Golden throne: a spotlight and sparkles while someone sits on it

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local PlayerDataService = require(script.Parent.PlayerDataService)
local ShopService = require(script.Parent.ShopService)

local VIPLoungeService = {}

-- Each vibe is a song and a light colour. Songs are free Creator Store
-- audio (DistroKid), playable in any experience.
local VIBES: { { Name: string, Color: Color3, Song: string } } = {
	{ Name = "ROYAL PURPLE", Color = Color3.fromRGB(190, 110, 255), Song = "rbxassetid://76934375776609" }, -- Midnight Mirror Glow
	{ Name = "PARTY PINK", Color = Color3.fromRGB(255, 90, 180), Song = "rbxassetid://76319745186597" }, -- Open the Mind (Club 54 Remix)
	{ Name = "OCEAN BLUE", Color = Color3.fromRGB(70, 170, 255), Song = "rbxassetid://106177149119412" }, -- Midnight Roller Rink
	{ Name = "GOLDEN HOUR", Color = Color3.fromRGB(255, 190, 70), Song = "rbxassetid://108714286388114" }, -- Sunrise Skating Rink
	{ Name = "TOXIC GREEN", Color = Color3.fromRGB(90, 255, 120), Song = "rbxassetid://135655070026997" }, -- Mirrorball Skyline
	{ Name = "FIRE RED", Color = Color3.fromRGB(255, 70, 60), Song = "rbxassetid://121387717334627" }, -- Cosmic Lady (Club 54 Remix)
}

local function allowed(player: Player): boolean
	if PlayerDataService.HasPass(player, "VIP") then
		return true
	end
	ShopService.Prompt(player, "VIP")
	return false
end

local function prompt(part: BasePart, action: string, object: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = part
	return p
end

local function ping(part: BasePart, pitch: number)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.6
	s.PlaybackSpeed = pitch
	s.Parent = part
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

-- Spin a round part forever around its own axis (half turns look seamless).
local function spin(part: BasePart, seconds: number, axis: CFrame)
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { CFrame = part.CFrame * axis }):Play()
end

local function setupDJ(lounge: Model, booth: Model)
	local desk = booth:FindFirstChild("Desk") :: BasePart?
	if not desk then
		return
	end
	for _, d in booth:GetDescendants() do
		if (d.Name == "Deck" or d.Name == "DeckLabel") and d:IsA("BasePart") then
			spin(d, 1.2, CFrame.Angles(math.pi, 0, 0))
		elseif d.Name == "DiscoBall" and d:IsA("BasePart") then
			spin(d, 4, CFrame.Angles(0, math.pi, 0))
		end
	end
	local sign = booth:FindFirstChild("VibeSign")
	local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
	local index = 1
	local last = 0
	-- The lounge's music, heard only up on the lounge.
	local music = Instance.new("Sound")
	music.Name = "LoungeMusic"
	music.SoundId = VIBES[1].Song
	music.Looped = true
	music.Volume = 0.55
	music.RollOffMode = Enum.RollOffMode.InverseTapered
	music.RollOffMinDistance = 25
	music.RollOffMaxDistance = 70
	music.Parent = desk
	music:Play()
	prompt(desk, "Change the vibe", "\u{1F3A7} DJ Booth").Triggered:Connect(function(player)
		if not allowed(player) or os.clock() - last < 1 then
			return
		end
		last = os.clock()
		index = index % #VIBES + 1
		local vibe = VIBES[index]
		for _, d in lounge:GetDescendants() do
			if d.Name == "MoodStrip" and d:IsA("BasePart") then
				TweenService:Create(d, TweenInfo.new(0.6), { Color = vibe.Color }):Play()
			elseif d.Name == "MoodLight" and d:IsA("Light") then
				TweenService:Create(d, TweenInfo.new(0.6), { Color = vibe.Color }):Play()
			end
		end
		if label then
			label.Text = `\u{1F3A7} {vibe.Name}`
		end
		music:Stop()
		music.SoundId = vibe.Song
		music.TimePosition = 0
		music:Play()
		ping(desk, 0.8 + index * 0.1)
	end)
end

local function setupTub(tub: Model)
	local button = tub:FindFirstChild("JetsButton") :: BasePart?
	local source = tub:FindFirstChild("BubbleSource")
	local bubbles = source and source:FindFirstChild("Bubbles") :: ParticleEmitter?
	local steam = source and source:FindFirstChild("Steam") :: ParticleEmitter?
	if not (button and bubbles and steam) then
		return
	end
	local on = false
	local p = prompt(button, "Turn on the jets", "\u{1F6C1} Hot Tub")
	p.Triggered:Connect(function(player)
		if on or not allowed(player) then
			return
		end
		on = true
		p.Enabled = false
		bubbles.Rate, bubbles.Speed = 90, NumberRange.new(4, 8)
		steam.Rate = 10
		button.Color = Color3.fromRGB(255, 90, 90)
		ping(button, 0.6)
		task.delay(15, function()
			bubbles.Rate, bubbles.Speed = 8, NumberRange.new(1.5, 3)
			steam.Rate = 3
			button.Color = Color3.fromRGB(80, 230, 140)
			p.Enabled = true
			on = false
		end)
	end)
end

local function setupCannon(cannon: Model)
	local base = cannon:FindFirstChild("CannonBase") :: BasePart?
	local barrel = cannon:FindFirstChild("Barrel") :: BasePart?
	local muzzle = cannon:FindFirstChild("Muzzle")
	local confetti = muzzle and muzzle:FindFirstChild("Confetti") :: ParticleEmitter?
	if not (base and barrel and confetti) then
		return
	end
	local rest = barrel.CFrame
	local last = 0
	prompt(base, "Fire confetti!", "\u{1F389} Confetti Cannon").Triggered:Connect(function(player)
		if not allowed(player) or os.clock() - last < 3 then
			return
		end
		last = os.clock()
		-- Emit() on the server doesn't reach players, so open the tap briefly.
		confetti.Rate = 450
		task.delay(0.5, function()
			confetti.Rate = 0
		end)
		ping(base, 1.6)
		barrel.CFrame = rest * CFrame.new(-0.8, 0, 0)
		TweenService:Create(barrel, TweenInfo.new(0.5, Enum.EasingStyle.Back), { CFrame = rest }):Play()
	end)
end

local function setupThrone(throne: Model)
	local seat = throne:FindFirstChild("ThroneSeat") :: Seat?
	local lamp = throne:FindFirstChild("ThroneSpot")
	local spot = lamp and lamp:FindFirstChildWhichIsA("SpotLight")
	local shine = seat and seat:FindFirstChild("Shine") :: ParticleEmitter?
	if not (seat and spot and shine) then
		return
	end
	local tag: BillboardGui? = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
		if tag then
			tag:Destroy()
			tag = nil
		end
		if player and not PlayerDataService.HasPass(player, "VIP") then
			hum.Sit = false
			ShopService.Prompt(player, "VIP")
			player = nil
		end
		spot.Enabled = player ~= nil
		shine.Enabled = player ~= nil
		if player then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromOffset(260, 50)
			gui.StudsOffsetWorldSpace = Vector3.new(0, 10, 0)
			gui.AlwaysOnTop = false
			gui.MaxDistance = 80
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			text.Font = Enum.Font.FredokaOne
			text.TextScaled = true
			text.TextColor3 = Color3.fromRGB(255, 220, 120)
			text.Text = `\u{1F451} {player.DisplayName}`
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 3
			stroke.Color = Color3.fromRGB(60, 20, 90)
			stroke.Parent = text
			text.Parent = gui
			gui.Parent = seat
			tag = gui
		end
	end)
end

function VIPLoungeService.Init()
	local extras = workspace:FindFirstChild("Extras")
	local lounge = extras and extras:FindFirstChild("VIPLounge") :: Model?
	if not lounge then
		return
	end
	local booth = lounge:FindFirstChild("DJBooth") :: Model?
	local tub = lounge:FindFirstChild("HotTub") :: Model?
	local cannon = lounge:FindFirstChild("ConfettiCannon") :: Model?
	local throne = lounge:FindFirstChild("Throne") :: Model?
	if booth then
		setupDJ(lounge, booth)
	end
	if tub then
		setupTub(tub)
	end
	if cannon then
		setupCannon(cannon)
	end
	if throne then
		setupThrone(throne)
	end
end

return VIPLoungeService
