--!strict
--!native
-- Builds the ground of the 10,000-stud map. Edit-time only: run() replaces terrain.
-- height(x, z) is what later stages place buildings, trees and loot on.
local Gen = {}

local HALF, CELL, WATER_Y, SEED = 5120, 4, 0, 41.7

-- Every town is a level square with a street grid; blocks = side streets each way from the main crossing.
local TOWNS = {
	{ name = "Harlow", x = 0, z = 0, half = 330, blocks = 1 },
	{ name = "NorthEast", x = 2300, z = -1500, half = 210, blocks = 0 },
	{ name = "South", x = -500, z = 2300, half = 210, blocks = 0 },
	{ name = "Snow", x = -500, z = -3500, half = 330, blocks = 1 },
	{ name = "SnowWest", x = -3300, z = -2800, half = 210, blocks = 0 },
	{ name = "Burnt", x = -3000, z = 300, half = 210, blocks = 0 },
	{ name = "BurntSouth", x = -3400, z = 2900, half = 210, blocks = 0 },
	{ name = "Desert", x = 3500, z = 900, half = 330, blocks = 1 },
	{ name = "DesertSouth", x = 3100, z = 3500, half = 210, blocks = 0 },
	{ name = "Wasteland", x = -300, z = 4100, half = 330, blocks = 1 },
}
local HIGHWAYS = {
	{ 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 6 }, { 1, 8 }, { 2, 4 }, { 2, 8 }, { 4, 5 }, { 5, 6 }, { 6, 7 }, { 7, 10 }, { 3, 10 }, { 8, 9 }, { 9, 10 },
}
-- Lone clearings (farms, cabins, camps, base spots), each on a dirt track from the numbered town.
-- yard = a trader outpost: dead level this far out, whatever the roads around it do.
local SITES = {
	{ x = -620, z = -480, town = 1, yard = 54 }, { x = 700, z = 620, town = 1 }, { x = 820, z = -700, town = 1 }, { x = -900, z = 900, town = 1 },
	{ x = 2900, z = -2300, town = 2 }, { x = 1500, z = -2300, town = 2 }, { x = 350, z = 2900, town = 3 }, { x = -1300, z = 2000, town = 3 },
	{ x = 500, z = -4200, town = 4, yard = 54 }, { x = -1400, z = -4100, town = 4 }, { x = -4100, z = -3500, town = 5 }, { x = -3900, z = -400, town = 6 },
	{ x = -2300, z = 1100, town = 6, yard = 54 }, { x = -4200, z = 3500, town = 7 }, { x = -2600, z = 3700, town = 7 }, { x = 4300, z = 200, town = 8 },
	{ x = 2700, z = 1700, town = 8, yard = 54 }, { x = 4000, z = 4200, town = 9 }, { x = 2300, z = 4200, town = 9 }, { x = 600, z = 4300, town = 10, yard = 54 },
}
-- Lone buildings along the highways; Town.placeRoadside builds them. An id is in every saved world: never change or reuse one.
-- y = the height of the road there, turn = towards the road, yard = how far out the ground is level.
local ROADSIDE = {
	{ id = "Road1", kind = "fuel", name = "PINE HOLLOW FUEL", x = 949, z = -426, y = 29, turn = 53, yard = 38 },
	{ id = "Road2", kind = "farm", name = "Farmhouse", x = 1414, z = -1027, y = 23, turn = -104, yard = 38 },
	{ id = "Road3", kind = "cabin", name = "Cabin", x = 1905, z = -1437, y = 28, turn = -164, yard = 30 },
	{ id = "Road4", kind = "store", name = "WAYSIDE STORE", x = -168, z = 800, y = 19, turn = 64, yard = 38 },
	{ id = "Road5", kind = "farm", name = "Farmhouse", x = -936, z = 72, y = 24, turn = 20, yard = 38 },
	{ id = "Road6", kind = "fuel", name = "LAST CHANCE FUEL", x = -1589, z = 255, y = 55, turn = 32, yard = 38 },
	{ id = "Road7", kind = "patrol", name = "HIGHWAY PATROL", x = 1204, z = 168, y = 78, turn = -61, yard = 38 },
	{ id = "Road8", kind = "ruin", name = "Burnt House", x = 2149, z = 764, y = 60, turn = -174, yard = 30 },
	{ id = "Road9", kind = "store", name = "TIMBERLINE GOODS", x = 1468, z = -1755, y = 38, turn = 161, yard = 38 },
	{ id = "Road10", kind = "tower", name = "Watchtower", x = 1158, z = -2213, y = 54, turn = -58, yard = 30 },
	{ id = "Road11", kind = "cabin", name = "Cabin", x = 765, z = -2889, y = 117, turn = -60, yard = 30 },
	{ id = "Road12", kind = "workshop", name = "CEDAR AUTO REPAIR", x = 2353, z = -1173, y = 38, turn = -81, yard = 38 },
	{ id = "Road13", kind = "fuel", name = "DRY CREEK FUEL", x = 3438, z = 411, y = 42, turn = 106, yard = 38 },
	{ id = "Road14", kind = "tower", name = "Watchtower", x = -1308, z = -3471, y = 52, turn = 6, yard = 30 },
	{ id = "Road15", kind = "store", name = "SNOWLINE SUPPLY", x = -2198, z = -2895, y = 55, turn = -159, yard = 38 },
	{ id = "Road16", kind = "cabin", name = "Cabin", x = -2836, z = -2788, y = 45, turn = -169, yard = 30 },
	{ id = "Road17", kind = "clinic", name = "VALLEY CLINIC", x = -3256, z = -2475, y = 13, turn = -90, yard = 38 },
	{ id = "Road18", kind = "fuel", name = "FROSTBITE FUEL", x = -3159, z = -1512, y = 26, turn = -104, yard = 38 },
	{ id = "Road19", kind = "farm", name = "Farmhouse", x = -3118, z = -752, y = 18, turn = -101, yard = 38 },
	{ id = "Road20", kind = "workshop", name = "SOOT HILL REPAIR", x = -3049, z = -72, y = 85, turn = 95, yard = 38 },
	{ id = "Road21", kind = "patrol", name = "HIGHWAY PATROL", x = -3043, z = 712, y = 65, turn = 88, yard = 38 },
	{ id = "Road22", kind = "store", name = "SMOKESTACK MART", x = -3290, z = 1456, y = 36, turn = 67, yard = 38 },
	{ id = "Road23", kind = "clinic", name = "ASHLAND CLINIC", x = -3311, z = 2126, y = 27, turn = -87, yard = 38 },
	{ id = "Road24", kind = "fuel", name = "CINDER FUEL", x = -2637, z = 2993, y = 21, turn = -18, yard = 38 },
	{ id = "Road25", kind = "tower", name = "Watchtower", x = -1030, z = 3987, y = 154, turn = -14, yard = 30 },
	{ id = "Road26", kind = "cabin", name = "Cabin", x = -537, z = 2627, y = 8, turn = 97, yard = 30 },
	{ id = "Road27", kind = "workshop", name = "DEADLANDS REPAIR", x = -318, z = 3131, y = 30, turn = -86, yard = 38 },
	{ id = "Road28", kind = "store", name = "SUNSTROKE SUPPLY", x = 3441, z = 1555, y = 54, turn = 75, yard = 38 },
	{ id = "Road29", kind = "ruin", name = "Burnt House", x = 3265, z = 2046, y = 46, turn = -92, yard = 30 },
	{ id = "Road30", kind = "clinic", name = "REDROCK CLINIC", x = 3236, z = 2678, y = 22, turn = 69, yard = 38 },
	{ id = "Road31", kind = "patrol", name = "HIGHWAY PATROL", x = 2205, z = 3614, y = 6, turn = -146, yard = 38 },
	{ id = "Road32", kind = "ruin", name = "Burnt House", x = 1168, z = 3940, y = 121, turn = -135, yard = 30 },
}
local REGIONS = {
	{ "forest", 0, 0 }, { "forest", 2500, -1700 }, { "forest", -1500, 2100 }, { "forest", 900, 2300 }, { "forest", 3900, -3300 },
	{ "snow", -600, -3900 }, { "snow", -3500, -3200 }, { "snow", 1700, -4300 },
	{ "burnt", -3400, 300 }, { "burnt", -3600, 2900 },
	{ "desert", 3700, 900 }, { "desert", 3300, 3500 }, { "waste", -300, 4300 }, { "waste", -1900, 4500 }, { "waste", 1100, 4300 },
}

