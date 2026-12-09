-- Runs on each player's computer.
-- Lives in StarterPlayer > StarterPlayerScripts > Client > Main.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

print(`[{Config.GameName}] Hello, {Players.LocalPlayer.Name}!`)
