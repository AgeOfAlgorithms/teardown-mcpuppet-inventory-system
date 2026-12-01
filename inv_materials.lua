-- What items are made of (the user, 2026-12-01: "every item should just give the inventory mod a list of basic
-- composition materials ... each material amount in grams as well - this could be useful for crafting ... the space
-- of materials relatively small"). Included by main.lua after inv_color.lua; globals only (InvMat).
--
-- An item's mod says, on any machine (the first of these that exists):
--   inventory.items.<id>.materials / inventory.tools.<id>.materials / inventory.clothing.<id>.materials /
--   inventory.weapons.<id>.materials = "steel:820 plastic:180"      grams of each material in ONE item (one of a stack;
--                                                                   a gun's loaded rounds not included)
-- The host publishes for every known item (synced, written when it changes):
--   inventory.materials.<id>          "steel:820 plastic:180" - the words of INV_MATERIALS, most grams first
--   inventory.materials.<id>.grams    the total, grams
--   inventory.materials.<id>.source   written last: "mod" (its mod said), "model" (read off its model: the game's
--                                     physical materials, the grams a guess by kind), "none" (nothing known)
--   inventory.materialwords           the vocabulary, space-separated (crafting mods can list it)
-- Words outside the vocabulary are mapped when they mean one of its words (iron -> steel, cotton -> cloth) or an alloy
-- of them (brass -> copper + zinc), else left out.

InvMat = {}

local C = InvCore

-- The vocabulary: kept small on purpose. Alloys are their metals mixed (brass = copper + zinc), except steel, which
-- stands for any iron or steel (99 % iron; the metal of nearly every game item). Composites are their parts
-- (electronics: copper + plastic + glass; Kevlar: cloth). Explosive covers gunpowder, propellant and bombs.
INV_MATERIALS = {"steel", "aluminium", "copper", "zinc", "tin", "lead", "gold", "silver",
	"wood", "paper", "cloth", "wool", "leather", "rubber", "plastic", "glass", "ceramic", "stone",
	"explosive", "fuel", "water", "food"}
INV_METALS = {steel = true, aluminium = true, copper = true, zinc = true, tin = true, lead = true, gold = true, silver = true}

local KNOWN = {}
for i, w in ipairs(INV_MATERIALS) do KNOWN[w] = i end

-- other words a mod may use -> {word = share}
local ALIAS = {
	iron = {steel = 1}, ["cast iron"] = {steel = 1}, aluminum = {aluminium = 1},
	brass = {copper = 0.65, zinc = 0.35}, bronze = {copper = 0.88, tin = 0.12}, solder = {tin = 0.6, lead = 0.4},
	pewter = {tin = 0.92, copper = 0.08}, gunmetal = {copper = 0.88, tin = 0.1, zinc = 0.02},
	cotton = {cloth = 1}, linen = {cloth = 1}, fabric = {cloth = 1}, nylon = {cloth = 1}, polyester = {cloth = 1},
	kevlar = {cloth = 1}, canvas = {cloth = 1}, denim = {cloth = 1}, silk = {cloth = 1}, felt = {wool = 1},
	cardboard = {paper = 1}, concrete = {stone = 1}, rock = {stone = 1}, brick = {ceramic = 1},
	porcelain = {ceramic = 1}, clay = {ceramic = 1}, gunpowder = {explosive = 1}, propellant = {explosive = 1},
	tnt = {explosive = 1}, petrol = {fuel = 1}, gasoline = {fuel = 1}, diesel = {fuel = 1}, oil = {fuel = 1},
	ice = {water = 1}, timber = {wood = 1}, bone = {ceramic = 1},
}

-- the game's physical materials (a model's voxels) -> a word
local GAME = {metal = "steel", heavymetal = "steel", hardmetal = "steel", wood = "wood", foliage = "wood",
	plastic = "plastic", glass = "glass", masonry = "stone", hardmasonry = "stone", plaster = "stone", rock = "stone",
	dirt = "stone", ice = "water"}

-- a guess at one item's mass by kind, grams (only for items no mod described: shared out by the model's materials)
local GUESS = {tool = 1500, clothing = 800, ammo = 20, consumable = 300, misc = 300}

