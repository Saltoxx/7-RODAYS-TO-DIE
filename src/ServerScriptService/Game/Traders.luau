--!strict
-- 5 Biome Traders (Odell, Wren, Axle, Silas, Vesper): Scrip Buy/Sell economy,
-- biome-specialized rotating stock, and Tier 1-5 Clear & Fetch POI Quests.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local Progression = require(GameFolder:WaitForChild("Progression"))
local Digging = require(GameFolder:WaitForChild("Digging"))
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local World = require(script.Parent.World)
local Sleepers = require(script.Parent.Sleepers)

local Traders = {}

export type StockEntry = { id: string, n: number, price: number, grade: number? }
export type TraderDef = {
	id: string,
	name: string,
	specialty: string,
	region: string,
	cityId: string,
	x: number,
	z: number,
	stock: { StockEntry },
}

Traders.ALL = {
	rekt = {
		id = "rekt",
		name = "Odell Finch",
		specialty = "Farming, Tools & Basics",
		region = "forest",
		cityId = "Harlow",
		x = -620,
		z = -480,
		stock = {
			{ id = "stew", n = 2, price = 95 },
			{ id = "water", n = 4, price = 50 },
			{ id = "coffee", n = 2, price = 75 },
			{ id = "honey", n = 2, price = 85 },
			{ id = "hammer", n = 1, price = 140, grade = 2 },
			{ id = "axe", n = 1, price = 240, grade = 2 },
			{ id = "shovel", n = 1, price = 180, grade = 2 },
			{ id = "pickaxe", n = 1, price = 220, grade = 2 },
			{ id = "bow", n = 1, price = 110, grade = 2 },
			{ id = "arrows", n = 20, price = 55 },
			{ id = "tape", n = 4, price = 70 },
			{ id = "nails", n = 40, price = 95 },
			{ id = "forge", n = 1, price = 320 },
			{ id = "cookingpot", n = 1, price = 140 },
			{ id = "dewcollector", n = 1, price = 240 },
			{ id = "farmplot", n = 2, price = 95 },
			{ id = "corn_seed", n = 3, price = 55 },
			{ id = "yucca_seed", n = 3, price = 55 },
			{ id = "herbs_seed", n = 3, price = 55 },
			{ id = "lockpick", n = 5, price = 140 },
			{ id = "mag_cooking", n = 1, price = 180 },
			{ id = "mag_forge", n = 1, price = 200 },
		},
	},
	jen = {
		id = "jen",
		name = "Wren Calloway",
		specialty = "First Aid, Hot Food & Magazines",
		region = "burnt",
		cityId = "Burnt",
		x = -2300,
		z = 1100,
		stock = {
			{ id = "firstaid", n = 2, price = 165 },
			{ id = "honeysoup", n = 2, price = 240 },
			{ id = "broth", n = 2, price = 120 },
			{ id = "splint", n = 2, price = 55 },
			{ id = "dustmask", n = 2, price = 110 },
			{ id = "trailmix", n = 2, price = 145 },
			{ id = "bandage", n = 6, price = 80 },
			{ id = "herbaltea", n = 3, price = 155 },
			{ id = "chemstation", n = 1, price = 780 },
			{ id = "mag_medical", n = 1, price = 190 },
			{ id = "mag_forge", n = 1, price = 205 },
			{ id = "mag_guns", n = 1, price = 225 },
			{ id = "mag_vehicles", n = 1, price = 235 },
			{ id = "mag_traps", n = 1, price = 225 },
		},
	},
	bob = {
		id = "bob",
		name = "Axle Moreno",
		specialty = "Vehicles, Fuel & Metals",
		region = "desert",
		cityId = "Desert",
		x = 2700,
		z = 1700,
		stock = {
			{ id = "bicycle", n = 1, price = 420 },
			{ id = "minibike", n = 1, price = 980 },
			{ id = "motorcycle", n = 1, price = 1850 },
			{ id = "truck", n = 1, price = 3400 },
			{ id = "gyrocopter", n = 1, price = 5800 },
			{ id = "repairkit", n = 3, price = 220 },
			{ id = "cementmixer", n = 1, price = 560 },
			{ id = "crucible", n = 1, price = 780 },
			{ id = "chainsaw", n = 1, price = 1520, grade = 3 },
			{ id = "gas", n = 5, price = 185 },
			{ id = "battery", n = 2, price = 165 },
			{ id = "forgediron", n = 20, price = 220 },
			{ id = "forgedsteel", n = 12, price = 340 },
			{ id = "workbench", n = 1, price = 420 },
			{ id = "wrench", n = 1, price = 210, grade = 3 },
			{ id = "auger", n = 1, price = 1450, grade = 3 },
			{ id = "mag_vehicles", n = 1, price = 230 },
			{ id = "mag_forge", n = 1, price = 210 },
		},
	},
	hugh = {
		id = "hugh",
		name = "Silas Frost",
		specialty = "Firearms, Ammo & Explosives",
		region = "snow",
		cityId = "Snow",
		x = 500,
		z = -4200,
		stock = {
			{ id = "pistol", n = 1, price = 380, grade = 3 },
			{ id = "magnum", n = 1, price = 980, grade = 4 },
			{ id = "shotgun", n = 1, price = 640, grade = 3 },
			{ id = "smg5", n = 1, price = 1080, grade = 4 },
			{ id = "crossbow", n = 1, price = 460, grade = 4 },
			{ id = "rifle", n = 1, price = 880, grade = 4 },
			{ id = "ar", n = 1, price = 1320, grade = 4 },
			{ id = "rocketlauncher", n = 1, price = 2200, grade = 4 },
			{ id = "bullets", n = 60, price = 160 },
			{ id = "ammo44", n = 30, price = 240 },
			{ id = "shells", n = 36, price = 170 },
			{ id = "rounds", n = 50, price = 210 },
			{ id = "bolts", n = 30, price = 140 },
			{ id = "rockets", n = 4, price = 360 },
			{ id = "timedcharge", n = 3, price = 480 },
			{ id = "molotov", n = 3, price = 145 },
			{ id = "pipebomb", n = 3, price = 165 },
			{ id = "grenade", n = 3, price = 280 },
			{ id = "mag_guns", n = 1, price = 225 },
		},
	},
	joel = {
		id = "joel",
		name = "Vesper Kane",
		specialty = "High-Tier Gear, Mods & Traps",
		region = "waste",
		cityId = "Wasteland",
		x = 600,
		z = 4300,
		stock = {
			{ id = "ar", n = 1, price = 1950, grade = 6 },
			{ id = "rifle", n = 1, price = 1650, grade = 6 },
			{ id = "sledge", n = 1, price = 620, grade = 5 },
			{ id = "armor_cmd_head", n = 1, price = 580, grade = 5 },
			{ id = "armor_cmd_chest", n = 1, price = 720, grade = 5 },
			{ id = "armor_cmd_gloves", n = 1, price = 490, grade = 5 },
			{ id = "armor_cmd_boots", n = 1, price = 520, grade = 5 },
			{ id = "mod_suppressor", n = 1, price = 340 },
			{ id = "mod_extmag", n = 1, price = 360 },
			{ id = "mod_grip", n = 1, price = 310 },
			{ id = "mod_radremover", n = 1, price = 480 },
			{ id = "mod_burningshaft", n = 1, price = 380 },
			{ id = "mod_weightedhead", n = 1, price = 390 },
			{ id = "rocketlauncher", n = 1, price = 3100, grade = 6 },
			{ id = "timedcharge", n = 4, price = 620 },
			{ id = "crucible", n = 1, price = 740 },
			{ id = "forgedsteel", n = 25, price = 580 },
			{ id = "gunpowder", n = 50, price = 220 },
			{ id = "firstaid", n = 4, price = 280 },
			{ id = "honeysoup", n = 3, price = 320 },
			{ id = "trailmix", n = 3, price = 195 },
			{ id = "grenade", n = 5, price = 420 },
			{ id = "mag_guns", n = 2, price = 420 },
			{ id = "mag_traps", n = 2, price = 420 },
			{ id = "mag_vehicles", n = 2, price = 440 },
		},
	},
} :: { [string]: TraderDef }

