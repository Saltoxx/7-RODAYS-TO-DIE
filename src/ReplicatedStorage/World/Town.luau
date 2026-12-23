--!strict
-- Lays out Harlow from the Blender models. Edit-time: Town.place() needs the models in ServerStorage.Buildings.
-- Plan space is the models' own: x right, y away, z up from the street, fronts face -y, turn in degrees. The same seed always gives the same town.
local Town = {}

export type Item = { model: string, x: number, y: number, z: number, turn: number, tilt: number, tint: number, scale: number, group: string }
type Put = (model: string, x: number, y: number, z: number?, turn: number?, tilt: number?) -> ()

local items: { Item } = {}
local r = Random.new(1)

-- Paint faded different ways, so a row of the same house does not read as copies.
Town.TINTS = {
	Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 226, 214), Color3.fromRGB(196, 212, 218), Color3.fromRGB(232, 206, 170), Color3.fromRGB(206, 190, 178), Color3.fromRGB(182, 190, 176),
}

-- Everything put down through the result is relative to one building or group.
local function at(group: string, x0: number, y0: number, turn0: number, tint: number?): Put
	local a = math.rad(turn0)
	local c, s = math.cos(a), math.sin(a)
	return function(model, x, y, z, turn, tilt)
		table.insert(items, { model = model, x = x0 + x * c - y * s, y = y0 + x * s + y * c, z = z or 0, turn = turn0 + (turn or 0), tilt = tilt or 0, tint = tint or 1, scale = 1, group = group })
	end
end

-- Trees and bushes come from ServerStorage.Foliage.
local function plant(model: string, x: number, y: number, scale: number)
	table.insert(items, { model = model, x = x, y = y, z = -0.2, turn = r:NextInteger(0, 359), tilt = 0, tint = 1, scale = scale, group = "Plants" })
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
	put("KitchenCupboard", 5.4 * side, 5.4, 6.4, -90 * side)
	put("TableWood", -1 * side, 2.6, 1.5, 14)
	put("ChairWood", -3.6 * side, 0.6, 1.5, 128)
	put("ChairBroken", 2.4 * side, -1.6, 1.5, 35)
	put("TrashCan", 3.1 * side, -9.4, 1.5, 60)
	put("FoodCan", 1.6 * side, 5.9, 1.5, 30)
	put("FoodCan", 3.1 * side, 1.4, 1.5, 100)
	put("WaterJar", -1.2 * side, 2.5, 4.55)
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
	put("BandageRoll", -0.6 * side, 3.4, 1.55, 40)
end

function ROOMS.bedroom(put, side)
	put("BedFrame", 2.6 * side, 6.3, 1.5, 3)
	put("Bookshelf", -3.4 * side, 10.7, 1.5)
	put("MedicineCabinet", 5.35 * side, 1.2, 6.4, -90 * side)
	put("Toilet", 4 * side, -9.6, 1.5, 180)
	put("Bathtub", 3.6 * side, -4.4, 1.5, 2)
	put("Backpack", -1.6 * side, 3.2, 1.5, 48)
	put("ClothPile", -0.6 * side, 0.6, 1.5, 30)
	put("PillBottle", 2 * side, -0.4, 1.5)
end

