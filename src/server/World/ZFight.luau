--!strict
-- Z-fighting: two faces in the same plane, facing the same way and
-- overlapping, flicker as the camera moves. The builders make a lot of
-- rings and tubes out of overlapping panels, so this finds every such pair
-- after the world is built and pulls one of the two faces in by a hair
-- (Inset studs), which is invisible but stops the flicker.
-- Vault: "Parts Unions and MeshParts" (offset coplanar faces 0.01-0.05).
--
-- Checks blocks and the flat ends of cylinders. Skips invisible parts and
-- parts with the NoZCheck attribute.
--
-- In Studio, while playing (Server view), the command bar can report what's
-- left:  require(game.ServerScriptService.Server.World.ZFight).Report()

local ZFight = {}

local EPS_PLANE = 0.004 -- faces closer than this count as the same plane
local MIN_AREA = 0.02 -- overlaps smaller than this (studs²) don't show
local INSET = 0.02 -- how far a face is pulled in

type Face = {
	part: BasePart,
	axis: number, -- 1 = X, 2 = Y, 3 = Z (part space)
	sign: number,
	n: Vector3,
	d: number,
	c: Vector3,
	u: Vector3,
	v: Vector3,
	hu: number,
	hv: number,
	round: boolean,
}
export type Pair = { a: Face, b: Face, area: number }

local function bucketKey(n: Vector3, d: number): (string, number)
	return string.format("%d,%d,%d", math.round(n.X * 1000), math.round(n.Y * 1000), math.round(n.Z * 1000)), math.round(d * 100)
end

local function collect(part: BasePart, add: (Face) -> ())
	if part.Transparency >= 0.99 or part:GetAttribute("NoZCheck") or not part:IsA("Part") then
		return
	end
	local cf, s = part.CFrame, part.Size / 2
	local axes = { cf.RightVector, cf.UpVector, -cf.LookVector }
	local half = { s.X, s.Y, s.Z }
	local shape = part.Shape
	if shape == Enum.PartType.Block then
		for i = 1, 3 do
			local j, k = (i % 3) + 1, ((i + 1) % 3) + 1
			for _, sign in { 1, -1 } do
				local n = axes[i] * sign
				local c = cf.Position + n * half[i]
				add({ part = part, axis = i, sign = sign, n = n, d = n:Dot(c), c = c, u = axes[j], v = axes[k], hu = half[j], hv = half[k], round = false })
			end
		end
	elseif shape == Enum.PartType.Cylinder then
		local r = math.min(s.Y, s.Z)
		for _, sign in { 1, -1 } do
			local n = axes[1] * sign
			local c = cf.Position + n * s.X
			add({ part = part, axis = 1, sign = sign, n = n, d = n:Dot(c), c = c, u = axes[2], v = axes[3], hu = r, hv = r, round = true })
		end
	end
end

-- Overlap area of two faces in the same plane, sampled on a grid over the
-- smaller one (works for rotated rectangles and discs).
local function overlapArea(a: Face, b: Face): number
	local small, big = a, b
	if a.hu * a.hv > b.hu * b.hv then
		small, big = b, a
	end
	local N = 8
	local inside = 0
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local su = ((i + 0.5) / N * 2 - 1) * small.hu
			local sv = ((j + 0.5) / N * 2 - 1) * small.hv
			if small.round and (su * su + sv * sv) > small.hu * small.hu then
				continue
			end
			local p = small.c + small.u * su + small.v * sv - big.c
			local bu, bv = p:Dot(big.u), p:Dot(big.v)
			local hit = if big.round then (bu * bu + bv * bv) < big.hu * big.hu else (math.abs(bu) < big.hu and math.abs(bv) < big.hv)
			if hit then
				inside += 1
			end
		end
	end
	local area = (2 * small.hu) * (2 * small.hv) * (if small.round then math.pi / 4 else 1)
	return area * inside / (N * N)
end

