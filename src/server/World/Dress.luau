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
	local existing = MaterialService:FindFirstChild(def.Name, true)
	if existing and existing:IsA("MaterialVariant") then
		-- Keep the texture scale in code, so it can be tuned here.
		existing.StudsPerTile = def.StudsPerTile
		ready[def.Name] = true
		return true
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
		warn(`[Dress] Could not create material {def.Name}; using plain materials`)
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

function Dress.Apply(root: Instance)
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("TrussPart") or part.Transparency >= 1 or part:GetAttribute("NoDress") or part:GetAttribute("Variant") then
			continue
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

-- Parts marked with the attribute Variant = "<variant name>" get exactly
-- that textured material (used by the hand-dressed levels).
function Dress.ApplyMarked(root: Instance)
	local byName: { [string]: Style.VariantDef } = {}
	for _, def in V do
		byName[def.Name] = def
	end
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			local name = part:GetAttribute("Variant")
			local def = if type(name) == "string" then byName[name] else nil
			if def and ensure(def) then
				part.Material = def.Base
				part.MaterialVariant = def.Name
			end
		end
	end
end

return Dress