-- HOUSES ------------------------------------------------------------------------------------------------------------------------------------
-- `bays` 12-stud sections side by side, two deep; the front door is in section `door`.
local function house(group: string, x: number, y: number, turn: number, bays: number, door: number)
	local put = at(group, x, y, turn, r:NextInteger(1, #Town.TINTS))
	local half = bays * 6
	local function mid(i: number): number
		return (i - 0.5) * 12 - half
	end
	local function wall(model: string, wx: number, wy: number, face: number)
		put(model, wx, wy, 1.5, face)
		put("HouseFoundation", wx, wy, 0, face)
	end
	for i = 1, bays do
		local m = mid(i)
		wall(if i == door then "HouseWallDoor" elseif chance(0.6) then "HouseWallWindow" else "HouseWallWindowB", m, -12, 0)
		wall(pick({ "HouseWallWindow", "HouseWallWindowB", "HouseWallDamaged" }), m, 12, 180)
		put("HouseFloor", m, -6, 1, 90 * r:NextInteger(0, 3))
		put("HouseFloor", m, 6, 1, 90 * r:NextInteger(0, 3))
		put(if chance(0.35) then "HouseRoofDamaged" else "HouseRoof", m, -6, 13.5)
		put(if chance(0.35) then "HouseRoofDamaged" else "HouseRoof", m, 6, 13.5, 180)
		if i < bays then
			put("HouseInnerWall", m + 6, -6, 1.5, 90)
			put("HouseInnerWallSolid", m + 6, 6, 1.5, 90)
		end
	end
	for side = -1, 1, 2 do
		wall("HouseWallWindowB", half * side, -6, 90 * side)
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

	-- the door opens into the living room; the kitchen is next to it, bedrooms take the rest
	for i = 1, bays do
		local side = if i == 1 then -1 elseif i == bays then 1 else pick({ -1, 1 })
		local kind = if i == door then "living" elseif math.abs(i - door) == 1 and (i < door or door == 1) then "kitchen" else "bedroom"
		ROOMS[kind](at(group, x + mid(i) * math.cos(math.rad(turn)), y + mid(i) * math.sin(math.rad(turn)), turn), side)
	end
end

-- What fire and hordes leave: a floor, a chimney and a couple of walls.
local function ruin(group: string, x: number, y: number, turn: number)
	local put = at(group, x, y, turn, 5)
	for _, p in { { -6, -12, 0 }, { 6, -12, 0 }, { 12, -6, 90 }, { 12, 6, 90 }, { 6, 12, 180 }, { -6, 12, 180 }, { -12, 6, -90 }, { -12, -6, -90 } } do
		put("HouseFoundation", p[1], p[2], 0, p[3])
	end
	for _, p in { { -6, -6 }, { 6, -6 }, { 6, 6 }, { -6, 6 } } do
		put("HouseFloor", p[1], p[2], 1, 90 * r:NextInteger(0, 3))
	end
	put("HouseWallDamaged", 6, 12, 1.5, 180)
	put("HouseWallWindow", 12, 6, 1.5, 90)
	put("HouseCorner", 12, 12, 1.5, 180)
	put("Chimney", 12, 4, 0, 90)
	put("HouseRoofDamaged", -5, 3, 1.9, 196, 6)
	put("TrashPile", 5, -4, 1.5, r:NextInteger(0, 359))
	put("PlankBundle", 1, -9, 1.5, 70)
	put("BedFrame", 7, 6, 1.5, -30)
	put("Bathtub", -8, -7, 1.5, 100)
end

-- SHOPS -------------------------------------------------------------------------------------------------------------------------------------
local STOCK: { [string]: (put: Put, i: number, bays: number, door: number) -> () } = {}

local function counter(put: Put, x: number, y: number, turn: number)
	put("Desk", x, y, 0.3, turn)
	put("CashRegister", x, y - 0.2, 2.86, turn)
end

function STOCK.shelves(put, i, bays, door)
	for _, x in { -3, 3 } do
		for y = if i == door then -1.6 else -4, 6.6, 4.1 do
			if chance(0.88) then
				put(pick({ "ShelfGondola", "ShelfGondolaBare", "ShelfGondolaBare", "ShelfGondolaBroken" }), x, y, 0.3, (if x < 0 then 90 else -90) + r:NextInteger(-3, 3))
			end
		end
	end
	put("FoodCan", 0.5, r:NextNumber(-5, 8), 0.3, 20)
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
		put("CementMixer", 2.8, 8.6, 0.3, 200)
		put("Generator", -2.6, 9.4, 0.3, 6)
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

type Shop = { bays: number, door: number, stock: string, sign: string?, wrecked: boolean?, tall: boolean? }

local function shop(group: string, x: number, y: number, turn: number, spec: Shop)
	local put = at(group, x, y, turn, pick({ 1, 2, 4, 5 }))
	local bays, half = spec.bays, spec.bays * 6
	local open = if spec.wrecked then r:NextInteger(1, bays) else 0 -- this section lost its roof and most of a wall
	local back = r:NextInteger(1, bays)
	local top = if spec.tall then 24 else 12
	for i = 1, bays do
		local m = (i - 0.5) * 12 - half
		put(if i == spec.door then "ShopWallDoor" elseif i == open then "ShopWallCrumbled" else "ShopWallWindow", m, -12)
		put(if i == back then "ShopWallDoor" elseif i == open then "ShopWallBreach" else "ShopWallSolid", m, 12, 0, 180)
		if i ~= open then
			put(if chance(0.3) then "ShopParapetBroken" else "ShopParapet", m, -12, top)
			put("ShopRoof", m, -6, top, 180 * (i % 2))
			put("ShopParapet", m, 12, top, 180)
		end
		put("ShopRoof", m, 6, top, 180 * ((i + 1) % 2))
		if spec.tall then
			put("ShopWallWindow", m, -12, 12)
			put(if chance(0.5) then "ShopWallWindow" else "ShopWallSolid", m, 12, 12, 180)
			put("ShopFloor", m, -6, 11.9)
			put("ShopFloor", m, 6, 11.9, 180)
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
				put("StonePile", m + k * 3.4, -7.4 - math.abs(k), 0.3, 40 + k * 70)
			end
			if i ~= spec.door then
				put("TrashPile", m, -3.4, 0.3, r:NextInteger(0, 359))
			end
		end
		local bay = at(group, x + m * math.cos(math.rad(turn)), y + m * math.sin(math.rad(turn)), turn)
		STOCK[spec.stock](function(model, bx, by, ...)
			if ((i == back or i == open) and by > 6) or (i == open and by < 3) then
				return -- keep the back door clear, and nothing under the fallen roof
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
	if spec.tall then
		for side = -1, 1, 2 do
			put("ShopWallSolid", half * side, -6, 12, 90 * side)
			put("ShopWallSolid", half * side, 6, 12, 90 * side)
			put("ShopCorner", half * side, 0, 12)
		end
		for i = 0, bays do
			put("ShopCorner", i * 12 - half, -12, 12)
			put("ShopCorner", i * 12 - half, 12, 12)
		end
	end
	local door = (spec.door - 0.5) * 12 - half
	put("ShopMetalDoor", door - 1.75, -11.85, 0.27, r:NextInteger(85, 90))
	if spec.stock == "shelves" then
		local side = if spec.door == 1 then 1 else -1
		counter(put, door + 3.9 * side, -6.4, -90 * side)
	end
	if spec.sign then
		put(spec.sign, 0, -12.78, 9.7)
	end
end

-- THE PLAN: a 3 by 3 grid of streets 160 apart. Tarmac ends 12 from each centre line and the pavement ends at 20. ------------------------------
local EDGE, WALK = 12, 0.45

local function shops()
	-- Main Street, both sides: a block of shops from the crossing outwards on each side
	local rows: { { any } } = {
		-- centre x, side of the street, shop
		{ 41, 1, { bays = 3, door = 2, stock = "shelves", sign = "ShopSignGrocery", tall = true } },
		{ 84, 1, { bays = 2, door = 2, stock = "office" } },
		{ 121, 1, { bays = 2, door = 1, stock = "shelves", sign = "ShopSignHardware", wrecked = true } },
		{ -35, 1, { bays = 2, door = 2, stock = "shelves", sign = "ShopSignDrugs" } },
		{ -72, 1, { bays = 3, door = 1, stock = "office", tall = true } },
		{ 35, -1, { bays = 2, door = 1, stock = "shelves" } },
		{ 74, -1, { bays = 2, door = 2, stock = "office", wrecked = true } },
		{ -41, -1, { bays = 3, door = 3, stock = "shelves", sign = "ShopSign", tall = true } },
	}
	for i, row in rows do
		shop(`Shop{i}`, row[1], 32.9 * row[2], if row[2] > 0 then 0 else 180, row[3])
	end
	-- the garage sits back from the street behind its pumps
	shop("Garage", -112, -58, 180, { bays = 3, door = 2, stock = "garage", sign = "ShopSignGarage" })
	local put = at("Garage", -112, -30, 0)
	put("FuelPump", -8, 0, 0, 4)
	put("FuelPump", 6, 0.4, 0, -7)
	put("WreckedPickup", -1, -7, 0, 86)
	put("TyreStack", 15.6, -13, 0, 10)
	put("OilDrum", 18.4, -12, 0, 70)
	put("OilDrumPaint", 17.6, -9.6, 0, 20)
	-- shops on the cross street
	shop("Cross1", 32.9, 72, -90, { bays = 2, door = 1, stock = "office" })
	shop("Cross2", -32.9, 72, 90, { bays = 2, door = 2, stock = "shelves", wrecked = true })
	shop("Cross3", 32.9, -72, -90, { bays = 2, door = 2, stock = "garage" })
end

local function yard(group: string, x: number, y: number, turn: number, bays: number, door: number)
	local put = at(group, x, y, turn)
	local gate = (door - 0.5) * 12 - bays * 6
	put("Mailbox", gate + 6.4, -24.4, 0, r:NextInteger(-12, 12))
	put("TrashCan", if door == 1 then bays * 6 - 1.6 else -bays * 6 + 1.6, -15, 0, r:NextInteger(0, 359))
	if bays == 2 and chance(0.7) then -- a wider house has no room for a drive
		put(pick({ "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }), bays * 6 + 7.8, r:NextNumber(-10, -4), 0, 180 * r:NextInteger(0, 1) + r:NextInteger(-5, 5))
	end
	if chance(0.6) then
		put(pick({ "TrashPile", "TyreStack", "CardboardStack", "Pallet", "OilDrum" }), r:NextNumber(-6, 6), 17.4, 0, r:NextInteger(0, 359))
	end
	for _, spot in { { -bays * 6 - 3.6, r:NextNumber(4, 10) }, { r:NextNumber(-14, 14), 23.6 }, { if door == 1 then 3 + r:NextNumber(0, 4) else -r:NextNumber(3, 7), -16 } } do
		if chance(0.75) then
			local a = math.rad(turn)
			plant(pick({ "BushDead", "BushGreen", "BushGreen" }), x + spot[1] * math.cos(a) - spot[2] * math.sin(a), y + spot[1] * math.sin(a) + spot[2] * math.cos(a), r:NextNumber(0.6, 1))
		end
	end
	for k = -1, 1 do
		if chance(0.75) then
			put("ChainLinkFence", k * 12.6, 21, 0, r:NextInteger(-2, 2))
		end
	end
end

local function houses()
	local lots: { { number } } = {}
	for _, side in { -1, 1 } do
		-- inside the ring, backs to the shops
		for _, x in { -118, -70, 62, 116 } do
			table.insert(lots, { x, 114 * side, if side > 0 then 180 else 0 })
		end
		-- outside the ring, looking in
		for _, x in { -118, -62, 62, 118 } do
			table.insert(lots, { x, 206 * side, if side > 0 then 0 else 180 })
		end
		for _, y in { -118, -62, 62, 118 } do
			table.insert(lots, { 206 * side, y, -90 * side })
		end
	end
	for i, lot in lots do
		local group = `House{i}`
		if i % 7 == 3 then
			ruin(group, lot[1], lot[2], lot[3])
			yard(group, lot[1], lot[2], lot[3], 2, 1)
		else
			local bays = if chance(0.4) then 3 else 2
			local door = r:NextInteger(1, bays)
			house(group, lot[1], lot[2], lot[3], bays, door)
			yard(group, lot[1], lot[2], lot[3], bays, door)
		end
	end
end

local function streets()
	local put = at("Street", 0, 0, 0)
	-- the crossing: a crash that blocked Main Street and never got cleared
	put("WreckedSedan", 9, 5.4, 0, -62)
	put("WreckedPickup", 18.6, -4.6, 0, 74)
	put("WreckedSedanBurnt", -24, 5, 0, 81)
	put("SawhorseBlock", 1, 25, 0, 14)
	put("RoadBarrier", -9, 28, 0, -9)
	put("SandbagWall", -16.5, -16.4, WALK, 40)
	put("BarbedWire", -7.4, -13.6, 0, 6)
	-- cars left along the way out
	local left = { { 62, -6.6, 92 }, { 96, 6.4, 266 }, { 143, -5, 70 }, { -58, -6.8, 88 }, { -92, 6.2, 275 }, { -138, 4, 118 }, { 6.6, 66, 4 }, { -6.4, 104, 186 }, { 5.6, -112, 170 }, { -4, -145, 24 }, { 166, 74, 8 }, { 153.6, -58, 176 }, { -166, -92, 5 }, { -154, 40, 184 }, { 84, 166, 94 }, { -48, 154, 268 }, { 50, -166, 86 }, { -100, -153.6, 262 } }
	for _, c in left do
		put(pick({ "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }), c[1], c[2], 0, c[3])
	end
	-- the roads out were closed
	for side = -1, 1, 2 do
		put("RoadBarrier", 262 * side, -6.4, 0, 88)
		put("RoadBarrier", 263.6 * side, 5.4, 0, 96)
		put("SawhorseBlock", 256 * side, 0.6, 0, 82)
		put("RoadBarrier", -6, 262 * side, 0, -4)
		put("RoadBarrier", 6.2, 264 * side, 0, 7)
	end
	-- poles down one side of every street, arms across it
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
			put("StopSign", line + 14.2, other - 14.2, WALK, r:NextInteger(-10, 10))
			if chance(0.6) then
				put("FireHydrant", line - 14, other + 17.6, WALK, r:NextInteger(0, 359))
			end
		end
	end
	-- what people dragged out of the shops, always against a wall or a kerb
	for _, p in { { "TrashPile", 65.6, 25, 90 }, { "Dumpster", 65.5, 36, 90 }, { "Pallet", 101, 25, 70 }, { "CardboardStack", 102, 30, 10 }, { "Dumpster", 103, 41, 88 }, { "TrashPile", -50.5, 27, 90 }, { "TyreStack", -94, 26, 20 }, { "Dumpster", 54.6, -38, -92 }, { "TrashPile", 54, -26, 120 }, { "Pallet", 92, -26, 15 }, { "OilDrum", 91, -30, 0 }, { "TrashPile", -64, -26, 80 }, { "Dumpster", -66, -40, 86 }, { "Generator", 26, 17.4, 4 }, { "StorageCrate", -22, 18, 8 }, { "TrashCan", 58, 17.6, 0 }, { "TrashCan", -58, -17.6, 90 }, { "TrashCan", 17.6, 58, 0 } } do
		put(p[1] :: string, p[2] :: number, p[3] :: number, if math.abs(p[3] :: number) < 20 or math.abs(p[2] :: number) < 20 then WALK else 0, p[4] :: number)
	end
end

local function landmarks()
	at("WaterTower", 62, 75, -32)("WaterTower", 0, 0) -- in the gap seen from the spawn, its name turned towards the crossing
	at("Silo", -76, -66, 0)("GrainSilo", 0, 0)
	local put = at("WaterTower", 62, 75, 0)
	put("ChainLinkFence", 0, -16.4)
	put("ChainLinkFence", 12.6, -16.4)
	put("ChainLinkFence", 19, -9.8, 0, 90)
	put("ChainLinkFence", 19, 4, 0, 88)
	put("FuelCan", -6, 3, 0, 40)
end

local function plants()
	for _, t in { { 118, 76 }, { -74, 76 }, { -120, 74 }, { 82, -74 }, { 124, -78 }, { 204, 200 }, { -202, 206 }, { 206, -204 }, { -206, -200 } } do
		plant(pick({ "DeadTree", "OakAutumn", "OakBig" }), t[1], t[2], r:NextNumber(0.7, 0.9))
	end
	-- the strip between the back fences and the forest
	local ring: { Vector2 } = {}
	for _ = 1, 900 do
		local at2 = Vector2.new(r:NextNumber(-322, 322), r:NextNumber(-322, 322))
		local out = math.max(math.abs(at2.X), math.abs(at2.Y))
		local clear = out > 244 and math.min(math.abs(at2.X), math.abs(at2.Y)) > 34
		for _, other in ring do
			clear = clear and (other - at2).Magnitude > 27
		end
		if clear then
			table.insert(ring, at2)
			plant(pick({ "PineTallA", "PineTallB", "PineYoung", "PineYoung", "DeadTree", "OakAutumn" }), at2.X, at2.Y, r:NextNumber(0.7, 1.1))
		end
	end
end

function Town.plan(seed: number): { Item }
	items, r = {}, Random.new(seed)
	landmarks()
	shops()
	houses()
	streets()
	plants()
	return items
end

-- Studio ------------------------------------------------------------------------------------------------------------------------------------
-- Turns meshes fresh from the 3D Importer into placeable models in ServerStorage.Buildings: origin back where Blender had it, anchored,
-- with collision to suit. Returns what is missing or came in at the wrong size.
function Town.prepare(from: Instance): { string }
	local bounds = require(script.Parent.ModelBounds)
	local storage = game:GetService("ServerStorage")
	local store = storage:FindFirstChild("Buildings") or Instance.new("Folder")
	store.Name = "Buildings"
	store.Parent = storage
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
		-- anything with a hole to walk through or a top to stand on needs its real shape
		local shaped = part.Name:find("^House") or part.Name:find("^Shop") or part.Name == "Porch" or part.Name == "WaterTower"
		part.CollisionFidelity = if shaped then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Hull
		-- the importer turns every mesh half a turn about its own centre
		part.CFrame = CFrame.Angles(0, math.pi, 0) * CFrame.new(-box[1].X, box[1].Y, -box[1].Z)
		part.Parent = piece
		if wrapper and wrapper:IsA("Model") and #wrapper:GetChildren() == 0 then
			wrapper:Destroy() -- the importer's empty "Scene"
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
	local terrain = workspace.Terrain
	local low = Vector3.new(math.round(rect[1] / 4) * 4, math.floor(y / 4) * 4 - 8, math.round(rect[2] / 4) * 4)
	local high = Vector3.new(math.round(rect[3] / 4) * 4, low.Y + 16, math.round(rect[4] / 4) * 4)
	local region = Region3.new(low, high)
	local soil = terrain:ReadVoxelChannels(region, 4, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
	soil.Size = nil -- reading adds it, writing rejects it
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

-- Replaces workspace.Harlow and returns the names of models it had to leave out. `y` is the height of the street. Yields. The town as designed: Town.prepare(workspace), then Town.place(0, 112, 0, 7).
function Town.place(x: number, y: number, z: number, seed: number): { string }
	local SOIL = (require(script.Parent.TerrainGen) :: any).SLOTS
	local store = game:GetService("ServerStorage"):FindFirstChild("Buildings")
	assert(store, "Import the building models into ServerStorage.Buildings first")
	local plan = Town.plan(seed)
	local leafy = game:GetService("ServerStorage"):FindFirstChild("Foliage")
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
	local old = workspace:FindFirstChild("Harlow")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Harlow"
	root.Parent = workspace
	local groups: { [string]: Model } = {}
	local floors = { { x - 134, z + 14, x - 88, z + 46 } } -- the garage forecourt, then every indoor floor and porch
	for i, item in plan do
		if not templates[item.model] then
			continue
		end
		local group = groups[item.group]
		if not group then
			group = Instance.new("Model")
			group.Name = item.group
			group.Parent = root
			groups[item.group] = group
		end
		local piece = templates[item.model]:Clone()
		if item.scale ~= 1 then
			piece:ScaleTo(piece:GetScale() * item.scale)
		end
		piece:PivotTo(CFrame.new(x + item.x, y + item.z, z - item.y) * CFrame.Angles(0, math.rad(item.turn), 0) * CFrame.Angles(math.rad(item.tilt), 0, 0))
		if item.model == "HouseFloor" or item.model == "ShopFloor" or item.model == "Porch" then
			local box, size = piece:GetBoundingBox()
			local half = (box - box.Position):VectorToWorldSpace(size / 2)
			local dx, dz = math.abs(half.X), math.abs(half.Z)
			table.insert(floors, { math.round(box.X - dx), math.round(box.Z - dz), math.round(box.X + dx), math.round(box.Z + dz) })
		end
		if item.tint > 1 then
			for _, skin in piece:GetDescendants() do
				if skin:IsA("SurfaceAppearance") then
					skin.Color = Town.TINTS[item.tint]
				end
			end
		end
		piece.Parent = group
		if i % 100 == 0 then
			task.wait()
		end
	end
	for i, rect in floors do
		pave(rect, y, if i == 1 then SOIL.worn[1] else SOIL.dirt[1])
	end
	root:SetAttribute("Floors", game:GetService("HttpService"):JSONEncode(floors)) -- GroundCover keeps grass off these
	return missing
end

return Town
