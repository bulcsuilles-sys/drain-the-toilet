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
		return V.SewerBrick
	elseif material == Enum.Material.DiamondPlate or material == Enum.Material.CorrodedMetal then
		return V.RustySteel
	elseif material == Enum.Material.Metal then
		local c = part.Color
		local light = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
		return if light < 0.25 then V.RustySteel else V.PaintedPipe
	end
	return nil
end

-- How much of the part's own colour to keep. The textures already carry
-- their colour, and the part colour tints them, so plain colours are
-- lightened a lot to let the texture show through.
local KEEP = 0.45

function Dress.Apply(root: Instance)
	for _, part in root:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("TrussPart") or part.Transparency >= 1 or part:GetAttribute("NoDress") then
			continue
		end
		local def = pick(part)
		if def and ensure(def) then
			part.Material = def.Base
			part.MaterialVariant = def.Name
			part.Color = Color3.new(1, 1, 1):Lerp(part.Color, KEEP)
		end
	end
end

return Dress
