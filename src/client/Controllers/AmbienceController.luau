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

-- What the air looks like in each area, deepest last. The camera's height
-- picks one, and the look blends smoothly towards it.
type Look = { Ambient: Color3, Exposure: number, Density: number, Haze: number, Offset: number, Color: Color3, Decay: Color3, Tint: Color3, Saturation: number }
local U = Config.Underground
local LOOKS: { { BelowY: number, Look: Look } } = {
	-- Pipe Junction: pale concrete in daylight from above, soft bright haze.
	{ BelowY = UNDERGROUND_BELOW_Y, Look = { Ambient = Color3.fromRGB(112, 114, 106), Exposure = 0.1, Density = 0.26, Haze = 1.2, Offset = 0, Color = Color3.fromRGB(214, 218, 208), Decay = Color3.fromRGB(150, 160, 150), Tint = Color3.fromRGB(255, 250, 240), Saturation = 0.05 } },
	-- Sewer: dark old brick, murky green-brown haze, warm lamps.
	{ BelowY = U.Junction.FloorY - 12, Look = { Ambient = Color3.fromRGB(62, 58, 50), Exposure = 0, Density = 0.28, Haze = 1.1, Offset = 0, Color = Color3.fromRGB(104, 106, 86), Decay = Color3.fromRGB(58, 60, 42), Tint = Color3.fromRGB(246, 240, 224), Saturation = -0.08 } },
	-- Caverns: a real cave. Little flat light (so the lamps, crystals and
	-- the shaft from the roof do the lighting and throw deep shadows), a
	-- cool damp haze that swallows the far walls, natural colours.
	{ BelowY = U.Caverns.CeilingY + 6, Look = { Ambient = Color3.fromRGB(40, 42, 54), Exposure = 0.05, Density = 0.3, Haze = 0.9, Offset = 0, Color = Color3.fromRGB(64, 76, 96), Decay = Color3.fromRGB(28, 32, 52), Tint = Color3.fromRGB(240, 244, 255), Saturation = 0.12 } },
	-- Deep Drainage: grim, rusty, smoky.
	{ BelowY = U.Deep.CeilingY + 6, Look = { Ambient = Color3.fromRGB(74, 66, 58), Exposure = 0.3, Density = 0.3, Haze = 1.2, Offset = 0, Color = Color3.fromRGB(116, 108, 98), Decay = Color3.fromRGB(70, 50, 38), Tint = Color3.fromRGB(242, 228, 214), Saturation = -0.12 } },
	-- The Bottom: warm, golden and mysterious.
	{ BelowY = U.Bottom.CeilingY + 6, Look = { Ambient = Color3.fromRGB(108, 88, 62), Exposure = 0.2, Density = 0.3, Haze = 1.4, Offset = 0, Color = Color3.fromRGB(222, 182, 112), Decay = Color3.fromRGB(140, 92, 40), Tint = Color3.fromRGB(255, 238, 206), Saturation = 0.15 } },
}

-- The hub: a polished indoor look. Less washed out than outdoors, warm
-- lamps against cool tiles, a touch more colour, and almost no haze, so
-- the shadows from the skylight and ceiling lamps read clearly.
local HUB_LOOK: Look = { Ambient = Color3.fromRGB(78, 86, 100), Exposure = -0.3, Density = 0.12, Haze = 0.2, Offset = 0, Color = Color3.fromRGB(215, 232, 245), Decay = Color3.fromRGB(160, 190, 215), Tint = Color3.fromRGB(255, 249, 240), Saturation = 0.14 }

local function inHub(p: Vector3): boolean
	local o = Config.Hub.Origin
	return math.abs(p.X - o.X) < 104 and math.abs(p.Z - o.Z) < 88 and p.Y > o.Y - 10 and p.Y < o.Y + 70
end

local function lookFor(y: number, base: Look): Look
	local pick = base
	for _, entry in LOOKS do
		if y < entry.BelowY then
			pick = entry.Look
		end
	end
	return pick