Traders.ORDER = { "rekt", "jen", "bob", "hugh", "joel" }

type QuestState = {
	traderId: string,
	destTraderId: string?, -- for "route" Opening Trade Routes jobs
	kind: string, -- "clear" | "fetch" | "fetch_clear" | "infested" | "buried" | "route"
	tier: number,
	title: string,
	cityName: string,
	targetPos: Vector3,
	done: number,
	total: number,
	satchelDone: boolean?,
	ready: boolean,
	satchel: Model?,
	endStash: Model?,
	infected: { Model }?, -- the ones out there now
}

type PlayerQuestData = {
	tier: number,
	completedInTier: number,
	totalCompleted: number,
	routeStage: number, -- 1 = Odell->Wren, 2 = Wren->Axle, 3 = Axle->Silas, 4 = Silas->Vesper, 5 = all opened
	active: QuestState?,
	paid: { day: number, [string]: number }?, -- what each trader has paid them for their things today
}

local playerQuests: { [Player]: PlayerQuestData } = {}
local spawnZombieFn: ((kind: string?, at: Vector3, opts: any) -> Model?)? = nil
local notifyFn: ((player: Player, msg: string, col: string?) -> ())? = nil
local squadPeersFn: ((player: Player) -> { Player })? = nil

local function getPData(player: Player): PlayerQuestData
	local pq = playerQuests[player]
	if not pq then
		pq = { tier = 1, completedInTier = 0, totalCompleted = 0, routeStage = 1, active = nil }
		playerQuests[player] = pq
	end
	return pq
end

