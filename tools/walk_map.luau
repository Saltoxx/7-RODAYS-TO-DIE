-- Walks a body-sized box through and around every building, the way a survivor can move: steps, jumps, drops and ladders.
-- Changes nothing. Answers, per building: loot nobody can reach, spots one can get into but not out of, and shut doorways.
-- Paste into Studio's command bar in Edit mode, or run it through the Studio MCP. Set the workspace attribute WalkTown to a
-- town's folder name to check only that one.
-- shortcut: boxes move in 1.25 stud steps along two axes, so look at each spot it names before changing anything.
local STEP, WIDE, TALL, LIFT, JUMP, REACH = 1.25, 1.6, 3.8, 2, 6, 11
local Items = require(game.ReplicatedStorage.Game.Items)
local only = workspace:GetAttribute("WalkTown")
local params = RaycastParams.new()
params.RespectCanCollide = true
local BODY = Vector3.new(WIDE, TALL, WIDE)
local out = {}

local function sweep(from: Vector3, by: Vector3): RaycastResult?
	return workspace:Blockcast(CFrame.new(from), BODY, by, params)
end

-- `feet` is where the soles are; the box starts LIFT above them, which is what a body steps over
local function move(feet: Vector3, dir: Vector3, up: number): Vector3?
	local mid = feet + Vector3.new(0, math.min(up, LIFT) + TALL / 2, 0)
	if up > LIFT then
		if sweep(mid, Vector3.new(0, up - LIFT, 0)) then
			return nil
		end
		mid += Vector3.new(0, up - LIFT, 0)
	end
	if sweep(mid, dir) then
		return nil
	end
	local hit = sweep(mid + dir, Vector3.new(0, -60, 0))
	return if hit and hit.Material ~= Enum.Material.Water then Vector3.new(feet.X + dir.X, mid.Y - TALL / 2 - hit.Distance, feet.Z + dir.Z) else nil
end

local function sees(feet: Vector3, thing: Model, box: CFrame, size: Vector3): boolean
	local look = RaycastParams.new()
	look.RespectCanCollide, look.FilterDescendantsInstances = true, { thing }
	local eye = feet + Vector3.new(0, 5.3, 0)
	for x = -1, 1 do
		for y = -1, 1 do
			for z = -1, 1 do
				if not workspace:Raycast(eye, box:PointToWorldSpace(size * Vector3.new(x, y, z) * 0.47) - eye, look) then
					return true
				end
			end
		end
	end
	return false
end

