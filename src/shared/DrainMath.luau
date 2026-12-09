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
	Radius: number, -- Circle only
	MinX: number, -- Box only
	MaxX: number, -- Box only
}

local ZONES = {
	Bowl = { Name = "Bowl", Kind = "Bowl", Radius = 0, MinX = 0, MaxX = 0 } :: Zone,
	DrainPipe = { Name = "DrainPipe", Kind = "Circle", Radius = U.DrainPipeRadius, MinX = 0, MaxX = 0 } :: Zone,
	Junction = { Name = "Junction", Kind = "Circle", Radius = U.Junction.Radius, MinX = 0, MaxX = 0 } :: Zone,
	Shaft = { Name = "Shaft", Kind = "Circle", Radius = U.ShaftRadius, MinX = 0, MaxX = 0 } :: Zone,
	Sewer = { Name = "Sewer", Kind = "Box", Radius = 0, MinX = Sewer.MinX, MaxX = Sewer.MaxX } :: Zone,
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
	end
	return ZONES.Sewer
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
	local flat = Vector3.new(position.X - W.BowlCenter.X, 0, position.Z - W.BowlCenter.Z)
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
	local stage = (state:GetAttribute("Stage") :: number?) or 1
	local work = (state:GetAttribute("Work") :: number?) or 0
	local required = (state:GetAttribute("WorkRequired") :: number?) or Config.Stages[1].Work
	return DrainMath.StageWaterY(stage, work / math.max(required, 1))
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
