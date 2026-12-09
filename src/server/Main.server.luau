-- Runs on the server. Lives in ServerScriptService > Server > Main.
-- If you see this message in Studio's Output window after pressing Play,
-- Rojo sync is working.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

print(`[{Config.GameName}] Server started. Rojo sync is working!`)
