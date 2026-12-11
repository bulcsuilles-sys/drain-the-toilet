-- Runs first, before anything else in the game loads. Replaces Roblox's
-- default loading screen with ours (the same one that came with us through
-- the teleport, if there was one) and keeps it up until the client says
-- it's ready (the "ClientReady" attribute). The toilet intro then takes
-- over, or it just fades out.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

local LoadingScreen = require(script.Parent:WaitForChild("LoadingScreen"))

ReplicatedFirst:RemoveDefaultLoadingScreen()
local arriving = TeleportService:GetArrivingTeleportGui()
local gui = LoadingScreen.Show(if arriving then arriving:Clone() else nil)
gui:SetAttribute("Progress", 0.05)

local player = Players.LocalPlayer
local started = os.clock()
-- Creep towards 90% while the game loads; the last 10% is the client.
while not game:IsLoaded() or player:GetAttribute("ClientReady") ~= true do
	task.wait(0.1)
	local loaded = if game:IsLoaded() then 0.55 else 0
	local creep = 1 - math.exp(-(os.clock() - started) / 6)
	local parts = workspace:GetAttribute("WorldParts")
	if typeof(parts) == "number" then
		gui:SetAttribute("Total", parts)
	end
	gui:SetAttribute("Progress", math.max((gui:GetAttribute("Progress") :: number) or 0, math.min(0.9, loaded + creep * 0.4)))
	if os.clock() - started > 90 then
		break
	end
end
-- The intro hides it itself once its camera is in place.
if player:GetAttribute("IntroPending") ~= true then
	LoadingScreen.Hide()
end
