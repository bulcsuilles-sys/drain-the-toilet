--!strict
-- Shared maths for the water. Server and clients both use these, so they
-- always agree on where the water is.

local Config = require(script.Parent.Config)

local DrainMath = {}

local W = Config.World
local Water = Config.Water

function DrainMath.DepthForProgress(progress: number): number
	local p = math.clamp(progress, 0, 1)
	return Water.StartDepth + (Water.EndDepth - Water.StartDepth) * p
end

function DrainMath.WaterY(depth: number): number
	return W.BowlCenter.Y - depth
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

-- Is a position in the water, close enough to plunge?
function DrainMath.IsInPlungeZone(position: Vector3, waterY: number, slack: number): boolean
	local P = Config.Plunge
	local dy = position.Y - waterY
	if dy > P.AboveSurface + slack or dy < -(P.BelowSurface + slack) then
		return false
	end
	local flat = Vector3.new(position.X - W.BowlCenter.X, 0, position.Z - W.BowlCenter.Z)
	return flat.Magnitude <= DrainMath.BowlRadiusAtY(waterY) + P.EdgeSlack + slack
end

-- Is a position inside the bowl (below the rim, within its radius)?
function DrainMath.IsInsideBowl(position: Vector3): boolean
	if position.Y > W.BowlCenter.Y + 4 then
		return false
	end
	local flat = Vector3.new(position.X - W.BowlCenter.X, 0, position.Z - W.BowlCenter.Z)
	return flat.Magnitude <= W.BowlRadius + 2
end

return DrainMath
