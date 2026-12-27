-- Finds surfaces that would flicker: two faces of different colours on one survivor that look the same way, overlap, can be seen
-- and are closer than GAP. Run it in Studio (Edit) from the command bar. Prints one line for each pair, nothing when all is well.
local GAP = 0.015
local G = game.ReplicatedStorage.Game
local copy = G.Survivor:Clone()
copy.Name = "SurvivorCheck"
copy.Source = copy.Source:gsub('weld%.Part0, weld%.Part1 = limb, p', 'weld.Part0, weld.Part1 = limb, p p:SetAttribute("K", form and worthIt(size * by) and keyOf(size * by, form) or "")', 1)
copy.Source = copy.Source:gsub("part%(limb%[1%], piece%(limb%[2%], limb%[3%]%), limb%[4%]%)", '%0:SetAttribute("K", keyOf(limb[2], limb[3]))', 1)
copy.Parent = G
local S = require(copy)
S.ready()
local Items = require(G.Items)
local sets = { {} }
for _, set in { "rogue", "scav", "miner", "cmd" } do
	local worn = {}
	for id, item in Items.ALL do
		if item.armorSet == set and item.armorSlot then
			worn[item.armorSlot] = { id = id }
		end
	end
	table.insert(sets, worn)
end

local AXES = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local function faces(p: BasePart)
	local r, e, tx, tz, bx, bz, s = (p:GetAttribute("K") or ""):match("r(%S+) e(%S+) t(%S+),(%S+) b(%S+),(%S+) s(%S+)")
	local list = {}
	for i, axis in AXES do
		for _, way in { -1, 1 } do
			local leans = if i == 1 then tx ~= bx elseif i == 2 then way == 1 and s and tonumber(s) ~= 0 else tz ~= bz
			local u, w = AXES[i % 3 + 1], AXES[(i + 1) % 3 + 1]
			local inset = math.max(tonumber(r or 0), if i ~= 2 then tonumber(e or 0) else 0)
			local half = p.Size / 2
			inset = math.min(inset, half:Dot(u) * 0.9, half:Dot(w) * 0.9)
			if not leans then
				table.insert(list, { n = p.CFrame:VectorToWorldSpace(axis * way), c = (p.CFrame * CFrame.new(axis * way * half)).Position, u = p.CFrame:VectorToWorldSpace(u), w = p.CFrame:VectorToWorldSpace(w), hu = half:Dot(u) - inset, hw = half:Dot(w) - inset, p = p })
			end
		end
	end
	return list
end
local seen, found = {}, {}
local function check(look, worn, only: string?)
	local m = S.body()
	S.dress(m, S.clean(look), worn)
	local all, parts = {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and (not only or d.Name == only or d.Parent.Name == only) then
			table.insert(parts, d)
			for _, f in faces(d) do
				table.insert(all, f)
			end
		end
	end
	for i, a in all do
		for j = i + 1, #all do
			local b = all[j]
			if a.p ~= b.p and a.n:Dot(b.n) > 0.9998 and (a.p.Color ~= b.p.Color or a.p.Material ~= b.p.Material) and math.abs((a.c - b.c):Dot(a.n)) < GAP then
				local small, big = a, b
				if a.hu * a.hw > b.hu * b.hw then
					small, big = b, a
				end
				local open = 0
				for x = -2, 2 do
					for y = -2, 2 do
						local at = small.c + small.u * small.hu * x * 0.45 + small.w * small.hw * y * 0.45
						local d = at - big.c
						if math.abs(d:Dot(big.u)) < big.hu and math.abs(d:Dot(big.w)) < big.hw then
							local hidden = false
							for _, q in parts do
								if q ~= a.p and q ~= b.p then
									local o = q.CFrame:PointToObjectSpace(at + a.n * GAP)
									local h = q.Size / 2 - Vector3.one * 0.01
									if math.abs(o.X) < h.X and math.abs(o.Y) < h.Y and math.abs(o.Z) < h.Z then
										hidden = true
										break
									end
								end
							end
							open += if hidden then 0 else 1
						end
					end
				end
				if open > 0 then
					local function name(p)
						return ("%s[%.2f %.2f %.2f]"):format(if p.Name == "Wear" then p.Parent.Name else p.Name .. "*", p.Size.X, p.Size.Y, p.Size.Z)
					end
					local line = name(a.p) .. " / " .. name(b.p)
					if not seen[line] then
						seen[line] = true
						table.insert(found, ("%s gap %.3f, %d of 25 seen"):format(line, math.abs((a.c - b.c):Dot(a.n)), open))
					end
				end
			end
		end
	end
	m:Destroy()
end
local n = 0
for outfit = 1, 5 do
	for _, worn in sets do
		check({ outfit = outfit, dye = outfit }, worn)
		n += 1
		task.wait()
	end
end
for hair = 1, 6 do
	for face = 1, 6 do
		for hat = 1, 6 do
			check({ hair = hair, hat = hat, face = face }, {}, "Head")
			n += 1
		end
		task.wait()
	end
	for i = 2, #sets do
		check({ hair = hair, face = hair }, sets[i], "Head")
		n += 1
	end
end
copy:Destroy()
return `{n} survivors checked, {#found} pairs too close\n` .. table.concat(found, "\n")
