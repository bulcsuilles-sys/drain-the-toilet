--!strict
-- The background song: very quiet, looping forever, in every place the
-- player goes. It fades out while a lobby's bought music (LobbyMusic) is
-- playing, and dips under the login greeting so the voice is clear.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local MusicController = {}

local duckUntil = 0

-- Lowers the song for a few seconds (used for the login greeting).
function MusicController.Duck(seconds: number)
	duckUntil = math.max(duckUntil, os.clock() + seconds)
end

function MusicController.Start()
	local def = Config.Music
	if not def or def.Id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "BackgroundMusic"
	sound.SoundId = def.Id
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()

	local level = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local lobby = SoundService:FindFirstChild("LobbyMusic") :: Sound?
		local target = def.Volume
		if lobby and lobby.IsPlaying then
			target = 0
		elseif os.clock() < duckUntil then
			target = def.Volume * 0.3
		end
		level += (target - level) * (1 - math.exp(-2.5 * dt))
		sound.Volume = level
		-- Never let it stop (a looped Sound can end if it failed to load
		-- at first and loaded later).
		if not sound.IsPlaying and sound.IsLoaded then
			sound:Play()
		end
	end)
end

return MusicController