-- slot -> base material, tint. Slots 23+ leave Roblox's own materials alone.
local M = Enum.Material
local SLOTS: { [string]: { any } } = {
	grass = { 23, M.Grass, Color3.fromRGB(76, 80, 55) },
	dry = { 24, M.Grass, Color3.fromRGB(92, 87, 62) },
	leaves = { 25, M.LeafyGrass, Color3.fromRGB(80, 78, 56) },
	dirt = { 26, M.Ground, Color3.fromRGB(94, 84, 68) },
	mud = { 27, M.Mud, Color3.fromRGB(74, 62, 48) },
	gravel = { 28, M.Ground, Color3.fromRGB(116, 110, 100) },
	road = { 29, M.Asphalt, Color3.fromRGB(38, 38, 38) },
	worn = { 30, M.Asphalt, Color3.fromRGB(47, 46, 44) },
	walk = { 31, M.Asphalt, Color3.fromRGB(64, 61, 55) },
	rock = { 32, M.Rock, Color3.fromRGB(98, 95, 88) },
	snow = { 33, M.Snow, Color3.fromRGB(196, 201, 206) },
	slush = { 34, M.Snow, Color3.fromRGB(158, 158, 154) },
	frost = { 35, M.Ground, Color3.fromRGB(122, 118, 110) },
	coldrock = { 36, M.Rock, Color3.fromRGB(104, 108, 112) },
	sand = { 37, M.Sand, Color3.fromRGB(168, 140, 100) },
	redsoil = { 38, M.Ground, Color3.fromRGB(140, 100, 70) },
	scrub = { 39, M.Grass, Color3.fromRGB(124, 108, 70) },
	redrock = { 40, M.Rock, Color3.fromRGB(136, 98, 72) },
	ash = { 41, M.Ground, Color3.fromRGB(60, 57, 54) },
	char = { 42, M.Mud, Color3.fromRGB(42, 39, 37) },
	singed = { 43, M.Grass, Color3.fromRGB(72, 62, 46) },
	rubble = { 44, M.Ground, Color3.fromRGB(106, 97, 76) },
	sick = { 45, M.Grass, Color3.fromRGB(94, 90, 54) },
	under = { 46, M.Rock, Color3.fromRGB(90, 85, 76) },
}
type Look = { main: string, patch: string, third: string, dirt: string, rock: string }
local LOOKS: { [string]: Look } = {
	forest = { main = "grass", patch = "dry", third = "leaves", dirt = "dirt", rock = "rock" },
	snow = { main = "snow", patch = "slush", third = "snow", dirt = "frost", rock = "coldrock" },
	burnt = { main = "ash", patch = "singed", third = "char", dirt = "char", rock = "rock" },
	desert = { main = "sand", patch = "scrub", third = "redsoil", dirt = "redsoil", rock = "redrock" },
	waste = { main = "rubble", patch = "sick", third = "mud", dirt = "dirt", rock = "rock" },
}

