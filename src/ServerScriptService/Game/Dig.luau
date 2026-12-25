--!strict
-- Server-authoritative 4-stud voxel terrain digging (trenches, moats, pits, rock mining).
-- Integrates directly with Base.recalcStability() so undermining a foundation pillar causes collapse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Building = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Building"))
local Base = require(script.Parent.Base)

local Dig = {}

local GRID = Building.GRID
local BEDROCK_Y = 24
local SPAWN_SAFE_RADIUS = 14

local cellHp: { [string]: number } = {}
local cellMax: { [string]: number } = {}

local HARD_MATS: { [Enum.Material]: boolean } = {
	[Enum.Material.Rock] = true,
	[Enum.Material.Asphalt] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Basalt] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Pavement] = true,
}

local function sampleMaterial(pos: Vector3): Enum.Material
	local minV = pos - Vector3.new(2, 2, 2)
	local maxV = pos + Vector3.new(2, 2, 2)
	local region = Region3.new(minV, maxV):ExpandToGrid(4)
	local ok, mats = pcall(function()
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	if ok and mats then
		local sz = mats.Size
		for x = 1, sz.X do
			for y = 1, sz.Y do
				for z = 1, sz.Z do
					local m = mats[x][y][z]
					if m ~= Enum.Material.Air and m ~= Enum.Material.Water then
						return m
					end
				end
			end
		end
	end
	return Enum.Material.Ground
end

local carved: { [string]: Vector3 } = {}
local function carve(center: Vector3)
	carved[`{center}`] = center
	workspace.Terrain:FillBall(center, 2.85, Enum.Material.Air)
end

function Dig.snapshot(): { any }
	local list = {}
	for _, c in carved do
		table.insert(list, { c.X, c.Y, c.Z })
	end
	return list
end

function Dig.restore(list: { any })
	for i, c in list do
		carve(Vector3.new(c[1], c[2], c[3]))
		if i % 200 == 0 then
			task.wait()
		end
	end
end

export type Result = {
	ok: boolean,
	carved: boolean,
	label: string,
	hp: number,
	maxHp: number,
	yieldId: string?,
	yieldAmount: number,
	reason: string?,
}

-- Damages the 4-stud terrain voxel at `at` (nudged slightly inward along `dir`).
function Dig.strike(at: Vector3, dir: Vector3, power: number): Result
	local inward = at + (if dir.Magnitude > 0.05 then dir.Unit * 0.9 else Vector3.new(0, -0.9, 0))
	if inward.Y < BEDROCK_Y then
		return { ok = false, carved = false, label = "Bedrock", hp = 1, maxHp = 1, yieldAmount = 0, reason = "Hit bedrock" }
	end

	local sp = workspace:FindFirstChildOfClass("SpawnLocation")
	if sp and (Vector3.new(inward.X, 0, inward.Z) - Vector3.new(sp.Position.X, 0, sp.Position.Z)).Magnitude < SPAWN_SAFE_RADIUS and math.abs(inward.Y - sp.Position.Y) < 16 then
		return { ok = false, carved = false, label = "Protected Ground", hp = 1, maxHp = 1, yieldAmount = 0, reason = "Cannot dig right under town spawn" }
	end

	local gx = math.floor(inward.X / GRID)
	local gy = math.floor(inward.Y / GRID)
	local gz = math.floor(inward.Z / GRID)
	local center = Vector3.new((gx + 0.5) * GRID, (gy + 0.5) * GRID, (gz + 0.5) * GRID)
	local key = `{gx},{gy},{gz}`

	local mat = sampleMaterial(center)
	local hard = HARD_MATS[mat] == true
	local maxHp = cellMax[key] or (if hard then 160 else 75)
	cellMax[key] = maxHp
	local hp = (cellHp[key] or maxHp) - math.max(10, power)

	local label = if hard then "Rock" else "Soil"
	if hp > 0 then
		cellHp[key] = hp
		return {
			ok = true,
			carved = false,
			label = label,
			hp = hp,
			maxHp = maxHp,
			yieldAmount = 0,
		}
	end

	-- Carve the 4-stud voxel cell cleanly and re-check any base supports resting on it!
	cellHp[key] = nil
	cellMax[key] = nil
	carve(center)
	Base.recalcStability()

	return {
		ok = true,
		carved = true,
		label = label,
		hp = 0,
		maxHp = maxHp,
		yieldId = "stone",
		yieldAmount = if hard then 10 else 4,
	}
end

return Dig
