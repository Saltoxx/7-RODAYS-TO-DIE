--!strict
-- Lays out Harlow and the 9 other biome cities & crossroads towns from ServerStorage.Buildings and ServerStorage.Foliage.
-- Plan space is the models' own: x right (+X), y away (-Z), z up (+Y) from the street, fronts face -y, turn in degrees.
-- Every town uses a fixed seed so layouts are deterministic and repeatable.
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local Gen = require(script.Parent:WaitForChild("TerrainGen")) :: any
local Survivor = require(script.Parent.Parent:WaitForChild("Game"):WaitForChild("Survivor"))

local Town = {}

export type Item = {
	model: string,
	x: number,
	y: number,
	z: number,
	turn: number,
	tilt: number,
	tint: Color3?,
	scale: number,
	group: string,
}
export type CityMeta = {
	id: string,
	displayName: string,
	region: string,
	seed: number,
	skulls: number,
	tempC: number,
	subtitle: string,
	style: string,
	blocks: number,
	half: number,
	x: number,
	z: number,
	y: number,
}
type Put = (model: string, x: number, y: number, z: number?, turn: number?, tilt: number?) -> ()
type Rect2D = { number } -- { x0, y0, x1, y1 } in plan space

local items: { Item } = {}
local occupied: { Rect2D } = {}
local solid: { { rect: Rect2D, group: string } } = {} -- the same without the margin, and whose it is
local paveZones: { { rect: Rect2D, slot: string } } = {}
local r = Random.new(1)

-- Paint palettes per biome so each city reads with its own weathered architectural identity.
Town.TINTS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(222, 226, 214),
	Color3.fromRGB(196, 212, 218),
	Color3.fromRGB(232, 206, 170),
	Color3.fromRGB(206, 190, 178),
	Color3.fromRGB(182, 190, 176),
}

local BIOME_TINTS: { [string]: { Color3 } } = {
	forest = Town.TINTS,
	snow = {
		Color3.fromRGB(238, 244, 248),
		Color3.fromRGB(206, 218, 228),
		Color3.fromRGB(184, 200, 214),
		Color3.fromRGB(218, 222, 224),
		Color3.fromRGB(172, 184, 196),
		Color3.fromRGB(196, 202, 196),
	},
	desert = {
		Color3.fromRGB(246, 222, 190),
		Color3.fromRGB(234, 194, 156),
		Color3.fromRGB(220, 174, 138),
		Color3.fromRGB(240, 214, 176),
		Color3.fromRGB(206, 186, 162),
		Color3.fromRGB(198, 208, 194),
	},
	burnt = {
		Color3.fromRGB(158, 148, 140),
		Color3.fromRGB(136, 128, 122),
		Color3.fromRGB(174, 156, 140),
		Color3.fromRGB(122, 118, 114),
		Color3.fromRGB(148, 132, 120),
	},
	waste = {
		Color3.fromRGB(168, 166, 154),
		Color3.fromRGB(146, 144, 134),
		Color3.fromRGB(132, 136, 124),
		Color3.fromRGB(176, 164, 148),
		Color3.fromRGB(124, 122, 116),
	},
}

local BIOME_TREES: { [string]: { string } } = {
	forest = { "PineTallA", "PineTallB", "PineYoung", "OakBig", "OakAutumn", "DeadTree" },
	snow = { "PineSnowA", "PineSnowA", "PineSnowB", "PineSnowB", "DeadTree" },
	burnt = { "BurntPine", "BurntPine", "BurntTreeA", "BurntTreeA", "Stump" },
	desert = { "Saguaro", "Saguaro", "Yucca", "DeadTree", "BoulderRedA", "BoulderRedB" },
	waste = { "DeadTree", "DeadTree", "BurntTreeA", "Stump", "BoulderA", "BoulderB" },
}

local BIOME_BUSHES: { [string]: { string } } = {
	forest = { "BushGreen", "BushGreen", "BushDead" },
	snow = { "BushDead", "BoulderA", "FallenLog" },
	burnt = { "BushBurnt", "BushBurnt", "Stump" },
	desert = { "Yucca", "BushDead", "BoulderRedA" },
	waste = { "BushDead", "BoulderA", "BoulderB" },
}

local BIOME_FLOOR_SLOT: { [string]: string } = {
	forest = "dirt",
	snow = "frost",
	burnt = "char",
	desert = "redsoil",
	waste = "rubble",
}

local CITY_DEFS: { [string]: { displayName: string, seed: number, skulls: number, tempC: number, subtitle: string, style: string } } = {
	Harlow = { displayName = "Harlow", seed = 7, skulls = 2, tempC = 9, subtitle = "Pinewood Town", style = "harlow" },
	NorthEast = { displayName = "Pinebrook", seed = 19, skulls = 1, tempC = 11, subtitle = "Timber Crossroads", style = "logging" },
	South = { displayName = "Millhaven", seed = 31, skulls = 2, tempC = 12, subtitle = "Southern Border Outpost", style = "border" },
	Snow = { displayName = "Frostpine", seed = 43, skulls = 4, tempC = -8, subtitle = "Alpine Mining City", style = "snow_city" },
	SnowWest = { displayName = "Coldcreek", seed = 59, skulls = 3, tempC = -10, subtitle = "Frozen Valley Depot", style = "snow_outpost" },
	Burnt = { displayName = "Cinderfall", seed = 71, skulls = 2, tempC = 24, subtitle = "Scorched Highway Town", style = "burnt_town" },
	BurntSouth = { displayName = "Ember Junction", seed = 83, skulls = 3, tempC = 26, subtitle = "Ashland Foundry & Yard", style = "burnt_yard" },
	Desert = { displayName = "Red Mesa", seed = 97, skulls = 3, tempC = 36, subtitle = "Canyonland Trade City", style = "desert_city" },
	DesertSouth = { displayName = "Dustwatch", seed = 109, skulls = 3, tempC = 39, subtitle = "Desert Truck Stop", style = "desert_stop" },
	Wasteland = { displayName = "Ashenford", seed = 127, skulls = 5, tempC = 16, subtitle = "Ruined Quarantine Metro", style = "waste_city" },
}

local CITIES_BY_ID: { [string]: CityMeta } = {}
local CITIES_LIST: { CityMeta } = {}
for _, t in Gen.TOWNS do
	local def = CITY_DEFS[t.name] or {
		displayName = t.name,
		seed = 101,
		skulls = 2,
		tempC = 12,
		subtitle = "Settlement",
		style = "logging",
	}
	local meta: CityMeta = {
		id = t.name,
		displayName = def.displayName,
		region = Gen.region(t.x, t.z),
		seed = def.seed,
		skulls = def.skulls,
		tempC = def.tempC,
		subtitle = def.subtitle,
		style = def.style,
		blocks = t.blocks,
		half = t.half,
		x = t.x,
		z = t.z,
		y = math.round(Gen.height(t.x, t.z)),
	}
	CITIES_BY_ID[t.name] = meta
	table.insert(CITIES_LIST, meta)
end

Town.CITIES = CITIES_LIST
Town.BY_ID = CITIES_BY_ID

local REGION_NAMES: { [string]: { name: string, skulls: number, tempC: number } } = {
	forest = { name = "Pinewood", skulls = 1, tempC = 10 },
	burnt = { name = "Cinder Woods", skulls = 2, tempC = 25 },
	desert = { name = "Redrock Flats", skulls = 3, tempC = 37 },
	snow = { name = "Frost Highlands", skulls = 4, tempC = -9 },
	waste = { name = "The Deadlands", skulls = 5, tempC = 15 },
}

-- Everywhere with things to search: the towns and the lone buildings along the roads.
Town.PLACES = {} :: { { id: string, x: number, z: number, skulls: number } }
for _, c in CITIES_LIST do
	table.insert(Town.PLACES, { id = c.id, x = c.x, z = c.z, skulls = c.skulls })
end
for _, p in Gen.ROADSIDE do
	table.insert(Town.PLACES, { id = p.id, x = p.x, z = p.z, skulls = REGION_NAMES[Gen.region(p.x, p.z)].skulls })
end

-- Returns the city or wilderness biome name, skull danger (1..5), and ambient temperature at world (x, z).
function Town.infoAt(x: number, z: number): (string, number, number, string?)
	for _, c in CITIES_LIST do
		if math.max(math.abs(x - c.x), math.abs(z - c.z)) <= c.half + 24 then
			return c.displayName, c.skulls, c.tempC, c.id
		end
	end
	local reg = Gen.region(x, z)
	local info = REGION_NAMES[reg] or REGION_NAMES.forest
	return info.name, info.skulls, info.tempC, nil
end

-- Everything put down through the result is relative to one building or group.
local function at(group: string, x0: number, y0: number, turn0: number, tint: Color3?): Put
	local a = math.rad(turn0)
	local c, s = math.cos(a), math.sin(a)
	return function(model, x, y, z, turn, tilt)
		table.insert(items, {
			model = model,
			x = x0 + x * c - y * s,
			y = y0 + x * s + y * c,
			z = z or 0,
			turn = turn0 + (turn or 0),
			tilt = tilt or 0,
			tint = tint,
			scale = 1,
			group = group,
		})
	end
end

local function reserve(x: number, y: number, turn: number, minX: number, minY: number, maxX: number, maxY: number, pad: number?, group: string?)
	local p = pad or 4
	local a = math.rad(turn)
	local c, s = math.cos(a), math.sin(a)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, pt in { { minX, minY }, { maxX, minY }, { maxX, maxY }, { minX, maxY } } do
		local wx = x + pt[1] * c - pt[2] * s
		local wy = y + pt[1] * s + pt[2] * c
		x0, y0 = math.min(x0, wx), math.min(y0, wy)
		x1, y1 = math.max(x1, wx), math.max(y1, wy)
	end
	table.insert(occupied, { x0 - p, y0 - p, x1 + p, y1 + p })
	table.insert(solid, { rect = { x0, y0, x1, y1 }, group = group or "" })
end

-- A rectangle that is turned against the grid is paved as strips of one cell.
local function addPave(x: number, y: number, turn: number, minX: number, minY: number, maxX: number, maxY: number, slot: string)
	local a = math.rad(turn)
	local c, s = math.cos(a), math.sin(a)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, pt in { { minX, minY }, { maxX, minY }, { maxX, maxY }, { minX, maxY } } do
		local wx = x + pt[1] * c - pt[2] * s
		local wy = y + pt[1] * s + pt[2] * c
		x0, y0 = math.min(x0, wx), math.min(y0, wy)
		x1, y1 = math.max(x1, wx), math.max(y1, wy)
	end
	if turn % 90 == 0 then
		table.insert(paveZones, { rect = { x0, y0, x1, y1 }, slot = slot })
		return
	end
	for row = math.floor(y0 / 4) * 4, y1, 4 do
		local dy = row + 2 - y
		local p, q = (minX - dy * s) / c, (maxX - dy * s) / c
		local u, v = (dy * c - minY) / s, (dy * c - maxY) / s
		local low, high = math.max(math.min(p, q), math.min(u, v)), math.min(math.max(p, q), math.max(u, v))
		if high - low >= 4 then
			table.insert(paveZones, { rect = { x + low, row, x + high, row + 4 }, slot = slot })
		end
	end
end

local function isOccupied(px: number, py: number): boolean
	for _, box in occupied do
		if px >= box[1] and px <= box[3] and py >= box[2] and py <= box[4] then
			return true
		end
	end
	return false
end

-- True when the spot is inside a building or yard that belongs to another group.
local function taken(px: number, py: number, group: string): boolean
	for _, s in solid do
		if s.group ~= group and px >= s.rect[1] and px <= s.rect[3] and py >= s.rect[2] and py <= s.rect[4] then
			return true
		end
	end
	return false
end

-- Trees and bushes come from ServerStorage.Foliage.
local function plant(model: string, x: number, y: number, scale: number)
	table.insert(items, { model = model, x = x, y = y, z = -0.2, turn = r:NextInteger(0, 359), tilt = 0, tint = nil, scale = scale, group = "Plants" })
end

local function chance(share: number): boolean
	return r:NextNumber() < share
