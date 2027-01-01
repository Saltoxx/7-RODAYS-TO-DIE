-- Measures how everything in the towns and trader outposts stands. Changes nothing. Paste into Studio's command bar in Edit
-- mode, or run it through the Studio MCP. Answers, per town: floating, sunk, overlapping and door-blocking pieces.
local TOWNS = { "Harlow", "Snow", "Desert", "Wasteland", "NorthEast", "South", "SnowWest", "Burnt", "BurntSouth", "DesertSouth", "Trader_rekt", "Trader_jen", "Trader_bob", "Trader_hugh", "Trader_joel" }
for _, p in require(game.ReplicatedStorage.World.TerrainGen:Clone()).ROADSIDE do
	table.insert(TOWNS, p.id)
end
local HUNG = { FirstAidCabinet = true, Curtains = true, Barricade = true, Ladder = true, IronBars = true, FrontDoor = true, Chimney = true, Porch = true }
local function built(name: string): boolean -- part of a building, so not expected to stand on something
	return HUNG[name] or name:find("^House") ~= nil or name:find("^Shop") ~= nil or name:find("Block") ~= nil or name:find("Door$") ~= nil or name:find("Panel$") ~= nil
end
local ground = RaycastParams.new()
ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
local out = {}
for _, town in TOWNS do
	local root = workspace:FindFirstChild(town)
	if not root then
		continue
	end
	local count, bad, worst = 0, { floating = 0, sunk = 0, overlap = 0, door = 0, terrainInFloor = 0 }, {}
	local kinds: { [string]: number } = {}
	local function note(what: string, words: string, size: number, kind: string)
		bad[what] += 1
		kinds[what .. " " .. kind] = (kinds[what .. " " .. kind] or 0) + 1
		table.insert(worst, { size = size, words = `{what} {words}` })
	end
	for _, group in root:GetChildren() do
		if group.Name == "Plants" or not group:IsA("Model") then
			continue
		end
		local pieces, doors = {}, {}
		for _, m in group:GetChildren() do
			if not m:IsA("Model") or m.Name:find("^TraderNPC") then
				continue
			end
			count += 1
			local box, size = m:GetBoundingBox()
			local half = (box - box.Position):VectorToWorldSpace(size / 2)
			local v = box.Rotation
			local tall = math.abs(v.XVector.Y) * size.X + math.abs(v.YVector.Y) * size.Y + math.abs(v.ZVector.Y) * size.Z
			local e = { name = (m.Name:gsub("^Display", "")), m = m, box = box, size = size, low = box.Position.Y - tall / 2, tall = tall, built = built((m.Name:gsub("^Display", ""))) }
			table.insert(pieces, e)
			if m.Name:find("WallDoor$") then
				table.insert(doors, e)
			end
			if m.Name:find("HouseFloor$") or m.Name:find("ShopFloor$") then
				local hit = workspace:Raycast(box.Position + Vector3.new(0, 10, 0), Vector3.new(0, -40, 0), ground)
				if hit and hit.Position.Y > box.Position.Y + size.Y / 2 + 0.05 then
					note("terrainInFloor", `{group.Name}/{m.Name} by {math.round((hit.Position.Y - box.Position.Y - size.Y / 2) * 10) / 10}`, 3, m.Name)
				end
			end
		end
		for _, e in pieces do
			if e.built then
				continue
			end
			local skip = RaycastParams.new()
			skip.FilterDescendantsInstances = { e.m }
			local gap, deep = math.huge, -math.huge
			for _, s in { { 0, 0 }, { 0.3, 0.3 }, { -0.3, 0.3 }, { 0.3, -0.3 }, { -0.3, -0.3 } } do
				local p = (e.box * CFrame.new(e.size.X * s[1], 0, e.size.Z * s[2])).Position
				local hit = workspace:Raycast(Vector3.new(p.X, e.low + math.min(1, e.tall / 2), p.Z), Vector3.new(0, -60, 0), skip)
				if hit then
					gap = math.min(gap, e.low - hit.Position.Y)
				end
				local soil = workspace:Raycast(Vector3.new(p.X, e.low + 30, p.Z), Vector3.new(0, -60, 0), ground)
				if soil then
					deep = math.max(deep, soil.Position.Y - e.low)
				end
			end
			local where = `{group.Name}/{e.name}`
			if gap ~= math.huge and gap > 0.35 then
				note("floating", `{where} {math.round(gap * 10) / 10}`, gap, e.name)
			end
			if deep > math.max(0.8, e.tall * 0.25) then
				note("sunk", `{where} {math.round(deep * 10) / 10} of {math.round(e.tall * 10) / 10}`, deep, e.name)
			end
			for _, d in doors do
				-- the opening is about 4 wide and 8 high in the middle of the wall; 3 clear studs each side of it
				local p = d.box:PointToObjectSpace(e.box.Position)
				local reach = math.min(e.size.X, e.size.Z) / 2
				if math.abs(p.X) < 1.6 + reach and math.abs(p.Z) < 2.5 + reach and math.abs(e.low - d.low) < 6 and e.tall > 0.8 then
					note("door", where, 2, e.name)
				end
			end
		end
		for i, a in pieces do
			for j = i + 1, #pieces do
				local b = pieces[j]
				if a.built and b.built or (a.box.Position - b.box.Position).Magnitude > (a.size.Magnitude + b.size.Magnitude) / 2 then
					continue
				end
				if (a.built or b.built) and not ((a.built and a or b).name:find("Wall") or (a.built and a or b).name:find("Block$")) then
					continue
				end
				local small, big = a, b
				if a.built or (not b.built and a.size.X * a.size.Y * a.size.Z > b.size.X * b.size.Y * b.size.Z) then
					small, big = b, a
				end
				local inside = 0
				for x = -1, 1 do
					for y = -1, 1 do
						for z = -1, 1 do
							local p = big.box:PointToObjectSpace((small.box * CFrame.new(small.size * Vector3.new(x, y, z) * 0.36)).Position)
							local h = big.size / 2
							if math.abs(p.X) < h.X and math.abs(p.Y) < h.Y and math.abs(p.Z) < h.Z then
								inside += 1
							end
						end
					end
				end
				if inside >= 9 then
					note("overlap", `{group.Name}/{small.name} in {big.name} {math.round(inside / 27 * 100)}%`, inside / 27 * 3, `{small.name} in {big.name}`)
				end
			end
		end
		task.wait()
	end
	table.sort(worst, function(a, b) return a.size > b.size end)
	local top, common = {}, {}
	for i = 1, math.min(8, #worst) do
		top[i] = worst[i].words
	end
	for kind, n in kinds do
		table.insert(common, { n = n, words = `{kind} x{n}` })
	end
	table.sort(common, function(a, b) return a.n > b.n end)
	local list = {}
	for i = 1, math.min(22, #common) do
		list[i] = common[i].words
	end
	out[town] = { pieces = count, bad = bad, worst = top, kinds = list }
end
return game:GetService("HttpService"):JSONEncode(out)