local function syncQuestAttrs(player: Player)
	local pq = getPData(player)
	local q = pq.active
	if not q then
		player:SetAttribute("QuestPos", nil)
		player:SetAttribute("QuestText", "")
		player:SetAttribute("QuestReady", false)
		return
	end
	if q.kind == "route" and q.destTraderId then
		local dest = Traders.ALL[q.destTraderId] or Traders.ALL.jen
		local ty = Gen.height(dest.x, dest.z)
		player:SetAttribute("QuestPos", Vector3.new(dest.x, ty + 4, dest.z))
		player:SetAttribute("QuestText", `Opening Trade Routes — Visit {dest.name} ({q.cityName})`)
		player:SetAttribute("QuestReady", true)
		return
	end
	local tDef = Traders.ALL[q.traderId] or Traders.ALL.rekt
	if q.ready then
		local ty = Gen.height(tDef.x, tDef.z)
		player:SetAttribute("QuestPos", Vector3.new(tDef.x, ty + 4, tDef.z))
		player:SetAttribute("QuestText", `Return to {tDef.name} for Reward!`)
		player:SetAttribute("QuestReady", true)
	else
		player:SetAttribute("QuestPos", q.targetPos)
		local prog = if q.kind == "clear" then `({q.done}/{q.total})`
			elseif q.kind == "infested" then `INFESTED ({q.done}/{q.total} + Stash)`
			elseif q.kind == "fetch_clear" then `({q.done}/{q.total} · {if q.satchelDone then "Satchel OK" else "Satchel"})`
			elseif q.kind == "buried" then `({q.done}/{q.total} dug)`
			else "(Fetch Satchel)"
		player:SetAttribute("QuestText", `T{q.tier} {q.title} {prog} — {q.cityName}`)
		player:SetAttribute("QuestReady", false)
	end
end

function Traders.getSafeZones(): { { pos: Vector3, radius: number } }
	local zones = {}
	for _, id in Traders.ORDER do
		local t = Traders.ALL[id]
		table.insert(zones, { pos = Vector3.new(t.x, Gen.height(t.x, t.z), t.z), radius = 82 })
	end
	return zones
end

function Traders.findById(id: string): TraderDef?
	return Traders.ALL[id]
end

function Traders.nearTrader(player: Player, traderId: string): boolean
	local t = Traders.ALL[traderId]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not t or not root then
		return false
	end
	local dx, dz = root.Position.X - t.x, root.Position.Z - t.z
	return dx * dx + dz * dz <= 42 * 42
end

function Traders.payload(player: Player, traderId: string): any?
	local t = Traders.ALL[traderId]
	if not t then
		return nil
	end
	local pq = getPData(player)
	local activeInfo = nil
	if pq.active then
		activeInfo = {
			traderId = pq.active.traderId,
			destTraderId = pq.active.destTraderId,
			kind = pq.active.kind,
			tier = pq.active.tier,
			title = pq.active.title,
			cityName = pq.active.cityName,
			done = pq.active.done,
			total = pq.active.total,
			satchelDone = pq.active.satchelDone,
			ready = pq.active.ready,
		}
	end
	local city = Town.BY_ID[t.cityId] or Town.CITIES[1]
	local tier = pq.tier
	local jobs = {
		{
			kind = "clear",
			tier = tier,
			title = `Clear Infected ({4 + tier * 2})`,
			cityName = city.displayName,
			dukes = 220 * tier,
			xp = 220 * tier,
			bonus = if tier == 1 and pq.completedInTier == 2 then "FREE BICYCLE!" elseif tier >= 4 then "Forged Steel, First Aid + Mag" else "First Aid, Ammo + Mag",
		},
		{
			kind = "fetch",
			tier = tier,
			title = "Fetch Courier Satchel",
			cityName = city.displayName,
			dukes = 150 * tier,
			xp = 130 * tier,
			bonus = if tier == 1 and pq.completedInTier == 2 then "FREE BICYCLE!" elseif tier >= 4 then "Forged Steel, First Aid + Mag" else "First Aid, Ammo + Mag",
		},
		{
			kind = "fetch_clear",
			tier = tier,
			title = `Fetch & Clear ({4 + tier * 2} + Satchel)`,
			cityName = city.displayName,
			dukes = math.round(310 * tier),
			xp = math.round(300 * tier),
			bonus = "1.45x Payout + Lockpicks + Mag",
		},
		{
			kind = "infested",
			tier = tier,
			title = `Infested Clear ({7 + tier * 3} Sleepers + End Stash)`,
			cityName = city.displayName,
			dukes = math.round(380 * tier),
			xp = math.round(360 * tier),
			bonus = "Guaranteed Locked End-Loot Stash + Mag",
		},
		{
			kind = "buried",
			tier = tier,
			title = "Buried Supplies (Dig)",
			cityName = `Out in the wild near {t.name}`,
			dukes = 260 * tier,
			xp = 240 * tier,
			bonus = "Strongbox to keep + Mag. Bring a shovel",
		},
	}
	-- Opening Trade Routes chain: Odell -> Wren -> Axle -> Silas -> Vesper
	local curIdx = table.find(Traders.ORDER, traderId)
	if curIdx and curIdx < #Traders.ORDER and pq.routeStage == curIdx then
		local nextId = Traders.ORDER[curIdx + 1]
		local nextT = Traders.ALL[nextId]
		local nextCity = Town.BY_ID[nextT.cityId] or Town.CITIES[1]
		table.insert(jobs, 1, {
			kind = "route",
			tier = curIdx,
			title = `Opening Trade Routes → {nextT.name}`,
			cityName = nextCity.displayName,
			dukes = 350 * curIdx,
			xp = 300 * curIdx,
			bonus = "Trade Route Bonus + Repair Kit + Mag",
		})
	end
	-- Filter stock so items added in later phases (e.g. armor/mods) never crash if absent
	local validStock = {}
	for i, entry in t.stock do
		if Items.ALL[entry.id] then
			table.insert(validStock, { index = i, id = entry.id, n = entry.n, price = entry.price, grade = entry.grade })
		end
	end
	return {
		id = t.id,
		name = t.name,
		specialty = t.specialty,
		region = t.region,
		tier = pq.tier,
		purse = Traders.purse(player, traderId),
		completedInTier = pq.completedInTier,
		stock = validStock,
		activeQuest = activeInfo,
		jobs = jobs,
	}
