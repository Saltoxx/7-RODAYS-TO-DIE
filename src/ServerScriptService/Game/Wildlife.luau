--!strict
-- Biome Wildlife, Hunting & Predators:
-- Prey: Deer, Wild Boar, Jackrabbit (drop Raw Meat & Leather, bonus with knife/machete).
-- Predators: Zombie Dog (Wasteland/Horde pack rusher), Plague Vulture (aerial swooper on injured players & vehicles),
-- and Zombie Bear (rare Snow/Wasteland apex boss).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Base = require(script.Parent.Base)
local World = require(script.Parent.World)

local Wildlife = {}

export type Spec = {
	id: string,
	name: string,
	role: string, -- "prey" | "predator" | "aerial" | "boss"
	hp: number,
	speed: number,
	walk: number,
	damage: number,
	reach: number,
	xp: number,
	biomes: { string },
	bodyColor: Color3,
	accentColor: Color3,
	size: Vector3,
	drops: { { any } }, -- { itemId, min, max }
}

local rgb = Color3.fromRGB

Wildlife.SPECS = {
	deer = {
		id = "deer",
		name = "Forest Deer",
		role = "prey",
		hp = 75,
		speed = 26,
		walk = 9,
		damage = 0,
		reach = 0,
		xp = 45,
		biomes = { "forest", "snow" },
		bodyColor = rgb(146, 104, 68),
		accentColor = rgb(216, 198, 172),
		size = Vector3.new(2.0, 2.2, 4.4),
		drops = { { "rawmeat", 4, 6 }, { "leather", 3, 5 } },
	},
	boar = {
		id = "boar",
		name = "Wild Boar",
		role = "prey",
		hp = 115,
		speed = 20,
		walk = 8,
		damage = 14,
		reach = 5.5,
		xp = 65,
		biomes = { "forest", "burnt" },
		bodyColor = rgb(88, 66, 54),
		accentColor = rgb(196, 184, 158),
		size = Vector3.new(2.2, 1.9, 3.6),
		drops = { { "rawmeat", 5, 8 }, { "leather", 4, 6 } },
	},
	rabbit = {
		id = "rabbit",
		name = "Jackrabbit",
		role = "prey",
		hp = 30,
		speed = 28,
		walk = 10,
		damage = 0,
		reach = 0,
		xp = 30,
		biomes = { "forest", "desert", "snow" },
		bodyColor = rgb(156, 142, 124),
		accentColor = rgb(228, 222, 212),
		size = Vector3.new(1.0, 1.0, 1.7),
		drops = { { "rawmeat", 2, 3 }, { "leather", 1, 2 } },
	},
	zombiedog = {
		id = "zombiedog",
		name = "Zombie Dog",
		role = "predator",
		hp = 125,
		speed = 26,
		walk = 11,
		damage = 18,
		reach = 5.5,
		xp = 80,
		biomes = { "burnt", "waste" },
		bodyColor = rgb(82, 74, 68),
		accentColor = rgb(168, 42, 38),
		size = Vector3.new(1.6, 1.8, 3.6),
		drops = { { "leather", 2, 4 }, { "rawmeat", 1, 2 } },
	},
	vulture = {
		id = "vulture",
		name = "Plague Vulture",
		role = "aerial",
		hp = 85,
		speed = 32,
		walk = 18,
		damage = 15,
		reach = 6.5,
		xp = 85,
		biomes = { "desert", "waste", "burnt" },
		bodyColor = rgb(62, 54, 50),
		accentColor = rgb(176, 82, 72),
		size = Vector3.new(1.8, 1.2, 2.8),
		drops = { { "rawmeat", 2, 3 }, { "cloth", 3, 5 } },
	},
	zombiebear = {
		id = "zombiebear",
		name = "Zombie Bear",
		role = "boss",
		hp = 1150,
		speed = 21,
		walk = 9,
		damage = 44,
		reach = 8.5,
		xp = 360,
		biomes = { "snow", "waste" },
		bodyColor = rgb(64, 56, 52),
		accentColor = rgb(124, 212, 74),
		size = Vector3.new(4.2, 4.4, 7.2),
		drops = { { "rawmeat", 8, 12 }, { "leather", 8, 12 }, { "forgedsteel", 4, 8 }, { "firstaid", 1, 2 } },
	},
} :: { [string]: Spec }

