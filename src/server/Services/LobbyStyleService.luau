--!strict
-- Lobby customisation bought in the shop's Lobby tab, shown only in the
-- owner's own lobby (to everyone in it): toilet colour, water style,
-- golden pipes, lighting theme, music and how players arrive.
--
-- What the lobby shows is kept in the lobby's save (PartyService), so it
-- stays the same while the owner is away. Whenever the owner is here, it
-- follows what they have equipped.
--
-- Also runs the VIP lounge pads.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Style = require(ReplicatedStorage.Shared.Style)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PartyService = require(script.Parent.PartyService)
local ShopService = require(script.Parent.ShopService)
local Build = require(script.Parent.Parent.World.Build)

local LobbyStyleService = {}

local SLOTS = { "Toilet", "Water", "Pipes", "Theme", "Music", "Entrance" }
local W = Config.World

local TOILETS: { [string]: { Main: Color3, Shade: Color3, Material: Enum.Material, Reflectance: number } } = {
	ToiletGold = { Main = Color3.fromRGB(255, 200, 70), Shade = Color3.fromRGB(220, 160, 40), Material = Enum.Material.Foil, Reflectance = 0.15 },
	ToiletMidnight = { Main = Color3.fromRGB(34, 34, 46), Shade = Color3.fromRGB(170, 176, 190), Material = Enum.Material.SmoothPlastic, Reflectance = 0.25 },
	ToiletBubblegum = { Main = Color3.fromRGB(255, 160, 205), Shade = Color3.fromRGB(240, 110, 170), Material = Enum.Material.SmoothPlastic, Reflectance = 0.15 },
}

local THEMES: { [string]: { ClockTime: number, Brightness: number, OutdoorAmbient: Color3, ShiftTop: Color3 } } = {
	ThemeNight = { ClockTime = 0.5, Brightness = 1.2, OutdoorAmbient = Color3.fromRGB(70, 80, 130), ShiftTop = Color3.fromRGB(150, 170, 255) },
	ThemeSunset = { ClockTime = 17.7, Brightness = 2.2, OutdoorAmbient = Color3.fromRGB(150, 110, 100), ShiftTop = Color3.fromRGB(255, 170, 110) },
	ThemeParty = { ClockTime = 20.5, Brightness = 1, OutdoorAmbient = Color3.fromRGB(110, 70, 140), ShiftTop = Color3.fromRGB(255, 120, 220) },
}

local current: { [string]: string } = {}
local defaultLighting: { ClockTime: number, Brightness: number, OutdoorAmbient: Color3, ShiftTop: Color3 }? = nil
local partyLights: Folder? = nil
local pipes: Model? = nil
local music: Sound? = nil

---------------------------------------------------------------------------
-- Each slot
---------------------------------------------------------------------------

local function applyToilet(key: string?)
	local toilet = workspace:FindFirstChild("GiantToilet")
	if not toilet then
		return
	end
	local look = key and TOILETS[key]
	for _, d in toilet:GetDescendants() do
		if d:IsA("BasePart") then
			-- Remember the original look the first time.
			if d:GetAttribute("BaseColor") == nil then
				if d.Color ~= Style.Colors.Porcelain and d.Color ~= Style.Colors.PorcelainShade then
					continue
				end
				d:SetAttribute("BaseColor", d.Color)
				d:SetAttribute("BaseMaterial", d.Material.Name)
				d:SetAttribute("BaseVariant", d.MaterialVariant)
				d:SetAttribute("BaseReflectance", d.Reflectance)
				d:SetAttribute("IsShade", d.Color == Style.Colors.PorcelainShade)
			end
			if look then
				d.Color = if d:GetAttribute("IsShade") then look.Shade else look.Main
				d.Material = look.Material
				d.MaterialVariant = ""
				d.Reflectance = look.Reflectance
			else
				d.Color = d:GetAttribute("BaseColor") :: Color3
				d.Material = (Enum.Material :: any)[d:GetAttribute("BaseMaterial") :: string]
				d.MaterialVariant = d:GetAttribute("BaseVariant") :: string
				d.Reflectance = d:GetAttribute("BaseReflectance") :: number
			end
		end
	end
end

local function applyPipes(key: string?)
	if pipes then
		pipes:Destroy()
		pipes = nil
	end
	if key ~= "PipesGolden" then
		return
	end
	local model = Instance.new("Model")
	model.Name = "GoldenPipes"
	local gold = Color3.fromRGB(255, 200, 70)
	local frontZ = W.BowlCenter.Z + W.SeatOuterRadius + 14
	local z = frontZ + W.TankDepth / 2
	local top = W.BowlCenter.Y - 24 + W.TankHeight - 30
	for _, side in { -1, 1 } do
		local x = W.BowlCenter.X + side * (W.TankWidth / 2 + 22)
		Build.UprightCylinder("Riser", Vector3.new(x, W.FloorY + top / 2, z), 6, top, gold, model, Enum.Material.Foil)
		Build.Part({ Name = "Elbow", Shape = Enum.PartType.Ball, Size = Vector3.one * 13, CFrame = CFrame.new(x, W.FloorY + top, z), Color = gold, Material = Enum.Material.Foil, Parent = model })
		Build.Part({ Name = "IntoTank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 12, 12), CFrame = CFrame.new(x - side * 11, W.FloorY + top, z), Color = gold, Material = Enum.Material.Foil, Parent = model })
		for _, y in { 20, 90, 160 } do
			Build.Part({ Name = "Flange", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.5, 15, 15), CFrame = CFrame.new(x, W.FloorY + y, z) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(230, 170, 50), Material = Enum.Material.Foil, Parent = model })
		end
		local valve = Build.Part({ Name = "Valve", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 16, 16), CFrame = CFrame.new(x, W.FloorY + 60, z - 9) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(210, 40, 50), Material = Enum.Material.SmoothPlastic, Parent = model })
		local sparkle = Instance.new("Sparkles")
		sparkle.SparkleColor = gold
		sparkle.Parent = valve
	end
	model.Parent = workspace
	pipes = model
