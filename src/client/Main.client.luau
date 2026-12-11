-- Client entry point. Lives in StarterPlayer > StarterPlayerScripts > Client > Main.
-- Starts the water, the UI, the effects, the plunger, the treasures and
-- the ambience, in that order.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)

local Controllers = script.Parent.Controllers
local Water = require(Controllers.WaterController)
local Effects = require(Controllers.EffectsController)
local Plunger = require(Controllers.PlungerController)
local Treasures = require(Controllers.TreasureController)
local Ambience = require(Controllers.AmbienceController)
local Hazards = require(Controllers.HazardController)
local Profile = require(Controllers.ProfileController)
local Cosmetics = require(Controllers.CosmeticsController)
local Comfort = require(Controllers.Comfort)
local Swim = require(Controllers.SwimController)
local HUD = require(script.Parent.UI.HUD)
local Menus = require(script.Parent.UI.Menus)
local Toasts = require(script.Parent.UI.Toasts)
local BoostBar = require(script.Parent.UI.BoostBar)
local DevPanel = require(script.Parent.UI.DevPanel)
local Juice = require(script.Parent.UI.Juice)
local Offers = require(script.Parent.UI.Offers)
local TreasureReveal = require(script.Parent.UI.TreasureReveal)
local Hub = require(Controllers.HubController)
local Underwater = require(Controllers.UnderwaterController)
local Music = require(Controllers.MusicController)
local Intro = require(Controllers.IntroController)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

Music.Start()

-- The login greeting, with the song dipped under it.
local function greet()
	Music.Duck(5)
	Effects.PlaySound("Login")
end

-- A hub server has no toilet: start only what the hub uses.
local state = Remotes.GetStateFolder()
local waited = 0
while state:GetAttribute("Mode") == nil and waited < 5 do
	waited += task.wait(0.1)
end
if state:GetAttribute("Mode") == "Hub" then
	Profile.Start()
	HUD.Start(Water, Plunger)
	Comfort.Start(Profile)
	Juice.Start(HUD.GetGui(), HUD.GetCoinPanel(), HUD.BumpCoins)
	Toasts.Start(HUD.GetGui())
	Profile.SetNotifier(Toasts.Show)
	Menus.Start(HUD.GetGui(), Profile)
	BoostBar.Start(HUD.GetGui(), Profile, Menus)
	DevPanel.Start(HUD.GetGui())
	Hub.Start(HUD.GetGui())
	task.spawn(Cosmetics.Start)
	task.delay(1.5, greet)
	Players.LocalPlayer:SetAttribute("ClientReady", true)
	print(`[{Config.GameName}] Hub ready. Pick a flush pipe!`)
	return
end

Profile.Start()
Water.Start()
HUD.Start(Water, Plunger)
Comfort.Start(Profile)
Juice.Start(HUD.GetGui(), HUD.GetCoinPanel(), HUD.BumpCoins)
Toasts.Start(HUD.GetGui())
TreasureReveal.Start(HUD.GetGui())
Profile.SetNotifier(Toasts.Show)
Menus.Start(HUD.GetGui(), Profile)
BoostBar.Start(HUD.GetGui(), Profile, Menus)
Offers.Start(HUD.GetGui(), Profile, Menus)
DevPanel.Start(HUD.GetGui())
Effects.Start(HUD, Water)
Plunger.Start(HUD, Effects, Water)
Swim.Start(Water)
Underwater.Start(Water)
task.spawn(Treasures.Start)
task.spawn(Ambience.Start)
task.spawn(Hazards.Start)
task.spawn(Cosmetics.Start)
Hub.Start(HUD.GetGui())

-- The water intro: in a toilet server when you arrive; in Studio each
-- time you leave the hub through a flush pipe.
local function playIntro()
	task.spawn(Intro.Play, Water.SetIntroY)
end
if state:GetAttribute("Mode") == "Lobby" then
	Players.LocalPlayer:SetAttribute("IntroPending", true)
	playIntro()
	task.delay(18, greet)
else
	Players.LocalPlayer:GetAttributeChangedSignal("InHub"):Connect(function()
		if Players.LocalPlayer:GetAttribute("InHub") == false then
			playIntro()
		end
	end)
	task.delay(1.5, greet)
end
Players.LocalPlayer:SetAttribute("ClientReady", true)
print(`[{Config.GameName}] Client ready. Go plunge!`)
