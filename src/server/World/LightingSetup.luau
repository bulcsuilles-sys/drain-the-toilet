--!strict
-- Lighting and atmosphere: warm afternoon sun, soft haze, gentle bloom and a
-- little extra colour. This is most of what makes the game look "expensive".
-- Tweak these values live in Studio (Lighting service) while playing, then
-- copy the numbers you like back into this file.

local Lighting = game:GetService("Lighting")

local LightingSetup = {}

local function getOrCreate<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return (existing :: any) :: T
	end
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className :: any)
	inst.Name = name
	inst.Parent = Lighting
	return (inst :: any) :: T
end

function LightingSetup.Apply()
	-- Future lighting gives real shadows and shiny reflections. Technology can
	-- only be changed in Studio, so we try and fall back quietly.
	pcall(function()
		(Lighting :: any).Technology = Enum.Technology.Future
	end)

	Lighting.ClockTime = 14.6
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.4
	Lighting.ExposureCompensation = 0
	-- The bathroom is an indoor room lit by daylight: bright, warm-neutral
	-- fill so the white tiles and porcelain stay white, not sky blue.
	Lighting.Ambient = Color3.fromRGB(150, 146, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 166, 160)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 240, 220)
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ShadowSoftness = 0.25
	Lighting.GlobalShadows = true

	-- Clear out anything the template place came with, then add our own.
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") or child:IsA("Clouds") then
			if not child.Name:match("^DTT_") then
				child:Destroy()
			end
		end
	end

	local sky = getOrCreate("Sky", "DTT_Sky") :: Sky
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 8
	sky.StarCount = 0

	local atmosphere = getOrCreate("Atmosphere", "DTT_Atmosphere") :: Atmosphere
	atmosphere.Density = 0.08
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(240, 232, 220)
	atmosphere.Decay = Color3.fromRGB(200, 190, 176)
	atmosphere.Glare = 0
	atmosphere.Haze = 0.2

	local bloom = getOrCreate("BloomEffect", "DTT_Bloom") :: BloomEffect
	bloom.Intensity = 0.3
	bloom.Size = 24
	bloom.Threshold = 2

	local color = getOrCreate("ColorCorrectionEffect", "DTT_Color") :: ColorCorrectionEffect
	color.Saturation = 0.08
	color.Contrast = 0.1
	color.Brightness = 0
	color.TintColor = Color3.fromRGB(255, 250, 242)

	local rays = getOrCreate("SunRaysEffect", "DTT_SunRays") :: SunRaysEffect
	rays.Intensity = 0.05
	rays.Spread = 0.6

	-- Soft clouds drifting overhead (the bathroom has no ceiling).
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChild("DTT_Clouds") :: Clouds?
		if not clouds then
			local newClouds = Instance.new("Clouds")
			newClouds.Name = "DTT_Clouds"
			newClouds.Parent = terrain
			clouds = newClouds
		end
		if clouds then
			clouds.Cover = 0.55
			clouds.Density = 0.6
			clouds.Color = Color3.fromRGB(255, 255, 255)
		end
	end
end

return LightingSetup