end
local function pick<T>(list: { T }): T
	return list[r:NextInteger(1, #list)]
end

-- ROOMS: bay-sized (12 wide, 24 deep). `side` is 1 when the room's outer wall is on its right, -1 on its left. ---------------------------
local ROOMS: { [string]: (put: Put, side: number) -> () } = {}

function ROOMS.kitchen(put, side)
	put("Stove", 3.7 * side, 10, 1.5)
	put("StoveDoor", 3.7 * side, 8.98, 2.32, 0, 79)
	put("KitchenSinkUnit", -0.3 * side, 10.1, 1.5)
	put("KitchenSinkDoor", -0.3 * side + 1.95, 9.06, 1.93, 88)
	put("Fridge", -4.1 * side, 9.9, 1.5, -4)
	put("FridgeDoor", -4.1 * side - 1.19, 9.12, 1.83, -88)
	put("TableWood", -1 * side, 2.6, 1.5, 14)
	put("ChairWood", -3.6 * side, 0.6, 1.5, 128)
	put("ChairBroken", 2.4 * side, -1.6, 1.5, 35)
	put("TrashCan", 3.1 * side, -9.4, 1.5, 60)
	put("FoodCan", 1.6 * side, 5.9, 1.5, 30)
	put("FoodCan", 3.1 * side, 1.4, 1.5, 100)
	put("WaterJar", -1.2 * side, 2.5, 4.1)
end

function ROOMS.living(put, side)
	put("Sofa", 2.1 * side, 5.6, 1.5, -90 * side)
	put("CRTTelevision", -3.8 * side, 5.2, 1.5, 78 * side)
	put("Rug", -1.2 * side, 5.4, 1.5, 84)
	put("Curtains", 0, 11.35, 2.45)
	put("FloorLamp", 3.8 * side, -0.4, 1.5, 30)
	put("Armchair", -3.4 * side, 8.9, 1.5, 28 * side)
	put("DuffelBag", 0.9 * side, -2.6, 1.5, -24)
	put("CardboardStack", -2.7 * side, 0.1, 1.5, 70)
	put("BandageRoll", -0.6 * side, 3.4, 1.7, 40)
end

function ROOMS.bedroom(put, side)
	put("BedFrame", 2.6 * side, 6.3, 1.5, 3)
	put("Bookshelf", -3.4 * side, 10.7, 1.5)
	put("FirstAidCabinet", 5.35 * side, 1.2, 6.4, -90 * side)
	put("Toilet", 4 * side, -9.6, 1.5, 180)
	put("Bathtub", 3.6 * side, -4.4, 1.5, 2)
	put("Backpack", -1.6 * side, 3.2, 1.5, 48)
	put("ClothPile", -0.6 * side, 0.6, 1.5, 30)
	put("BandageRoll", 2 * side, -0.4, 1.5)
end

-- HOUSES ------------------------------------------------------------------------------------------------------------------------------------
type HouseOpts = { palette: { Color3 }?, damage: number?, barricaded: boolean? }

local function house(group: string, x: number, y: number, turn: number, bays: number, door: number, opts: HouseOpts?)
	local palette = (opts and opts.palette) or Town.TINTS
	local dmg = (opts and opts.damage) or 0.35
	local put = at(group, x, y, turn, pick(palette))
	local half = bays * 6
	reserve(x, y, turn, -half - 4, -22, half + 8, 22, 4, group)
	local function mid(i: number): number
		return (i - 0.5) * 12 - half
	end
	local function wall(model: string, wx: number, wy: number, face: number)
		put(model, wx, wy, 1.5, face)
		put("HouseFoundation", wx, wy, 0, face)
	end
	for i = 1, bays do
		local m = mid(i)
		local frontModel = if i == door then "HouseWallDoor" elseif chance(dmg * 0.45) then "HouseWallDamaged" elseif chance(0.6) then "HouseWallWindow" else "HouseWallWindowB"
		wall(frontModel, m, -12, 0)
		wall(if chance(dmg) then "HouseWallDamaged" else pick({ "HouseWallWindow", "HouseWallWindowB" }), m, 12, 180)
		if opts and opts.barricaded and i ~= door and frontModel ~= "HouseWallDamaged" and chance(0.65) then
			put("Barricade", m, -12.6, 4.2, 0)
		end
		put("HouseFloor", m, -6, 1, 90 * r:NextInteger(0, 3))
		put("HouseFloor", m, 6, 1, 90 * r:NextInteger(0, 3))
		put(if chance(dmg) then "HouseRoofDamaged" else "HouseRoof", m, -6, 13.5)
		put(if chance(dmg) then "HouseRoofDamaged" else "HouseRoof", m, 6, 13.5, 180)
		if i < bays then
			put("HouseInnerWall", m + 6, -6, 1.5, 90)
			put("HouseInnerWallSolid", m + 6, 6, 1.5, 90)
		end
	end
	for side = -1, 1, 2 do
		wall(if chance(dmg * 0.6) then "HouseWallDamaged" else "HouseWallWindowB", half * side, -6, 90 * side)
		wall("HouseWallSolid", half * side, 6, 90 * side)
		put("HouseGableEnd", half * side, 0, 13.5, 90 * side)
	end
	put("HouseCorner", -half, -12, 1.5, 0)
	put("HouseCorner", half, -12, 1.5, 90)
	put("HouseCorner", half, 12, 1.5, 180)
	put("HouseCorner", -half, 12, 1.5, 270)
	put("Porch", mid(door), -12)
	put("FrontDoor", mid(door) - 1.8, -11.75, 1.62, r:NextInteger(95, 115))
	local stack = if chance(0.5) then 1 else -1
	put("Chimney", half * stack, 4 * stack, 0, 90 * stack)

	local radTurn = math.rad(turn)
	local ct, st = math.cos(radTurn), math.sin(radTurn)
	for i = 1, bays do
		local side = if i == 1 then -1 elseif i == bays then 1 else pick({ -1, 1 })
		local kind = if i == door then "living" elseif math.abs(i - door) == 1 and (i < door or door == 1) then "kitchen" else "bedroom"
		ROOMS[kind](at(group, x + mid(i) * ct, y + mid(i) * st, turn), side)
	end
end

-- What fire and hordes leave: a floor, a chimney and a couple of walls.
local function ruin(group: string, x: number, y: number, turn: number, heavy: boolean?, tint: Color3?)
	local put = at(group, x, y, turn, tint or Town.TINTS[5])
	reserve(x, y, turn, -16, -20, 18, 22, 4, group)
	for _, p in { { -6, -12, 0 }, { 6, -12, 0 }, { 12, -6, 90 }, { 12, 6, 90 }, { 6, 12, 180 }, { -6, 12, 180 }, { -12, 6, -90 }, { -12, -6, -90 } } do
		put("HouseFoundation", p[1], p[2], 0, p[3])
	end
	for _, p in { { -6, -6 }, { 6, -6 }, { 6, 6 }, { -6, 6 } } do
		put("HouseFloor", p[1], p[2], 1, 90 * r:NextInteger(0, 3))
	end
	put("HouseWallDamaged", 6, 12, 1.5, 180)
	put(if heavy then "HouseWallDamaged" else "HouseWallWindow", 12, 6, 1.5, 90)
	put("HouseCorner", 12, 12, 1.5, 180)
	put("Chimney", 12, 4, 0, 90)
	put("HouseRoofDamaged", -5, 3, 1.9, 196, 6)
	put("TrashPile", 5, -4, 1.5, r:NextInteger(0, 359))
	put("PlankBundle", 1, -9, 1.5, 70)
	put("BedFrame", 7, 6, 1.5, -30)
	put("Bathtub", -8, -7, 1.5, 100)
	if heavy then
		put("StonePile", -4, -3, 1.5, 35)
		put("ScrapMetalPile", 3, 2, 1.5, 110)
		if chance(0.55) then
			put("Safe", 9, -8.6, 1.5, 160)
		else
			put("DuffelBag", -6, 6, 1.5, 45)
		end
	end
end

-- SHOPS & COMMERCIAL ------------------------------------------------------------------------------------------------------------------------
local STOCK: { [string]: (put: Put, i: number, bays: number, door: number) -> () } = {}

local function counter(put: Put, x: number, y: number, turn: number)
	put("Desk", x, y, 0.3, turn)
	put("CashRegister", x, y - 0.2, 2.86, turn)
end

function STOCK.shelves(put, i, _bays, door)
	for _, x in { -3, 3 } do
		for y = if i == door then -1.6 else -4, 6.6, 4.1 do
			if chance(0.88) then
				put(pick({ "ShelfGondola", "ShelfGondolaBare", "ShelfGondolaBare", "ShelfGondolaBroken" }), x, y, 0.3, (if x < 0 then 90 else -90) + r:NextInteger(-3, 3))
			end
		end
	end
	put("FoodCan", 0.5, r:NextNumber(-5, -1.6), 0.3, 20)
	put(pick({ "CardboardStack", "Backpack", "FuelCan", "TapeRoll", "CarBattery" }), r:NextNumber(-0.6, 0.6), r:NextNumber(0, 5), 0.3, r:NextInteger(0, 359))
end

function STOCK.garage(put, i)
	if i % 2 == 1 then
		put("Workbench", -1, 9.6, 0.3)
		put("ToolChest", 4, 9.4, 0.3, 12)
		put("TyreStack", -3.6, 1.4, 0.3, 20)
		put("Wrench", 0.4, 6.4, 0.42, 40, 90)
		put("CarBattery", 1.2, 3, 0.3, 40)
	else
		put("Forge", 2.2, 8.8, 0.3, 180)
		put("Generator", -3.4, 9.4, 0.3, 6)
		put("OilDrum", 4.2, 2.6, 0.3, 40)
		put("OilDrumPaint", 4, 0, 0.3, 200)
		put("ScrapMetalPile", -1.6, 3.4, 0.3, 60)
	end
	put("FuelCan", -4.4, -3.4, 0.3, -30)
end

function STOCK.office(put, i)
	if i % 2 == 1 then
		put("Desk", 0, 3.6, 0.3, 8)
		put("FilingCabinet", -4.2, 10, 0.3, -6)
		put("FilingCabinet", -2.4, 10.1, 0.3, 3)
		put("Safe", 4, 9.6, 0.3, -18)
		put("ChairWood", 0.6, 6.1, 0.3, 160)
	else
		for k = 0, 3 do
			put("Locker", -3.7 + k * 2.45, 10.2, 0.3, r:NextInteger(-2, 2))
		end
		put("WeaponCrate", 2.4, 3, 0.3, 24)
		put("AmmoBox", -1.4, 4, 0.3, 60)
		put("FloorLamp", -4.4, 0, 0.3, 30)
	end
	put("Schematic", 1.8, 0.6, 0.35, -20)
end

function STOCK.armory(put, i)
	if i % 2 == 1 then
		put("WeaponCrate", -2.2, 8.6, 0.3, 8)
		put("WeaponCrate", 2.6, 8.8, 0.3, -12)
		put("AmmoBox", -3.8, 4.2, 0.3, 25)
		put("AmmoBox", 3.4, 3.8, 0.3, -40)
		put("SandbagWall", 0, -2.5, 0.3, 0)
	else
		for k = 0, 3 do
			put("Locker", -3.7 + k * 2.45, 10.2, 0.3, r:NextInteger(-2, 2))
		end
		put("Safe", -3.6, 3.6, 0.3, 22)
		put("StorageCrate", 2.4, 4.2, 0.3, -15)
		put("DuffelBag", 0.2, 0.4, 0.3, 50)
	end
	put("BandageRoll", 1.2, -5.2, 0.35, 20)
end

function STOCK.clinic(put, i)
	if i % 2 == 1 then
		put("Desk", -0.8, 5.2, 0.3, 0)
		put("FirstAidCabinet", 4.8, 10.6, 5.6, 0)
		put("FirstAidCabinet", -4.8, 10.6, 5.6, 0)
		put("ShelfGondola", 3.6, -0.8, 0.3, -90)
		put("BandageRoll", -1.4, 5.2, 3.35, 15)
		put("BandageRoll", 0.6, 5.0, 3.35, -20)
	else
		put("BedFrame", -2.2, 6.2, 0.3, 0)
		put("ShelfGondolaBare", 3.8, 5.4, 0.3, -90)
		put("Backpack", 1.6, 0.6, 0.3, 40)
		put("WaterJar", -3.2, -2.6, 0.3, 0)
		put("BandageRoll", 2.6, -2.2, 0.3, 35)
	end
end

function STOCK.foundry(put, i)
	if i % 2 == 1 then
		put("Forge", 0, 8.6, 0.3, 180)
		put("Workbench", -2.2, 1.4, 0.3, 90)
		put("ToolChest", 3.8, 2.2, 0.3, -80)
		put("ScrapMetalPile", 0.4, -4.4, 0.3, 45)
	else
		put("Generator", -3.2, 9.2, 0.3, 12)
		put("StorageCrate", 2.6, 9.2, 0.3, -18)
		put("Pallet", -2.4, 2.6, 0.3, 15)
		put("PlankBundle", -2.4, 2.6, 1.05, 18)
		put("OilDrum", 3.8, 3.4, 0.3, 0)
		put("StonePile", 3.2, -2.8, 0.3, 70)
	end
end

type Shop = {
	bays: number,
	door: number,
	stock: string,
	sign: string?,
	wrecked: boolean?,
	tall: boolean?,
	stories: number?,
	ladder: boolean?,
	roofLoot: boolean?,
	barricaded: boolean?,
	palette: { Color3 }?,
}

local function shop(group: string, x: number, y: number, turn: number, spec: Shop)
	local palette = spec.palette or { Town.TINTS[1], Town.TINTS[2], Town.TINTS[4], Town.TINTS[5] }
	local put = at(group, x, y, turn, pick(palette))
	local bays, half = spec.bays, spec.bays * 6
	reserve(x, y, turn, -half - 2, -14, half + 2, 14, 3, group)
	local open = if spec.wrecked then r:NextInteger(1, bays) else 0
	local back = r:NextInteger(1, bays)
	local stories = spec.stories or (if spec.tall then 2 else 1)
	local top = stories * 12

	local radTurn = math.rad(turn)
	local ct, st = math.cos(radTurn), math.sin(radTurn)

	for i = 1, bays do
		local m = (i - 0.5) * 12 - half
		put(if i == spec.door then "ShopWallDoor" elseif i == open then "ShopWallCrumbled" else "ShopWallWindow", m, -12)
		put(if i == back then "ShopWallDoor" elseif i == open then "ShopWallBreach" else "ShopWallSolid", m, 12, 0, 180)
		if spec.barricaded and i ~= spec.door and i ~= open and chance(0.6) then
			put("Barricade", m, -12.6, 2.5, 0)
		end
		if i ~= open then
			put(if chance(0.35) then "ShopParapetBroken" else "ShopParapet", m, -12, top)
			put("ShopRoof", m, -6, top, 180 * (i % 2))
			put("ShopParapet", m, 12, top, 180)
		end
		put("ShopRoof", m, 6, top, 180 * ((i + 1) % 2))

		for level = 2, stories do
			local lz = (level - 1) * 12
			local ruinedUpper = (i == open) or (stories == 3 and level == 3 and chance(0.28))
			put(if ruinedUpper then "ShopWallCrumbled" else "ShopWallWindow", m, -12, lz)
			put(if ruinedUpper then "ShopWallBreach" elseif chance(0.5) then "ShopWallWindow" else "ShopWallSolid", m, 12, lz, 180)
			-- after a rebuild run tools/open_upper_floors.luau: it opens a way up through these
			put("ShopFloor", m, -6, lz - 0.1)
			put("ShopFloor", m, 6, lz - 0.1, 180)
		end

		put("ShopFloor", m, -6, 0, 90 * r:NextInteger(0, 3))
		put("ShopFloor", m, 6, 0, 90 * r:NextInteger(0, 3))
		if i < bays then
			put("ShopCorner", m + 6, -12)
			put("ShopCorner", m + 6, 12)
			put("ShopBeam", m + 6, -6, 0, 90)
			put("ShopBeam", m + 6, 6, 0, 90)
		end
		if i == open then
			for k = -1, 1 do
				if i ~= spec.door or k == (if i == 1 then -1 else 1) then -- the counter stands on the other side of the door
					put("StonePile", m + k * 3.4, -7.4 - math.abs(k), 0.3, 40 + k * 70)
				end
			end
			if i ~= spec.door then
				put("TrashPile", m, -3.4, 0.3, r:NextInteger(0, 359))
			end
		end

		local bay = at(group, x + m * ct, y + m * st, turn)
		STOCK[spec.stock](function(model, bx, by, ...)
			if ((i == back or i == open) and by > 6) or (i == open and by < 3) then
				return
			end
			bay(model, bx, by, ...)
		end, i, bays, spec.door)
	end

	for side = -1, 1, 2 do
		put(if chance(0.4) then "ShopWallWindow" else "ShopWallSolid", half * side, -6, 0, 90 * side)
		put("ShopWallSolid", half * side, 6, 0, 90 * side)
		put("ShopParapet", half * side, -6, top, 90 * side)
		put("ShopParapet", half * side, 6, top, 90 * side)
		put("ShopCorner", half * side, 0)
		put("ShopCorner", half * side, -12)
		put("ShopCorner", half * side, 12)
	end
	for level = 2, stories do
		local lz = (level - 1) * 12
		for side = -1, 1, 2 do
			put("ShopWallSolid", half * side, -6, lz, 90 * side)
			put("ShopWallSolid", half * side, 6, lz, 90 * side)
			put("ShopCorner", half * side, 0, lz)
		end
		for i = 0, bays do
			put("ShopCorner", i * 12 - half, -12, lz)
			put("ShopCorner", i * 12 - half, 12, lz)
		end
	end

	local doorX = (spec.door - 0.5) * 12 - half
	put("ShopMetalDoor", doorX - 1.75, -11.85, 0.27, r:NextInteger(85, 90))
	if spec.stock == "shelves" or spec.stock == "clinic" then
		local side = if spec.door == 1 then 1 else -1
		counter(put, doorX + 3.9 * side, -6.4, -90 * side)
	end
	if spec.sign then
		-- Only ShopSign exists in ServerStorage.Buildings; map legacy sign names cleanly.
		local signModel = if ServerStorage:FindFirstChild("Buildings") and ServerStorage.Buildings:FindFirstChild(spec.sign) then spec.sign else "ShopSign"
		put(signModel, 0, -12.78, 9.7)
	end

	-- Climbable exterior ladder up the rear wall to the roof
	if spec.ladder then
		local lx = if back == 1 then half - 4 else -half + 4
		for z = 0, top - 4, 4 do
			put("Ladder", lx, 12.6, z, 180)
		end
	end

	-- Rooftop sniper / scavenger cache on climbed roofs
	if spec.roofLoot then
		local rz = top + 0.3
		local function front(x: number, y: number): number -- a wrecked bay has no front roof
			return if open > 0 and math.ceil((x + half) / 12) == open then -y else y
		end
		put("SandbagWall", -half + 6, front(-half + 6, -8), rz, 0)
		put("WeaponCrate", half - 7, 5, rz, -24)
		put("AmmoBox", half - 4, 1, rz, 35)
		put("DuffelBag", -3, 6, rz, 18)
		put("Pallet", 2, front(2, -5), rz, 70)
	end
end

-- CUSTOM BIOME LANDMARKS (built entirely from verified ServerStorage.Buildings meshes) -----------------------------------------------------
-- Fortified concrete/steel watchtower (~24x24 footprint, climbable ladder to elevated lookout)
local function watchtower(group: string, x: number, y: number, turn: number, heavySteel: boolean?)
	local put = at(group, x, y, turn)
	reserve(x, y, turn, -16, -16, 16, 16, 4, group)
	addPave(x, y, turn, -14, -14, 14, 14, "worn")
	local wallBlk = if heavySteel then "SteelBlock" else "ConcreteBlock"
	local dmgBlk = if heavySteel then "SteelBlockDamaged" else "ConcreteBlockDamaged"
	-- 12x12 fortified shaft (3x3 blocks of 4 studs: -4, 0, +4) up to z=16
	for z = 0, 12, 4 do
		for _, bx in { -4, 0, 4 } do
			for _, by in { -4, 0, 4 } do
				local isEdge = math.abs(bx) == 4 or math.abs(by) == 4
				local isDoor = (bx == 0 and by == -4 and (z == 0 or z == 4))
				if isEdge and not isDoor then
					put(if chance(0.22) then dmgBlk else wallBlk, bx, by, z, 0)
				end
			end
		end
	end
	-- Deck floor at z=12 (inside center) and parapet + iron bars at z=16
	put(wallBlk, 0, 0, 12, 0)
	for _, p in { { -4, -6, 0 }, { 4, -6, 0 }, { -4, 6, 180 }, { 4, 6, 180 }, { 6, 0, 90 }, { -6, 0, -90 } } do
		put("IronBars", p[1], p[2], 16, p[3])
	end
	put("SteelDoor", 0, -4, 0, 0)
	-- Exterior climbable ladder on the back face up to the 16-stud deck
	for z = 0, 12, 4 do
		put("Ladder", 0, 6.4, z, 180)
	end
	-- Deck loot & spotlight
	put("Floodlight", -3.2, -3.2, 16, -35)
	put("WeaponCrate", 2.4, 2.4, 16, 15)
	put("AmmoBox", -2.2, 2.6, 16, 45)
	-- Ground perimeter defences
	put("SandbagWall", -9, -11, 0, 12)
	put("SandbagWall", 9, -11, 0, -12)
	put("BarbedWire", 0, -14.5, 0, 0)
	put("SpikeTrap", -11, 10, 0, 45)
	put("SpikeTrap", 11, 10, 0, -45)
	put("Generator", -9.5, 2, 0, 90)
	put("FuelCan", -9.5, 5.2, 0, 30)
end

-- Fortified Survivor / Trader / Militia Compound (~52x44 footprint)
local function compound(group: string, x: number, y: number, turn: number, desertMode: boolean?)
	local put = at(group, x, y, turn)
	reserve(x, y, turn, -28, -24, 28, 24, 5, group)
	addPave(x, y, turn, -24, -20, 24, 20, if desertMode then "redsoil" else "dirt")
	-- Palisade perimeter: 8-stud wide segments
	for _, px in { -20, -12, 12, 20 } do
		put("Palisade", px, -20, 0, 0) -- front wall with 16-stud central gate
	end
	for _, px in { -20, -12, -4, 4, 12, 20 } do
		put("Palisade", px, 20, 0, 180)
	end
	for _, py in { -16, -8, 0, 8, 16 } do
		put("Palisade", -24, py, 0, -90)
		put("Palisade", 24, py, 0, 90)
	end
	-- Gate defences
	put("SandbagWall", -7.5, -23.5, 0, 14)
	put("SandbagWall", 7.5, -23.5, 0, -14)
	put("Floodlight", -9.5, -17.5, 0, 15)
	put("Floodlight", 9.5, -17.5, 0, -15)
	put("SpikeTrap", -16, -24, 0, 0)
	put("SpikeTrap", 16, -24, 0, 0)
	put("BarbedWire", -27.5, -4, 0, 90)
	put("BarbedWire", 27.5, 4, 0, 90)
	-- Interior survivor camp & crafting hub
	put("Campfire", 0, -2, 0, 15)
	put("ChairWood", -5.2, -3.4, 0, 62)
	put("ChairWood", 5.0, -4.2, 0, -58)
	put("Forge", -14, 11, 0, 165)
	put("Workbench", 0, 13.5, 0, 0)
	put("ToolChest", 7.2, 13.4, 0, -15)
	put("StorageCrate", 14.5, 11.5, 0, -30)
	put("StorageCrate", 15.2, 5.5, 0, -85)
	put("WeaponCrate", -14.5, -6, 0, 82)
	put("AmmoBox", -13.5, -1.5, 0, 20)
	put("Generator", 14.5, -7.5, 0, -100)
	put("FuelCan", 11.2, -9.2, 0, 40)
	put("Pallet", -13, 3.2, 0, 10)
	put("PlankBundle", -13, 3.2, 0.75, 14)
	put("OilDrum", 16.5, -1.5, 0, 0)
	put("WaterJar", 4.5, 1.5, 0, 0)
	put("WaterJar", 5.4, 1.1, 0, 40)
	put("Backpack", -5.2, 4.6, 0, 120)
end

-- Industrial Salvage / Logging / Scrap Yard (~56x48 footprint)
local function salvageYard(group: string, x: number, y: number, turn: number, loggingMode: boolean?)
	local put = at(group, x, y, turn)
	reserve(x, y, turn, -30, -26, 30, 26, 5, group)
	addPave(x, y, turn, -26, -22, 26, 22, "worn")
	-- Chain-link fence perimeter (12.6 wide segments)
	for _, px in { -19, 19 } do
		put("ChainLinkFence", px, -22, 0, 0)
	end
	for _, px in { -19, -6.3, 6.3, 19 } do
		put("ChainLinkFence", px, 22, 0, 180)
	end
	for _, py in { -15, -2.4, 10.2 } do
		put("ChainLinkFence", -26, py, 0, -90)
		put("ChainLinkFence", 26, py, 0, 90)
	end
	put("RoadBarrier", -8, -22, 0, 12)
	put("Floodlight", 11, -18, 0, -25)
	put("Forge", -16, 13, 0, 180)
	put("Workbench", -4, 15, 0, 0)
	put("ToolChest", 3, 15, 0, 14)
	put("Generator", 16, 14, 0, -15)
	put("StorageCrate", 16, 6, 0, -80)
	put("ScrapMetalPile", -22, -4, 0, 40)
	put("TyreStack", 21.5, -3, 0, 25)
	put("OilDrum", 19, -11, 0, 0)
	put("OilDrumPaint", 17.5, -13.5, 0, 70)
	put("Dumpster", -19, 3, 0, 90)
	if loggingMode then
		put("Pallet", -4, -3, 0, 8)
		put("PlankBundle", -4, -3, 0.75, 10)
		put("Pallet", 4, -5, 0, -12)
		put("PlankBundle", 4, -5, 0.75, -10)
		put("WreckedPickup", -6, 6, 0, 78)
		put("FallenLog", 9, 1, 0, 78)
	else
		put("WreckedSedanBurnt", -12, -10, 0, 80)
		put("WreckedPickup", 9, -4, 0, -12)
		put("WreckedSedan", -6, 3, 0, 96)
		put("ScrapMetalPile", 1, -10, 0, 110)
		put("CarBattery", 2.6, -5, 0, 25)
	end
end

-- Roadside Gas Station & Repair Garage (shop back at y=+14, pumps at y=-14 -> total ~44x52)
local function truckStop(group: string, x: number, y: number, turn: number, palette: { Color3 }?, wrecked: boolean?)
	local radTurn = math.rad(turn)
	local ct, st = math.cos(radTurn), math.sin(radTurn)
	-- Main 3-bay garage building set back +14 in local y
	shop(group, x - 14 * st, y + 14 * ct, turn, {
		bays = 3,
		door = 2,
		stock = "garage",
		sign = "ShopSign",
		wrecked = wrecked,
		ladder = true,
		palette = palette,
	})
	reserve(x, y, turn, -24, -24, 24, 26, 4, group)
	addPave(x, y, turn, -22, -24, 22, 4, "worn")
	local put = at(group, x, y, turn)
	put("FuelPump", -10, -12, 0, 4)
	put("FuelPump", 0, -12, 0, -3)
	put("FuelPump", 10, -12, 0, 6)
	put("WreckedPickup", -4, -19, 0, 84)
	put("TyreStack", 17.5, -4, 0, 15)
	put("OilDrum", 20.6, -1.4, 0, 60)
	put("OilDrumPaint", 20.9, 1.6, 0, 15)
	put("Dumpster", -22.4, 2, 0, -90)
	put("FuelCan", 5.5, -10, 0, 30)
end

-- Yard dressing around houses/ruins
local function yard(group: string, x: number, y: number, turn: number, bays: number, door: number, region: string)
	local put = at(group, x, y, turn)
	local gate = (door - 0.5) * 12 - bays * 6
	put("Mailbox", gate + 6.4, -24.4, 0, r:NextInteger(-12, 12))
	put("TrashCan", if door == 1 then bays * 6 - 1.6 else -bays * 6 + 1.6, -15, 0, r:NextInteger(0, 359))
	if bays == 2 and chance(0.7) then
		local carList = if region == "burnt" or region == "waste"
			then { "WreckedSedanBurnt", "WreckedSedanBurnt", "WreckedPickup" }
			else { "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }
		put(pick(carList), bays * 6 + 7.8, r:NextNumber(-10, -4), 0, 180 * r:NextInteger(0, 1) + r:NextInteger(-5, 5))
	end
	if chance(0.62) then
		put(pick({ "TrashPile", "TyreStack", "CardboardStack", "Pallet", "OilDrum" }), r:NextNumber(-6, 6), 17.4, 0, r:NextInteger(0, 359))
	end
	local bushes = BIOME_BUSHES[region] or BIOME_BUSHES.forest
	local a = math.rad(turn)
	local ca, sa = math.cos(a), math.sin(a)
	for _, spot in { { -bays * 6 - 3.6, r:NextNumber(4, 10) }, { r:NextNumber(-14, 14), 23.6 }, { if door == 1 then 3 + r:NextNumber(0, 4) else -r:NextNumber(3, 7), -16 } } do
		if chance(0.7) then
			local px, py = x + spot[1] * ca - spot[2] * sa, y + spot[1] * sa + spot[2] * ca
			local kind, scale = pick(bushes), r:NextNumber(0.65, 1.05)
			if not taken(px, py, group) then
				plant(kind, px, py, scale)
			end
		end
	end
	for k = -1, 1 do
		if chance(0.72) then
			put("ChainLinkFence", k * 12.6, 21, 0, r:NextInteger(-2, 2))
		end
	end
end

-- STREET PROPS, ROADBLOCKS, AND BIOME TREE RINGS --------------------------------------------------------------------------------------------
local WALK = 0.45

local function streetsGrid3x3(region: string, heavyFortify: boolean)
	local put = at("Street", 0, 0, 0)
	local cars = if region == "burnt" or region == "waste"
		then { "WreckedSedanBurnt", "WreckedSedanBurnt", "WreckedPickup" }
		else { "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }

	-- Central intersection crash / barricade
	put(pick(cars), 8.5, 5.2, 0, -58 + r:NextInteger(-12, 12))
	put(pick(cars), -22, 4.8, 0, 82 + r:NextInteger(-10, 10))
	put("SawhorseBlock", 1.5, 25, 0, 12)
	put("RoadBarrier", -9, 27, 0, -8)
	put("SandbagWall", -16.2, -16.2, WALK, 42)
	put("BarbedWire", -7.2, -13.8, 0, 6)
	if heavyFortify then
		put("SandbagWall", 16.2, 16.2, WALK, 222)
		put("SandbagWall", 16.2, -16.2, WALK, -42)
		put("Floodlight", 19.6, 13.4, WALK, -135)
		put("Floodlight", -19.6, -13.4, WALK, 45)
		put("WeaponCrate", -13.9, -18.8, WALK, 42)
		put("AmmoBox", 13.9, 18.8, WALK, -35)
		put("SpikeTrap", 8, -14.2, 0, 0)
		put("SpikeTrap", -8, 14.2, 0, 180)
		put("RoadBarrier", 19, -5.6, 0, 88)
	end

	-- Abandoned vehicles along avenues
	local left = {
		{ 64, -6.4, 92 }, { 98, 6.2, 266 }, { 142, -5.2, 74 },
		{ -60, -6.6, 88 }, { -94, 6.4, 274 }, { -136, 4.4, 114 },
		{ 6.4, 66, 6 }, { -6.2, 106, 184 }, { 5.8, -110, 172 }, { -4.4, -144, 22 },
		{ 166, 72, 8 }, { 153.8, -60, 176 }, { -166, -90, 5 }, { -154, 42, 184 },
		{ 82, 166, 94 }, { -50, 154, 268 }, { 52, -166, 86 }, { -98, -153.6, 262 },
	}
	for _, c in left do
		if chance(0.85) then
			put(pick(cars), c[1], c[2], 0, c[3] + r:NextInteger(-8, 8))
		end
	end

	-- Highway closures at all 4 approaches
	for side = -1, 1, 2 do
		put("RoadBarrier", 262 * side, -6.4, 0, 88)
		put("RoadBarrier", 263.6 * side, 5.4, 0, 96)
		put("SawhorseBlock", 256 * side, 0.6, 0, 82)
		put("RoadBarrier", -6, 262 * side, 0, -4)
		put("RoadBarrier", 6.2, 264 * side, 0, 7)
		if heavyFortify then
			put("BarbedWire", 272 * side, 0, 0, 90)
			put("BarbedWire", 0, 272 * side, 0, 0)
		end
	end

	-- Utility poles, stop signs & hydrants across the 3x3 street grid
	for _, line in { -160, 0, 160 } do
		for along = -180, 180, 60 do
			if math.abs(along) % 160 > 24 then
				put("UtilityPole", line + 15.4, along + 4, WALK, r:NextInteger(-4, 4))
				if line ~= 0 then
					put("UtilityPole", along + 4, line - 15.4, WALK, 90 + r:NextInteger(-4, 4))
				end
			end
		end
		for _, other in { -160, 0, 160 } do
			local lean = r:NextInteger(-10, 10)
			if not (heavyFortify and line == 0 and other == 0) then -- sandbags stand on that corner
				put("StopSign", line + 14.2, other - 14.2, WALK, lean)
			end
			if chance(0.6) then
				put("FireHydrant", line - 14, other + 17.6, WALK, r:NextInteger(0, 359))
			end
		end
	end

	-- Sidewalk & alley clutter
	for _, p in {
		{ "TrashPile", 65.6, 25, 90 }, { "Dumpster", 65.5, 36, 90 }, { "Pallet", 101, 25, 70 },
		{ "CardboardStack", 102, 30, 10 }, { "Dumpster", 103, 41, 88 }, { "TrashPile", -50.5, 27, 90 },
		{ "TyreStack", -94, 26, 20 }, { "Dumpster", 54.6, -38, -92 }, { "TrashPile", 54, -26, 120 },
		{ "Pallet", 92, -26, 15 }, { "OilDrum", 91, -30, 0 }, { "TrashPile", -64, -26, 80 },
		{ "Generator", 26, 17.4, 4 }, { "StorageCrate", -22, 18, 8 },
		{ "TrashCan", 58, 17.6, 0 }, { "TrashCan", -58, -17.6, 90 }, { "TrashCan", 17.6, 58, 0 },
	} do
		if not taken(p[2] :: number, p[3] :: number, "") then
			put(p[1] :: string, p[2] :: number, p[3] :: number, if math.abs(p[3] :: number) < 20 or math.abs(p[2] :: number) < 20 then WALK else 0, p[4] :: number)
		end
	end
end

local function streetsCrossroads(region: string, heavySouthGate: boolean?)
	local put = at("Street", 0, 0, 0)
	local cars = if region == "burnt" or region == "waste"
		then { "WreckedSedanBurnt", "WreckedSedanBurnt", "WreckedPickup" }
		else { "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }

	-- Crossroads incident
	put(pick(cars), 7.5, -5.2, 0, 48 + r:NextInteger(-14, 14))
	put(pick(cars), -18.5, 5.4, 0, 96 + r:NextInteger(-10, 10))
	put("RoadBarrier", 12, 16.5, WALK, 25)
	put("SawhorseBlock", -14, -15.5, WALK, -15)
	put("SandbagWall", -16.5, 16.5, WALK, -42)

	-- Cars along the 4 approaches
	for _, c in { { 66, -6.2, 92 }, { 126, 5.8, 264 }, { -74, 6.2, 276 }, { -134, -5.6, 86 }, { 6.2, 68, 4 }, { -5.8, 128, 188 }, { -6.2, -76, 174 }, { 5.6, -138, 12 } } do
		if chance(0.8) then
			put(pick(cars), c[1], c[2], 0, c[3] + r:NextInteger(-8, 8))
		end
	end

	-- Town entrance barricades (well inside half=210 flat pad)
	for side = -1, 1, 2 do
		put("RoadBarrier", 184 * side, -6.2, 0, 88)
		put("SawhorseBlock", 180 * side, 5.2, 0, 94)
		put("RoadBarrier", -5.8, 184 * side, 0, -4)
		put("SawhorseBlock", 6.0, 180 * side, 0, 8)
	end
	if heavySouthGate then
		-- Border roadblock facing south (world +Z -> plan -y)
		put("Palisade", -16, -172, 0, 0)
		put("Palisade", 16, -172, 0, 0)
		put("SandbagWall", -6, -168, 0, 8)
		put("SandbagWall", 6, -168, 0, -8)
		put("Floodlight", -11, -165, 0, 15)
		put("SpikeTrap", -6, -176, 0, 0)
		put("SpikeTrap", 6, -176, 0, 0)
		put("BarbedWire", 0, -182, 0, 0)
	end

	-- Utility poles along both streets
	for _, along in { -146, -90, -34, 34, 90, 146 } do
		put("UtilityPole", 15.4, along, WALK, r:NextInteger(-4, 4))
		put("UtilityPole", along, -15.4, WALK, 90 + r:NextInteger(-4, 4))
	end
	put("StopSign", 14.2, -14.2, WALK, -6)
	put("StopSign", -14.2, 14.2, WALK, 174)
	put("FireHydrant", -14.2, -23, WALK, 30)
	put("FireHydrant", 14.2, 23, WALK, 210)

	-- Street clutter
	for _, p in {
		{ "TrashCan", 48, 17.5, 0 }, { "TrashCan", -48, -17.5, 90 },
		{ "StorageCrate", 24, -17.8, 8 }, { "Generator", -24, 17.6, -6 },
		{ "Dumpster", 62, 26, 90 }, { "TrashPile", -56, -27, 45 },
		{ "Pallet", -28, 56, 12 }, { "OilDrum", 26, -54, 0 },
	} do
		if not taken(p[2] :: number, p[3] :: number, "") then
			put(p[1] :: string, p[2] :: number, p[3] :: number, if math.abs(p[3] :: number) < 20 or math.abs(p[2] :: number) < 20 then WALK else 0, p[4] :: number)
		end
	end
end

local function biomePlants(region: string, half: number, isMajor: boolean)
	local trees = BIOME_TREES[region] or BIOME_TREES.forest
	local outerMin = if isMajor then 242 else 166
	local outerMax = half - 10
	local roadClear = if isMajor then 34 else 28
	local placed: { Vector2 } = {}

	local function tryPlace(px: number, py: number, spacing: number, scaleMin: number, scaleMax: number)
		if isOccupied(px, py) then
			return
		end
		if math.abs(px) < roadClear or math.abs(py) < roadClear then
			return
		end
		if isMajor and (math.abs(math.abs(px) - 160) < 24 or math.abs(math.abs(py) - 160) < 24) then
			return
		end
		local pt = Vector2.new(px, py)
		for _, other in placed do
			if (other - pt).Magnitude < spacing then
				return
			end
		end
		table.insert(placed, pt)
		plant(pick(trees), px, py, r:NextNumber(scaleMin, scaleMax))
	end

	-- Corner plazas / town-interior accent trees
	local spots = if isMajor
		then { { 212, 212 }, { -212, 212 }, { 212, -212 }, { -212, -212 }, { 118, 76 }, { -120, 74 }, { 82, -74 }, { -74, 76 } }
		else { { 164, 164 }, { -164, 164 }, { 164, -164 }, { -164, -164 }, { 92, 66 }, { -92, 66 }, { 92, -66 }, { -92, -66 } }
	for _, s in spots do
		tryPlace(s[1], s[2], 24, 0.72, 1.0)
	end

	-- Outer perimeter ring
	local attempts = if isMajor then 750 else 360
	local spacing = if region == "desert" or region == "waste" then 34 else 27
	for _ = 1, attempts do
		local px, py = r:NextNumber(-outerMax, outerMax), r:NextNumber(-outerMax, outerMax)
		if math.max(math.abs(px), math.abs(py)) > outerMin then
			tryPlace(px, py, spacing, 0.72, 1.15)
		end
	end
end

-- ORIGINAL HARLOW LAYOUT (kept identical so Harlow stays untouched and reproducible) ---------------------------------------------------------
local function harlowShops()
	local rows: { { any } } = {
		{ 41, 1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", tall = true } },
		{ 84, 1, { bays = 2, door = 2, stock = "office" } },
		{ 121, 1, { bays = 2, door = 1, stock = "shelves", sign = "ShopSign", wrecked = true } },
		{ -35, 1, { bays = 2, door = 2, stock = "shelves", sign = "ShopSign" } },
		{ -72, 1, { bays = 3, door = 1, stock = "office", tall = true } },
		{ 35, -1, { bays = 2, door = 1, stock = "shelves" } },
		{ 74, -1, { bays = 2, door = 2, stock = "office", wrecked = true } },
		{ -41, -1, { bays = 3, door = 3, stock = "shelves", sign = "ShopSign", tall = true } },
	}
	for i, row in rows do
		shop(`Shop{i}`, row[1], 32.9 * row[2], if row[2] > 0 then 0 else 180, row[3])
	end
	shop("Garage", -112, -58, 180, { bays = 3, door = 2, stock = "garage", sign = "ShopSign" })
	local put = at("Garage", -112, -30, 0)
	put("FuelPump", -8, 0, 0, 4)
	put("FuelPump", 6, 0.4, 0, -7)
	put("WreckedPickup", -1, -7, 0, 86)
	put("TyreStack", 15.6, -13, 0, 10)
	put("OilDrum", 18.4, -12, 0, 70)
	put("OilDrumPaint", 17.6, -9.6, 0, 20)
	shop("Cross1", 32.9, 72, -90, { bays = 2, door = 1, stock = "office" })
	shop("Cross2", -32.9, 72, 90, { bays = 2, door = 2, stock = "shelves", wrecked = true })
	shop("Cross3", 32.9, -72, -90, { bays = 2, door = 2, stock = "garage" })
end

local function populateRingHouses(region: string, ruinRate: number, damage: number, barricaded: boolean, skipQuadrants: { [string]: boolean }?)
	local palette = BIOME_TINTS[region] or Town.TINTS
	local heavyRuin = region == "burnt" or region == "waste"
	local lots: { { any } } = {}
	for _, side in { -1, 1 } do
		for _, x in { -118, -70, 66, 118 } do
			local qKey = (if x > 0 then "E" else "W") .. (if side > 0 then "N" else "S")
			if not (skipQuadrants and skipQuadrants[qKey]) then
				table.insert(lots, { x, 114 * side, if side > 0 then 180 else 0 })
			end
		end
		for _, x in { -118, -62, 62, 118 } do
			table.insert(lots, { x, 206 * side, if side > 0 then 0 else 180 })
		end
		for _, y in { -118, -62, 62, 118 } do
			table.insert(lots, { 206 * side, y, -90 * side })
		end
	end
	for i, lot in lots do
		local group = `House{i}`
		if chance(ruinRate) then
			ruin(group, lot[1], lot[2], lot[3], heavyRuin, pick(palette))
			yard(group, lot[1], lot[2], lot[3], 2, 1, region)
		else
			local bays = if chance(0.38) then 3 else 2
			local door = r:NextInteger(1, bays)
			house(group, lot[1], lot[2], lot[3], bays, door, { palette = palette, damage = damage, barricaded = barricaded })
			yard(group, lot[1], lot[2], lot[3], bays, door, region)
		end
	end
end

-- THE 9 NEW CITY & TOWN LAYOUTS -------------------------------------------------------------------------------------------------------------
local BUILDERS: { [string]: (meta: CityMeta) -> () } = {}

-- 1. FROSTPINE (Snow Major City, 3x3 grid, alpine mining & timber stronghold)
function BUILDERS.snow_city(meta)
	local pal = BIOME_TINTS.snow
	local mainRows: { { any } } = {
		{ 41, 1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal } },
		{ 84, 1, { bays = 2, door = 1, stock = "clinic", sign = "ShopSign", palette = pal } },
		{ 121, 1, { bays = 2, door = 2, stock = "foundry", wrecked = true, palette = pal } },
		{ -35, 1, { bays = 2, door = 2, stock = "armory", sign = "ShopSign", stories = 2, ladder = true, barricaded = true, palette = pal } },
		{ -76, 1, { bays = 3, door = 2, stock = "office", stories = 2, palette = pal } },
		{ -118, 1, { bays = 2, door = 1, stock = "shelves", palette = pal } },
		{ 35, -1, { bays = 2, door = 1, stock = "office", stories = 2, ladder = true, palette = pal } },
		{ 76, -1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", palette = pal } },
		{ 121, -1, { bays = 2, door = 1, stock = "clinic", wrecked = true, palette = pal } },
		{ -41, -1, { bays = 3, door = 3, stock = "foundry", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal } },
	}
	for i, row in mainRows do
		shop(`Shop{i}`, row[1], 32.9 * row[2], if row[2] > 0 then 0 else 180, row[3])
	end
	-- Snowbound service garage in SW quadrant
	truckStop("Garage", -104, -56, 180, pal, false)
	-- Cross-street storefronts
	shop("Cross1", 32.9, 72, -90, { bays = 2, door = 1, stock = "armory", barricaded = true, palette = pal })
	shop("Cross2", -32.9, 72, 90, { bays = 2, door = 2, stock = "shelves", palette = pal })
	shop("Cross3", 32.9, -72, -90, { bays = 2, door = 2, stock = "foundry", palette = pal })
	-- Alpine watchtower in NE quadrant + Timber/Mining foundry yard in NW quadrant + Fortified Winter Camp in SE quadrant
	watchtower("NorthWatchtower", 92, 74, -45, false)
	salvageYard("TimberFoundry", -92, 96, 180, true)
	compound("WinterCamp", 92, -96, 0, false)
	-- Residential ring (skipping NW and SE inner houses where TimberFoundry and WinterCamp sit)
	populateRingHouses(meta.region, 0.22, 0.35, true, { WN = true, ES = true })
	streetsGrid3x3(meta.region, true)
	biomePlants(meta.region, meta.half, true)
end

-- 2. RED MESA (Desert Major City, 3x3 grid, canyonland highway trade city)
function BUILDERS.desert_city(meta)
	local pal = BIOME_TINTS.desert
	local mainRows: { { any } } = {
		{ 41, 1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal } },
		{ 84, 1, { bays = 2, door = 2, stock = "armory", sign = "ShopSign", barricaded = true, palette = pal } },
		{ 121, 1, { bays = 2, door = 1, stock = "clinic", sign = "ShopSign", palette = pal } },
		{ -41, 1, { bays = 3, door = 1, stock = "office", stories = 2, ladder = true, palette = pal } },
		{ -84, 1, { bays = 2, door = 2, stock = "shelves", wrecked = true, palette = pal } },
		{ -121, 1, { bays = 2, door = 1, stock = "garage", palette = pal } },
		{ 35, -1, { bays = 2, door = 1, stock = "clinic", palette = pal } },
		{ 76, -1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, palette = pal } },
		{ 121, -1, { bays = 2, door = 2, stock = "office", wrecked = true, palette = pal } },
		{ -35, -1, { bays = 2, door = 2, stock = "armory", sign = "ShopSign", palette = pal } },
	}
	for i, row in mainRows do
		shop(`Shop{i}`, row[1], 32.9 * row[2], if row[2] > 0 then 0 else 180, row[3])
	end
	-- Big desert highway truck stop in SW quadrant
	truckStop("DesertTruckStop", -98, -56, 180, pal, false)
	-- Cross-street trading strip
	shop("Cross1", 32.9, 72, -90, { bays = 2, door = 1, stock = "shelves", sign = "ShopSign", palette = pal })
	shop("Cross2", -32.9, 72, 90, { bays = 2, door = 2, stock = "office", wrecked = true, palette = pal })
	shop("Cross3", 32.9, -72, -90, { bays = 2, door = 2, stock = "garage", palette = pal })
	shop("Cross4", -32.9, -72, 90, { bays = 2, door = 1, stock = "shelves", palette = pal })
	-- Oasis Palisade Trader Post in SE quadrant + Scrap Salvage Yard in NE quadrant + Watchtower on NW corner
	compound("OasisTradingPost", 92, -96, 0, true)
	salvageYard("MesaScrapYard", 92, 96, 180, false)
	watchtower("MesaWatchtower", -92, 74, 45, false)
	populateRingHouses(meta.region, 0.28, 0.42, false, { ES = true, EN = true })
	streetsGrid3x3(meta.region, false)
	biomePlants(meta.region, meta.half, true)
end

-- 3. ASHENFORD (Wasteland Major City, 3x3 grid, ruined 3-story downtown & military quarantine)
function BUILDERS.waste_city(meta)
	local pal = BIOME_TINTS.waste
	local mainRows: { { any } } = {
		{ 41, 1, { bays = 3, door = 2, stock = "armory", sign = "ShopSign", stories = 3, ladder = true, roofLoot = true, barricaded = true, palette = pal } },
		{ 84, 1, { bays = 2, door = 1, stock = "office", stories = 2, wrecked = true, palette = pal } },
		{ 121, 1, { bays = 2, door = 2, stock = "clinic", stories = 2, wrecked = true, barricaded = true, palette = pal } },
		{ -41, 1, { bays = 3, door = 1, stock = "office", stories = 3, ladder = true, roofLoot = true, wrecked = true, palette = pal } },
		{ -84, 1, { bays = 2, door = 2, stock = "armory", stories = 2, barricaded = true, palette = pal } },
		{ -121, 1, { bays = 2, door = 1, stock = "foundry", wrecked = true, palette = pal } },
		{ 41, -1, { bays = 3, door = 3, stock = "shelves", sign = "ShopSign", stories = 3, wrecked = true, ladder = true, roofLoot = true, palette = pal } },
		{ 84, -1, { bays = 2, door = 2, stock = "armory", stories = 2, barricaded = true, palette = pal } },
		{ 121, -1, { bays = 2, door = 1, stock = "office", wrecked = true, palette = pal } },
		{ -41, -1, { bays = 3, door = 2, stock = "clinic", sign = "ShopSign", stories = 2, wrecked = true, barricaded = true, palette = pal } },
	}
	for i, row in mainRows do
		shop(`Tower{i}`, row[1], 32.9 * row[2], if row[2] > 0 then 0 else 180, row[3])
	end
	-- Wrecked quarantine fuel depot
	truckStop("QuarantineDepot", -104, -56, 180, pal, true)
	-- Cross-street ruined blocks
	shop("Cross1", 32.9, 72, -90, { bays = 2, door = 1, stock = "armory", stories = 2, wrecked = true, ladder = true, palette = pal })
	shop("Cross2", -32.9, 72, 90, { bays = 2, door = 2, stock = "foundry", stories = 2, wrecked = true, palette = pal })
	shop("Cross3", 32.9, -72, -90, { bays = 2, door = 2, stock = "office", stories = 2, wrecked = true, palette = pal })
	-- Twin steel military watchtowers + Quarantined Command Compound + Wrecking Yard
	watchtower("SteelTowerNE", 92, 74, -45, true)
	watchtower("SteelTowerSW", -212, -212, 45, true)
	compound("QuarantineCommand", -92, 96, 180, false)
	salvageYard("MilitaryMotorPool", 92, -96, 0, false)
	-- Heavily bombed-out residential ring (~55% ruins, 75% damage)
	populateRingHouses(meta.region, 0.55, 0.78, true, { WN = true, ES = true })
	streetsGrid3x3(meta.region, true)
	biomePlants(meta.region, meta.half, true)
end

-- 4. PINEBROOK (NorthEast Forest Crossroads, quiet logging hamlet)
function BUILDERS.logging(meta)
	local pal = BIOME_TINTS.forest
	-- Corner commercial along Main Street
	shop("GeneralStore", 41, 32.9, 0, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, ladder = true, palette = pal })
	shop("HardwareOffice", -35, 32.9, 0, { bays = 2, door = 2, stock = "office", sign = "ShopSign", palette = pal })
	shop("ClinicCorner", 35, -32.9, 180, { bays = 2, door = 1, stock = "clinic", palette = pal })
	truckStop("RoadsideGarage", -78, -52, 180, pal, false)
	-- Cross-street buildings
	shop("CrossWorkshop", 32.9, 82, -90, { bays = 2, door = 1, stock = "garage", palette = pal })
	house("House1", -46, 86, 90, 2, 1, { palette = pal, damage = 0.25 })
	yard("House1", -46, 86, 90, 2, 1, meta.region)
	house("House2", 46, -86, -90, 3, 2, { palette = pal, damage = 0.25 })
	yard("House2", 46, -86, -90, 3, 2, meta.region)
	house("House3", 46, 136, -90, 2, 2, { palette = pal, damage = 0.3 })
	yard("House3", 46, 136, -90, 2, 2, meta.region)
	house("House4", -46, 136, 90, 2, 1, { palette = pal, damage = 0.3 })
	yard("House4", -46, 136, 90, 2, 1, meta.region)
	-- Outer main street homes + Timber Mill Yard in NE back quadrant + Ruin in SE
	house("House5", 118, 46, 0, 2, 1, { palette = pal, damage = 0.25 })
	yard("House5", 118, 46, 0, 2, 1, meta.region)
	house("House6", -118, 46, 0, 3, 2, { palette = pal, damage = 0.3 })
	yard("House6", -118, 46, 0, 3, 2, meta.region)
	ruin("Ruin1", 118, -46, 180, false, pal[5])
	yard("Ruin1", 118, -46, 180, 2, 1, meta.region)
	salvageYard("LoggingMill", 122, 122, 0, true)
	watchtower("FireLookout", -122, 122, 135, false)
	streetsCrossroads(meta.region, false)
	biomePlants(meta.region, meta.half, false)
end

-- 5. MILLHAVEN (South Forest Border Outpost guarding the highway into Wasteland)
function BUILDERS.border(meta)
	local pal = BIOME_TINTS.forest
	shop("SupplyPost", 41, 32.9, 0, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, barricaded = true, ladder = true, palette = pal })
	shop("ArmoryPost", -41, 32.9, 0, { bays = 3, door = 1, stock = "armory", sign = "ShopSign", barricaded = true, palette = pal })
	shop("FieldClinic", -35, -32.9, 180, { bays = 2, door = 2, stock = "clinic", barricaded = true, palette = pal })
	shop("MotorBay", 35, -32.9, 180, { bays = 2, door = 1, stock = "garage", palette = pal })
	-- Fortified Militia Compound in SE quadrant + Watchtower in SW quadrant facing Wasteland
	compound("MilitiaCompound", 120, -118, 180, false)
	watchtower("BorderTower", -116, -116, 45, true)
	-- Northern residential block
	house("House1", 46, 86, -90, 2, 1, { palette = pal, damage = 0.35, barricaded = true })
	yard("House1", 46, 86, -90, 2, 1, meta.region)
	house("House2", -46, 86, 90, 3, 2, { palette = pal, damage = 0.35, barricaded = true })
	yard("House2", -46, 86, 90, 3, 2, meta.region)
	house("House3", 46, 136, -90, 2, 2, { palette = pal, damage = 0.4 })
	yard("House3", 46, 136, -90, 2, 2, meta.region)
	ruin("Ruin1", -46, 136, 90, false, pal[5])
	yard("Ruin1", -46, 136, 90, 2, 1, meta.region)
	house("House4", 118, 46, 0, 2, 1, { palette = pal, damage = 0.35, barricaded = true })
	yard("House4", 118, 46, 0, 2, 1, meta.region)
	house("House5", -118, 46, 0, 2, 2, { palette = pal, damage = 0.35 })
	yard("House5", -118, 46, 0, 2, 2, meta.region)
	house("House6", 120, 120, 0, 3, 2, { palette = pal, damage = 0.3 })
	yard("House6", 120, 120, 0, 3, 2, meta.region)
	streetsCrossroads(meta.region, true)
	biomePlants(meta.region, meta.half, false)
end

-- 6. COLDCREEK (SnowWest Isolated Frozen Valley Depot)
function BUILDERS.snow_outpost(meta)
	local pal = BIOME_TINTS.snow
	shop("FrostLodgeStore", 41, 32.9, 0, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal })
	shop("RangerStation", -35, 32.9, 0, { bays = 2, door = 1, stock = "armory", sign = "ShopSign", barricaded = true, palette = pal })
	truckStop("ColdcreekFuel", 82, -52, 180, pal, false)
	shop("ClinicShack", -35, -32.9, 180, { bays = 2, door = 2, stock = "clinic", palette = pal })
	-- Winter survivor camp in NW back quadrant
	compound("ColdcreekCamp", -122, 122, 0, false)
	watchtower("ValleyWatchtower", 122, 122, -135, false)
	-- Houses & ruins
	house("House1", 46, 86, -90, 2, 1, { palette = pal, damage = 0.35 })
	yard("House1", 46, 86, -90, 2, 1, meta.region)
	house("House2", -46, 86, 90, 2, 2, { palette = pal, damage = 0.35 })
	yard("House2", -46, 86, 90, 2, 2, meta.region)
	house("House3", 46, 136, -90, 3, 2, { palette = pal, damage = 0.4 })
	yard("House3", 46, 136, -90, 3, 2, meta.region)
	ruin("Ruin1", -46, -86, 90, false, pal[4])
	yard("Ruin1", -46, -86, 90, 2, 1, meta.region)
	house("House4", -46, -136, 90, 2, 1, { palette = pal, damage = 0.4 })
	yard("House4", -46, -136, 90, 2, 1, meta.region)
	house("House5", -118, 46, 0, 2, 1, { palette = pal, damage = 0.3 })
	yard("House5", -118, 46, 0, 2, 1, meta.region)
	ruin("Ruin2", -118, -118, 90, false, pal[5])
	yard("Ruin2", -118, -118, 90, 2, 1, meta.region)
	streetsCrossroads(meta.region, false)
	biomePlants(meta.region, meta.half, false)
end

-- 7. CINDERFALL (Cinder Woods Wildfire-Ravaged Crossroads Town)
function BUILDERS.burnt_town(meta)
	local pal = BIOME_TINTS.burnt
	shop("CharredMarket", 41, 32.9, 0, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", wrecked = true, ladder = true, palette = pal })
	shop("BurntOffice", -35, 32.9, 0, { bays = 2, door = 1, stock = "office", stories = 2, wrecked = true, palette = pal })
	shop("AshClinic", 35, -32.9, 180, { bays = 2, door = 2, stock = "clinic", wrecked = true, barricaded = true, palette = pal })
	truckStop("ScorchedGarage", -78, -52, 180, pal, true)
	-- Fireline watchtower & survivor refuge
	watchtower("FirelineTower", 118, -118, -45, false)
	-- Heavy ruin ratio (~55% burned out foundations & chimneys)
	ruin("Ruin1", 46, 86, -90, true, pal[2])
	yard("Ruin1", 46, 86, -90, 2, 1, meta.region)
	house("House1", -46, 86, 90, 2, 1, { palette = pal, damage = 0.72, barricaded = true })
	yard("House1", -46, 86, 90, 2, 1, meta.region)
	ruin("Ruin2", 46, 136, -90, true, pal[4])
	yard("Ruin2", 46, 136, -90, 2, 1, meta.region)
	ruin("Ruin3", -46, 136, 90, true, pal[2])
	yard("Ruin3", -46, 136, 90, 2, 1, meta.region)
	house("House2", 118, 46, 0, 2, 2, { palette = pal, damage = 0.68, barricaded = true })
	yard("House2", 118, 46, 0, 2, 2, meta.region)
	ruin("Ruin4", -118, 46, 0, true, pal[3])
	yard("Ruin4", -118, 46, 0, 2, 1, meta.region)
	house("House3", 46, -116, -90, 2, 1, { palette = pal, damage = 0.7 })
	yard("House3", 46, -116, -90, 2, 1, meta.region)
	ruin("Ruin5", 120, 120, 180, true, pal[4])
	yard("Ruin5", 120, 120, 180, 2, 1, meta.region)
	streetsCrossroads(meta.region, false)
	biomePlants(meta.region, meta.half, false)
end

-- 8. EMBER JUNCTION (BurntSouth Industrial Foundry & Wrecking Yard)
function BUILDERS.burnt_yard(meta)
	local pal = BIOME_TINTS.burnt
	shop("FoundryHallA", 41, 32.9, 0, { bays = 3, door = 2, stock = "foundry", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal })
	shop("FoundryHallB", -41, 32.9, 0, { bays = 3, door = 1, stock = "armory", stories = 2, wrecked = true, barricaded = true, palette = pal })
	shop("DispatchOffice", 35, -32.9, 180, { bays = 2, door = 1, stock = "office", palette = pal })
	shop("PartsDepot", -35, -32.9, 180, { bays = 2, door = 2, stock = "garage", wrecked = true, palette = pal })
	-- Huge wrecking yard in NW quadrant + fortified steel watchtower in SE quadrant
	salvageYard("EmberWreckingYard", -122, 122, 0, false)
	watchtower("JunctionBunker", 118, -118, -45, true)
	compound("SmelterCamp", 122, 122, 180, false)
	-- Scorched worker homes & ruins
	ruin("Ruin1", -46, 88, 90, true, pal[2])
	yard("Ruin1", -46, 88, 90, 2, 1, meta.region)
	house("House1", 46, 88, -90, 2, 1, { palette = pal, damage = 0.65, barricaded = true })
	yard("House1", 46, 88, -90, 2, 1, meta.region)
	ruin("Ruin2", -46, -88, 90, true, pal[4])
	yard("Ruin2", -46, -88, 90, 2, 1, meta.region)
	house("House2", -46, -138, 90, 2, 2, { palette = pal, damage = 0.65 })
	yard("House2", -46, -138, 90, 2, 2, meta.region)
	ruin("Ruin3", -118, -118, 90, true, pal[3])
	yard("Ruin3", -118, -118, 90, 2, 1, meta.region)
	streetsCrossroads(meta.region, true)
	biomePlants(meta.region, meta.half, false)
end

-- 9. DUSTWATCH (DesertSouth Frontier Truck Stop & Oasis Compound)
function BUILDERS.desert_stop(meta)
	local pal = BIOME_TINTS.desert
	truckStop("DustwatchTruckStop", -78, 52, 0, pal, false)
	shop("FrontierStore", 41, 32.9, 0, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", stories = 2, ladder = true, roofLoot = true, palette = pal })
	shop("SheriffOffice", 35, -32.9, 180, { bays = 2, door = 1, stock = "armory", sign = "ShopSign", barricaded = true, palette = pal })
	shop("DesertClinic", -35, -32.9, 180, { bays = 2, door = 2, stock = "clinic", wrecked = true, palette = pal })
	-- Oasis compound in SE quadrant + Watchtower in NE quadrant
	compound("DustwatchOasis", 122, -120, 180, true)
	watchtower("CanyonTower", 118, 118, -135, false)
	-- Desert ranch homes & sun-bleached ruins
	house("House1", 46, 88, -90, 2, 1, { palette = pal, damage = 0.38 })
	yard("House1", 46, 88, -90, 2, 1, meta.region)
	house("House2", 46, 138, -90, 2, 2, { palette = pal, damage = 0.4 })
	yard("House2", 46, 138, -90, 2, 2, meta.region)
	house("House3", -46, -88, 90, 3, 2, { palette = pal, damage = 0.42 })
	yard("House3", -46, -88, 90, 3, 2, meta.region)
	ruin("Ruin1", -46, -138, 90, false, pal[4])
	yard("Ruin1", -46, -138, 90, 2, 1, meta.region)
	ruin("Ruin2", -122, -118, 0, false, pal[5])
	yard("Ruin2", -122, -118, 0, 2, 1, meta.region)
	house("House4", -122, 122, 180, 2, 1, { palette = pal, damage = 0.35 })
	yard("House4", -122, 122, 180, 2, 1, meta.region)
	streetsCrossroads(meta.region, false)
	biomePlants(meta.region, meta.half, false)
end

-- TRADER OUTPOSTS ---------------------------------------------------------------------------------------------------------------------------
-- One layout, dressed for each trader: a walled yard with its gate on the road, the store at the back, stations on the left, the trader's own trade on
-- the right. Pieces are { model, x, y, turn, z }. Everything but the stations is renamed "Display" .. name, so the goods can't be looted or broken.
type Outpost = {
	wall: string,
	panel: string,
	stories: number,
	slot: string,
	left: { { any } },
	right: { { any } },
	yard: { { any } },
	look: any, -- a Survivor.Look
	paint: Color3,
}
local STATIONS = { Forge = true, Workbench = true, Campfire = true }
local YARD = 36 -- half the outer width; TerrainGen keeps 54 studs level, which covers the corners

local OUTPOSTS: { [string]: Outpost } = {
	rekt = {
		wall = "Palisade", panel = "PlankPanel", stories = 1, slot = "dirt",
		left = { { "ToolChest", 3.8, 3, 90 }, { "StorageCrate", -3.4, 3, 88 }, { "Pallet", 0, -3, 12 }, { "PlankBundle", 0, -3, 14, 0.72 } },
		right = { { "ShelfGondola", 4, 5, -90 }, { "ShelfGondola", 4, 0.6, -90 }, { "WaterJar", -0.6, -3, 0 }, { "WaterJar", 0.2, -3.4, 40 } },
		yard = {
			{ "Pallet", 24, 6, 4 }, { "PlankBundle", 24, 6, 8, 0.72 }, { "Pallet", 24, 11, -6 }, { "PlankBundle", 24, 11, -3, 0.72 }, { "FallenLog", 30.5, -8, 90 },
			{ "Stump", 25, -4, 20 }, { "StorageCrate", 30, 8, -90 }, { "StorageCrate", 30, 14, -86 }, { "TableWood", 24, -16, 12 }, { "CardboardStack", 30, -20, 20 },
		},
		look = { skin = 3, face = 5, hair = 3, tint = 4, outfit = 2, dye = 2, hat = 4 }, paint = Color3.fromRGB(196, 214, 150),
	},
	jen = {
		wall = "CobbleBlock", panel = "PlankPanel", stories = 1, slot = "gravel",
		left = { { "BedFrame", -3, 1, 0 }, { "FirstAidCabinet", 4.9, 3, -90, 5.6 }, { "TableWood", 2.6, 3, 90 }, { "BandageRoll", 2, 3.2, 30, 2.6 } },
		right = { { "ShelfGondola", 4, 5, -90 }, { "ShelfGondola", 4, 0.6, -90 }, { "Locker", 0, 3, 0 }, { "BandageRoll", 0.4, -3, 0 } },
		yard = {
			{ "BedFrame", 22.4, 12, 0 }, { "BedFrame", 29.4, 12, 0 }, { "FloorLamp", 25.6, 15, 0 }, { "TableWood", 27, 1, 4 }, { "WaterJar", 26.8, 0.9, 0, 2.6 },
			{ "ChairWood", 27, -4, 180 }, { "StorageCrate", 30, -12, -88 }, { "CardboardStack", 29, -19, 80 }, { "Backpack", 23.6, 4, 60 },
		},
		look = { skin = 2, face = 1, hair = 4, tint = 5, outfit = 3, dye = 4, hat = 1 }, paint = Color3.fromRGB(226, 132, 110),
	},
	bob = {
		wall = "ConcreteBlock", panel = "ConcretePanel", stories = 1, slot = "worn",
		left = { { "TyreStack", -3.4, 4, 0 }, { "TyreStack", -3.4, 0, 30 }, { "ToolChest", 3.8, 2, 90 }, { "CarBattery", 0.6, -3, 20 } },
		right = { { "Generator", -2.8, 3, 90 }, { "OilDrum", 3.4, 4, 0 }, { "OilDrumPaint", 3.6, 1.4, 60 }, { "FuelCan", 0.4, -3, 15 }, { "FuelCan", 1.6, -2.6, 50 } },
		yard = {
			{ "FuelPump", 21.5, -8, 90 }, { "FuelPump", 21.5, -16, 90 }, { "WreckedPickup", 28, -10, 2 }, { "WreckedSedan", 28, 10, 176 }, { "TyreStack", 22.6, 4, 10 },
			{ "ScrapMetalPile", 22.6, 0, 40 }, { "Dumpster", 27, 24.5, 180 },
		},
		look = { skin = 4, face = 4, hair = 1, tint = 1, outfit = 2, dye = 2, hat = 3 }, paint = Color3.fromRGB(240, 190, 96),
	},
	hugh = {
		wall = "PlankBlock", panel = "PlankPanel", stories = 2, slot = "frost",
		left = { { "WeaponCrate", -3.2, 2, 90 }, { "WeaponCrate", 3.2, 2, 90 }, { "AmmoBox", 0, 3, 10 }, { "AmmoBox", 0.4, -3, 50 } },
		right = { { "Locker", -4, 3.6, 90 }, { "Locker", -4, 1, 90 }, { "Safe", 3.4, 3, -90 }, { "WeaponCrate", 1.4, -3, 4 } },
		yard = {
			{ "SandbagWall", 26, -20, 0 }, { "AmmoBox", 23.6, -23, 20 }, { "WeaponCrate", 28.6, -23.4, 4 }, { "WoodFrame", 24, 14, 0 }, { "WoodFrame", 30, 14, 0 },
			{ "OilDrum", 22.4, 0, 0 }, { "StorageCrate", 29.8, 0, -90 }, { "StorageCrate", 29.8, 5, -86 },
		},
		look = { skin = 2, face = 3, hair = 1, tint = 6, outfit = 4, dye = 3, hat = 2 }, paint = Color3.fromRGB(176, 208, 230),
	},
	joel = {
		wall = "SteelBlock", panel = "ConcretePanel", stories = 2, slot = "worn",
		left = { { "Safe", -3.4, 4, 90 }, { "Safe", -3.4, 0.6, 90 }, { "WeaponCrate", 3.2, 2, 90 }, { "AmmoBox", 0.4, -3, 30 } },
		right = { { "StorageCrate", -3.2, 2, 90 }, { "Locker", 4, 3.6, -90 }, { "Locker", 4, 1, -90 }, { "ScrapMetalPile", 0.4, -3, 0 } },
		yard = {
			{ "WreckedSedanBurnt", 27, -10, 4 }, { "Generator", 24, 6, 90 }, { "OilDrumPaint", 30, 4, 0 }, { "OilDrum", 30.4, 6.4, 40 }, { "Dumpster", 29, 13, -90 },
			{ "ScrapMetalPile", 23, 0.6, 20 }, { "WeaponCrate", 23, 11, 90 },
		},
		look = { skin = 5, face = 2, hair = 6, tint = 1, outfit = 3, dye = 5, hat = 6 }, paint = Color3.fromRGB(214, 206, 180),
	},
}

for id, look in OUTPOSTS do
	STOCK["trader_" .. id] = function(put, i, _bays, door)
		if i == door then -- the counter faces the door, the trader stands behind it
			for _, x in { -2.4, 2.4 } do
				put("Desk", x, 2, 0.3)
			end
			put("CashRegister", 2.8, 1.8, 2.86)
			put("OilLantern", -3.2, 2.4, 4.17)
			return
		end
		for _, p in if i < door then look.left else look.right do
			put(p[1], p[2], p[3], 0.3 + (p[5] or 0), p[4])
		end
	end
end

local function outpost(id: string, turn: number)
	local look = OUTPOSTS[id]
	local put = at("Yard", 0, 0, turn)
	shop("Store", -13 * math.sin(math.rad(turn)), 13 * math.cos(math.rad(turn)), turn, { bays = 3, door = 2, stock = "trader_" .. id, stories = look.stories, sign = "ShopSign" })

	-- wall, with a 16 wide gate under a sign
	if look.wall == "Palisade" then
		for k = -32, 32, 8 do
			put("Palisade", k, YARD, 0, 180)
			put("Palisade", -YARD, k, 0, -90)
			put("Palisade", YARD, k, 0, 90)
			if math.abs(k) > 8 then
				put("Palisade", k, -YARD)
			end
		end
	else
		local function stack(x: number, y: number)
			for z = 0, 4, 4 do
				put(if chance(0.1) then look.wall .. "Damaged" else look.wall, x, y, z)
			end
		end
		for k = -34, 34, 4 do
			stack(k, 34)
			if math.abs(k) > 12 then
				stack(k, -34)
			end
			if math.abs(k) < 34 then
				stack(-34, k)
				stack(34, k)
			end
		end
	end
	local post = if look.wall == "Palisade" then "PlankBlock" else look.wall
	for side = -1, 1, 2 do
		for z = 0, 8, 4 do
			put(post, 10 * side, -34, z)
		end
		put("SandbagWall", 15 * side, -41, 0, -14 * side)
		put("Floodlight", 14 * side, -28.5, 0, 180 + 20 * side)
	end
	for x = -6, 6, 4 do
		put(look.panel, x, -34, 8)
	end

	put("Forge", -29.5, 17, 0, 270)
	put("Workbench", -29.8, 4, 0, 90)
	put("Campfire", -22, -15, 0, 15)
	put("ChairWood", -27.2, -16.4, 0, 62)
	put("ChairWood", -17, -17.2, 0, -58)
	put("Generator", -30, -27, 0, 90)
	put("OilDrum", -30, -23, 0, 40)
	for _, p in look.yard do
		put(p[1], p[2], p[3], p[5] or 0, p[4])
	end
end

-- ROADSIDE PLACES: one lone building each, road towards -y ------------------------------------------------------------------------------------
-- They keep to 27 studs either side and behind, the three small ones (cabin, ruin, tower) to 30 from the middle.
type Roadside = (put: Put, turn: number, region: string, palette: { Color3 }, rough: boolean) -> ()
local ROADSIDE: { [string]: Roadside } = {}

local function setBack(turn: number, y: number, spec: Shop) -- a shop `y` studs back from the middle
	local a = math.rad(turn)
	shop("Building", -y * math.sin(a), y * math.cos(a), turn, spec)
	addPave(0, 0, turn, -22, -26, 22, y - 13, "worn")
end

function ROADSIDE.fuel(put, turn, _region, palette, rough)
	truckStop("Building", 0, 0, turn, palette, rough)
	put("Safe", -16.2, 19, 0.3, 90)
end

function ROADSIDE.store(put, turn, _region, palette, rough)
	setBack(turn, 6, { bays = 3, door = 2, stock = "shelves", sign = "ShopSign", ladder = true, roofLoot = true, barricaded = rough, palette = palette })
	put("Safe", -15.5, -3.2, 0.3, 90)
	put(if rough then "WreckedSedanBurnt" else "WreckedSedan", -12, -17, 0, 78)
	put("TrashCan", 8, -8.6, 0, 30)
	put("Dumpster", 23.4, 12, 0, 90)
	put("CardboardStack", 22.4, 4, 0, 15)
end

function ROADSIDE.workshop(put, turn, _region, palette, rough)
	setBack(turn, 8, { bays = 3, door = 2, stock = "foundry", sign = "ShopSign", ladder = true, barricaded = rough, palette = palette })
	put("Safe", 16.2, 0, 0.3, -90)
	put("WreckedPickup", -14, -16, 0, 75)
	put(if rough then "WreckedSedanBurnt" else "WreckedSedan", 13, -17, 0, -80)
	put("TyreStack", 22, -3, 0, 15)
	put("OilDrum", 22.4, 8, 0, 60)
	put("ScrapMetalPile", -23, 4, 0, 40)
end

function ROADSIDE.patrol(put, turn, _region, palette, rough)
	setBack(turn, 6, { bays = 2, door = 1, stock = "office", sign = "ShopSign", ladder = true, roofLoot = true, barricaded = rough, palette = palette })
	put("RoadBarrier", -15, -20, 0, 20)
	put("RoadBarrier", 15, -20, 0, -20)
	put("SandbagWall", 6, -14, 0, 4)
	put("Floodlight", -17, -9, 0, 15)
	put(if rough then "WreckedSedanBurnt" else "WreckedSedan", 20, 2, 0, 6)
	put("DuffelBag", 9, -10, 0, 50)
end

function ROADSIDE.clinic(put, turn, _region, palette, rough)
	setBack(turn, 6, { bays = 2, door = 1, stock = "clinic", sign = "ShopSign", barricaded = rough, palette = palette })
	put("Safe", 10, 0.6, 0.3, -90)
	put("WreckedPickup", 20, -2, 0, 176)
	put("Dumpster", -18.4, 11, 0, -90)
	put("DuffelBag", 2, -9.6, 0, 40)
	put("TrashPile", -17, 2, 0, 70)
end

function ROADSIDE.farm(put, turn, region, palette, rough)
	house("Building", 0, 0, turn, 3, 2, { palette = palette, damage = if rough then 0.6 else 0.3, barricaded = true })
	yard("Building", 0, 0, turn, 3, 2, region)
	put("WeaponCrate", 11.5, -9.8, 1.5)
	put("WreckedPickup", 24.5, -7, 0, 4)
	put("StorageCrate", 24, 9, 0, -88)
	put("Pallet", -24, 2, 0, 8)
	put("PlankBundle", -24, 2, 0.75, 10)
	put("Workbench", -23.4, -8, 0, 90)
end

function ROADSIDE.cabin(put, turn, region, palette, rough)
	house("Building", 0, 0, turn, 2, 2, { palette = palette, damage = if rough then 0.6 else 0.3, barricaded = true })
	yard("Building", 0, 0, turn, 2, 2, region)
	put("Safe", 9.6, -9.4, 1.5, 180)
	put("StorageCrate", -17.6, -7, 0, 90)
end

function ROADSIDE.ruin(put, turn, region, palette, _rough)
	ruin("Building", 0, 0, turn, true, pick(palette))
	yard("Building", 0, 0, turn, 2, 1, region)
	put("WeaponCrate", -16.6, 2, 0, 90)
end

function ROADSIDE.tower(put, turn, region, _palette, _rough)
	watchtower("Building", 0, 0, turn, region == "waste")
	put("StorageCrate", 10.6, 3, 0, -90)
	put("Bedroll", 10.4, -4, 0, 80)
end

-- PLAN ENTRYPOINTS --------------------------------------------------------------------------------------------------------------------------
function Town.plan(seed: number): { Item }
	items, occupied, solid, paveZones, r = {}, {}, {}, {}, Random.new(seed)
	harlowShops()
	populateRingHouses("forest", 0.14, 0.35, false, nil)
	streetsGrid3x3("forest", false)
	biomePlants("forest", 330, true)
	return items
end

function Town.planCity(id: string): ({ Item }, { { rect: Rect2D, slot: string } }, CityMeta)
	local meta = CITIES_BY_ID[id]
	assert(meta, `Unknown city id: {id}`)
	items, occupied, solid, paveZones, r = {}, {}, {}, {}, Random.new(meta.seed)
	local builder = BUILDERS[meta.style]
	if builder then
		builder(meta)
	else
		return Town.plan(meta.seed), paveZones, meta
	end
	return items, paveZones, meta
end

-- Studio ------------------------------------------------------------------------------------------------------------------------------------
function Town.prepare(from: Instance): { string }
	local bounds = require(script.Parent.ModelBounds)
	local store = ServerStorage:FindFirstChild("Buildings") or Instance.new("Folder")
	store.Name = "Buildings"
	store.Parent = ServerStorage
	local wrong = {}
	for _, mesh in from:GetDescendants() do
		local box = bounds[mesh.Name]
		if not box or not mesh:IsA("MeshPart") or mesh:IsDescendantOf(store) or store:FindFirstChild(mesh.Name) then
			continue
		end
		if (mesh.Size - box[2]).Magnitude > 0.02 * box[2].Magnitude then
			table.insert(wrong, `{mesh.Name} is {mesh.Size}, should be {box[2]}`)
			continue
		end
		local piece = Instance.new("Model")
		piece.Name = mesh.Name
		local part = mesh
		local wrapper = mesh.Parent
		part.Anchored = true
		local longest = math.max(part.Size.X, part.Size.Y, part.Size.Z)
		part.CanCollide = longest > 1.4 and part.Name ~= "Rug" and part.Name ~= "Curtains"
		part.CanTouch = false
		part.CastShadow = longest > 1.4
		local shaped = part.Name:find("^House") or part.Name:find("^Shop") or part.Name:find("WindowFrame$") or part.Name == "Porch" or part.Name == "WaterTower"
		part.CollisionFidelity = if shaped then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Hull
		part.CFrame = CFrame.Angles(0, math.pi, 0) * CFrame.new(-box[1].X, box[1].Y, -box[1].Z)
		part.Parent = piece
		if wrapper and wrapper:IsA("Model") and #wrapper:GetChildren() == 0 then
			wrapper:Destroy()
		end
		piece.WorldPivot = CFrame.identity
		piece.Parent = store
	end
	for name in bounds do
		if not store:FindFirstChild(name) then
			table.insert(wrong, name .. " is not imported")
		end
	end
	return wrong
end

-- Swaps the soil inside a flat rectangle (x0, z0, x1, z1) for another of TerrainGen's ground slots.
local function pave(rect: { number }, y: number, slot: number)
	local lowX = math.round(rect[1] / 4) * 4
	local lowZ = math.round(rect[2] / 4) * 4
	local highX = math.round(rect[3] / 4) * 4
	local highZ = math.round(rect[4] / 4) * 4
	if highX <= lowX or highZ <= lowZ then
		return
	end
	local terrain = workspace.Terrain
	local low = Vector3.new(lowX, math.floor(y / 4) * 4 - 8, lowZ)
	local high = Vector3.new(highX, low.Y + 16, highZ)
	local region = Region3.new(low, high)
	local soil = terrain:ReadVoxelChannels(region, 4, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
	soil.Size = nil
	for i, sheet in soil.SolidMaterialIndex do
		for j, row in sheet do
			for k in row do
				if soil.SolidOccupancy[i][j][k] > 0 then
					row[k] = slot
				end
			end
		end
	end
	terrain:WriteVoxelChannels(region, 4, soil)
end

-- Adds functional climbable trusses to town ladders, subtle firelight to campfires, and gentle beams to floodlights.
local function enhancePiece(piece: Model, modelName: string, pivotCF: CFrame)
	if modelName == "Ladder" then
		local truss = Instance.new("TrussPart")
		truss.Name = "ClimbZone"
		truss.Size = Vector3.new(2, 4, 2)
		truss.Transparency = 1
		truss.Anchored = true
		truss.CanCollide = true
		truss.CanQuery = false
		truss.CFrame = pivotCF * CFrame.new(0, 2, 0)
		truss.Parent = piece
	elseif modelName == "Campfire" then
		local part = piece:FindFirstChildWhichIsA("BasePart")
		if part then
			local spot = Instance.new("Attachment")
			spot.Name = "FireSpot"
			spot.Position = Vector3.new(0, 1.3, 0)
			spot.Parent = part
			local lamp = Instance.new("PointLight")
			lamp.Color = Color3.fromRGB(255, 152, 68)
			lamp.Brightness = 2.4
			lamp.Range = 30
			lamp.Shadows = false
			lamp.Parent = spot
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 130)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 128, 30)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 26, 8)),
			})
			fire.LightEmission = 1
			fire.LightInfluence = 0
			fire.Size = NumberSequence.new(0.65, 0.1)
			fire.Lifetime = NumberRange.new(0.35, 0.65)
			fire.Rate = 24
			fire.Speed = NumberRange.new(1.4, 3.0)
			fire.Acceleration = Vector3.new(0, 4, 0)
			fire.Parent = spot
		end
	elseif modelName == "OilLantern" then
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range = Color3.fromRGB(255, 190, 110), 1.6, 26
		lamp.Parent = piece:FindFirstChildWhichIsA("BasePart")
	elseif modelName == "Floodlight" then
		local part = piece:FindFirstChildWhichIsA("BasePart")
		if part then
			local spot = Instance.new("Attachment")
			spot.Name = "LampSpot"
			spot.Position = Vector3.new(0, 2.8, -0.4)
			spot.Parent = part
			local beam = Instance.new("SpotLight")
			beam.Face = Enum.NormalId.Front
			beam.Color = Color3.fromRGB(255, 240, 206)
			beam.Brightness = 2.2
			beam.Range = 42
			beam.Angle = 72
			beam.Shadows = false
			beam.Parent = spot
		end
	end