end

function Traders.buy(player: Player, traderId: string, stockIndex: number, dukes: number): (boolean, string, number, Items.Stack?)
	local t = Traders.ALL[traderId]
	if not t then
		return false, "Unknown trader", 0, nil
	end
	local entry = t.stock[stockIndex]
	if not entry or not Items.ALL[entry.id] then
		return false, "Item unavailable", 0, nil
	end
	if dukes < entry.price then
		return false, `Need {entry.price} Scrip (you have {dukes})`, 0, nil
	end
	local stack = Items.new(entry.id, entry.n, 1, entry.grade)
	local item = Items.ALL[entry.id]
	if item.clip then
		stack.clip = item.clip
	end
	return true, `Bought {entry.n}x {item.name} for {entry.price} Scrip`, entry.price, stack
end

function Traders.sellValue(stack: Items.Stack): number
	local item = Items.ALL[stack.id]
	if not item then
		return 0
	end
	local base = item.value or (if item.uses then 45 else 8)
	local qMult = if stack.grade then Progression.damageMult(stack.grade) else 1
	local wearMult = if stack.wear then (0.4 + 0.6 * stack.wear) else 1
	return math.max(2, math.floor(base * 0.55 * stack.n * qMult * wearMult))
end

-- What a trader still has to spend today on this survivor's things. More for those who do their jobs.
-- Without an end to it a few chopped trees would pay better than any job.
function Traders.purse(player: Player, traderId: string): number
	local pq = getPData(player)
	local today = ReplicatedStorage:GetAttribute("Day")
	if not pq.paid or pq.paid.day ~= today then
		pq.paid = { day = today }
	end
	return 500 + 250 * pq.tier - ((pq.paid :: any)[traderId] or 0)
end

-- How many of a stack they can pay for, and how much that comes to.
function Traders.sell(player: Player, traderId: string, stack: Items.Stack): (number, number)
	local left, all = Traders.purse(player, traderId), table.clone(stack)
	local payout = Traders.sellValue(all)
	while payout > left and all.n > 0 do
		all.n = math.min(all.n - 1, math.floor(all.n * left / payout))
		payout = if all.n > 0 then Traders.sellValue(all) else 0
	end
	if all.n > 0 then
		local paid = getPData(player).paid :: any
		paid[traderId] = (paid[traderId] or 0) + payout
	end
	return math.max(0, all.n), payout
end

