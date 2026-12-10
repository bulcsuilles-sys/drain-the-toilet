--!strict
-- Dresses built parts in textured materials: after a builder has made its
-- parts with plain materials, Dress.Apply walks them and swaps in the
-- matching textured MaterialVariant (weathered concrete, grimy floors,
-- wet brick, painted pipes, rusty steel). See Style.Variants.
--
-- The variants normally live in the place's MaterialService (made in
-- Studio). If one is missing, Dress makes it from the texture ids in Style.

local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local Dress = {}

local V = Style.Variants

-- Parts with these names (or inside a model whose name starts with
-- "Floor") are walked on, so they get the floor texture.
local FLOOR_NAMES = { Deck = true, Walkway = true, Channel = true, Floor = true, Step = true, RoomFloor = true }

local ready: { [string]: boolean } = {}

local function ensure(def: Style.VariantDef): boolean
	if ready[def.Name] ~= nil then
		return ready[def.Name]
	end
	if MaterialService:FindFirstChild(def.Name, true) then
		ready[def.Name] = true
		return true
	end
	if def.Color == "" then
		ready[def.Name] = false -- no texture yet: keep the plain material
		return false
	end
	local ok = pcall(function()
		local variant = Instance.new("MaterialVariant")
		variant.Name = def.Name
		variant.BaseMaterial = def.Base
		variant.StudsPerTile = def.StudsPerTile
		variant.MaterialPattern = def.Pattern
		variant.ColorMap = def.Color
		variant.NormalMap = def.Normal
		variant.RoughnessMap = def.Roughness
		variant.MetalnessMap = def.Metalness
		variant.Parent = MaterialService
	end)
	if not ok then
		-- Running games can't set texture maps on a new MaterialVariant, so
		-- every variant must already be saved in the place's MaterialService
		-- (create it there in Studio, with the same name and maps as Style).
		warn(`[Dress] Material {def.Name} is not in MaterialService; add it in Studio and save. Using plain materials`)
	end
	ready[def.Name] = ok
	return ok
end

local function pick(part: BasePart): Style.VariantDef?
	local material = part.Material
	if material == Enum.Material.Concrete or material == Enum.Material.Pavement then
		local parent = part.Parent
		if FLOOR_NAMES[part.Name] or (parent and string.sub(parent.Name, 1, 5) == "Floor") then
			return V.GrimyFloor
		end
		return V.WetConcrete
	elseif material == Enum.Material.Brick then
		-- The brick texture is strongly red and fought the teal look,
		-- so brick walls get the weathered concrete too.
		return V.WetConcrete
	elseif material == Enum.Material.DiamondPlate or material == Enum.Material.CorrodedMetal then
		return V.RustySteel
	elseif material == Enum.Material.Metal then
		local c = part.Color
		local light = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
		return if light < 0.25 then V.RustySteel else V.PaintedPipe
	end
	return nil
end

-- Dresses one level in the asset-pack textures listed for it in
-- Style.AreaVariants (by plain material). Parts marked NoDress, see-through
-- parts and small trim are left alone. Call it before the level marks its
-- parts NoDress for the general pass. Returns how many parts it dressed.
function Dress.ApplyArea(root: Instance, area: string, includeNoDress: boolean?): number
	local map = Style.AreaVariants[area]
	if not map then
		return 0
	end
	local count = 0
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("TrussPart") or part.Transparency > 0.3 or (part:GetAttribute("NoDress") and not includeNoDress) then
			continue
		end
		local key = map[part.Material]
		if not key then
			continue
		end
		local size = part.Size
		if math.max(size.X, size.Y, size.Z) < Style.AreaVariantMinSize then
			continue
		end
		local def = Style.PackVariants[key]
		if def and ensure(def) then
			part.MaterialVariant = def.Name
			count += 1
		end
	end
	return count
end

-- Dresses parts by name (see Style.NamedVariants), switching them to the
-- variant's base material. Returns how many parts it dressed.
function Dress.ApplyNamed(root: Instance, area: string): number
	local map = Style.NamedVariants[area]
	if not map then
		return 0
	end
	local count = 0
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency > 0.3 then
			continue
		end
		local key = map[part.Name]
		local def = key and key ~= "" and Style.PackVariants[key]
		if def and ensure(def) then
			part.Material = def.Base
			part.MaterialVariant = def.Name
			count += 1
		end
	end
	return count
end

function Dress.Apply(root: Instance)
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("TrussPart") or part.Transparency >= 1 or part:GetAttribute("NoDress") then
			continue
		end
		if part.MaterialVariant ~= "" then
			continue -- already dressed by its level
		end
		local def = pick(part)
		if def and ensure(def) then
			-- The part colour tints the texture. Keeping it as built keeps
			-- the moody palette (lightening it washed everything out).
			part.Material = def.Base
			part.MaterialVariant = def.Name
		end
	end
end

return Dress