local noise3 = math.noise
local function noise(x: number, z: number, size: number, layer: number): number
	return noise3(x / size + SEED, z / size - SEED, layer * 7.3)
end
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function wildHeight(x: number, z: number): number
	local h = 34 + 78 * noise(x, z, 1500, 1) + 46 * noise(x, z, 520, 2) + 24 * noise(x, z, 170, 3) + 9 * noise(x, z, 62, 4) + 2.5 * noise(x, z, 21, 5)
	local range = smooth(0.02, 0.42, noise(x, z, 1700, 6))
	if range > 0 then
		-- the 0.03 rounds the crest; without it peaks come out as pyramids
		local ridge = 1 - math.sqrt((2 * noise(x, z, 620, 7)) ^ 2 + 0.03)
		h += range * (230 * ridge * ridge + 85 * noise(x, z, 210, 8) + 26 * noise(x, z, 75, 18))
	end
	-- hills that close the map
	local edge = math.max(math.abs(x), math.abs(z))
	if edge > 4300 then
		edge += 120 * noise(x, z, 420, 9)
		h += smooth(4560, 5080, edge) * (210 + 110 * noise(x, z, 260, 10) + 30 * noise(x, z, 60, 11))
	end
	return h
end

type Flat = { x: number, z: number, half: number, fade: number, y: number, round: boolean, yard: number? }
type Seg = { x: number, z: number, dx: number, dz: number, len2: number, y: number, dy: number, wide: number }
type Bucket = { flats: { Flat }, segs: { Seg } }
local BUCKET = 256
local buckets: { [number]: Bucket } = {}
local flats: { Flat } = {}
local EMPTY: Bucket = { flats = {}, segs = {} }

