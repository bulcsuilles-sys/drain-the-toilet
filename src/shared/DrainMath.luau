--!strict
-- Shared maths for the water. Server and clients both use these, so they
-- always agree on where the water is and what shape it has.
--
-- The water is one level (a height, "water Y") that drops through every
-- area in turn. What the surface looks like depends on which area that
-- height is in (see ZoneAt): the round bowl, a narrow pipe, the round
-- Pipe Junction, or the long Sewer tunnel.

local Config = require(script.Parent.Config)

local DrainMath = {}

local W = Config.World
local U = Config.Underground
local Sewer = U.Sewer

export type ZoneKind = "Bowl" | "Circle" | "Box"
export type Zone = {
	Name: string,
	Kind: ZoneKind,
	Center: Vector3, -- Bowl / Circle: the middle (only X and Z matter)
	Radius: number, -- Circle only
	MinX: number, -- Box only
	MaxX: number, -- Box only
}

-- Where everything below the Sewer is centred (straight under its drain).
local DEEP_CENTER = Vector3.new(Sewer.DrainX, 0, W.BowlCenter.Z)
DrainMath.DeepCenter = DEEP_CENTER

local function circle(name: string, center: Vector3, radius: number): Zone
	return { Name = name, Kind = "Circle", Center = center, Radius = radius, MinX = 0, MaxX = 0 }
end

local BOWL_CENTER = Vector3.new(W.BowlCenter.X, 0, W.BowlCenter.Z)
local ZONES = {
	Bowl = { Name = "Bowl", Kind = "Bowl", Center = BOWL_CENTER, Radius = 0, MinX = 0, MaxX = 0 } :: Zone,
	DrainPipe = circle("DrainPipe", BOWL_CENTER, U.DrainPipeRadius),
	Junction = circle("Junction", BOWL_CENTER, U.Junction.Radius),
	Shaft = circle("Shaft", BOWL_CENTER, U.ShaftRadius),
	Sewer = { Name = "Sewer", Kind = "Box", Center = BOWL_CENTER, Radius = 0, MinX = Sewer.MinX, MaxX = Sewer.MaxX } :: Zone,
	Shaft2 = circle("Shaft2", DEEP_CENTER, U.ShaftRadius),
	Caverns = circle("Caverns", DEEP_CENTER, U.Caverns.Radius),
	Shaft3 = circle("Shaft3", DEEP_CENTER, U.ShaftRadius),
	Deep = circle("Deep", DEEP_CENTER, U.Deep.Radius),
	Shaft4 = circle("Shaft4", DEEP_CENTER, U.ShaftRadius),
	Bottom = circle("Bottom", DEEP_CENTER, U.Bottom.Radius),
}
DrainMath.Zones = ZONES

local SEWER_ROOF_Y = Sewer.WallTopY + Sewer.HalfWidth

-- Which area is the water in at this height?
function DrainMath.ZoneAt(y: number): Zone
	if y >= U.DrainPipeTopY then
		return ZONES.Bowl
	elseif y >= U.Junction.CeilingY then
		return ZONES.DrainPipe
	elseif y >= U.Junction.FloorY then
		return ZONES.Junction
	elseif y >= SEWER_ROOF_Y then
		return ZONES.Shaft
	elseif y >= Sewer.FloorY - 3 then
		return ZONES.Sewer
	elseif y >= U.Caverns.CeilingY then
		return ZONES.Shaft2
	elseif y >= U.Caverns.FloorY - 3 then
		return ZONES.Caverns
	elseif y >= U.Deep.CeilingY then
		return ZONES.Shaft3
	elseif y >= U.Deep.FloorY - 3 then
		return ZONES.Deep
	elseif y >= U.Bottom.CeilingY then
		return ZONES.Shaft4
	end
	return ZONES.Bottom
end

-- Radius of the bowl's inside at a given height (hemisphere).
function DrainMath.BowlRadiusAtY(y: number): number
	local d = W.BowlCenter.Y - y
	local r2 = W.BowlRadius * W.BowlRadius - d * d
	if r2 <= 0 then
		return 0
	end
	return math.sqrt(r2)
end

