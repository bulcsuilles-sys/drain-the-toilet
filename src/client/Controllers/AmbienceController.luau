--!strict
-- Small touches that depend on where the camera is:
--   * underground, the air turns hazy and cool blue-teal (the bathroom's
--     sunny haze fades out), and exposure dips a little so the lamps don't
--     wash the colours out
--   * looping drips (and running water in the sewer) fade in underground
--   * textures marked with the attribute ScrollTexture (like the water
--     pouring out of pipes) scroll downwards so they look like they flow

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local AmbienceController = {}

local UNDERGROUND_BELOW_Y = Config.World.FloorY - 20
local SEWER_BELOW_Y = Config.Underground.Sewer.WallTopY + Config.Underground.Sewer.HalfWidth

local function loop(name: string): Sound?
	local def = Config.Ambience[name]
	if not def then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "Ambience" .. name
	sound.SoundId = def.Id
	sound.PlaybackSpeed = def.Speed
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()
	return sound
end

-- What the air looks like underground.
local UNDER = {
	Exposure = 0.15,
	Density = 0.3,
	Haze = 1.6,
	Offset = 0,
	Color = Color3.fromRGB(150, 176, 176),
	Decay = Color3.fromRGB(90, 110, 112),
	Tint = Color3.fromRGB(236, 242, 240),
	Saturation = 0.05,
}

local scrollers: { [Texture]: number } = {}
local blend = 0

local function findScrollers()
	for _, d in workspace:GetDescendants() do
		if d:IsA("Texture") and d.Parent and d.Parent:GetAttribute("ScrollTexture") then
			scrollers[d] = d.Parent:GetAttribute("ScrollTexture") :: number
		end
	end
end

function AmbienceController.Start()
	-- Wait for the server's lighting to arrive, then remember it.
	local atmosphere = Lighting:WaitForChild("DTT_Atmosphere", 10) :: Atmosphere?
	local color = Lighting:WaitForChild("DTT_Color", 10) :: ColorCorrectionEffect?
	local base = {
		Exposure = Lighting.ExposureCompensation,
		Density = if atmosphere then atmosphere.Density else 0,
		Haze = if atmosphere then atmosphere.Haze else 0,
		Offset = if atmosphere then atmosphere.Offset else 0,
		Color = if atmosphere then atmosphere.Color else UNDER.Color,
		Decay = if atmosphere then atmosphere.Decay else UNDER.Decay,
		Tint = if color then color.TintColor else Color3.new(1, 1, 1),
		Saturation = if color then color.Saturation else 0,
	}

	task.delay(2, findScrollers)
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Texture") then
			task.defer(function()
				if d.Parent and d.Parent:GetAttribute("ScrollTexture") then
					scrollers[d] = d.Parent:GetAttribute("ScrollTexture") :: number
				end
			end)
		end
	end)

	local drips = loop("Drips")
	local flow = loop("Flow")
	local sewerBlend = 0

	local lastBlend = -1
	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		local under = camera and camera.CFrame.Position.Y < UNDERGROUND_BELOW_Y
		blend += ((if under then 1 else 0) - blend) * (1 - math.exp(-3 * dt))
		local inSewer = camera and camera.CFrame.Position.Y < SEWER_BELOW_Y
		sewerBlend += ((if inSewer then 1 else 0) - sewerBlend) * (1 - math.exp(-2 * dt))
		if drips then
			drips.Volume = Config.Ambience.Drips.Volume * blend
		end
		if flow then
			flow.Volume = Config.Ambience.Flow.Volume * blend * (0.3 + 0.7 * sewerBlend)
		end
		if math.abs(blend - lastBlend) > 0.002 then
			lastBlend = blend
			local t = blend
			Lighting.ExposureCompensation = base.Exposure + (UNDER.Exposure - base.Exposure) * t
			if atmosphere then
				atmosphere.Density = base.Density + (UNDER.Density - base.Density) * t
				atmosphere.Haze = base.Haze + (UNDER.Haze - base.Haze) * t
				atmosphere.Offset = base.Offset + (UNDER.Offset - base.Offset) * t
				atmosphere.Color = base.Color:Lerp(UNDER.Color, t)
				atmosphere.Decay = base.Decay:Lerp(UNDER.Decay, t)
			end
			if color then
				color.TintColor = base.Tint:Lerp(UNDER.Tint, t)
				color.Saturation = base.Saturation + (UNDER.Saturation - base.Saturation) * t
			end
		end
		for texture, speed in scrollers do
			if texture.Parent then
				texture.OffsetStudsV -= speed * dt
			else
				scrollers[texture] = nil
			end
		end
	end)
end

return AmbienceController