end

local function instantiatePlan(folderName: string, x: number, y: number, z: number, region: string, displayName: string, skulls: number, plan: { Item }, extraPaves: { { rect: Rect2D, slot: string } }): ({ string }, number)
	local SOIL = Gen.SLOTS
	local store = ServerStorage:FindFirstChild("Buildings")
	assert(store, "Import the building models into ServerStorage.Buildings first")
	local leafy = ServerStorage:FindFirstChild("Foliage")
	local templates: { [string]: Model } = {}
	local missing: { string } = {}
	for _, item in plan do
		if not templates[item.model] and not table.find(missing, item.model) then
			local found = store:FindFirstChild(item.model) or (leafy and leafy:FindFirstChild(item.model))
			if found then
				templates[item.model] = found :: Model
			else
				table.insert(missing, item.model)
			end
		end
	end

	local old = workspace:FindFirstChild(folderName)
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = folderName
	root:SetAttribute("IsTown", true)
	root:SetAttribute("DisplayName", displayName)
	root:SetAttribute("Region", region)
	root:SetAttribute("Skulls", skulls)
	root.Parent = workspace

	-- Build grouped models outside DataModel first, then parent per group with yields so Studio never stalls.
	local groups: { [string]: Model } = {}
	local groupOrder: { string } = {}
	local floors: { { number } } = {}
	local placedCount = 0

	for i, item in plan do
		local tpl = templates[item.model]
		if not tpl then
			continue
		end
		local group = groups[item.group]
		if not group then
			group = Instance.new("Model")
			group.Name = item.group
			groups[item.group] = group
			table.insert(groupOrder, item.group)
		end
		local piece = tpl:Clone()
		if item.scale ~= 1 then
			piece:ScaleTo(piece:GetScale() * item.scale)
		end
		local cf = CFrame.new(x + item.x, y + item.z, z - item.y) * CFrame.Angles(0, math.rad(item.turn), 0) * CFrame.Angles(math.rad(item.tilt), 0, 0)
		piece:PivotTo(cf)
		enhancePiece(piece, item.model, cf)
		if item.model == "HouseFloor" or item.model == "ShopFloor" or item.model == "Porch" then
			local box, size = piece:GetBoundingBox()
			local half = (box - box.Position):VectorToWorldSpace(size / 2)
			local dx, dz = math.abs(half.X), math.abs(half.Z)
			table.insert(floors, { math.round(box.X - dx), math.round(box.Z - dz), math.round(box.X + dx), math.round(box.Z + dz) })
		end
		if item.tint and item.tint ~= Town.TINTS[1] then
			for _, skin in piece:GetDescendants() do
				if skin:IsA("SurfaceAppearance") then
					skin.Color = item.tint
				end
			end
		end
		piece.Parent = group
		placedCount += 1
		if i % 150 == 0 then
			task.wait()
		end
	end

	for _, groupName in groupOrder do
		groups[groupName].Parent = root
		task.wait()
	end

	-- Pave extra yard/forecourt rectangles (convert plan space [x0,y0,x1,y1] -> world [x0, z - y1, x1, z - y0])
	for _, pz in extraPaves do
		local rectW = {
			math.round(x + pz.rect[1]),
			math.round(z - pz.rect[4]),
			math.round(x + pz.rect[3]),
			math.round(z - pz.rect[2]),
		}
		local slotInfo = SOIL[pz.slot] or SOIL.worn
		pave(rectW, y, slotInfo[1])
		table.insert(floors, rectW)
	end

	local floorSlot = (SOIL[BIOME_FLOOR_SLOT[region] or "dirt"] or SOIL.dirt)[1]
	for idx, rect in floors do
		if idx <= #floors - #extraPaves then
			pave(rect, y, floorSlot)
		end
		if idx % 40 == 0 then
			task.wait()
		end
	end

	root:SetAttribute("Floors", HttpService:JSONEncode(floors))
	return missing, placedCount