end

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
	local base: Look = {
		Ambient = Lighting.Ambient,
		Exposure = Lighting.ExposureCompensation,
		Density = if atmosphere then atmosphere.Density else 0,
		Haze = if atmosphere then atmosphere.Haze else 0,
		Offset = if atmosphere then atmosphere.Offset else 0,
		Color = if atmosphere then atmosphere.Color else Color3.new(1, 1, 1),
		Decay = if atmosphere then atmosphere.Decay else Color3.new(1, 1, 1),
		Tint = if color then color.TintColor else Color3.new(1, 1, 1),
		Saturation = if color then color.Saturation else 0,
	}
	local now: Look = table.clone(base)

	task.delay(2, findScrollers)

	-- Realistic shadows: every lamp, torch and glow in the levels casts
	-- real shadows (Future lighting), so pipes, railings and players throw
	-- shadows on the walls. Tiny glows (short range) are left out to keep
	-- it fast. Runs again for anything that streams in later.
	local function shadowLight(d: Instance)
		if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			local light = d :: any
			if light.Range >= 14 then
				light.Shadows = true
			end
		end
	end
	task.delay(3, function()
		for _, d in workspace:GetDescendants() do
			shadowLight(d)
		end
		workspace.DescendantAdded:Connect(shadowLight)
	end)

	-- Torch lights the server marked with a Flicker brightness waver like
	-- real fire (two noise waves, so it never repeats).
	local flickers: { { Light: PointLight, Base: number, Seed: number } } = {}
	local function checkFlicker(d: Instance)
		if d:IsA("PointLight") and d.Parent and d.Parent:GetAttribute("Flicker") then
			table.insert(flickers, { Light = d, Base = d.Parent:GetAttribute("Flicker") :: number, Seed = math.random() * 100 })
		end
	end
	task.delay(2, function()
		for _, d in workspace:GetDescendants() do
			checkFlicker(d)
		end
		workspace.DescendantAdded:Connect(checkFlicker)
		RunService.Heartbeat:Connect(function()
			local t = os.clock()
			for i = #flickers, 1, -1 do
				local f = flickers[i]
				if not f.Light.Parent then
					table.remove(flickers, i)
					continue
				end
				local n = math.noise(t * 2.3, f.Seed) * 0.6 + math.noise(t * 7.1, f.Seed + 50) * 0.4
				f.Light.Brightness = f.Base * (0.86 + n * 0.3)
			end
		end)
	end)

	-- Warning lights the server marked with a Blink period flash on and off.
	local blinkers: { BasePart } = {}
	local function checkBlink(d: Instance)
		if d:IsA("BasePart") and d:GetAttribute("Blink") then
			table.insert(blinkers, d)
		end
	end
	task.delay(2, function()
		for _, d in workspace:GetDescendants() do
			checkBlink(d)
		end
		workspace.DescendantAdded:Connect(checkBlink)
		while true do
			local now = os.clock()
			for i = #blinkers, 1, -1 do
				local part = blinkers[i]
				if not part.Parent then
					table.remove(blinkers, i)
					continue
				end
				local period = part:GetAttribute("Blink") :: number
				local on = (now % period) < period * 0.55
				part.Transparency = if on then 0 else 0.7
				local light = part:FindFirstChildWhichIsA("Light")
				if light then
					light.Enabled = on
				end
			end
			task.wait(0.1)
		end
	end)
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
		local target = if camera and inHub(camera.CFrame.Position) then HUB_LOOK else lookFor(if camera then camera.CFrame.Position.Y else 0, base)
		local k = 1 - math.exp(-2.5 * dt)
		now.Ambient = now.Ambient:Lerp(target.Ambient, k)
		Lighting.Ambient = now.Ambient
		now.Exposure += (target.Exposure - now.Exposure) * k
		now.Density += (target.Density - now.Density) * k
		now.Haze += (target.Haze - now.Haze) * k
		now.Offset += (target.Offset - now.Offset) * k
		now.Color = now.Color:Lerp(target.Color, k)
		now.Decay = now.Decay:Lerp(target.Decay, k)
		now.Tint = now.Tint:Lerp(target.Tint, k)
		now.Saturation += (target.Saturation - now.Saturation) * k
		Lighting.ExposureCompensation = now.Exposure
		if atmosphere then
			atmosphere.Density = now.Density
			atmosphere.Haze = now.Haze
			atmosphere.Offset = now.Offset
			atmosphere.Color = now.Color
			atmosphere.Decay = now.Decay
		end
		if color then
			color.TintColor = now.Tint
			color.Saturation = now.Saturation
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