local function key(bx: number, bz: number): number
	return bx * 1000 + bz
end
local function eachBucket(x0: number, z0: number, x1: number, z1: number, reach: number, add: (Bucket) -> ())
	for bx = math.floor((math.min(x0, x1) - reach) / BUCKET), math.floor((math.max(x0, x1) + reach) / BUCKET) do
		for bz = math.floor((math.min(z0, z1) - reach) / BUCKET), math.floor((math.max(z0, z1) + reach) / BUCKET) do
			local k = key(bx, bz)
			local bucket = buckets[k]
			if not bucket then
				bucket = { flats = {}, segs = {} }
				buckets[k] = bucket
			end
			add(bucket)
		end
	end
end
local function flatten(h: number, list: { Flat }, x: number, z: number): number
	for _, f in list do
		local dx, dz = math.abs(x - f.x), math.abs(z - f.z)
		local d = if f.round then math.sqrt(dx * dx + dz * dz) - f.half else math.sqrt(math.max(dx - f.half, 0) ^ 2 + math.max(dz - f.half, 0) ^ 2)
		if d < f.fade then
			h = mix(h, f.y + 0.3 * noise(x, z, 26, 12), 1 - smooth(0, f.fade, d))
		end
	end
	return h
end

local function addSeg(ax: number, az: number, ay: number, bx: number, bz: number, by: number, wide: number)
	local dx, dz = bx - ax, bz - az
	local seg: Seg = { x = ax, z = az, dx = dx, dz = dz, len2 = dx * dx + dz * dz, y = ay, dy = by - ay, wide = wide }
	eachBucket(ax, az, bx, bz, 230, function(bucket)
		table.insert(bucket.segs, seg)
	end)
end

local roads: { { Vector2 } } = {} -- the middle line of every highway, for what stands beside them

-- A wandering road from a to b that leaves each end in the given direction, with its height smoothed so it never lurches.
local function addRoad(ax: number, az: number, aDir: Vector2, bx: number, bz: number, bDir: Vector2, wide: number, id: number)
	local gap = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local steps = math.max(4, math.ceil(gap / 24))
	local pull = gap * 0.36
	local xs, zs, ys = {}, {}, {}
	for i = 0, steps do
		local t = i / steps
		local u = 1 - t
		local c0, c1, c2, c3 = u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t
		local sway = math.sin(math.pi * t) ^ 2 * math.min(gap * 0.16, 170) * 2 * noise3(t * gap / 520, id * 3.7, SEED)
		xs[i] = c0 * ax + c1 * (ax + aDir.X * pull) + c2 * (bx + bDir.X * pull) + c3 * bx - (bz - az) / gap * sway
		zs[i] = c0 * az + c1 * (az + aDir.Y * pull) + c2 * (bz + bDir.Y * pull) + c3 * bz + (bx - ax) / gap * sway
		ys[i] = math.max(flatten(wildHeight(xs[i], zs[i]), flats, xs[i], zs[i]), WATER_Y + 5)
	end
	for _ = 1, 60 do
		for i = 1, steps - 1 do
			ys[i] = (ys[i - 1] + 2 * ys[i] + ys[i + 1]) / 4
		end
	end
	if wide > 6 then
		local line = {}
		for i = 0, steps do
			table.insert(line, Vector2.new(xs[i], zs[i]))
		end
		table.insert(roads, line)
	end
	for i = 1, steps do
		addSeg(xs[i - 1], zs[i - 1], ys[i - 1], xs[i], zs[i], ys[i], wide)
	end
end

local DIRS = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
local function gate(town: any, x: number, z: number): (number, number, Vector2)
	local best, dir = -math.huge, DIRS[1]
	for _, d in DIRS do
		local score = d.X * (x - town.x) + d.Y * (z - town.z)
		if score > best then
			best, dir = score, d
		end
	end
	return town.x + dir.X * town.half, town.z + dir.Y * town.half, dir