end

-- Legacy Harlow builder (preserved for compatibility).
function Town.place(x: number, y: number, z: number, seed: number): { string }
	local plan = Town.plan(seed)
	local missing = instantiatePlan("Harlow", x, y, z, "forest", "Harlow", 2, plan, { { rect = { -134, -46, -88, -14 }, slot = "worn" } })
	return missing
end

-- Builds one named city from TerrainGen.TOWNS into workspace.<id>.
function Town.placeCity(id: string): ({ string }, number)
	local plan, extraPaves, meta = Town.planCity(id)
	return instantiatePlan(meta.id, meta.x, meta.y, meta.z, meta.region, meta.displayName, meta.skulls, plan, extraPaves)
end

-- Which way the road leaves a clearing, in degrees of plan turn.
local function roadTurn(x: number, z: number): number
	local best, turn = math.huge, 0
	for deg = 0, 355, 5 do
		local a = math.rad(deg)
		local _, near, wide = Gen.survey(x + 48 * math.sin(a), z + 48 * math.cos(a))
		if wide == 6 and near < best then
			best, turn = near, deg
		end
	end
	return turn
end

-- A trader as they look today. The saved map may still hold one from an older version: Traders.start puts this one in its place.
function Town.trader(t: any): Model
	local npc = Survivor.body()
	Survivor.dress(npc, OUTPOSTS[t.id].look)
	npc.Name = "TraderNPC_" .. t.id
	local human = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local core = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	core.Anchored = true
	npc:SetAttribute("TraderId", t.id)
	npc:SetAttribute("TraderName", t.name)
	npc:SetAttribute("TraderSpecialty", t.specialty)
	return npc