-- Every z-fighting pair under the given roots.
function ZFight.Find(roots: { Instance }): { Pair }
	local buckets: { [string]: { Face } } = {}
	local function add(f: Face)
		local nk, dk = bucketKey(f.n, f.d)
		local k = `{nk}|{dk}`
		local list = buckets[k]
		if not list then
			list = {}
			buckets[k] = list
		end
		table.insert(list, f)
	end
	for _, root in roots do
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				collect(d, add)
			end
		end
	end

	local found: { Pair } = {}
	local seen: { [BasePart]: { [BasePart]: boolean } } = {}
	local checks = 0
	for k, list in buckets do
		local nk, dk = string.match(k, "^(.-)|(-?%d+)$")
		local dn = tonumber(dk) :: number
		local groups: { { Face } } = { list }
		local next = buckets[`{nk}|{dn + 1}`]
		if next then
			table.insert(groups, next)
		end
		for _, a in list do
			checks += 1
			if checks % 4000 == 0 then
				task.wait()
			end
			for _, group in groups do
				for _, b in group do
					if a.part == b.part or math.abs(a.d - b.d) > EPS_PLANE or a.n:Dot(b.n) < 0.9999 then
						continue
					end
					-- Quick reject: too far apart to overlap at all.
					local reach = math.sqrt(a.hu * a.hu + a.hv * a.hv) + math.sqrt(b.hu * b.hu + b.hv * b.hv)
					if (a.c - b.c).Magnitude >= reach then
						continue
					end
					checks += 1
					if checks % 4000 == 0 then
						task.wait() -- big worlds: don't hit the script timeout
					end
					local seenA = seen[a.part]
					if seenA and seenA[b.part] then
						continue
					end
					local area = overlapArea(a, b)
					if area >= MIN_AREA then
						seen[a.part] = seen[a.part] or {}
						seen[b.part] = seen[b.part] or {}
						seen[a.part][b.part] = true
						seen[b.part][a.part] = true
						table.insert(found, { a = a, b = b, area = area })
					end
				end
			end
		end
	end
	return found
end

-- Pulls a face in (shrinks the part along that axis and shifts it so the
-- opposite face stays put).
local function inset(f: Face, amount: number)
	local part = f.part
	local size = part.Size
	local thick = if f.axis == 1 then size.X elseif f.axis == 2 then size.Y else size.Z
	amount = math.min(amount, thick * 0.4)
	local shrink = Vector3.new(if f.axis == 1 then amount else 0, if f.axis == 2 then amount else 0, if f.axis == 3 then amount else 0)
	local cf = part.CFrame
	part.Size = size - shrink
	part.CFrame = cf - f.n * (amount / 2)
end

local function faceId(f: Face): string
	return `{f.axis}{f.sign}`
end

-- Finds and fixes every pair under the roots. Returns how many are left.
function ZFight.Fix(roots: { Instance }, maxPasses: number?): number
	local found = ZFight.Find(roots)
	for pass = 1, maxPasses or 8 do
		if #found == 0 then
			break
		end
		-- Each face moves at most once a pass, and a pair is only fixed when
		-- neither of its faces has moved yet this pass. Amounts step through
		-- 4 sizes, so neighbours in a ring of panels end up in different
		-- planes instead of all moving together.
		local moved: { [BasePart]: { [string]: boolean } } = {}
		local n = 0
		for _, p in found do
			local ma, mb = moved[p.a.part], moved[p.b.part]
			if (ma and ma[faceId(p.a)]) or (mb and mb[faceId(p.b)]) then
				continue
			end
			-- Move the smaller face (the bigger one hides it).
			local f = if p.a.hu * p.a.hv <= p.b.hu * p.b.hv then p.a else p.b
			n += 1
			inset(f, INSET * pass + 0.008 * (n % 4))
			moved[f.part] = moved[f.part] or {}
			moved[f.part][faceId(f)] = true
		end
		found = ZFight.Find(roots)
	end
	return #found
end

local function worldRoots(): { Instance }
	local roots = {}
	local Players = game:GetService("Players")
	for _, child in workspace:GetChildren() do
		if child:IsA("Terrain") or child:IsA("Camera") or Players:GetPlayerFromCharacter(child) then
			continue
		end
		table.insert(roots, child)
	end
	return roots
end

-- Fixes the whole built world (not characters). Called once at startup.
function ZFight.FixWorld(): number
	return ZFight.Fix(worldRoots())
end

-- Prints what's left (for the command bar).
function ZFight.Report(): number
	local found = ZFight.Find(worldRoots())
	for _, p in found do
		print(`[ZFight] {p.a.part:GetFullName()}  <->  {p.b.part:GetFullName()}  ({string.format("%.2f", p.area)} studs²)`)
	end
	print(`[ZFight] {#found} pairs`)
	return #found
end

return ZFight