-- Half the width (along Z) of the sewer tunnel at a given height:
-- the round arch on top, straight walls, then the narrower channel.
function DrainMath.SewerHalfWidthAtY(y: number): number
	if y > Sewer.WallTopY then
		local d = y - Sewer.WallTopY
		return math.sqrt(math.max(Sewer.HalfWidth * Sewer.HalfWidth - d * d, 0))
	elseif y > Sewer.WalkwayY then
		return Sewer.HalfWidth
	end
	return Sewer.ChannelHalfWidth
end

-- For round zones: the radius of the water at this height.
function DrainMath.RadiusAt(zone: Zone, y: number): number
	if zone.Kind == "Bowl" then
		return DrainMath.BowlRadiusAtY(y)
	end
	return zone.Radius
end

-- Is this point (ignoring height) inside the water area at height y?
-- slack widens the area a little.
function DrainMath.IsOverWater(position: Vector3, y: number, slack: number): boolean
	local zone = DrainMath.ZoneAt(y)
	if zone.Kind == "Box" then
		return position.X >= zone.MinX - slack
			and position.X <= zone.MaxX + slack
			and math.abs(position.Z - W.BowlCenter.Z) <= DrainMath.SewerHalfWidthAtY(y) + slack
	end
	local flat = Vector3.new(position.X - zone.Center.X, 0, position.Z - zone.Center.Z)
	return flat.Magnitude <= DrainMath.RadiusAt(zone, y) + slack
end

-- Water height for a stage at a given progress (0 = full, 1 = drained).
function DrainMath.StageWaterY(stageIndex: number, progress: number): number
	local stage = Config.Stages[math.clamp(stageIndex, 1, #Config.Stages)]
	local p = math.clamp(progress, 0, 1)
	return stage.TopY + (stage.EndY - stage.TopY) * p
end

-- Water height from the lobby state attributes (see Remotes.GetStateFolder).
function DrainMath.WaterYFromState(state: Instance): number
	-- Fully drained: the water is gone, down the last drain.
	if state:GetAttribute("Phase") == "Drained" and state:GetAttribute("Stage") == #Config.Stages then
		return U.Bottom.FloorY - 8
	end
	local stage = (state:GetAttribute("Stage") :: number?) or 1
	local work = (state:GetAttribute("Work") :: number?) or 0
	local required = (state:GetAttribute("WorkRequired") :: number?) or Config.Stages[1].Work
	return DrainMath.StageWaterY(stage, work / math.max(required, 1))
end

-- Which level (stage index) a position is physically in, going by height.
-- The HUD uses it so the title names the place you are standing in, even
-- when the water has already moved on to a deeper stage.
function DrainMath.LevelAt(position: Vector3): number
	local y = position.Y
	if y >= U.DrainPipeTopY - 2 then
		return 1
	elseif y >= U.Junction.FloorY - 6 then
		return 2
	elseif y >= Sewer.FloorY - 6 then
		return 3
	elseif y >= U.Caverns.FloorY - 6 then
		return 4
	elseif y >= U.Deep.FloorY - 6 then
		return 5
	end
	return 6
end

-- Is a position in the water, close enough to plunge?
function DrainMath.IsInPlungeZone(position: Vector3, waterY: number, slack: number): boolean
	local P = Config.Plunge
	local dy = position.Y - waterY
	if dy > P.AboveSurface + slack or dy < -(P.BelowSurface + slack) then
		return false
	end
	return DrainMath.IsOverWater(position, waterY, P.EdgeSlack + slack)
end

-- Is a position inside the bowl (below the rim, within its radius)?
function DrainMath.IsInsideBowl(position: Vector3): boolean
	if position.Y > W.BowlCenter.Y + 4 then
		return false
	end
	local flat = Vector3.new(position.X - W.BowlCenter.X, 0, position.Z - W.BowlCenter.Z)
	return flat.Magnitude <= W.BowlRadius + 2
end

-- Is a position somewhere a player is allowed to be: in the bowl, down the
-- drain pipe, or anywhere underground?
function DrainMath.IsInPlayArea(position: Vector3): boolean
	if DrainMath.IsInsideBowl(position) then
		return true
	end
	local flat = Vector3.new(position.X - W.BowlCenter.X, 0, position.Z - W.BowlCenter.Z)
	if position.Y < W.BowlCenter.Y and flat.Magnitude <= U.DrainPipeRadius + 3 then
		return true -- falling down the drain pipe
	end
	return position.Y < W.FloorY - 8 and position.Y > W.VoidY
end

return DrainMath