end

local pads: { [string]: Flat } = {} -- the level ground of each roadside place

local function plan()
	for _, t in TOWNS do
		table.insert(flats, { x = t.x, z = t.z, half = t.half, fade = 300, y = math.max(math.round(wildHeight(t.x, t.z)), WATER_Y + 10), round = false })
	end
	for _, s in SITES do
		table.insert(flats, { x = s.x, z = s.z, half = 62, fade = 110, y = math.max(wildHeight(s.x, s.z), WATER_Y + 8), round = true, yard = s.yard })
	end
	for _, f in flats do
		eachBucket(f.x - f.half, f.z - f.half, f.x + f.half, f.z + f.half, f.fade, function(bucket)
			table.insert(bucket.flats, f)
		end)
	end
	for i, t in TOWNS do
		local y = flats[i].y
		for b = -t.blocks, t.blocks do
			local reach = if b == 0 then t.half else 200
			addSeg(t.x + b * 160, t.z - reach, y, t.x + b * 160, t.z + reach, y, 12)
			addSeg(t.x - reach, t.z + b * 160, y, t.x + reach, t.z + b * 160, y, 12)
		end
	end
	for i, pair in HIGHWAYS do
		local a, b = TOWNS[pair[1]], TOWNS[pair[2]]
		local ax, az, ad = gate(a, b.x, b.z)
		local bx, bz, bd = gate(b, a.x, a.z)
		addRoad(ax, az, ad, bx, bz, bd, 12, i)
	end
	for i, s in SITES do
		local t = TOWNS[s.town]
		local ax, az, ad = gate(t, s.x, s.z)
		local back = Vector2.new(ax - s.x, az - s.z).Unit
		addRoad(ax, az, ad, s.x, s.z, back * 0.5, 6, 100 + i)
	end
	for _, p in ROADSIDE do -- after the roads, which must not bend to them
		local pad: Flat = { x = p.x, z = p.z, half = 0, fade = 0, y = p.y, round = true, yard = p.yard }
		pads[p.id] = pad
		eachBucket(p.x, p.z, p.x, p.z, p.yard + 30, function(bucket)
			table.insert(bucket.flats, pad)
		end)
	end
end
plan()

-- ground height, distance outside the nearest road's edge, that road's half width, and whether this is pavement
local function survey(x: number, z: number): (number, number, number, boolean)
	local bucket = buckets[key(math.floor(x / BUCKET), math.floor(z / BUCKET))] or EMPTY
	local h = flatten(wildHeight(x, z), bucket.flats, x, z)
	local near, wide, weight, bed, highway = math.huge, 0, 0, 0, math.huge
	for _, s in bucket.segs do
		local px, pz = x - s.x, z - s.z
		local t = math.clamp((px * s.dx + pz * s.dz) / s.len2, 0, 1)
		px -= t * s.dx
		pz -= t * s.dz
		local d = math.sqrt(px * px + pz * pz) - s.wide
		local w = 1 / (math.max(d, 0) + 1) ^ 4
		weight += w
		bed += w * (s.y + t * s.dy)
		if d < near then
			near, wide = d, s.wide
		end
		if s.wide > 6 then
			highway = math.min(highway, d)
		end
	end
	local pavement = false
	if near < 225 then
		bed /= weight
		h = mix(h, bed, 1 - smooth(4, 4 + math.clamp(math.abs(h - bed) * 1.8, 26, 215), near))
		if near < -1 and wide > 6 then
			h -= 0.7 * smooth(0.36, 0.55, noise(x, z, 9, 13)) -- potholes
		elseif near > 0 and near < 8 then
			for i, t in TOWNS do
				if math.max(math.abs(x - t.x), math.abs(z - t.z)) < t.half - 20 then
					h, pavement = flats[i].y + 0.5, true
					break
				end
			end
		end
	end
	for _, f in bucket.flats do
		if f.yard then
			local d = math.sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2) - f.yard
			if d < 30 then
				h = mix(h, f.y, (1 - smooth(0, 30, d)) * smooth(0, 12, highway)) -- a passing highway keeps its own bed
			end
		end
	end
	return h, near, wide, pavement
end

function Gen.height(x: number, z: number): number
	return (survey(x, z))
end

