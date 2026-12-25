--!strict
-- What may be dug, shared by the box that shows the cell and the server that digs it.
-- A cell is one 4-stud terrain voxel, named by whole numbers: the same cells a first block stands in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Placement = require(script.Parent.Placement)

local Digging = {}

local CELL = 4
local CRUST = 3 -- cells of ground that always stay under a hole: the ground of the map is about 64 studs thick
local ROCK, SOIL = 160, 75
local TRADER, SPAWN = 82, 20 -- how far around them nobody digs

local HARD: { [Enum.Material]: boolean } = {
	[Enum.Material.Rock] = true, [Enum.Material.Asphalt] = true, [Enum.Material.Concrete] = true, [Enum.Material.Slate] = true,
	[Enum.Material.Basalt] = true, [Enum.Material.Cobblestone] = true, [Enum.Material.Pavement] = true,
}
local hardSlot: { [number]: boolean } = {}
for _, slot in Gen.SLOTS do
	hardSlot[slot[1]] = HARD[slot[2]]
end

export type Ground = { fill: number, hard: boolean, wet: boolean, floor: boolean }

function Digging.cellAt(at: Vector3): Vector3
	return (at / CELL):Floor()
end
function Digging.middle(cell: Vector3): Vector3
	return (cell + Vector3.one / 2) * CELL
end

local CHANNELS = { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }
function Digging.read(low: Vector3, high: Vector3): any -- cells low to high, both included
	return workspace.Terrain:ReadVoxelChannels(Region3.new(low * CELL, (high + Vector3.one) * CELL), CELL, CHANNELS)
end

function Digging.fill(cell: Vector3): number
	return Digging.read(cell, cell).SolidOccupancy[1][1][1]
end

-- One cell, whether water touches it, and whether enough ground is left under it. `isDug`: holes count as ground here.
function Digging.look(cell: Vector3, isDug: ((Vector3) -> boolean)?): Ground
	local all = Digging.read(cell - Vector3.one, cell + Vector3.one)
	local wet = false
	for x = 1, 3 do
		for y = 1, 3 do
			for z = 1, 3 do
				wet = wet or all.LiquidOccupancy[x][y][z] > 0
			end
		end
	end
	local floor = true
	local under = Digging.read(cell - Vector3.yAxis * CRUST, cell - Vector3.yAxis)
	for i = 1, CRUST do
		if under.SolidOccupancy[1][i][1] == 0 and not (isDug and isDug(cell + Vector3.yAxis * (i - 1 - CRUST))) then
			floor = false
		end
	end
	return { fill = all.SolidOccupancy[2][2][2], hard = hardSlot[all.SolidMaterialIndex[2][2][2]] == true, wet = wet, floor = floor }
end

function Digging.health(ground: Ground): number
	return math.ceil((if ground.hard then ROCK else SOIL) * math.clamp(ground.fill * 1.5, 0.2, 1)) -- a thin skin of earth comes off at once
end

-- What was put on the map and does not fall when its ground goes: towns, traders, trees. Never what players built.
local standing = OverlapParams.new()
standing.FilterType = Enum.RaycastFilterType.Include
local town = OverlapParams.new()
town.FilterType = Enum.RaycastFilterType.Include
town.MaxParts, standing.MaxParts = 1, 1
local listed = -1
local function list()
	if os.clock() - listed < 5 then
		return
	end
	listed = os.clock()
	local places: { Instance } = {}
	for _, t in Gen.TOWNS do
		table.insert(places, workspace:FindFirstChild(t.name) :: Instance)
	end
	town.FilterDescendantsInstances = places
	standing.FilterDescendantsInstances = { workspace:FindFirstChild("Foliage") :: Instance }
end

-- Why nobody may dig here, or nil.
function Digging.kept(cell: Vector3): string?
	local mid = Digging.middle(cell)
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn and ((spawn.Position - mid) * Vector3.new(1, 0, 1)).Magnitude < SPAWN then
		return "No digging around the town spawn"
	end
	for _, site in Gen.SITES do
		if site.yard and (site.x - mid.X) ^ 2 + (site.z - mid.Z) ^ 2 < TRADER * TRADER then
			return "No digging around a trader"
		end
	end
	list()
	if #workspace:GetPartBoundsInBox(CFrame.new(mid + Vector3.yAxis * 50), Vector3.new(7, 108, 7), town) > 0 then
		return "Something of the town stands on this"
	elseif #workspace:GetPartBoundsInBox(CFrame.new(mid + Vector3.yAxis), Vector3.new(4, 6, 4), standing) > 0 then
		return "Clear away what grows here first"
	end
	return nil
end

-- The cell that is looked at: the ground to dig, and the open cell in front of it to fill.
function Digging.aim(eye: Vector3, look: Vector3, reach: number, seen: RaycastResult?): (Vector3?, Vector3?)
	local hit = seen or Placement.worldRay(eye, look.Unit * reach)
	if not hit or hit.Instance ~= workspace.Terrain then
		return nil, nil
	end
	-- walls lean a little into the hole, so the surface can be in the cell in front of the one that is meant
	local way, open = look.Unit, Digging.cellAt(eye)
	for step = -4, 4, 0.25 do
		local cell = Digging.cellAt(hit.Position + way * step)
		if hit.Distance + step > 0 then
			if step >= -0.5 and Digging.fill(cell) > 0 then
				return cell, open
			end
			open = cell
		end
	end
	return nil, nil
end

return Digging
