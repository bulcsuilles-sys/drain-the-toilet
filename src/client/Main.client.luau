-- Client entry point. Lives in StarterPlayer > StarterPlayerScripts > Client > Main.
-- Starts the water, the UI, the effects, the plunger, the treasures and
-- the ambience, in that order.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Controllers = script.Parent.Controllers
local Water = require(Controllers.WaterController)
local Effects = require(Controllers.EffectsController)
local Plunger = require(Controllers.PlungerController)
local Treasures = require(Controllers.TreasureController)
local Ambience = require(Controllers.AmbienceController)
local Hazards = require(Controllers.HazardController)
local HUD = require(script.Parent.UI.HUD)

Water.Start()
HUD.Start(Water, Plunger)
Effects.Start(HUD, Water)
Plunger.Start(HUD, Effects, Water)
task.spawn(Treasures.Start)
task.spawn(Ambience.Start)
task.spawn(Hazards.Start)

print(`[{Config.GameName}] Client ready. Go plunge!`)