end

local function applyTheme(key: string?)
	local base = defaultLighting
	if not base then
		base = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient, ShiftTop = Lighting.ColorShift_Top }
		defaultLighting = base
	end
	local theme = (key and THEMES[key]) or (base :: any)
	Lighting.ClockTime = theme.ClockTime
	Lighting.Brightness = theme.Brightness
	Lighting.OutdoorAmbient = theme.OutdoorAmbient
	Lighting.ColorShift_Top = theme.ShiftTop
	Lighting:SetAttribute("Theme", key or "")

	if partyLights then
		partyLights:Destroy()
		partyLights = nil
	end
	if key == "ThemeParty" then
		-- Coloured spotlights sweeping over the toilet (the client spins them).
		local folder = Instance.new("Folder")
		folder.Name = "PartyLights"
		local colors = { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 230, 80), Color3.fromRGB(120, 255, 120) }
		for i, color in colors do
			local angle = i / #colors * math.pi * 2
			local holder = Build.Part({
				Name = "DiscoLamp",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 10,
				CFrame = CFrame.lookAt(W.BowlCenter + Vector3.new(math.cos(angle) * 170, 260, math.sin(angle) * 170), W.BowlCenter),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = folder,
			})
			holder:SetAttribute("Disco", i)
			local spot = Instance.new("SpotLight")
			spot.Color = color
			spot.Brightness = 6
			spot.Range = 300
			spot.Angle = 35
			spot.Face = Enum.NormalId.Front
			spot.Parent = holder
		end
		folder.Parent = workspace
		partyLights = folder
	end
end

local function applyMusic(key: string?)
	local id = key and Shop.Music[key]
	if not id or id == "" then
		if music then
			music:Destroy()
			music = nil
		end
		return
	end
	if not music then
		local sound = Instance.new("Sound")
		sound.Name = "LobbyMusic"
		sound.Looped = true
		sound.Volume = 0.35
		sound.Parent = SoundService
		music = sound
	end
	local sound = music :: Sound
	if sound.SoundId ~= id then
		sound.SoundId = id
		sound:Play()
	end
end

local function apply(style: { [string]: string })
	local state = Remotes.GetStateFolder()
	if style.Toilet ~= current.Toilet then
		applyToilet(style.Toilet)
	end
	if style.Pipes ~= current.Pipes then
		applyPipes(style.Pipes)
	end
	if style.Theme ~= current.Theme then
		applyTheme(style.Theme)
	end
	if style.Music ~= current.Music then
		applyMusic(style.Music)
	end
	-- The client draws these.
	state:SetAttribute("WaterStyle", style.Water or "")
	state:SetAttribute("Entrance", style.Entrance or "")
	current = table.clone(style)
end

-- The owner's equipped lobby items (only ones they own).
local function ownerStyle(owner: Player): { [string]: string }?
	local d = PlayerDataService.Get(owner)
	if not d then
		return nil
	end
	local style = {}
	for _, slot in SLOTS do
		local key = d.Equipped[slot]
		if key and ShopService.Owns(owner, key) then
			style[slot] = key
		end
	end
	return style
end

local function same(a: { [string]: string }, b: { [string]: string }): boolean
	for _, slot in SLOTS do
		if a[slot] ~= b[slot] then
			return false
		end
	end
	return true
end

---------------------------------------------------------------------------
-- VIP lounge
---------------------------------------------------------------------------

local function hookVIP(pad: BasePart, lounge: CFrame, seat: CFrame)
	local cooldown: { [Player]: number } = {}
	local function touched(hit: BasePart, toLounge: boolean)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not character then
			return
		end
		local now = os.clock()
		if now - (cooldown[player] or 0) < 3 then
			return
		end
		cooldown[player] = now
		if toLounge and not PlayerDataService.HasPass(player, "VIP") then
			ShopService.Prompt(player, "VIP")
			return
		end
		local target = if toLounge then lounge else seat
		character:PivotTo(target + Vector3.new(math.random(-4, 4), 0, 0))
	end
	pad.Touched:Connect(function(hit)
		touched(hit, true)
	end)
	local extras = workspace:FindFirstChild("Extras")
	local loungeModel = extras and extras:FindFirstChild("VIPLounge")
	local back = loungeModel and loungeModel:FindFirstChild("ReturnPad") :: BasePart?
	if back then
		back.Touched:Connect(function(hit)
			touched(hit, false)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		cooldown[player] = nil
	end)
end

---------------------------------------------------------------------------

function LobbyStyleService.Init(vipPad: BasePart, loungeCFrame: CFrame, seatCFrame: CFrame)
	hookVIP(vipPad, loungeCFrame, seatCFrame)

	PartyService.OnOwner(function()
		apply(PartyService.GetSavedStyle())
	end)

	-- Follow the owner's equipped items while they're here.
	task.spawn(function()
		while true do
			task.wait(1)
			local ownerId = PartyService.GetOwnerId()
			local owner = ownerId ~= 0 and Players:GetPlayerByUserId(ownerId)
			if owner then
				local style = ownerStyle(owner)
				if style and not same(style, current) then
					PartyService.SetSavedStyle(style)
					apply(style)
				end
			end
		end
	end)
end

return LobbyStyleService
