-- Studio command bar, Edit mode. Sets the newer models out where they belong: food in kitchens, first aid kits in clinics,
-- supplies on workbenches, bedrolls by campfires, goods and turrets at the trader outposts.
-- Safe to run again: it first removes what it put down before. Undo: destroy every model with the attribute TownDressing.
-- A name starting with "Display" is only for show; the rest can be picked up (see THINGS in Items).
if game:GetService("RunService"):IsRunning() then
	return "stop the playtest first"
end
local store = game.ServerStorage.Buildings
local rng = Random.new(31)
-- Flat places on top of the furniture, from its own middle, measured on the model files (Studio's rays only see a rough hull).
local V = Vector3.new
local TOPS = {
	Desk = { V(-1.42, 2.57, 0.4), V(-0.95, 2.57, -0.39), V(0, 2.59, -0.5), V(0, 2.61, 0.66), V(0.95, 2.61, -0.39), V(0.95, 2.6, 0.4), V(1.42, 2.6, 0.4), V(1.9, 2.57, 0.4) },
	Stove = { V(0.36, 3.08, 0.6), V(0.8, 3.08, 0.5), V(0.36, 3.14, -0.28) },
	KitchenSinkUnit = { V(-1.65, 3.08, 0.69), V(-1.22, 3.08, 0.69), V(1.79, 3.05, -0.41) },
	Workbench = { V(-3.09, 2.98, 0.32), V(-1.55, 2.96, -0.1), V(0, 2.98, 0.63), V(0.77, 2.98, 0.45), V(1.55, 2.98, 0.45), V(3.09, 2.98, 0.32) },
	Safe = { V(-0.45, 2.85, -0.3), V(0.35, 2.85, 0.4), V(0, 2.85, 0) },
	WeaponCrate = { V(-0.5, 0.78, 0.02), V(0.5, 0.78, 0.02), V(1.59, 0.73, -0.12) },
	ToolChest = { V(-0.7, 2.51, -0.1), V(-0.62, 2.53, 0.2) },
}
-- what stands on what: model, size, chance
local ON = {
	KitchenSinkUnit = { { "BlackCoffee", 0.36, 0.14 }, { "TrailMix", 0.4, 0.12 }, { "HoneyJar", 0.4, 0.08 }, { "HotBroth", 0.42, 0.08 } },
	Stove = { { "MeatStew", 0.5, 0.2 } },
	Desk = { { "BlackCoffee", 0.36, 0.25 } },
	Workbench = { { "WireTool", 0.5, 0.2 }, { "ForgedIron", 0.5, 0.2 }, { "Gunpowder", 0.4, 0.15 } },
}
local GOODS = {
	Trader_jen = { { "FirstAidKit", 0.55 }, { "HoneyJar", 0.4 }, { "HotBroth", 0.42 }, { "DustMask", 0.5 }, { "Splint", 0.6 }, { "HoneySoup", 0.42 } },
	Trader_hugh = { { "ArmorCommandoHead", 0.8 }, { "ModSuppressor", 0.55 }, { "ModExtMag", 0.5 }, { "FragGrenade", 0.36 }, { "ModGrip", 0.45 }, { "MagGunsmithWeekly", 0.55 } },
	Trader_bob = { { "WireTool", 0.55 }, { "ForgedSteel", 0.5 }, { "MagVehicleAdventures", 0.55 }, { "ArmorMinerHead", 0.8 }, { "YuccaJuice", 0.4 } },
	Trader_joel = { { "ForgedIron", 0.5 }, { "Gunpowder", 0.4 }, { "ArmorScavHead", 0.75 }, { "MagForgeAhead", 0.55 }, { "PipeBomb", 0.45 } },
	Trader_rekt = { { "TrailMix", 0.4 }, { "ArmorRogueHead", 0.75 }, { "MagHomeCooking", 0.55 }, { "BlackCoffee", 0.36 }, { "StoneArrows", 0.7 } },
}

local cleared = 0
for _, m in workspace:GetDescendants() do
	if m:GetAttribute("TownDressing") then
		m:Destroy()
		cleared += 1
	end
end

local placed: { [string]: number } = {}
-- Stands a model with its underside on `at`, if nothing is in the way.
local function stand(name: string, scale: number, at: CFrame, group: Instance, show: boolean, skip: { Instance }): boolean
	local m = store[name]:Clone() :: Model
	m:ScaleTo(scale)
	m:PivotTo(at)
	local box, size = m:GetBoundingBox()
	local up = Vector3.new(at.X - box.X, at.Y - (box.Y - size.Y / 2), at.Z - box.Z)
	m:PivotTo(m:GetPivot() + up)
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = skip
	if #workspace:GetPartBoundsInBox(box + up + Vector3.new(0, 0.06, 0), size, params) > 0 then
		m:Destroy()
		return false
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanQuery, p.CanTouch, p.CanCollide, p.CastShadow = true, true, false, size.Magnitude > 3, size.Magnitude > 1.4
		end
	end
	m.Name = (if show then "Display" else "") .. name
	m:SetAttribute("TownDressing", true)
	m.Parent = group
	placed[m.Name] = (placed[m.Name] or 0) + 1
	return true
end
local function onTop(holder: Model, name: string, scale: number, show: boolean): boolean
	local list = table.clone(TOPS[holder.Name:gsub("^Display", "")] or {})
	rng:Shuffle(list)
	for _, p in list do
		local at = holder:GetPivot() * CFrame.new(p) * CFrame.Angles(0, math.rad(rng:NextNumber(-25, 25)), 0)
		if stand(name, scale, at, holder.Parent :: Instance, show, { holder }) then
			return true
		end
	end
	return false
end
local function onGround(name: string, scale: number, near: Vector3, low: number, high: number, group: Instance, face: Vector3?): boolean
	for _ = 1, 40 do
		local a, d = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(low, high)
		local hit = workspace:Raycast(near + Vector3.new(math.cos(a) * d, 4, math.sin(a) * d), Vector3.new(0, -9, 0))
		if hit and hit.Normal.Y > 0.985 and math.abs(hit.Position.Y - near.Y) < 1.5 and (hit.Instance == workspace.Terrain or hit.Instance.Name:find("Floor")) then
			local p = hit.Position
			local way = (if face then p - face else near - p) * Vector3.new(1, 0, 1)
			if stand(name, scale, CFrame.lookAlong(p, way.Unit), group, true, { hit.Instance }) then
				return true
			end
		end
	end
	return false
end
local function foot(m: Model): Vector3
	local box, size = m:GetBoundingBox()
	return box.Position - Vector3.new(0, size.Y / 2, 0)
end

local missed = {}
for _, town in workspace:GetChildren() do
	if not town:IsA("Folder") or town.Name == "Foliage" or town.Name == "MapEdge" then
		continue
	end
	local goods = GOODS[town.Name]
	if goods then
		local holders = {}
		for _, m in town.Store:GetChildren() do
			if TOPS[m.Name:gsub("^Display", "")] then
				table.insert(holders, m)
			end
		end
		for i, g in goods do
			local done = false
			for k = 1, #holders do
				done = done or onTop(holders[(i + k) % #holders + 1], g[1], g[2], true)
			end
			if not done then
				table.insert(missed, `{town.Name} {g[1]}`)
			end
		end
		local middle = (town.Yard :: Model):GetBoundingBox().Position
		for _, m in town.Yard:GetChildren() do
			if m.Name == "DisplayFloodlight" and not onGround("AutoTurret", 1, foot(m), 4, 8, town.Yard, middle) then
				table.insert(missed, `{town.Name} turret`)
			end
		end
		continue
	end
	for _, group in town:GetChildren() do
		local clinic, kits = group.Name:find("Clinic") ~= nil, 0
		for _, m in group:GetChildren() do
			for _, want in ON[m.Name] or {} do
				if rng:NextNumber() < want[3] then
					onTop(m, want[1], want[2], false)
					break
				end
			end
			if clinic and kits < 2 and m.Name == "Desk" and onTop(m, "FirstAidKit", 0.55, false) then
				kits += 1
			end
			if m.Name == "Campfire" then
				for _ = 1, 2 do
					onGround("Bedroll", 1, foot(m), 5, 9, group)
				end
			end
		end
		task.wait()
	end
end
local words = {}
for name, n in placed do
	table.insert(words, `{name} {n}`)
end
table.sort(words)
return `removed {cleared}; placed {table.concat(words, ", ")}; no room: {table.concat(missed, ", ")}`