export type Hooks = {
	isPlaying: (player: Player) -> boolean,
	isGod: (player: Player) -> boolean,
	getPlayerDR: (player: Player) -> number,
	onPlayerHit: (player: Player, damage: number, fromPos: Vector3, bleedChance: number, infectChance: number) -> (),
	onSayAll: (words: string, color: string?) -> (),
}

type Animal = {
	id: string,
	spec: Spec,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	state: string, -- "wander" | "flee" | "chase" | "swoop" | "dead"
	target: Player?,
	fleeUntil: number,
	goal: Vector3?,
	nextDecision: number,
	nextAttack: number,
	orbitAngle: number,
	wingL: BasePart?,
	wingR: BasePart?,
	spawnedAt: number,
}

local folder = Instance.new("Folder")
folder.Name = "Wildlife"
folder.Parent = workspace

local MAX_ANIMALS = 18
local animals: { [Model]: Animal } = {}
local hooks: Hooks? = nil
local r = Random.new()

local function weld(parent: Model, root: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.Massless = true
	p.CFrame = root.CFrame * cf
	p.Parent = parent
	local wc = Instance.new("WeldConstraint")
	wc.Part0, wc.Part1 = root, p
	wc.Parent = p
	return p
end

-- The animals' own models, made in blender/models/wildlife.py: a body and a leg for each corner, or two wings.
-- Places are studs from the ground under the middle (for the vulture: from its middle): X right, Y up, Z back. They match JOINTS in that file.
type Rig = { name: string, hip: number, head: { Vector3 }, front: Vector3?, back: Vector3?, eyes: { Vector3 }? }
local v = Vector3.new
local RIGS: { [string]: Rig } = {
	deer = { name = "Deer", hip = 1.9, head = { v(0, 4.9, -2.6), v(1.1, 2.3, 1.9) }, front = v(0.48, 2.4, -1.25), back = v(0.48, 2.4, 1.4) },
	boar = { name = "Boar", hip = 0.95, head = { v(0, 1.75, -2.5), v(1.4, 1.4, 1.3) }, front = v(0.66, 1.45, -1), back = v(0.62, 1.45, 1) },
	rabbit = { name = "Rabbit", hip = 0.25, head = { v(0, 1.1, -0.9), v(0.7, 0.7, 0.8) }, front = v(0.22, 0.5, -0.45), back = v(0.36, 0.5, 0.5) },
	zombiedog = { name = "ZombieDog", hip = 1.3, head = { v(0, 3.05, -2.4), v(1, 1, 1.4) }, front = v(0.42, 1.95, -0.95), back = v(0.4, 1.95, 1.2), eyes = { v(0.3, 3.3, -2.44), v(0.2, 0.13, 0.08) } },
	zombiebear = { name = "ZombieBear", hip = 1.4, head = { v(0, 4.4, -4.4), v(2.1, 2, 2.2) }, front = v(1.1, 2.9, -1.75), back = v(1.05, 2.9, 2.3), eyes = { v(0.56, 4.8, -4.64), v(0.3, 0.18, 0.08) } },
	vulture = { name = "Vulture", hip = 0, head = { v(0, 0.62, -1.75), v(0.6, 0.9, 1) }, eyes = { v(0.26, 0.78, -1.92), v(0.03, 0.11, 0.12) } },
}
local TURNED = CFrame.Angles(0, math.pi, 0) -- the models face the other way

-- Dresses an animal in its own model. False while a part of it is still to be imported.
local function dress(model: Model, root: BasePart, spec: Spec): boolean
	local rig = RIGS[spec.id]
	local store = ServerStorage:WaitForChild("Buildings")
	local legs = rig.front ~= nil
	local parts = {}
	for _, piece in if legs then { "Body", "LegFront", "LegBack" } else { "Body", "WingLeft", "WingRight" } do
		local from = store:FindFirstChild(rig.name .. piece)
		local part = from and from:FindFirstChildWhichIsA("BasePart", true)
		if not part then
			return false
		end
		parts[piece] = part
	end
	local down = if legs then CFrame.new(0, -rig.hip - root.Size.Y / 2, 0) else CFrame.identity
	local function join(piece: string, name: string, at: Vector3)
		local template: BasePart = parts[piece]
		local part = template:Clone()
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
		local motor = Instance.new("Motor6D")
		motor.Name = name
		motor.Part0, motor.Part1 = root, part
		motor.C0, motor.C1 = down * CFrame.new(at) * TURNED, template.CFrame:Inverse()
		part.CFrame = root.CFrame * motor.C0 * template.CFrame
		part.Parent = model
		motor.Parent = root
	end
	join("Body", "Body", Vector3.zero)
	if rig.front and rig.back then
		local left = Vector3.new(-1, 1, 1)
		join("LegFront", "LegFR", rig.front)
		join("LegFront", "LegFL", rig.front * left)
		join("LegBack", "LegBR", rig.back)
		join("LegBack", "LegBL", rig.back * left)
	else
		join("WingLeft", "WingL", v(-0.6, 0.35, -0.1))
		join("WingRight", "WingR", v(0.6, 0.35, -0.1))
	end
	root.Transparency = 1
	local head = weld(model, root, "Head", rig.head[2], down * CFrame.new(rig.head[1]), spec.bodyColor, Enum.Material.SmoothPlastic)
	head.Transparency = 1
	if rig.eyes then
		for _, side in { -1, 1 } do
			local eye = weld(model, root, "Eye", rig.eyes[2], down * CFrame.new(rig.eyes[1] * Vector3.new(side, 1, 1)), if spec.role == "boss" then rgb(168, 255, 92) else rgb(255, 132, 40), Enum.Material.Neon)
			eye.CanQuery = false
		end
	end
	model:SetAttribute("Modelled", true)
	return true
end

local function buildAnimalModel(spec: Spec, at: Vector3): (Model, BasePart, Humanoid, BasePart?, BasePart?)
	local model = Instance.new("Model")
	model.Name = spec.name

	local s = spec.size
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = s
	root.Color = spec.bodyColor
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = CFrame.new(at + Vector3.new(0, s.Y * 0.6 + 1.2, 0))
	root.CanCollide = spec.role ~= "aerial"
	root.Anchored = spec.role == "aerial"
	root.Parent = model
	model.PrimaryPart = root

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = spec.hp
	hum.Health = spec.hp
	hum.WalkSpeed = spec.walk
	hum.HipHeight = if spec.role == "aerial" then 0 elseif spec.id == "rabbit" then 0.25 elseif spec.id == "zombiebear" then 1.6 else 1.0
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.Parent = model

	local modelled = dress(model, root, spec)
	if modelled then
		hum.HipHeight = RIGS[spec.id].hip
	end
	local wingL: BasePart?, wingR: BasePart? = nil, nil
	if not modelled then
		-- Head (headshot hitbox!)
		local headSize = Vector3.new(s.X * 0.7, s.Y * 0.68, s.Z * 0.34)
		local headOff = CFrame.new(0, s.Y * 0.35, -s.Z * 0.56)
		local head = weld(model, root, "Head", headSize, headOff, spec.bodyColor, Enum.Material.SmoothPlastic)
		head.CanQuery = true

		-- Eyes (glowing on infected predators/boss)
		local eyeCol = if spec.role == "prey" then rgb(24, 20, 18) else rgb(255, 76, 46)
		local eyeMat = if spec.role == "prey" then Enum.Material.SmoothPlastic else Enum.Material.Neon
		for _, side in { -1, 1 } do
			weld(model, root, "Eye", Vector3.new(0.18, 0.18, 0.18), headOff * CFrame.new(side * headSize.X * 0.3, headSize.Y * 0.15, -headSize.Z * 0.48), eyeCol, eyeMat)
		end

		if spec.id == "vulture" then
			wingL = weld(model, root, "WingL", Vector3.new(3.6, 0.22, 1.5), CFrame.new(-2.4, 0.2, 0), spec.bodyColor, Enum.Material.Fabric)
			wingR = weld(model, root, "WingR", Vector3.new(3.6, 0.22, 1.5), CFrame.new(2.4, 0.2, 0), spec.bodyColor, Enum.Material.Fabric)
			weld(model, root, "Beak", Vector3.new(0.35, 0.3, 0.9), headOff * CFrame.new(0, -0.1, -headSize.Z * 0.6), spec.accentColor, Enum.Material.SmoothPlastic)
		else
			-- 4 legs
			local legH = if spec.id == "rabbit" then 0.55 elseif spec.id == "zombiebear" then 2.2 else 1.5
			local legW = math.max(0.28, s.X * 0.22)
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					weld(model, root, "Leg", Vector3.new(legW, legH, legW), CFrame.new(sx * (s.X * 0.36), -s.Y * 0.5 - legH * 0.35, sz * (s.Z * 0.34)), spec.bodyColor, Enum.Material.SmoothPlastic)
				end
			end
			if spec.id == "deer" then
				-- Antlers
				for _, sx in { -1, 1 } do
					weld(model, root, "Antler", Vector3.new(0.18, 1.4, 0.18), headOff * CFrame.new(sx * 0.42, headSize.Y * 0.85, 0.1) * CFrame.Angles(0, 0, sx * -0.45), spec.accentColor, Enum.Material.Wood)
				end
				weld(model, root, "Tail", Vector3.new(0.45, 0.55, 0.45), CFrame.new(0, s.Y * 0.2, s.Z * 0.54), spec.accentColor, Enum.Material.SmoothPlastic)
			elseif spec.id == "boar" then
				-- Tusks
				for _, sx in { -1, 1 } do
					weld(model, root, "Tusk", Vector3.new(0.16, 0.55, 0.16), headOff * CFrame.new(sx * 0.38, -0.22, -headSize.Z * 0.55) * CFrame.Angles(0.5, 0, sx * 0.3), spec.accentColor, Enum.Material.SmoothPlastic)
				end
			elseif spec.id == "rabbit" then
				for _, sx in { -1, 1 } do
					weld(model, root, "Ear", Vector3.new(0.18, 0.9, 0.22), headOff * CFrame.new(sx * 0.22, headSize.Y * 0.8, 0.1), spec.accentColor, Enum.Material.SmoothPlastic)
				end
			end
		end
	end
	if spec.role == "boss" then
		-- Apex boss eerie glow & billboard badge
		local pl = Instance.new("PointLight")
		pl.Color = rgb(124, 212, 74)
		pl.Brightness = 2.2
		pl.Range = 22
		pl.Parent = root
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(170, 28)
		bb.StudsOffset = Vector3.new(0, 4.4, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 95
		bb.Parent = root
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = rgb(20, 20, 18)
		lbl.BackgroundTransparency = 0.25
		lbl.Text = "BOSS · ZOMBIE BEAR"
		lbl.TextColor3 = rgb(236, 92, 76)
		lbl.Font = Enum.Font.Oswald
		lbl.TextScaled = true
		lbl.Parent = bb
	end

	model:SetAttribute("Wildlife", spec.id)
	model:SetAttribute("WildlifeRole", spec.role)
	model:SetAttribute("MaxHealth", spec.hp)
	model.Parent = folder
	if not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	return model, root, hum, wingL, wingR
end

local function aliveCount(): number
	local n = 0
	for _ in animals do
		n += 1
	end
	return n
end

function Wildlife.isAnimal(model: Instance?): boolean
	return model ~= nil and model:IsA("Model") and animals[model] ~= nil
end

function Wildlife.spawn(kind: string, at: Vector3, target: Player?): Model?
	local spec = Wildlife.SPECS[kind]
	if not spec or aliveCount() >= MAX_ANIMALS then
		return nil
	end
	local ground = World.ground(at + Vector3.new(0, 8, 0), { folder })
	local spawnPos = if spec.role == "aerial" then ground + Vector3.new(0, 22, 0) else ground
	local model, root, hum, wingL, wingR = buildAnimalModel(spec, spawnPos)
	local now = os.clock()
	animals[model] = {
		id = spec.id,
		spec = spec,
		model = model,
		root = root,
		humanoid = hum,
		state = if target and spec.role ~= "prey" then "chase" else "wander",
		target = target,
		fleeUntil = 0,
		goal = nil,
		nextDecision = now + r:NextNumber(1, 4),
		nextAttack = now + 0.8,
		orbitAngle = r:NextNumber(0, math.pi * 2),
		wingL = wingL,
		wingR = wingR,
		spawnedAt = now,
	}
	if spec.role == "boss" and hooks then
		hooks.onSayAll("A ZOMBIE BEAR has been spotted prowling nearby!", "red")
	end
	return model
end

function Wildlife.spawnHordePack(aroundPos: Vector3, target: Player?)
	for _ = 1, 3 do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(55, 85)
		Wildlife.spawn("zombiedog", aroundPos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), target)
	end
end

local function killAnimal(a: Animal, attacker: Player?, weaponId: string?): ({ Items.Stack }, number)
	if a.state == "dead" then
		return {}, 0
	end
	a.state = "dead"
	animals[a.model] = nil
	a.humanoid.Health = 0
	a.model:SetAttribute("Dead", true)

	-- Hunting Knife / Machete / Spear give +50% butcher yield on meat & leather
	local butcherMult = if weaponId == "knife" or weaponId == "machete" or weaponId == "spear" then 1.5 else 1.0
	local drops: { Items.Stack } = {}
	for _, entry in a.spec.drops do
		local id, lo, hi = entry[1] :: string, entry[2] :: number, entry[3] :: number
		local qty = math.max(1, math.round(r:NextInteger(lo, hi) * butcherMult))
		table.insert(drops, Items.new(id, qty))
	end
	if a.spec.role == "boss" then
		-- Guaranteed boss reward drop
		table.insert(drops, Items.new("mag_guns", 1))
	end

	-- Drop items on ground if no direct attacker (e.g. explosion)
	if not attacker then
		local pos = World.ground(a.root.Position + Vector3.new(0, 3, 0), { folder })
		for _, st in drops do
			World.drop(st, pos + Vector3.new(r:NextNumber(-2, 2), 0, r:NextNumber(-2, 2)))
		end
	end

	for _, d in a.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.Anchored = false
		end
	end
	Debris:AddItem(a.model, 3.0)
	return drops, a.spec.xp
end

function Wildlife.hurt(model: Model, attacker: Player?, amount: number, headshot: boolean, dir: Vector3?, weaponId: string?): (boolean, number, number, string, { Items.Stack }, number)
	local a = animals[model]
	if not a or a.state == "dead" then
		return false, 0, 0, "", {}, 0
	end
	local dmg = math.max(1, math.round(amount))
	a.humanoid:TakeDamage(dmg)
	local hp = math.max(0, a.humanoid.Health)
	if hp <= 0 then
		local drops, xp = killAnimal(a, attacker, weaponId)
		return true, 0, a.spec.hp, a.spec.name, drops, xp
	end
	if attacker then
		if a.spec.id == "boar" then
			a.state = "chase"
			a.target = attacker
		elseif a.spec.role == "prey" then
			a.state = "flee"
			a.target = attacker
			a.fleeUntil = os.clock() + 8
		else
			a.state = "chase"
			a.target = attacker
		end
	end
	if dir and dir.Magnitude > 0.1 and not a.root.Anchored then
		local flat = (dir * Vector3.new(1, 0, 1))
		if flat.Magnitude > 0.1 then
			a.root:ApplyImpulse(flat.Unit * (if a.spec.role == "boss" then 35 else 65))
		end
	end
	return false, hp, a.spec.hp, a.spec.name, {}, 0
end

function Wildlife.blastArea(pos: Vector3, radius: number, damage: number, attacker: Player?): number
	local kills = 0
	for model, a in table.clone(animals) do
		if a.state ~= "dead" and (a.root.Position - pos).Magnitude <= radius then
			local killed = Wildlife.hurt(model, attacker, damage, false, a.root.Position - pos, nil)
			if killed then
				kills += 1
			end
		end
	end
	return kills
end

-- An anchored flyer set a few times a second jerks along; this fills in the way between.
-- It faces the way it flies; going straight up or down it keeps its heading.
local function glide(root: BasePart, to: Vector3, seconds: number)
	local way = (to - root.Position) * Vector3.new(1, 0, 1)
	local face = if way.Magnitude > 0.3 then CFrame.lookAlong(to, way.Unit) else root.CFrame.Rotation + to
	TweenService:Create(root, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = face }):Play()
