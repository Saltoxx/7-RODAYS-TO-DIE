--!strict
--!native
-- Decides which plant stands where. The same square always gives the same plants, so nothing about them needs saving.
-- Edit-time: run() places trees, bushes and rocks from ServerStorage.Foliage. "ground" is too many to place: GroundCover.client draws it around each player.
local Gen = require(script.Parent:WaitForChild("TerrainGen")) :: any
local Planting = {}

export type Spot = { name: string, cframe: CFrame, scale: number }
type Layer = { cell: number, road: number, town: number, slope: number, sizes: { number }, plants: { [string]: { any } } }

-- cell = one possible plant per this many studs; plants = share of squares filled, then name, weight, ...
local LAYERS: { [string]: Layer } = {
	trees = { cell = 42, road = 9, town = 12, slope = 0.85, sizes = { 0.78, 1.25 }, plants = {
		forest = { 0.62, "PineTallA", 4, "PineTallB", 4, "PineYoung", 4, "OakBig", 2, "OakAutumn", 1, "DeadTree", 0.7 },
		snow = { 0.55, "PineSnowA", 5, "PineSnowB", 5, "DeadTree", 1 },
		burnt = { 0.45, "BurntPine", 5, "BurntTreeA", 4, "Stump", 1 },
		desert = { 0.12, "Saguaro", 5, "DeadTree", 1 },
		waste = { 0.2, "DeadTree", 4, "BurntTreeA", 1, "Stump", 1 },
	} },
	scrub = { cell = 48, road = 5, town = 4, slope = 1.1, sizes = { 0.7, 1.35 }, plants = {
		forest = { 0.5, "BushGreen", 7, "FallenLog", 1, "Stump", 1, "BoulderA", 1, "BoulderB", 1.5 },
		snow = { 0.25, "BushDead", 3, "FallenLog", 1, "BoulderA", 2, "BoulderB", 2 },
		burnt = { 0.35, "BushBurnt", 6, "FallenLog", 1, "BoulderB", 2 },
		desert = { 0.4, "Yucca", 5, "BushDead", 3, "BoulderRedA", 1, "BoulderRedB", 2 },
		waste = { 0.35, "BushDead", 5, "BoulderA", 1, "BoulderB", 2 },
	} },
	ground = { cell = 5, road = 1, town = -400, slope = 0.9, sizes = { 0.65, 1.2 }, plants = {
		forest = { 0.6, "GrassTall", 9, "GrassDry", 1, "WeedFlower", 1, "Fern", 2 },
		snow = { 0.1, "GrassDry", 2, "WeedDead", 1 },
		burnt = { 0.4, "GrassBurnt", 4, "WeedDead", 1 },
		desert = { 0.2, "DesertScrub", 4, "GrassDry", 1 },
		waste = { 0.55, "GrassSick", 3, "WeedDead", 2 },
	} },
}
local SITE_CLEAR, WATER_CLEAR = 60, 3

local function blocked(x: number, z: number, layer: Layer): boolean
	for _, t in Gen.TOWNS do
		if math.max(math.abs(x - t.x), math.abs(z - t.z)) < t.half + layer.town then
			return true
		end
	end
	for _, s in Gen.SITES do
		if (x - s.x) ^ 2 + (z - s.z) ^ 2 < SITE_CLEAR ^ 2 then
			return true
		end
	end
	if layer.town > 0 then -- grass may grow in the yards
		for _, p in Gen.ROADSIDE do
			if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.yard + 4) ^ 2 then
				return true
			end
		end
	end
	return false
end

-- Plants of one layer inside the square of `size` studs whose low corner is (x0, z0); both must be multiples of the layer's cell or neighbours will overlap.
function Planting.spots(kind: string, x0: number, z0: number, size: number): { Spot }
	local layer, out = LAYERS[kind], {}
	local cell = layer.cell
	for i = math.ceil(x0 / cell), math.ceil((x0 + size) / cell) - 1 do
		for k = math.ceil(z0 / cell), math.ceil((z0 + size) / cell) - 1 do
			local r = Random.new((i + 5000) * 10007 + (k + 5000) + cell * 1e9)
			local x, z = (i + r:NextNumber(0.1, 0.9)) * cell, (k + r:NextNumber(0.1, 0.9)) * cell
			local list = layer.plants[Gen.region(x, z)]
			-- groves and clearings: the share swings between nothing and double
			local share = list[1] * math.clamp(1 + 2.4 * math.noise(x / 260, z / 260, cell), 0, 2)
			if r:NextNumber() > share or blocked(x, z, layer) then
				continue
			end
			local h, near, _, pavement = Gen.survey(x, z)
			local slope = math.max(math.abs(Gen.height(x + 4, z) - h), math.abs(Gen.height(x, z + 4) - h)) / 4
			if pavement or near < layer.road or h < WATER_CLEAR or slope > layer.slope then
				continue
			end
			local total = 0
			for n = 3, #list, 2 do
				total += list[n]
			end
			local pick, name = r:NextNumber() * total, list[2]
			for n = 3, #list, 2 do
				pick -= list[n]
				if pick <= 0 then
					name = list[n - 1]
					break
				end
			end
			table.insert(out, { name = name, cframe = CFrame.new(x, h - 1.3 * slope, z) * CFrame.Angles(0, r:NextNumber(0, 2 * math.pi), 0), scale = r:NextNumber(layer.sizes[1], layer.sizes[2]) })
		end
	end
	return out
end

-- Replaces workspace.Foliage. Yields; run it in task.spawn.
function Planting.run(limit: number)
	local templates = game:GetService("ServerStorage"):FindFirstChild("Foliage")
	assert(templates, "Import the plant models into ServerStorage.Foliage first")
	for _, kind in { "trees", "scrub" } do -- check every name before touching the map
		for _, list in LAYERS[kind].plants do
			for n = 2, #list, 2 do
				assert(templates:FindFirstChild(list[n]), "Missing plant model " .. list[n])
			end
		end
	end
	local old = workspace:FindFirstChild("Foliage")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Foliage"
	root.Parent = workspace
	local SQUARE = 336 -- a multiple of both cells
	local edge = math.ceil(limit / SQUARE) * SQUARE
	for x = -edge, edge - SQUARE, SQUARE do
		for z = -edge, edge - SQUARE, SQUARE do
			local folder = Instance.new("Folder")
			folder.Name = x .. "," .. z
			for _, kind in { "trees", "scrub" } do
				for _, s in Planting.spots(kind, x, z, SQUARE) do
					if math.max(math.abs(s.cframe.X), math.abs(s.cframe.Z)) < limit then
						local plant = (templates :: any)[s.name]:Clone() :: Model
						plant:ScaleTo(plant:GetScale() * s.scale)
						plant:PivotTo(s.cframe)
						plant.Parent = folder
					end
				end
			end
			folder.Parent = root
			task.wait()
		end
	end
end

return Planting
