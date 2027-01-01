-- Studio command bar, Edit mode. Levels the ground for every entry of TerrainGen.ROADSIDE that does not stand yet, builds it,
-- clears the trees on its plot and sets the ones around it on the new ground. Then run finish_towns.luau for the signs.
-- Safe to run again. To redo one, delete its folder in workspace first.
if game:GetService("RunService"):IsRunning() then
	return "stop the playtest first"
end
local World = game.ReplicatedStorage.World:Clone() -- fresh, not what Studio remembers of an older version
World.Parent = game.ReplicatedStorage
local out = {}
local ok, err = pcall(function()
	local Gen, Town = require(World.TerrainGen), require(World.Town)
	local soil = RaycastParams.new()
	soil.FilterType, soil.FilterDescendantsInstances, soil.IgnoreWater = Enum.RaycastFilterType.Include, { workspace.Terrain }, true
	local function ground(at: Vector3): number?
		local hit = workspace:Raycast(Vector3.new(at.X, 900, at.Z), Vector3.new(0, -1200, 0), soil)
		return hit and hit.Position.Y
	end
	local plants = {}
	for _, square in workspace.Foliage:GetChildren() do
		for _, plant in square:GetChildren() do
			table.insert(plants, { model = plant, at = plant:GetPivot().Position })
		end
	end
	for _, p in Gen.ROADSIDE do
		if workspace:FindFirstChild(p.id) then
			continue
		end
		local near, cleared, moved = {}, 0, 0
		for _, one in plants do
			local far = math.sqrt((one.at.X - p.x) ^ 2 + (one.at.Z - p.z) ^ 2)
			if far < p.yard + 4 then
				one.model:Destroy()
				cleared += 1
			elseif far < p.yard + 34 then
				table.insert(near, { model = one.model, at = one.at, was = ground(one.at) })
			end
		end
		Gen.redo(p.x, p.z, p.yard + 30)
		for _, one in near do
			local now = ground(one.at)
			if now and one.was and math.abs(now - one.was) > 0.05 then
				one.model:PivotTo(one.model:GetPivot() + Vector3.new(0, now - one.was, 0))
				moved += 1
			end
		end
		local missing, placed = Town.placeRoadside(p)
		table.insert(out, `{p.id} {p.kind}: {placed} pieces, {cleared} plants cleared, {moved} moved{if #missing > 0 then ", MISSING " .. table.concat(missing, " ") else ""}`)
		task.wait()
	end
end)
World:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Roadside places")
return table.concat(out, "\n") .. (if ok then "" else "\nSTOPPED: " .. tostring(err))