-- "steel:820 Brass:30 cotton:5" -> {steel = 820, copper = 19.5, zinc = 10.5, cloth = 5}, or nil when nothing usable
function InvMat.parse(s)
	if type(s) ~= "string" then return nil end
	local out, any = {}, false
	for word, n in string.gmatch(string.lower(s), "([%a][%a ]-)%s*:%s*([%d%.]+)") do
		word = string.gsub(word, "^%s+", "")
		local g = tonumber(n)
		if g and g > 0 then
			local map = KNOWN[word] and {[word] = 1} or ALIAS[word]
			if map then
				for w, share in pairs(map) do
					out[w] = (out[w] or 0) + g * share
					any = true
				end
			end
		end
	end
	return any and out or nil
end

-- {word = grams} -> "steel:820 plastic:180" (most grams first, whole grams; under 1 g: 1), total
function InvMat.format(m)
	local list, total = {}, 0
	for w, g in pairs(m) do
		local r = math.max(1, math.floor(g + 0.5))
		list[#list + 1] = {w = w, g = r}
		total = total + r
	end
	table.sort(list, function(a, b) return a.g > b.g or (a.g == b.g and KNOWN[a.w] < KNOWN[b.w]) end)
	local parts = {}
	for i, e in ipairs(list) do parts[i] = e.w .. ":" .. e.g end
	return table.concat(parts, " "), total
end

-- {game material -> share}, the item's kind -> {word = grams} (nil: nothing physical)
function InvMat.fromModel(shares, kind)
	local mass = GUESS[kind] or GUESS.misc
	local out, any = {}, false
	for gm, share in pairs(shares or {}) do
		local w = GAME[gm]
		if w and share > 0.02 then
			out[w] = (out[w] or 0) + mass * share
			any = true
		end
	end
	return any and out or nil
end

local function declared(id)
	for _, ns in ipairs({"items", "tools", "clothing", "weapons"}) do
		local k = "inventory." .. ns .. "." .. id .. ".materials"
		if HasKey(k) then return GetString(k) end
	end
	return nil
end

----- the host -----

local written = {}        -- id -> "<source>|<string>" last written
local scanT = 0

local function write(id, str, total, source)
	local sig = source .. "|" .. str
	if written[id] == sig then return end
	written[id] = sig
	local k = "inventory.materials." .. id
	SetString(k, str, true)
	SetInt(k .. ".grams", total, true)
	SetString(k .. ".source", source, true)                          -- (last: readers may wait for this)
end

function InvMat.serverInit()
	ClearKey("inventory.materials")
	written, scanT = {}, 0
	SetString("inventory.materialwords", table.concat(INV_MATERIALS, " "), true)
end

-- every second: each known item's materials (a mod's list wins, also when it comes late; else the model's reading)
function InvMat.serverTick(dt)
	scanT = scanT - dt
	if scanT > 0 then return end
	scanT = 1
	for id, def in pairs(C.defs) do
		local m = InvMat.parse(declared(id))
		if m then
			local str, total = InvMat.format(m)
			write(id, str, total, "mod")
		else
			m = InvMat.fromModel(InvColor.mats[id], def.kind)
			if m then
				local str, total = InvMat.format(m)
				write(id, str, total, "model")
			elseif written[id] == nil and GetString("inventory.colors." .. id .. ".source") ~= "" then
				write(id, "", 0, "none")                                -- (the model was read: nothing physical in it)
			end
		end
	end
end

-- Is an item metal? .metal on its definition wins; else any metal in its materials; else (nothing known yet) tools,
-- weapons and ammo are.
function InvMat.isMetal(id)
	for _, ns in ipairs({"items", "tools", "clothing", "weapons"}) do
		local k = "inventory." .. ns .. "." .. id .. ".metal"
		if HasKey(k) then return GetBool(k) end
	end
	local src = GetString("inventory.materials." .. id .. ".source")
	if src == "mod" or src == "model" then
		for w in string.gmatch(GetString("inventory.materials." .. id), "(%a+):") do
			if INV_METALS[w] then return true end
		end
		return false
	end
	local def = C.defs[id]
	return def ~= nil and (def.kind == "tool" or def.kind == "ammo")
end