for _, town in workspace:GetChildren() do
	if (not town:GetAttribute("DisplayName") and not town.Name:find("^Trader_")) or (only and only ~= town.Name) then
		continue
	end
	local groups = {}
	for _, group in if town.Name:find("^Trader_") then { town } else town:GetChildren() do
		if group:IsA("Model") and group.Name ~= "Plants" and group.Name ~= "Street" then
			table.insert(groups, group)
		end
	end
	for _, group in groups do
		task.wait()
		local box, size = group:GetBoundingBox()
		local half = Vector3.new(
			math.abs(box.XVector.X) * size.X + math.abs(box.YVector.X) * size.Y + math.abs(box.ZVector.X) * size.Z, 0,
			math.abs(box.XVector.Z) * size.X + math.abs(box.YVector.Z) * size.Y + math.abs(box.ZVector.Z) * size.Z) / 2 + Vector3.new(5, 0, 5)
		local cells: { [string]: any }, list = {}, {}
		local function visit(feet: Vector3, from: any?)
			local key = `{math.round(feet.X / STEP)},{math.round(feet.Z / STEP)},{math.round(feet.Y / 1.5)}`
			local cell = cells[key]
			if not cell then
				cell = { at = feet, back = {} }
				cells[key] = cell
				table.insert(list, cell)
			end
			if from then
				table.insert(cell.back, from)
			end
			return cell
		end
		local low = box.Position - half
		local nx, nz = math.floor(half.X * 2 / STEP), math.floor(half.Z * 2 / STEP)
		local seeds = {}
		for i = 0, nx do
			for k = 0, nz do
				if (i == 0 or k == 0 or i == nx or k == nz) and (i + k) % 3 == 0 then
					local x, z = low.X + i * STEP, low.Z + k * STEP
					local soil = workspace:Raycast(Vector3.new(x, box.Position.Y + size.Y / 2 + 40, z), Vector3.new(0, -200, 0), params)
					if soil and (soil.Instance == workspace.Terrain or soil.Position.Y < box.Position.Y - size.Y / 2 + 3) then
						local cell = visit(soil.Position + Vector3.new(0, 0.1, 0))
						cell.out = true
						table.insert(seeds, cell)
					end
				end
			end
		end
		local ladders = {}
		for _, d in town:GetDescendants() do
			if d:IsA("TrussPart") and math.abs(d.Position.X - box.Position.X) < half.X and math.abs(d.Position.Z - box.Position.Z) < half.Z then
				table.insert(ladders, d)
			end
		end
		local at = 1
		while at <= #list and at < 60000 do
			local cell = list[at]
			at += 1
			if at % 4000 == 0 then
				task.wait()
			end
			for _, dir in { Vector3.new(STEP, 0, 0), Vector3.new(-STEP, 0, 0), Vector3.new(0, 0, STEP), Vector3.new(0, 0, -STEP) } do
				local to = move(cell.at, dir, LIFT) or move(cell.at, dir, 0.3) or move(cell.at, dir, JUMP)
				if to and math.abs(to.X - box.Position.X) <= half.X and math.abs(to.Z - box.Position.Z) <= half.Z then
					visit(to, cell)
				end
			end
			for _, t in ladders do
				local top = t.Position.Y + t.Size.Y / 2
				if ((t.Position - cell.at) * Vector3.new(1, 0, 1)).Magnitude < 3 and cell.at.Y < top and cell.at.Y > t.Position.Y - t.Size.Y / 2 - 40 then
					for _, side in { t.CFrame.LookVector, -t.CFrame.LookVector, t.CFrame.RightVector, -t.CFrame.RightVector } do
						local to = move(Vector3.new(t.Position.X, top + 0.5, t.Position.Z), side * 2.2, LIFT)
						if to and to.Y > cell.at.Y then
							visit(to, cell)
						end
					end
				end
			end
		end
		-- who can get back out
		local stack = table.clone(seeds)
		while #stack > 0 do
			for _, from in (table.remove(stack) :: any).back do
				if not from.out then
					from.out = true
					table.insert(stack, from)
				end
			end
		end
		local stuck, n = {}, 0
		for _, cell in list do
			if not cell.out then
				n += 1
				local near = false
				for _, s in stuck do
					near = near or (s.at - cell.at).Magnitude < 8
				end
				if not near then
					table.insert(stuck, cell)
				end
			end
		end
		local words = {}
		for _, s in stuck do
			table.insert(words, `stuck ({math.round(s.at.X)}, {math.round(s.at.Y)}, {math.round(s.at.Z)})`)
		end
		for _, m in group:GetDescendants() do
			if not m:IsA("Model") then
				continue
			end
			local whole, def = Items.thing(m)
			local mbox, msize = m:GetBoundingBox()
			if whole == m and def and ((def :: any).loot or (def :: any).take or (def :: any).takeMag) then
				local close = {}
				for _, cell in list do
					local p = mbox:PointToObjectSpace(cell.at + Vector3.new(0, 3, 0))
					local d = (p - p:Min(msize / 2):Max(-msize / 2)).Magnitude
					if d <= REACH then
						table.insert(close, { d = d, at = cell.at })
					end
				end
				table.sort(close, function(a, b) return a.d < b.d end)
				local fine = false
				for i = 1, #close, math.max(1, #close // 60) do
					if sees(close[i].at, m, mbox, msize) then
						fine = true
						break
					end
				end
				if not fine then
					table.insert(words, `no reach {m.Name} ({math.round(mbox.X)}, {math.round(mbox.Y)}, {math.round(mbox.Z)})`)
				end
			elseif m.Name:find("WallDoor$") then
				local sides = { false, false }
				for _, cell in list do
					local p = mbox:PointToObjectSpace(cell.at + Vector3.new(0, 3, 0))
					local across, along = if msize.X < msize.Z then p.X else p.Z, if msize.X < msize.Z then p.Z else p.X
					if math.abs(along) < 3 and math.abs(across) < 4 and math.abs(p.Y) < msize.Y / 2 + 1 then
						sides[if across > 0 then 1 else 2] = true
					end
				end
				if not (sides[1] and sides[2]) then
					table.insert(words, `shut door ({math.round(mbox.X)}, {math.round(mbox.Y)}, {math.round(mbox.Z)})`)
				end
			end
		end
		if #words > 0 or #list >= 60000 then
			table.insert(out, `{town.Name}/{group.Name} [{#list} spots, {n} stuck] {table.concat(words, "; ")}`)
		end
	end
end
return `{#out} buildings with something to look at\n{table.concat(out, "\n")}`
