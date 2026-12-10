--!strict
-- This player's saved data, as the server last sent it (coins, plungers,
-- upgrades, quests, purchases...). The menus read from here and redraw when
-- it changes. Also the one place that asks the server to do things.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local ProfileController = {}

local profile: { [string]: any }? = nil
local changed = Instance.new("BindableEvent")
local notifyHandler: ((kind: string, title: string, text: string) -> ())? = nil

ProfileController.Changed = changed.Event

function ProfileController.Get(): { [string]: any }?
	return profile
end

-- Asks the server to do something. Shows the server's message, if any.
function ProfileController.Action(name: string, ...: any): boolean
	local ok, success, message = pcall(function(...)
		return Remotes.GetFunction("Action"):InvokeServer(name, ...)
	end, ...)
	if not ok then
		success, message = false, "Couldn't reach the server"
	end
	if message and notifyHandler then
		notifyHandler(if success then "Info" else "Error", if success then "" else "Oops", message)
	end
	return success == true
end

function ProfileController.Party(name: string, arg: any?): boolean
	local ok, success, message = pcall(function()
		return Remotes.GetFunction("Party"):InvokeServer(name, arg)
	end)
	if not ok then
		success, message = false, "Couldn't reach the server"
	end
	if message and notifyHandler then
		notifyHandler(if success then "Info" else "Error", if success then "" else "Lobby", message)
	end
	return success == true
end

-- Shows a toast from the client itself.
function ProfileController.Notify(kind: string, title: string, text: string)
	if notifyHandler then
		notifyHandler(kind, title, text)
	end
end

function ProfileController.SetNotifier(handler: (kind: string, title: string, text: string) -> ())
	notifyHandler = handler
end

-- Seconds left on a timed boost (0 if none).
function ProfileController.BoostLeft(key: string): number
	local p = profile
	local ends = p and p.Boosts and p.Boosts[key]
	if type(ends) ~= "number" then
		return 0
	end
	return math.max(0, ends - workspace:GetServerTimeNow())
end

function ProfileController.Start()
	Remotes.Get("Profile").OnClientEvent:Connect(function(data)
		profile = data
		changed:Fire(data)
	end)
	-- In case the first copy arrived before we listened.
	task.delay(3, function()
		if not profile then
			Remotes.Get("Profile"):FireServer()
		end
	end)
	local _ = Players
end

return ProfileController