end

-- Builds a trader's outpost (an entry of Traders.ALL) into workspace.Trader_<id>. The ground must already be TerrainGen's.
function Town.placeOutpost(t: any): { string }
	local look = OUTPOSTS[t.id]
	local turn = roadTurn(t.x, t.z)
	items, occupied, solid, paveZones, r = {}, {}, {}, {}, Random.new(500 + #t.id + t.x)
	outpost(t.id, turn)

	addPave(0, 0, turn, -YARD, -YARD, YARD, YARD, look.slot)

	local name, y = "Trader_" .. t.id, Gen.height(t.x, t.z)
	local missing = instantiatePlan(name, t.x, y, t.z, t.region, t.name, 0, items, paveZones)
	local root = workspace:FindFirstChild(name) :: Folder
	root:SetAttribute("IsTown", nil)
	for _, group in root:GetChildren() do
		for _, piece in group:GetChildren() do
			if not STATIONS[piece.Name] then
				piece.Name = "Display" .. piece.Name
			end
		end
	end

	local here = CFrame.new(t.x, y, t.z) * CFrame.Angles(0, a, 0) -- front is +Z from here on
	local board = Instance.new("Part")
	board.Name = "Sign"
	board.Size = Vector3.new(15.4, 3.4, 0.1)
	board.CFrame = here * CFrame.new(0, 10, 34.62) * CFrame.Angles(0, math.pi, 0)
	board.Transparency, board.Anchored, board.CanCollide, board.CanQuery, board.CastShadow = 1, true, false, false, false
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode, face.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	face.LightInfluence, face.MaxDistance = 1, 260
	face.Parent = board
	for _, line in { { t.name:upper(), 0.02, 0.62 }, { t.specialty, 0.64, 0.3 } } do
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency, text.TextTransparency = 1, 0.12
		text.Position, text.Size = UDim2.fromScale(0.02, line[2]), UDim2.fromScale(0.96, line[3])
		text.FontFace = Font.fromEnum(Enum.Font.Oswald)
		text.TextScaled, text.TextColor3, text.Text = true, look.paint, line[1]
		text.Parent = face
	end
	board.Parent = root
	local npc = Town.trader(t)
	npc:PivotTo(here * CFrame.new(0, 0.25 + Survivor.HIP + 1, -18.5) * CFrame.Angles(0, math.pi, 0))
	npc.Parent = root
	return missing
end

-- Builds one entry of Gen.ROADSIDE into workspace.<id>. The ground must already be TerrainGen's.
function Town.placeRoadside(p: any): ({ string }, number)
	local region = Gen.region(p.x, p.z)
	items, occupied, solid, paveZones, r = {}, {}, {}, {}, Random.new(math.abs(p.x * 7 + p.z))
	ROADSIDE[p.kind](at("Building", 0, 0, p.turn), p.turn, region, BIOME_TINTS[region], region == "burnt" or region == "waste")
	local missing, placed = instantiatePlan(p.id, p.x, p.y, p.z, region, p.name, REGION_NAMES[region].skulls, items, paveZones)
	;(workspace:FindFirstChild(p.id) :: Folder):SetAttribute("IsTown", nil)
	return missing, placed
end

-- Builds all cities (skipping Harlow by default so existing Harlow edits stay intact).
function Town.placeAll(includeHarlow: boolean?): { [string]: { placed: number, missing: { string } } }
	local report: { [string]: { placed: number, missing: { string } } } = {}
	for _, meta in CITIES_LIST do
		if meta.id == "Harlow" and not includeHarlow then
			continue
		end
		local missing, placed = Town.placeCity(meta.id)
		report[meta.id] = { placed = placed, missing = missing }
		task.wait()
	end
	return report
end

return Town
