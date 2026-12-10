--!strict
-- Comfort settings, in one place, so every effect asks the same gate:
--   Shake          screen shake and camera kicks
--   Flashes        white screen flashes (also capped at 3 a second)
--   ReducedMotion  fewer bouncing, spinning and flying things
--
-- Saved with your profile (as Flags, set through the "Setting" action), so
-- they follow you to every lobby. Default: everything on, motion full.
-- Vault: "Comfort Toggles - Flashes Damage Numbers and Hit-Stop",
-- "Motion Sensitivity and Camera Comfort".

local Comfort = {}

-- Flag names in the profile. A flag being set turns the thing OFF (or, for
-- ReducedMotion, ON), so old saves keep the defaults.
Comfort.Flags = {
	Shake = "NoShake",
	Flashes = "NoFlash",
	ReducedMotion = "ReducedMotion",
}

local current = { Shake = true, Flashes = true, ReducedMotion = false }
local flashTimes: { number } = {}
local changed = Instance.new("BindableEvent")
Comfort.Changed = changed.Event

function Comfort.Shake(): boolean
	return current.Shake
end

function Comfort.ReducedMotion(): boolean
	return current.ReducedMotion
end

-- True if a flash may play now: flashes on, and fewer than 3 in the last second.
function Comfort.TryFlash(): boolean
	if not current.Flashes then
		return false
	end
	local now = os.clock()
	for i = #flashTimes, 1, -1 do
		if now - flashTimes[i] > 1 then
			table.remove(flashTimes, i)
		end
	end
	if #flashTimes >= 3 then
		return false
	end
	table.insert(flashTimes, now)
	return true
end

function Comfort.Get(name: string): boolean
	return (current :: any)[name] == true
end

local function read(profile: any)
	local flags = if type(profile) == "table" and type(profile.Flags) == "table" then profile.Flags else {}
	local before = `{current.Shake}{current.Flashes}{current.ReducedMotion}`
	current.Shake = flags.NoShake ~= true
	current.Flashes = flags.NoFlash ~= true
	current.ReducedMotion = flags.ReducedMotion == true
	if before ~= `{current.Shake}{current.Flashes}{current.ReducedMotion}` then
		changed:Fire()
	end
end

function Comfort.Start(profile: any)
	read(profile.Get())
	profile.Changed:Connect(read)
end

return Comfort
