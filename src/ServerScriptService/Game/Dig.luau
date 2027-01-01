--!strict
-- Digs and fills the ground, one 4-stud cell at a time. Digging (shared) says what may be dug; the server alone changes it.
-- Terrain draws a smooth skin through its voxels, so an empty voxel alone is a slit nobody fits in. The ground around a
-- hole is thinned until the skin lies on the edge of the cell: a flat floor and ceiling, and walls nearly upright.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Digging = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Digging"))
local Placement = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Placement"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Base = require(script.Parent.Base)
local World = require(script.Parent.World)

local Dig = {}

local LEVEL, UPRIGHT = Placement.LEVEL, Placement.UPRIGHT
local NEAR = 10 -- a hole this close to a base can take its footing away

type Was = { slot: number, fill: number }
local dug: { [number]: Vector3 } = {}
local was: { [number]: Was } = {} -- the ground as it was made, for every voxel that has been changed
local health: { [number]: number } = {}
local packed: string? = nil

local function key(x: number, y: number, z: number): number
	return (x + 4096) * 67108864 + (y + 4096) * 8192 + z + 4096
end
local function isDug(cell: Vector3): boolean
	return dug[key(cell.X, cell.Y, cell.Z)] ~= nil
end
Dig.isDug = isDug

-- Grass, roads and snow stay on top of the ground: inside it there is earth. Terrain draws rock jagged (up to 1 stud in or
-- out, too tight to pass), so a cut face of rock gets the flat dark stone of the pavements, which is as hard.
local INSIDE: { [number]: number } = {}
for name, inside in { grass = "dirt", dry = "dirt", leaves = "dirt", road = "gravel", worn = "gravel", walk = "gravel", snow = "frost", slush = "frost", scrub = "redsoil", singed = "char", sick = "dirt", rock = "walk", coldrock = "walk", redrock = "walk", under = "walk" } do
	INSIDE[Gen.SLOTS[name][1]] = Gen.SLOTS[inside][1]
end

-- What a hole does to the voxels up to two away: how full they may stay. At 1 only their material changes.
local AROUND: { { number } } = {}
for x = -2, 2 do
	for y = -2, 2 do
		for z = -2, 2 do
			local beside = math.abs(x) + math.abs(z) == 1 and math.abs(y) <= 1
			local most = if x == 0 and z == 0 and y == 0 then 0 elseif x == 0 and z == 0 and math.abs(y) == 1 then LEVEL elseif beside then UPRIGHT else 1
			table.insert(AROUND, { x, y, z, most })
		end
	end
end

-- Makes the ground match what is dug, after the cells from low to high have changed.
local function shape(low: Vector3, high: Vector3)
	low -= Vector3.one * 2
	high += Vector3.one * 2
	local mark: { [number]: number } = {}
	for x = low.X - 2, high.X + 2 do
		for y = low.Y - 2, high.Y + 2 do
			for z = low.Z - 2, high.Z + 2 do
				if dug[key(x, y, z)] then
					for _, by in AROUND do
						local id = key(x + by[1], y + by[2], z + by[3])
						mark[id] = math.min(mark[id] or 1, by[4])
					end
				end
			end
		end
	end
	local top = high + Vector3.yAxis -- one more row, to know what is covered
	local all = Digging.read(low, top)
	local slots, fills = all.SolidMaterialIndex, all.SolidOccupancy
	local size = high - low + Vector3.one
	for i = 1, size.X do
		for j = 1, size.Y do
			for k = 1, size.Z do
				local x, y, z = low.X + i - 1, low.Y + j - 1, low.Z + k - 1
				local id = key(x, y, z)
				local most, old = mark[id], was[id]
				if not most then
					if old then
						slots[i][j][k], fills[i][j][k] = old.slot, old.fill
						was[id] = nil
					end
					continue
				end
				if not old then
					old = { slot = slots[i][j][k], fill = fills[i][j][k] }
					was[id] = old
				end
				local cover = was[key(x, y + 1, z)]
				local buried = (if cover then cover.fill else fills[i][j + 1][k]) > 0 or dug[key(x, y + 1, z)] ~= nil
				local fill = math.min(old.fill, most)
				fills[i][j][k] = fill
				slots[i][j][k] = if fill == 0 then 0 elseif buried then INSIDE[old.slot] or old.slot else old.slot
			end
		end
	end
	workspace.Terrain:WriteVoxelChannels(Region3.new(low * 4, (top + Vector3.one) * 4), 4, { SolidMaterialIndex = slots, SolidOccupancy = fills })
end

