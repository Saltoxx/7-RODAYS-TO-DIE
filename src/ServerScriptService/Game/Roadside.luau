--!strict
-- Worlds saved before a roadside building was added may have a base, a hole or a vehicle right where it stands now.
-- There the building goes and its ground gets its old shape back, for good: what was decided is kept in the save.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Building = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Building"))
local Digging = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Digging"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Dig = require(script.Parent.Dig)

local Roadside = {}

-- true where this world goes without the place. One that is not in a save yet was added after it.
Roadside.gone = {} :: { [string]: boolean }
for _, p in Gen.ROADSIDE do
	Roadside.gone[p.id] = false
end

-- Before anything else of the save is put back.
function Roadside.open(saved: any)
	local used: { Vector3 } = {}
	for _, b in saved.base do
		table.insert(used, Building.gridToWorld(b.x, b.y, b.z))
	end
	for _, cell in Dig.cells(saved.dug) do
		table.insert(used, Digging.middle(cell))
	end
	for _, list in { saved.vehicles, saved.things.bags } do
		for _, one in list do
			table.insert(used, Vector3.new(one.x, one.y, one.z))
		end
	end
	for _, record in saved.people or {} do
		if record.at and record.at.world == saved.id then
			table.insert(used, Vector3.new(record.at.x, record.at.y, record.at.z))
		end
	end
	local known = saved.roadside or {}
	for _, p in Gen.ROADSIDE do
		local reach = p.yard + 34 -- as far as its ground was changed
		local gone = known[p.id]
		if gone == nil then
			gone = false
			for _, at in used do
				if (at.X - p.x) ^ 2 + (at.Z - p.z) ^ 2 < reach ^ 2 then
					gone = true
					break
				end
			end
		end
		Roadside.gone[p.id] = gone
		if gone then
			local place = workspace:FindFirstChild(p.id)
			if place then
				place:Destroy()
			end
			for _, item in (workspace:FindFirstChild("Drops") :: Instance):GetChildren() do -- what lay on its tables
				local at = (item :: Model):GetPivot().Position
				if (at.X - p.x) ^ 2 + (at.Z - p.z) ^ 2 < p.yard ^ 2 then
					item:Destroy()
				end
			end
			Gen.unlevel(p.id)
		end
	end
end

return Roadside
