--!strict
-- Small touches that depend on where the camera is:
--   * underground, exposure comes down a touch (the lamps are close to the
--     walls and would wash the colours out) and the outdoor haze thins out
--   * textures marked with the attribute ScrollTexture (like the water
--     pouring out of pipes) scroll downwards so they look like they flow

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local AmbienceController = {}

local UNDERGROUND_BELOW_Y = Config.World.FloorY - 20
local UNDERGROUND_EXPOSURE = -0.2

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
	local baseExposure = Lighting.ExposureCompensation
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local baseDensity = atmosphere and atmosphere.Density or 0
	local baseHaze = atmosphere and atmosphere.Haze or 0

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

	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		local under = camera and camera.CFrame.Position.Y < UNDERGROUND_BELOW_Y
		blend += ((if under then 1 else 0) - blend) * (1 - math.exp(-3 * dt))
		Lighting.ExposureCompensation = baseExposure + UNDERGROUND_EXPOSURE * blend
		if atmosphere then
			atmosphere.Density = baseDensity * (1 - 0.8 * blend)
			atmosphere.Haze = baseHaze * (1 - blend)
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