local function spawnCourierSatchel(player: Player, pos: Vector3): Model
	local m = (ServerStorage:WaitForChild("Buildings"):WaitForChild("DuffelBag") :: Model):Clone()
	m.Name = "CourierSatchel"
	m:SetAttribute("QuestSatchel", true)
	m:SetAttribute("QuestOwner", player.UserId)
	m:PivotTo(CFrame.new(World.ground(pos + Vector3.new(0, 2, 0), {})))
	local bag = m:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	bag.Name = "Satchel"
	bag.Anchored = true
	m.PrimaryPart = bag

	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 218, 72)
	pl.Brightness = 3.5
	pl.Range = 28
	pl.Parent = bag

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 34)
	bb.StudsOffset = Vector3.new(0, 3.0, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Parent = bag
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(20, 20, 18)
	lbl.BackgroundTransparency = 0.2
	lbl.Text = "COURIER SATCHEL"
	lbl.TextColor3 = Color3.fromRGB(255, 224, 72)
	lbl.Font = Enum.Font.Oswald
	lbl.TextScaled = true
	lbl.Parent = bb

	m.Parent = workspace
	return m
end

local function newJob(traderId: string, kind: string, tier: number, cityName: string, targetPos: Vector3, done: number, destTraderId: string?): QuestState
	local hasKill = kind == "clear" or kind == "fetch_clear" or kind == "infested"
	local total = if kind == "infested" then 7 + tier * 3 elseif kind == "buried" then 4 + tier elseif hasKill then 4 + tier * 2 else 1
	local title = if kind == "infested" then "Infested Clear"
		elseif kind == "fetch_clear" then "Fetch & Clear"
		elseif kind == "clear" then "Clear Infected"
		elseif kind == "route" then "Opening Trade Routes"
		elseif kind == "buried" then "Buried Supplies"
		else "Fetch Supplies"
	return {
		traderId = traderId,
		destTraderId = destTraderId,
		kind = kind,
		tier = tier,
		title = title,
		cityName = cityName,
		targetPos = targetPos,
		done = math.min(done, total),
		total = total,
		satchelDone = kind ~= "fetch" and kind ~= "fetch_clear",
		ready = kind == "route" or (done >= total and (kind ~= "fetch_clear")),
		infected = if hasKill then {} else nil,
	}
end

local function putSatchel(player: Player, q: QuestState)
	local satchel = spawnCourierSatchel(player, q.targetPos)
	q.satchel, q.targetPos = satchel, satchel:GetPivot().Position
end

-- A heap of turned earth over the spot. It goes when the strongbox comes up, or with the job.
local function putHeap(q: QuestState)
	local heap = World.prop("dirt")
	heap:ScaleTo(heap:GetScale() * 2.6)
	heap:PivotTo(CFrame.new(q.targetPos))
	for _, part in heap:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false -- the ground under it has to be dug
		end
	end
	heap.Parent = workspace
	q.satchel = heap
end

-- Open ground outside the towns that may be dug, a walk from the trader.
local function buriedSpot(t: TraderDef): Vector3?
	for _ = 1, 80 do
		local a, far = math.random() * math.pi * 2, math.random(130, 340)
		local x, z = t.x + math.cos(a) * far, t.z + math.sin(a) * far
		local inTown = false
		for _, town in Town.CITIES do
			inTown = inTown or math.max(math.abs(x - town.x), math.abs(z - town.z)) < town.half + 20
		end
		local at = if inTown then nil else World.open(x, z)
		if at and not Digging.kept(Digging.cellAt(at - Vector3.yAxis * 2)) then
			return at
		end
	end
	return nil
end

function Traders.acceptQuest(player: Player, traderId: string, kind: string): (boolean, string)
	local t = Traders.ALL[traderId]
	if not t then
		return false, "Unknown trader"
	end
	local pq = getPData(player)
	if pq.active then
		return false, "Finish or abandon your active quest first"
	end
	if kind == "route" then
		local curIdx = table.find(Traders.ORDER, traderId)
		if not curIdx or curIdx >= #Traders.ORDER then
			return false, "No further trade routes from this outpost"
		end
		local nextId = Traders.ORDER[curIdx + 1]
		local nextT = Traders.ALL[nextId]
		local nextCity = Town.BY_ID[nextT.cityId] or Town.CITIES[1]
		local destPos = Vector3.new(nextT.x, Gen.height(nextT.x, nextT.z) + 4, nextT.z)
		pq.active = newJob(traderId, "route", curIdx, nextCity.displayName, destPos, 1, nextId)
		syncQuestAttrs(player)
		return true, `Opening Trade Routes accepted! Travel to {nextT.name} in {nextCity.displayName}`
	end
	if kind == "buried" then
		local at = buriedSpot(t)
		if not at then
			return false, "Nobody has a good map to sell today"
		end
		local job = newJob(traderId, "buried", pq.tier, `Near {t.name}`, at, 0)
		pq.active = job
		putHeap(job)
		syncQuestAttrs(player)
		return true, `Accepted Tier {pq.tier} Buried Supplies (dig at the gold compass pin)`
	end
	local city = Town.BY_ID[t.cityId] or Town.CITIES[1]
	local rng = Random.new()
	local open: Vector3? = nil
	for _ = 1, 60 do -- in the street, not on a roof
		open = World.open(city.x + rng:NextInteger(-95, 95), city.z + rng:NextInteger(-95, 95))
		if open then
			break
		end
	end
	local targetPos = (open or Vector3.new(city.x, Gen.height(city.x, city.z), city.z)) + Vector3.new(0, 2, 0)
	local tier = pq.tier

	if kind == "clear" or kind == "fetch" or kind == "fetch_clear" or kind == "infested" then
		local job = newJob(traderId, kind, tier, city.displayName, targetPos, 0)
		pq.active = job
		if kind == "fetch" or kind == "fetch_clear" then
			putSatchel(player, job)
		end
		if kind == "infested" then
			job.endStash = Sleepers.spawnEndStash(targetPos + Vector3.new(4, 0, 4), math.min(5, tier + 1), `INFESTED END-LOOT STASH (T{tier})`)
		end
		syncQuestAttrs(player)
		local label = if kind == "infested" then "Infested Clear (+Locked End-Loot Stash!)" elseif kind == "fetch_clear" then "Fetch & Clear" elseif kind == "clear" then "Clear" else "Fetch"
		return true, `Accepted Tier {tier} {label} in {city.displayName} (Follow gold compass pin!)`
	end
	return false, "Invalid job type"
end

function Traders.abandonQuest(player: Player): (boolean, string)
	local pq = getPData(player)
	if not pq.active then
		return false, "No active quest"
	end
	if pq.active.satchel and pq.active.satchel.Parent then
		pq.active.satchel:Destroy()
	end
	if pq.active.endStash and pq.active.endStash.Parent then
		pq.active.endStash:Destroy()
	end
	pq.active = nil
	syncQuestAttrs(player)
	return true, "Quest abandoned"
end

-- Every piece of ground dug out beside the heap counts. The noise draws the infected, and the last one brings the strongbox up.
function Traders.dug(player: Player, at: Vector3)
	local pq = playerQuests[player]
	local q = pq and pq.active
	if not q or q.kind ~= "buried" or q.ready or ((at - q.targetPos) * Vector3.new(1, 0, 1)).Magnitude > 9 then
		return
	end
	q.done += 1
	if q.done % 2 == 0 and spawnZombieFn then
		for _ = 1, 10 do
			local a, far = math.random() * math.pi * 2, math.random(28, 40)
			local spot = World.open(q.targetPos.X + math.cos(a) * far, q.targetPos.Z + math.sin(a) * far)
			if spot then
				spawnZombieFn(nil, spot, { target = player, skulls = q.tier })
				break
			end
		end
	end
	if q.done >= q.total then
		q.ready = true
		if q.satchel then
			q.satchel:Destroy()
		end
		local beside = q.targetPos
		for step = 0, 11 do -- on the grass beside the hole
			local spot = World.open(q.targetPos.X + math.cos(step) * (11 + step), q.targetPos.Z + math.sin(step) * (11 + step))
			if spot then
				beside = spot
				break
			end
		end
		local box = Sleepers.spawnEndStash(beside, math.min(5, q.tier), "BURIED STRONGBOX")
		box:SetAttribute("Locked", false)
		q.endStash = box
		if notifyFn then
			notifyFn(player, "You haul a strongbox out of the ground. Search it, then see the trader", "green")
		end
	end
	syncQuestAttrs(player)
end

-- The infected of a clear / fetch_clear / infested job only exist while its survivor (or squadmate) is near.
local function stepClear(player: Player, q: QuestState)
	local infected = q.infected
	if not infected or q.ready then
		return
	end
	local before = q.done
	for i = #infected, 1, -1 do
		local dead = infected[i]:GetAttribute("State") == "dead"
		if dead then
			q.done += 1
		end
		if dead or not infected[i].Parent then
			table.remove(infected, i)
		end
	end
	if q.done ~= before then
		local killsDone = q.done >= q.total
		q.ready = killsDone and (q.satchelDone ~= false)
		if q.ready and notifyFn then
			notifyFn(player, "QUEST COMPLETE — Return to Trader for your reward!", "green")
		elseif killsDone and q.kind == "fetch_clear" and notifyFn then
			notifyFn(player, "All infected cleared — grab the Courier Satchel!", "green")
		end
		syncQuestAttrs(player)
		-- Share progress with nearby Co-op Squadmates on the same quest type!
		if squadPeersFn then
			for _, mate in squadPeersFn(player) do
				local mpq = playerQuests[mate]
				if mpq and mpq.active and mpq.active ~= q and mpq.active.infected and not mpq.active.ready then
					local mRoot = mate.Character and mate.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if mRoot and (mRoot.Position - q.targetPos).Magnitude <= 140 then
						mpq.active.done = math.min(mpq.active.total, mpq.active.done + (q.done - before))
						if mpq.active.done >= mpq.active.total and mpq.active.satchelDone ~= false then
							mpq.active.ready = true
							if notifyFn then
								notifyFn(mate, "SQUAD QUEST COMPLETE — Return to Trader!", "green")
							end
						end
						syncQuestAttrs(mate)
					end
				end
			end
		end
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not spawnZombieFn or ((root.Position - q.targetPos) * Vector3.new(1, 0, 1)).Magnitude > 160 then
		return
	end
	local city = Town.BY_ID[(Traders.ALL[q.traderId] :: TraderDef).cityId] or Town.CITIES[1]
	for _ = #infected + 1, q.total - q.done do
		local at: Vector3? = nil
		for _ = 1, 10 do
			local a, far = math.random() * math.pi * 2, math.random(8, 22)
			at = World.open(q.targetPos.X + math.cos(a) * far, q.targetPos.Z + math.sin(a) * far)
			if at then
				break
			end
		end
		local isInfested = q.kind == "infested"
		local body = spawnZombieFn(nil, at or q.targetPos, {
			skulls = math.max(city.skulls, q.tier + (if isInfested then 1 else 0)),
			variant = if q.tier >= 4 or (isInfested and q.tier >= 3) then "feral" else nil,
			sleeper = isInfested,
		})
		if not body then
			break -- the world is full: the rest come on a later pass
		end
		table.insert(infected, body)
	end
end

function Traders.takeSatchel(player: Player, satchel: Instance): (boolean, string)
	local pq = playerQuests[player]
	if not pq or not pq.active or (pq.active.kind ~= "fetch" and pq.active.kind ~= "fetch_clear") or pq.active.satchelDone then
		return false, "Not your quest satchel"
	end
	if satchel:GetAttribute("QuestOwner") ~= player.UserId then
		return false, "That satchel belongs to another survivor"
	end
	pq.active.satchelDone = true
	if pq.active.kind == "fetch" then
		pq.active.done = 1
		pq.active.ready = true
	else
		pq.active.ready = pq.active.done >= pq.active.total
	end
	satchel:Destroy()
	syncQuestAttrs(player)
	return true, if pq.active.ready then "Courier Satchel secured! Return to Trader for reward" else `Courier Satchel secured! Clear remaining infected ({pq.active.done}/{pq.active.total})`
end

function Traders.turnIn(player: Player, traderId: string, read: { [string]: number }): (boolean, string, number, number, { Items.Stack })
	local pq = getPData(player)
	local q = pq.active
	if not q or not q.ready then
		return false, "Complete your quest objective first", 0, 0, {}
	end
	if q.kind == "route" and q.destTraderId and traderId ~= q.destTraderId then
		local dest = Traders.ALL[q.destTraderId]
		return false, `Deliver this Trade Route to {if dest then dest.name else q.destTraderId}`, 0, 0, {}
	end
	local tier = q.tier
	local dukes = if q.kind == "route" then 350 * tier elseif q.kind == "infested" then math.round(380 * tier) elseif q.kind == "fetch_clear" then math.round(310 * tier) elseif q.kind == "clear" then 220 * tier elseif q.kind == "buried" then 260 * tier else 150 * tier
	local xp = if q.kind == "route" then 300 * tier elseif q.kind == "infested" then math.round(360 * tier) elseif q.kind == "fetch_clear" then math.round(300 * tier) elseif q.kind == "clear" then 220 * tier elseif q.kind == "buried" then 240 * tier else 130 * tier
	local rewards: { Items.Stack } = {}
	-- the series they have read least, forge first: bad luck in boxes never keeps anyone from metal
	local least = Progression.MAG_ORDER[1]
	for _, series in Progression.MAG_ORDER do
		if (read[series] or 0) < (read[least] or 0) then
			least = series
		end
	end
	table.insert(rewards, Items.new(Progression.MAGS[least].itemId, 1))

	if q.kind == "route" then
		pq.routeStage = math.min(#Traders.ORDER, pq.routeStage + 1)
		table.insert(rewards, Items.new("repairkit", 1))
		table.insert(rewards, Items.new("lockpick", 3))
		pq.active = nil
		syncQuestAttrs(player)
		return true, `Trade Route Opened! +{dukes} Scrip, +{xp} XP + Repair Kit & Lockpicks`, dukes, xp, rewards
	end

	pq.completedInTier += 1
	pq.totalCompleted += 1
	local msg = `Quest Complete! +{dukes} Scrip, +{xp} XP`
	if q.kind == "fetch_clear" or q.kind == "infested" then
		table.insert(rewards, Items.new("lockpick", 3))
	end
	if tier == 1 and pq.completedInTier >= 3 then
		table.insert(rewards, Items.new("bicycle", 1))
		msg ..= " + FREE BICYCLE!"
	elseif tier >= 4 then
		table.insert(rewards, Items.new("forgedsteel", 8))
		table.insert(rewards, Items.new("firstaid", 2))
	else
		table.insert(rewards, Items.new("firstaid", 1))
		table.insert(rewards, Items.new("bullets", 20 * tier))
	end
	local promoted = false
	if pq.completedInTier >= 3 and pq.tier < 5 then
		pq.tier += 1
		pq.completedInTier = 0
		promoted = true
		msg ..= ` (Promoted to Tier {pq.tier}!)`
	end
	pq.active = nil
	-- Automatically trigger "Opening Trade Routes" to the next biome trader on tier promotion!
	local curIdx = table.find(Traders.ORDER, traderId)
	if promoted and curIdx and curIdx < #Traders.ORDER and pq.routeStage <= curIdx then
		local nextId = Traders.ORDER[curIdx + 1]
		local nextT = Traders.ALL[nextId]
		local nextCity = Town.BY_ID[nextT.cityId] or Town.CITIES[1]
		local destPos = Vector3.new(nextT.x, Gen.height(nextT.x, nextT.z) + 4, nextT.z)
		pq.active = newJob(traderId, "route", curIdx, nextCity.displayName, destPos, 1, nextId)
		msg ..= ` — New Trade Route to {nextT.name}!`
	end
	syncQuestAttrs(player)
	return true, msg, dukes, xp, rewards
end

-- How far a survivor has come with the traders, and the job they are on.
function Traders.progress(player: Player): any
	local pq = getPData(player)
	local q = pq.active
	return {
		tier = pq.tier, inTier = pq.completedInTier, total = pq.totalCompleted, route = pq.routeStage, paid = pq.paid,
		job = if q then { trader = q.traderId, dest = q.destTraderId, kind = q.kind, tier = q.tier, done = q.done, x = q.targetPos.X, y = q.targetPos.Y, z = q.targetPos.Z } else nil,
	}
end

-- The saved job as it goes on, or nothing if its trader or its place is no longer on the map.
local function loadJob(job: any): QuestState?
	local t = Traders.ALL[job.trader]
	local city = t and Town.BY_ID[t.cityId]
	if not city or (job.kind ~= "clear" and job.kind ~= "fetch" and job.kind ~= "fetch_clear" and job.kind ~= "infested" and job.kind ~= "buried" and job.kind ~= "route") then
		return nil
	end
	if job.kind == "route" and job.dest and Traders.ALL[job.dest] then
		local destT = Traders.ALL[job.dest]
		local destCity = Town.BY_ID[destT.cityId] or city
		return newJob(job.trader, "route", job.tier, destCity.displayName, Vector3.new(destT.x, Gen.height(destT.x, destT.z) + 4, destT.z), 1, job.dest)
	end
	local buried = job.kind == "buried"
	local q = newJob(job.trader, job.kind, job.tier, if buried then `Near {t.name}` else city.displayName, Vector3.new(job.x, job.y, job.z), job.done)
	local moved = not buried and math.max(math.abs(job.x - city.x), math.abs(job.z - city.z)) > 110 -- jobs are given within 95 of the middle
	return if moved and not q.ready then nil else q
end

function Traders.cleanupPlayer(player: Player)
	local pq = playerQuests[player]
	if pq and pq.active then
		if pq.active.satchel and pq.active.satchel.Parent then
			pq.active.satchel:Destroy()
		end
		if pq.active.endStash and pq.active.endStash.Parent then
			pq.active.endStash:Destroy()
		end
	end
	playerQuests[player] = nil
end

-- False if they were on a job that can no longer be done.
function Traders.setProgress(player: Player, saved: any): boolean
	Traders.cleanupPlayer(player)
	local pq = getPData(player)
	pq.tier, pq.completedInTier, pq.totalCompleted, pq.paid = saved.tier or 1, saved.inTier or 0, saved.total or 0, saved.paid
	pq.routeStage = saved.route or 1
	local fine, job = true, nil
	if saved.job then
		fine, job = pcall(loadJob, saved.job)
	end
	pq.active = if fine then job else nil
	if job and fine and (job.kind == "fetch" or job.kind == "fetch_clear") and not job.ready then
		putSatchel(player, job)
	elseif job and fine and job.kind == "buried" and not job.ready then
		putHeap(job)
	end
	syncQuestAttrs(player)
	return not saved.job or pq.active ~= nil
end

function Traders.setSquadPeers(fn: (player: Player) -> { Player })
	squadPeersFn = fn
end

function Traders.start(spawnZ: (kind: string?, at: Vector3, opts: any) -> Model?, notify: (player: Player, msg: string, col: string?) -> ())
	spawnZombieFn = spawnZ
	notifyFn = notify
	local list = {}
	for _, id in Traders.ORDER do
		local t = Traders.ALL[id]
		table.insert(list, { id = t.id, name = t.name, specialty = t.specialty, x = t.x, z = t.z })
	end
	ReplicatedStorage:SetAttribute("Traders", HttpService:JSONEncode(list))
	local idle = Instance.new("Animation")
	idle.AnimationId = "rbxassetid://507766388" -- Roblox's own R15 idle
	for _, id in Traders.ORDER do
		local folder = workspace:FindFirstChild("Trader_" .. id)
		local npc = folder and folder:FindFirstChild("TraderNPC_" .. id)
		if npc then
			local fresh = Town.trader(Traders.ALL[id])
			fresh:PivotTo((npc :: Model):GetPivot())
			fresh.Parent = folder
			npc:Destroy()
			npc = fresh
		end
		local animator = npc and npc:FindFirstChildWhichIsA("Animator", true)
		if animator then
			local track = animator:LoadAnimation(idle)
			track.Looped = true
			track:Play()
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local pq = playerQuests[player]
				if pq and pq.active then
					stepClear(player, pq.active)
				end
			end
		end
	end)
end

return Traders