end

local function pickForBiome(region: string): string
	local roll = r:NextNumber()
	if region == "forest" then
		return if roll < 0.45 then "deer" elseif roll < 0.78 then "boar" else "rabbit"
	elseif region == "snow" then
		if roll < 0.14 then
			return "zombiebear"
		elseif roll < 0.68 then
			return "deer"
		else
			return "rabbit"
		end
	elseif region == "desert" then
		return if roll < 0.52 then "vulture" else "rabbit"
	elseif region == "burnt" then
		return if roll < 0.42 then "zombiedog" elseif roll < 0.74 then "boar" else "vulture"
	else -- waste
		if roll < 0.16 then
			return "zombiebear"
		elseif roll < 0.64 then
			return "zombiedog"
		else
			return "vulture"
		end
	end
end

function Wildlife.start(config: Hooks)
	hooks = config
	local acc = 0
	local nextSpawn = os.clock() + 6

	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.18 then
			return
		end
		local stepDt = acc
		acc = 0
		local now = os.clock()

		local livePlayers: { { player: Player, root: BasePart, hum: Humanoid, driving: boolean } } = {}
		for _, p in Players:GetPlayers() do
			if hooks and not hooks.isPlaying(p) then
				continue
			end
			local c = p.Character
			local hrp = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 then
				local driving = hum.SeatPart ~= nil and hum.SeatPart:IsA("VehicleSeat")
				table.insert(livePlayers, { player = p, root = hrp, hum = hum, driving = driving })
			end
		end

		for model, a in table.clone(animals) do
			if a.state == "dead" or not model.Parent or not a.root.Parent then
				animals[model] = nil
				continue
			end
			local pos = a.root.Position
			local nearest, bestDist = nil :: any, math.huge
			for _, lp in livePlayers do
				local d = (lp.root.Position - pos).Magnitude
				if d < bestDist then
					bestDist = d
					nearest = lp
				end
			end
			-- Despawn far wildlife
			if bestDist > 340 or (now - a.spawnedAt > 240 and bestDist > 160) then
				animals[model] = nil
				model:Destroy()
				continue
			end

			if a.spec.role == "aerial" then
				-- Plague Vulture: circles above desert/wasteland and swoops on injured players (<80% HP) or vehicle drivers!
				a.orbitAngle += stepDt * 0.9
				local swoopTarget: any = nil
				for _, lp in livePlayers do
					local d = (lp.root.Position - pos).Magnitude
					if d < 120 and (lp.driving or lp.hum.Health < lp.hum.MaxHealth * 0.85 or a.target == lp.player) then
						swoopTarget = lp
						break
					end
				end
				if swoopTarget then
					local dest = swoopTarget.root.Position + Vector3.new(0, if now < a.nextAttack then 14 else 2.5, 0) -- back up between strikes
					local diff = dest - pos
					local dist = diff.Magnitude
					local move = math.min(dist, a.spec.speed * stepDt)
					if dist > 0.5 then
						glide(a.root, pos + diff.Unit * move, stepDt)
					end
					if dist <= a.spec.reach and now >= a.nextAttack then
						a.nextAttack = now + 1.4
						if hooks and not hooks.isGod(swoopTarget.player) then
							local dr = hooks.getPlayerDR(swoopTarget.player)
							local dmg = math.max(1, math.round(a.spec.damage * (1 - dr)))
							swoopTarget.hum:TakeDamage(dmg)
							hooks.onPlayerHit(swoopTarget.player, dmg, pos, 0.25, 0.14)
						end
					end
				elseif nearest then
					local center = nearest.root.Position
					local want = Vector3.new(center.X + math.cos(a.orbitAngle) * 32, center.Y + 24 + math.sin(now * 2) * 3, center.Z + math.sin(a.orbitAngle) * 32)
					local diff = want - pos
					if diff.Magnitude > 1 then
						glide(a.root, pos + diff.Unit * math.min(diff.Magnitude, a.spec.walk * stepDt), stepDt)
					end
				end
				continue
			end

			if a.spec.role == "prey" and a.state ~= "chase" then
				-- Flee if player gets close or after being shot
				if nearest and bestDist < 22 and a.spec.id ~= "boar" then
					a.state = "flee"
					a.target = nearest.player
					a.fleeUntil = now + 5
				end
				if a.state == "flee" and now < a.fleeUntil and nearest then
					local away = (pos - nearest.root.Position) * Vector3.new(1, 0, 1)
					away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
					a.humanoid.WalkSpeed = a.spec.speed
					a.humanoid:MoveTo(pos + away * 32)
				else
					a.state = "wander"
					a.humanoid.WalkSpeed = a.spec.walk
					if now >= a.nextDecision or (a.goal and (a.goal - pos).Magnitude < 5) then
						a.nextDecision = now + r:NextNumber(4, 9)
						local ang = r:NextNumber(0, math.pi * 2)
						a.goal = pos + Vector3.new(math.cos(ang) * r:NextNumber(14, 34), 0, math.sin(ang) * r:NextNumber(14, 34))
						a.humanoid:MoveTo(a.goal)
					end
				end
			else
				-- Predator / Boss / Provoked Boar
				local chaseDist = if a.spec.role == "boss" then 75 elseif a.spec.id == "zombiedog" then 65 else 40
				if nearest and bestDist <= chaseDist then
					a.target = nearest.player
					a.state = "chase"
				end
				local tgtLp: any = nil
				if a.target then
					for _, lp in livePlayers do
						if lp.player == a.target then
							tgtLp = lp
							break
						end
					end
				end
				if tgtLp and (tgtLp.root.Position - pos).Magnitude <= chaseDist * 1.4 then
					a.humanoid.WalkSpeed = a.spec.speed
					a.humanoid:MoveTo(tgtLp.root.Position)
					if (tgtLp.root.Position - pos).Magnitude <= a.spec.reach and now >= a.nextAttack then
						a.nextAttack = now + (if a.spec.role == "boss" then 1.45 else 0.95)
						if hooks and not hooks.isGod(tgtLp.player) then
							local dr = hooks.getPlayerDR(tgtLp.player)
							local dmg = math.max(1, math.round(a.spec.damage * (1 - dr)))
							tgtLp.hum:TakeDamage(dmg)
							local bleedC = if a.spec.id == "zombiedog" or a.spec.role == "boss" then 0.28 else 0.12
							local infC = if a.spec.role == "predator" or a.spec.role == "boss" then 0.14 else 0
							hooks.onPlayerHit(tgtLp.player, dmg, pos, bleedC, infC)
						end
					end
				else
					a.target = nil
					a.state = "wander"
					a.humanoid.WalkSpeed = a.spec.walk
					if now >= a.nextDecision then
						a.nextDecision = now + r:NextNumber(4, 8)
						local ang = r:NextNumber(0, math.pi * 2)
						a.humanoid:MoveTo(pos + Vector3.new(math.cos(ang) * 24, 0, math.sin(ang) * 24))
					end
				end
			end
		end

		-- Ambient biome wildlife spawner
		if #livePlayers > 0 and now >= nextSpawn and aliveCount() < MAX_ANIMALS then
			nextSpawn = now + r:NextNumber(7, 13)
			local pick = livePlayers[r:NextInteger(1, #livePlayers)]
			local ang = r:NextNumber(0, math.pi * 2)
			local dist = r:NextNumber(85, 165)
			local spot = pick.root.Position + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
			if not Base.isProtectedZone(spot) then
				local reg = Gen.region(spot.X, spot.Z)
				local kind = pickForBiome(reg)
				-- Only one Zombie Bear boss alive at once
				if kind == "zombiebear" then
					for _, existing in animals do
						if existing.id == "zombiebear" then
							kind = if reg == "snow" then "deer" else "zombiedog"
							break
						end
					end
				end
				Wildlife.spawn(kind, spot)
			end
		end
	end)
end

return Wildlife
