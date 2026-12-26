--!strict
-- Where survivors without a bedroll start: beside a road, outside the towns, looking along the road towards the nearest one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Base = require(script.Parent.Base)
local World = require(script.Parent.World)
local Zombies = require(script.Parent.Zombies)

local Starts = {}

local NEAR, FAR = 150, 500 -- studs from the edge of the nearest town
local OFF = 21 -- studs from the middle of the road, which is 12 wide each way
local APART = 140 -- strangers start at least this far from each other

type Start = { x: number, z: number, face: Vector3, forest: boolean }
local starts: { Start } = {}

local function flat(x: number, z: number): boolean
	local y, near = Gen.survey(x, z)
	if y < 3 or near < 5 then
		return false -- water, or on some road
	end
	for _, d in { { 5, 0 }, { -5, 0 }, { 0, 5 }, { 0, -5 } } do
		if math.abs(Gen.height(x + d[1], z + d[2]) - y) > 1.6 then
			return false
		end
	end
	return true
end

local function edge(town: any, x: number, z: number): number
	return math.max(math.abs(x - town.x), math.abs(z - town.z)) - town.half
end

for _, road in Gen.ROADS do
	for i = 2, #road do
		local a, b = road[i - 1], road[i]
		local along = (b - a).Unit
		local town, gap = nil :: any, math.huge
		for _, t in Gen.TOWNS do
			local d = edge(t, b.X, b.Y)
			if d < gap then
				town, gap = t, d
			end
		end
		if gap < NEAR or gap > FAR then
			continue
		end
		for _, side in { -1, 1 } do
			local x, z = b.X - along.Y * OFF * side, b.Y + along.X * OFF * side
			local clear = edge(town, x, z) >= NEAR and flat(x, z)
			for _, s in Gen.SITES do
				clear = clear and (s.x - x) ^ 2 + (s.z - z) ^ 2 > 130 ^ 2
			end
			if clear then
				local ahead = if along:Dot(Vector2.new(town.x - x, town.z - z)) > 0 then along else -along
				table.insert(starts, { x = x, z = z, face = Vector3.new(ahead.X, 0, ahead.Y), forest = Gen.region(x, z) == "forest" })
			end
		end
	end
end

-- What may have changed since: trees and houses are looked at too, as the ground alone does not know them.
local function free(s: Start): Vector3?
	local at = World.open(s.x, s.z)
	if not at or math.abs(at.Y - Gen.height(s.x, s.z)) > 1.5 then
		return nil -- something stands there, or somebody dug
	end
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	if #workspace:GetPartBoundsInRadius(at + Vector3.new(0, 7.5, 0), 7, params) > 0 or Base.isProtectedZone(at) or Base.nearestTo(at, 60) or Zombies.near(at, 100) then
		return nil
	end
	return at
end

-- others: where everybody else is. beside: a friend to start near, or where they died. first: only in the easy woods.
function Starts.pick(others: { Vector3 }, beside: Vector3?, first: boolean): CFrame?
	local list = {}
	for _, s in starts do
		if s.forest or not first then
			local rank = math.random()
			if beside then
				rank = math.abs(math.sqrt((s.x - beside.X) ^ 2 + (s.z - beside.Z) ^ 2) - (if first then 30 else 200)) -- not on top of the friend, nor right at what killed them
			else
				for _, o in others do -- too close to a stranger, or to a horde that is after them: only if nothing else is left
					if (s.x - o.X) ^ 2 + (s.z - o.Z) ^ 2 < (if Zombies.isHorde() then 260 else APART) ^ 2 then
						rank += 1
					end
				end
			end
			table.insert(list, { s, rank } :: { any })
		end
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	for _, one in list do
		local at = free(one[1])
		if at then
			return CFrame.lookAlong(at + Vector3.new(0, 3.5, 0), one[1].face)
		end
	end
	return nil
end

Starts.list = starts
return Starts