function Gen.region(x: number, z: number): string
	local wx = x + 420 * noise(x, z, 700, 14) + 60 * noise(x, z, 70, 15)
	local wz = z + 420 * noise(x, z, 700, 16) + 60 * noise(x, z, 70, 17)
	local best, name = math.huge, "forest"
	for _, r in REGIONS do
		local d = (wx - (r[2] :: number)) ^ 2 + (wz - (r[3] :: number)) ^ 2
		if d < best then
			best, name = d, r[1] :: string
		end
	end
	return name
end

local function ground(x: number, z: number, h: number, slope: number, near: number, wide: number, pavement: boolean, look: Look): string
	local fine = noise(x, z, 11, 21)
	if pavement then
		return if fine > 0.46 then look.dirt else "walk"
	end
	if near < 0 and wide > 6 then
		if noise(x, z, 9, 13) > 0.4 then
			return "gravel"
		end
		return if noise(x, z, 38, 20) + 0.6 * fine > 0.12 then "worn" else "road"
	end
	if near < 4.5 + 3 * fine then
		if wide > 6 then
			return "gravel"
		end
		return if near < -4 and fine > -0.1 then look.patch else look.dirt
	end
	if slope > 0.98 + 0.5 * fine then
		return look.rock
	end
	if h < WATER_Y + 1.8 + fine then
		return if look.main == "sand" or look.main == "snow" then look.main else "mud"
	end
	if slope > 0.72 + 0.4 * fine then
		return look.dirt
	end
	local n, speck = noise(x, z, 38, 20), noise(x, z, 5, 23)
	if fine + 0.5 * n > 0.4 then
		return look.dirt
	end
	if 0.6 * n + 0.8 * fine + 0.5 * speck > 0.22 then
		return look.patch
	end
	return if noise(x, z, 60, 22) + 0.8 * fine + 0.5 * speck > 0.02 then look.third else look.main
end

-- Writes the ground of the N x N cells whose low corner is (cx, cz).
local N = 32
local function writeChunk(cx: number, cz: number)
	local terrain, under, SIZE = workspace.Terrain, SLOTS.under[1], N * CELL
	local hs, nears, wides, paves = {}, {}, {}, {}
	local low, high = math.huge, -math.huge
	for i = 0, N + 1 do
		hs[i], nears[i], wides[i], paves[i] = {}, {}, {}, {}
		for k = 0, N + 1 do
			local h, near, wide, pavement = survey(cx + (i - 0.5) * CELL, cz + (k - 0.5) * CELL)
			hs[i][k], nears[i][k], wides[i][k], paves[i][k] = h, near, wide, pavement
			low, high = math.min(low, h), math.max(high, h)
		end
	end
	-- 64 studs of depth: thinner ground can vanish while streaming
	local bottom = math.floor((low - 64) / CELL) * CELL
	local top = math.ceil((math.max(high, WATER_Y) + 12) / CELL) * CELL
	local layers = (top - bottom) / CELL
	local slots, solid, liquid = {}, {}, {}
	for i = 1, N do
		slots[i], solid[i], liquid[i] = {}, {}, {}
		for j = 1, layers do
			slots[i][j], solid[i][j], liquid[i][j] = table.create(N, 0), table.create(N, 0), table.create(N, 0)
		end
		for k = 1, N do
			local x, z, h = cx + (i - 0.5) * CELL, cz + (k - 0.5) * CELL, hs[i][k]
			local sx, sz = hs[i + 1][k] - hs[i - 1][k], hs[i][k + 1] - hs[i][k - 1]
			local slope = math.sqrt(sx * sx + sz * sz) / (2 * CELL)
			local slot = SLOTS[ground(x, z, h, slope, nears[i][k], wides[i][k], paves[i][k], LOOKS[Gen.region(x, z)])][1]
			local fade = CELL * math.max(1, slope) -- widening the fade with slope keeps cliffs from stepping
			for j = 1, layers do
				local middle = bottom + (j - 0.5) * CELL
				-- measured: Studio draws the surface half a cell above a solid cell's fill, but not for water
				local fill = math.clamp((h - middle) / fade, 0, 1)
				if fill > 0.004 then
					slots[i][j][k] = if h - middle > 12 + 3 * fade then under else slot
					solid[i][j][k] = fill
				end
				if fill < 1 and middle < WATER_Y then
					liquid[i][j][k] = 1
				end
			end
		end
	end
	local corner = Vector3.new(cx, bottom, cz)
	terrain:WriteVoxelChannels(Region3.new(corner, corner + Vector3.new(SIZE, top - bottom, SIZE)), CELL, { SolidMaterialIndex = slots, SolidOccupancy = solid, LiquidOccupancy = liquid })