local function nearBase(cell: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances, params.MaxParts = { Base.folder() }, 1
	return #workspace:GetPartBoundsInRadius(Digging.middle(cell), NEAR, params) > 0
end

local function change(cell: Vector3, open: boolean)
	local id = key(cell.X, cell.Y, cell.Z)
	dug[id] = if open then cell else nil
	health[id], packed = nil, nil
	shape(cell, cell)
	if open then
		World.settle(Digging.middle(cell))
	end
	if nearBase(cell) then
		Base.recalcStability(Digging.middle(cell))
		Base.refit(Digging.middle(cell))
	end
end

-- SAVING: upright runs of cells as "x,z,y,how many", each counted from the one before. About 4 bytes a cell.
function Dig.snapshot(): string
	if packed then
		return packed
	end
	local cells = {}
	for _, cell in dug do
		table.insert(cells, cell)
	end
	table.sort(cells, function(a, b)
		return if a.X ~= b.X then a.X < b.X elseif a.Z ~= b.Z then a.Z < b.Z else a.Y < b.Y
	end)
	local out: { number } = {}
	local last, i = Vector3.zero, 1
	while cells[i] do
		local from, n = cells[i], 1
		while cells[i + n] and cells[i + n] == from + Vector3.yAxis * n do
			n += 1
		end
		local step = from - last
		for _, value in { step.X, step.Z, step.Y, n } do
			table.insert(out, value)
		end
		last = from
		i += n
	end
	packed = table.concat(out, ",")
	return packed :: string
end

-- The cells a save has dug. Older saves are a list of the middles of the cells.
function Dig.cells(saved: any): { Vector3 }
	local cells: { Vector3 } = {}
	if type(saved) == "string" then
		local at, numbers = Vector3.zero, {}
		for value in saved:gmatch("%-?%d+") do
			table.insert(numbers, tonumber(value) :: number)
			if #numbers == 4 then
				at += Vector3.new(numbers[1], numbers[3], numbers[2])
				for up = 0, numbers[4] - 1 do
					table.insert(cells, at + Vector3.yAxis * up)
				end
				table.clear(numbers)
			end
		end
	else
		for _, c in saved or {} do
			table.insert(cells, Digging.cellAt(Vector3.new(c[1], c[2], c[3])))
		end
	end
	return cells
end

-- Digs a whole save at once.
function Dig.restore(saved: any)
	local cells = Dig.cells(saved)
	local chunks: { [Vector3]: { Vector3 } } = {}
	for _, cell in cells do
		dug[key(cell.X, cell.Y, cell.Z)] = cell
		local chunk = (cell / 16):Floor()
		local span = chunks[chunk] or { cell, cell }
		chunks[chunk] = { span[1]:Min(cell), span[2]:Max(cell) }
	end
	packed = nil
	local done = 0
	for _, span in chunks do
		shape(span[1], span[2])
		done += 1
		if done % 4 == 0 then
			task.wait()
		end
	end
end

export type Result = { label: string, hp: number, maxHp: number, hard: boolean?, carved: boolean, reason: string? }

-- One blow at a cell. soil and rock: how much it takes off each.
function Dig.strike(cell: Vector3, soil: number, rock: number): Result
	local ground = Digging.look(cell, isDug)
	local function no(label: string, reason: string?): Result
		return { label = label, hp = 1, maxHp = 1, carved = false, reason = reason }
	end
	if ground.fill == 0 then
		return no("Ground", nil)
	elseif not ground.floor then
		return no("Bedrock", "Solid bedrock. You cannot dig deeper here")
	elseif ground.wet then
		return no("Wet Ground", "Water would pour in. Dig further from it")
	end
	local reason = Digging.kept(cell)
	if reason then
		return no("Protected Ground", reason)
	end
	local id = key(cell.X, cell.Y, cell.Z)
	local old = was[id] -- thinned by the hole beside it, but as hard as ever
	if old then
		ground.fill = old.fill
	end
	local most = Digging.health(ground)
	local left = (health[id] or most) - math.max(1, if ground.hard then rock else soil)
	local label = if ground.hard then "Rock" else "Soil"
	if left > 0 then
		health[id] = left
		return { label = label, hp = left, maxHp = most, hard = ground.hard, carved = false }
	end
	change(cell, true)
	return { label = label, hp = 0, maxHp = most, hard = ground.hard, carved = true }
end

-- Puts the ground back into a cell that was dug. Answers why not, if it cannot.
function Dig.refill(cell: Vector3): string?
	if not isDug(cell) then
		return "Dirt only goes back where the ground was dug"
	end
	local params = OverlapParams.new()
	params.FilterType, params.MaxParts = Enum.RaycastFilterType.Include, 1
	local list: { Instance } = { Base.folder() }
	for _, name in { "Zombies", "Bandits", "Vehicles" } do
		table.insert(list, workspace:FindFirstChild(name) :: Instance)
	end
	for _, player in Players:GetPlayers() do
		table.insert(list, player.Character :: Instance)
	end
	params.FilterDescendantsInstances = list
	if #workspace:GetPartBoundsInBox(CFrame.new(Digging.middle(cell)), Vector3.one * 3.6, params) > 0 then
		return "Something is in the way"
	end
	change(cell, false)
	return nil
end

return Dig
