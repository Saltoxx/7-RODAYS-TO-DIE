-- Studio command bar, Edit mode. Opens every sealed upper shop floor: one floor tile per level goes to
-- ServerStorage.OpenedFloors, a ladder stands at the edge of the hole and two or three things to search go upstairs.
-- Safe to run again: a level that is already open is skipped. Set DRY to only report.
-- Undo: destroy everything with the attribute UpperFloor = true, then put each tile in OpenedFloors back into the
-- shop named by its attributes Town and Shop.
local DRY = workspace:GetAttribute("UpperFloorsDry") ~= false
local LEVEL, TILE = 12, 12
local LOOT = { "StorageCrate", "ToolChest", "Desk", "DuffelBag" }

local kept = game.ServerStorage:FindFirstChild("OpenedFloors") or Instance.new("Folder")
kept.Name = "OpenedFloors"

local function center(m: Model): Vector3
	return (m:GetBoundingBox()).Position
end

-- anything solid in the box, apart from `skip`
local function blocked(cf: CFrame, size: Vector3, skip: { Instance }): BasePart?
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = skip
	for _, part in workspace:GetPartBoundsInBox(cf, size, params) do
		if part.CanCollide and part ~= workspace.Terrain then
			return part
		end
	end
	return nil
end

local sample: { [string]: Model } = {}
for _, m in workspace:GetDescendants() do
	if
		m:IsA("Model")
		and (m.Name == "Ladder" or table.find(LOOT, m.Name))
		and not sample[m.Name]
		and m:FindFirstChildWhichIsA("BasePart", true)
	then
		sample[m.Name] = m
	end
end

local report, opened, failed, placed = {}, 0, 0, 0
local rng = Random.new(77)

local function put(name: string, at: CFrame, shop: Instance): Model
	local m = sample[name]:Clone()
	m:PivotTo(at)
	m:SetAttribute("UpperFloor", true)
	m.Parent = shop
	return m
end

for _, town in workspace:GetChildren() do
	for _, shop in if town:IsA("Folder") then town:GetChildren() else {} do
		local tiles, base = {}, math.huge
		for _, m in shop:GetChildren() do
			if m.Name == "ShopFloor" and m:IsA("Model") then
				table.insert(tiles, m)
				base = math.min(base, center(m).Y)
			end
		end
		local lastHole: Vector3? = nil
		for level = 1, 2 do
			local here = {}
			for _, m in tiles do
				if math.round((center(m).Y - base) / LEVEL) == level then
					table.insert(here, m)
				end
			end
			if #here == 0 or shop:GetAttribute(`Open{level}`) then
				continue
			end
			local best = nil
			for _, hole in here do
				local h = center(hole)
				if lastHole and (h - lastHole).Magnitude < LEVEL + 6 then
					continue -- never straight above the hole below
				end
				for _, land in here do
					local way = center(land) - h
					if land == hole or math.abs(way.Magnitude - TILE) > 0.5 then
						continue
					end
					local dir = way.Unit
					local side = dir:Cross(Vector3.yAxis)
					for _, slide in { 0, 2, -2, 3.5, -3.5 } do
						local foot = h + dir * (TILE / 2 - 1.2) + side * slide - Vector3.new(0, LEVEL, 0)
						local face = CFrame.lookAt(foot, foot + dir)
						local skip = { hole }
						-- the ladder and whoever climbs it, then a clear step off at the top
						if
							not blocked(face * CFrame.new(0, 0.5 + 5.5, 0.9), Vector3.new(3.4, 11, 4.4), skip)
							and not blocked(face * CFrame.new(0, LEVEL + 3.4, -1.5), Vector3.new(3.4, 5.6, 6), skip)
							and not blocked(face * CFrame.new(0, 3, 4.4), Vector3.new(2.4, 4.6, 2.4), skip)
						then
							best = { hole = hole, land = land, face = face, h = h }
							break
						end
					end
					if best then
						break
					end
				end
				if best then
					break
				end
			end
			if not best then
				failed += 1
				table.insert(report, `{town.Name}.{shop.Name} level {level + 1}: no clear spot`)
				continue
			end
			opened += 1
			lastHole = best.h
			if DRY then
				continue
			end
			kept.Parent = game.ServerStorage
			best.hole:SetAttribute("Town", town.Name)
			best.hole:SetAttribute("Shop", shop.Name)
			best.hole.Parent = kept
			shop:SetAttribute(`Open{level}`, true)
			local lean = sample.Ladder
			local drop = lean:GetPivot().Y - (center(lean).Y - 2) -- pivot height above its own feet
			for step = 0, 2 do
				put("Ladder", best.face * CFrame.new(0, 0.2 + drop + step * 4, 0), shop)
			end
			-- things to search, on the tiles that are left and out of the way of the step off
			local wanted = rng:NextInteger(2, 3)
			for _, tile in here do
				if tile == best.hole or wanted == 0 then
					continue
				end
				for _ = 1, 6 do
					local name = LOOT[rng:NextInteger(1, #LOOT)]
					local spot = center(tile) + Vector3.new(rng:NextNumber(-3.6, 3.6), 0.2, rng:NextNumber(-3.6, 3.6))
					local box, size = sample[name]:GetBoundingBox()
					local rise = sample[name]:GetPivot().Y - (box.Position.Y - size.Y / 2)
					local wide = math.max(size.X, size.Z) + 0.4
					if
						(spot - (best.face.Position + Vector3.new(0, LEVEL, 0))).Magnitude > 5
						and not blocked(
							CFrame.new(spot + Vector3.new(0, 0.3 + size.Y / 2, 0)),
							Vector3.new(wide, size.Y, wide),
							{}
						)
					then
						put(
							name,
							CFrame.new(spot + Vector3.new(0, rise, 0))
								* CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90), 0),
							shop
						)
						wanted -= 1
						placed += 1
						break
					end
				end
			end
		end
		task.wait()
	end
end

table.insert(
	report,
	`{if DRY then "would open" else "opened"} {opened} floors, {failed} with no clear spot, {placed} things to search placed`
)
return table.concat(report, "\n")