end

-- Rebuilds only the chunks within `reach` of a point, after a change to height(). Loses hand edits and paving there.
function Gen.redo(x: number, z: number, reach: number)
	local size = N * CELL
	for cx = math.floor((x - reach) / size) * size, x + reach, size do
		for cz = math.floor((z - reach) / size) * size, z + reach, size do
			workspace.Terrain:FillBlock(CFrame.new(cx + size / 2, 300, cz + size / 2), Vector3.new(size, 1000, size), Enum.Material.Air)
			writeChunk(cx, cz)
			task.wait()
		end
	end
end

-- Gives the ground at a roadside place back the shape it has without one.
function Gen.unlevel(id: string)
	local pad = pads[id]
	local reach = pad.yard :: number + 30
	pad.yard = nil
	Gen.redo(pad.x, pad.z, reach)
end

-- Builds the square of chunks whose centres are within `limit` of the origin, skipping those already done by a smaller `from`.
function Gen.run(limit: number, from: number?)
	local terrain = workspace.Terrain
	for _, slot in SLOTS do
		terrain:SetMaterialSlot(slot[1], slot[2], "", slot[3])
	end
	if not from then
		terrain:Clear()
	end
	local SIZE = N * CELL
	local done, total = 0, (2 * limit / SIZE) ^ 2
	for cx = -limit, limit - 1, SIZE do
		for cz = -limit, limit - 1, SIZE do
			done += 1
			if from and cx >= -from and cx < from and cz >= -from and cz < from then
				continue
			end
			writeChunk(cx, cz)
			if done % 8 == 0 then
				workspace:SetAttribute("TerrainProgress", done / total)
				task.wait()
			end
		end
	end
	workspace:SetAttribute("TerrainProgress", nil)
end

-- Self-check: ground must sit where height() says, and town lots must be level.
function Gen.check(limit: number): string
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.FilterType = Enum.RaycastFilterType.Include
	params.IgnoreWater = true
	local function drop(x: number, z: number): number?
		local hit = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1200, 0), params)
		return if hit and hit.Normal.Y > 0.75 then hit.Position.Y elseif hit then Gen.height(x, z) else nil
	end
	local worst, holes, wet, high, count = 0, 0, 0, 0, 0
	local step = limit / 40
	for x = -limit + step / 2, limit, step do
		for z = -limit + step / 2, limit, step do
			local y, want = drop(x, z), Gen.height(x, z)
			count += 1
			high = math.max(high, want)
			if want < WATER_Y then
				wet += 1
			end
			if y then
				worst = math.max(worst, math.abs(y - want))
			else
				holes += 1
			end
		end
	end
	local steepest = 0
	for _, bucket in buckets do
		for _, seg in bucket.segs do
			steepest = math.max(steepest, math.abs(seg.dy) / math.sqrt(seg.len2))
		end
	end
	local uneven = 0
	for i, t in TOWNS do
		if math.max(math.abs(t.x), math.abs(t.z)) + t.half < limit then
			for _, sx in { -46, 46 } do
				for _, sz in { -46, 46 } do
					for dx = -12, 12, 6 do
						for dz = -12, 12, 6 do
							uneven = math.max(uneven, math.abs((drop(t.x + sx + dx, t.z + sz + dz) or 0) - flats[i].y))
						end
					end
				end
			end
		end
	end
	return string.format("holes %d, worst height error %.2f, most uneven lot %.2f, steepest road %.0f degrees, water %.1f%%, highest %.0f", holes, worst, uneven, math.deg(math.atan(steepest)), wet / count * 100, high)
end

Gen.TOWNS, Gen.SITES, Gen.HIGHWAYS, Gen.HALF, Gen.survey, Gen.SLOTS, Gen.ROADS, Gen.ROADSIDE = TOWNS, SITES, HIGHWAYS, HALF, survey, SLOTS, roads, ROADSIDE
return Gen
