--!strict
-- Server-authoritative zombie manager: loads custom Blender GLBs from ServerStorage.Zombies
-- (with gritty R15 fallback rigs until imported), drives AI, gunshot aggro, melee attacks, ragdolls,
-- ambient Harlow spawns, and Horde Night waves.
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

pcall(function()
	PhysicsService:RegisterCollisionGroup("Zombies")
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Zombies", false)
end)

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local ZData = require(GameFolder:WaitForChild("Zombies"))
local World = require(script.Parent.World)
local Base = require(script.Parent.Base)

local Zombies = {}

local r = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Zombies"
folder.Parent = workspace

local MAX_AMBIENT = 12
local MAX_HORDE_ALIVE = 22
local MAX_TOTAL = 32
local DESPAWN_DIST = 260
local PATH_BUDGET_PER_TICK = 2

local LOOT_COMMON = {
	{ "cloth", 2, 4 },
	{ "bandage", 1, 1 },
	{ "can", 1, 1 },
	{ "water", 1, 1 },
	{ "bullets", 4, 10 },
	{ "nails", 4, 8 },
}
local LOOT_HEAVY = {
	{ "pills", 1, 1 },
	{ "tape", 1, 2 },
	{ "shells", 4, 8 },
	{ "rounds", 6, 14 },
	{ "bandage", 1, 2 },
	{ "can", 1, 2 },
}

export type Hooks = {
	isPlaying: (player: Player) -> boolean,
	isGod: (player: Player) -> boolean,
	isNight: () -> boolean,
	onPlayerHit: (player: Player, damage: number, fromPos: Vector3) -> (),
	onSayAll: (words: string, color: string?) -> (),
}

type Agent = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	spec: ZData.Spec,
	horde: boolean,
	state: string, -- "wander" | "chase" | "investigate" | "attack" | "dead"
	target: Player?,
	investigateAt: Vector3?,
	wanderTo: Vector3?,
	nextWander: number,
	nextAttack: number,
	windupEnds: number,
	attackTarget: Player?,
	attackBlock: Model?,
	staggerUntil: number,
	nextPath: number,
	computingPath: boolean,
	waypoints: { PathWaypoint }?,
	wpIndex: number,
	lastPos: Vector3,
	stuckTime: number,
	lastAttacker: Player?,
	spawnedAt: number,
}

local hooks: Hooks? = nil
local agents: { [Model]: Agent } = {}
local templates: { [string]: Model } = {}
local warnedMissing = false

-- Runtime state (replicated via ReplicatedStorage attributes)
local autoSpawn = true
local frozenAI = false
local hordeActive = false
local hordeWave = 0
local hordeWaves = 5
local hordeToSpawn = 0
local nextAmbientSpawn = 0
local nextHordeSpawn = 0
local pathBudget = 0

local function syncAttrs()
	local alive, hordeAlive = 0, 0
	for _, a in agents do
		if a.state ~= "dead" then
			alive += 1
			if a.horde then
				hordeAlive += 1
			end
		end
	end
	ReplicatedStorage:SetAttribute("ZombieCount", alive)
	ReplicatedStorage:SetAttribute("AutoSpawn", autoSpawn)
	ReplicatedStorage:SetAttribute("FreezeAI", frozenAI)
	ReplicatedStorage:SetAttribute("Horde", hordeActive)
	ReplicatedStorage:SetAttribute("HordeWave", hordeWave)
	ReplicatedStorage:SetAttribute("HordeWaves", hordeWaves)
	ReplicatedStorage:SetAttribute("HordeLeft", hordeAlive + hordeToSpawn)
end

-- MODEL TEMPLATES -----------------------------------------------------------------------------------------
local function unwrapModel(inst: Instance): Model?
	if inst:IsA("Model") then
		-- 3D Importer sometimes wraps a GLB inside an outer Model -> Scene Model
		local scene = inst:FindFirstChild("Scene")
		if scene and scene:IsA("Model") and #inst:GetChildren() == 1 then
			return scene
		end
		return inst
	elseif inst:IsA("Folder") then
		local m = inst:FindFirstChildOfClass("Model")
		if m then
			return unwrapModel(m)
		end
	end
	return nil
end

local function findImportedModel(modelName: string): Model?
	local zFolder = ServerStorage:FindFirstChild("Zombies")
	local found = (zFolder and zFolder:FindFirstChild(modelName)) or ServerStorage:FindFirstChild(modelName)
	if not found and zFolder then
		local lower = modelName:lower()
		for _, child in zFolder:GetChildren() do
			if child.Name:lower() == lower or child.Name:lower():find(lower, 1, true) then
				found = child
				break
			end
		end
	end
	return if found then unwrapModel(found) else nil
end

local function buildFallbackTemplate(spec: ZData.Spec): Model
	local desc = Instance.new("HumanoidDescription")
	local p = spec.profile
	desc.HeadColor = p.skin
	desc.LeftArmColor = p.skin
	desc.RightArmColor = p.skin
	desc.TorsoColor = p.shirt
	desc.LeftLegColor = p.pants
	desc.RightLegColor = p.pants
	desc.HeightScale = p.height
	desc.WidthScale = p.width
	desc.DepthScale = p.depth
	desc.HeadScale = p.head
	desc.BodyTypeScale = 0.85
	desc.ProportionScale = 0.85

	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	desc:Destroy()
	model.Name = spec.model

	-- Strip Roblox's default Animate/Health scripts; ZombieFX drives procedural zombie animation on clients.
	for _, child in model:GetChildren() do
		if child:IsA("Script") or child:IsA("LocalScript") then
			child:Destroy()
		end
	end

	-- Apply weathered clothing/skin color split & gritty textures across R15 limbs
	local shirtParts = { UpperTorso = true, LowerTorso = true, LeftUpperArm = true, RightUpperArm = true }
	local pantsParts = { LeftUpperLeg = true, RightUpperLeg = true, LeftLowerLeg = true, RightLowerLeg = true }
	local bootParts = { LeftFoot = true, RightFoot = true }
	local skinParts = { Head = true, LeftLowerArm = true, RightLowerArm = true, LeftHand = true, RightHand = true }
	local bootColor = Color3.fromRGB(48, 40, 34)
	if spec.id == "bloater" then
		-- Bloater is shirtless with grey-green mottled skin
		shirtParts = {}
		skinParts.UpperTorso = true
		skinParts.LowerTorso = true
		skinParts.LeftUpperArm = true
		skinParts.RightUpperArm = true
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if shirtParts[d.Name] then
				d.Color = p.shirt
				d.Material = Enum.Material.Fabric
			elseif pantsParts[d.Name] then
				d.Color = p.pants
				d.Material = Enum.Material.Fabric
			elseif bootParts[d.Name] then
				d.Color = bootColor
				d.Material = Enum.Material.Leather
			elseif skinParts[d.Name] then
				d.Color = p.skin
				d.Material = Enum.Material.Sand
			end
			if d.Name == "Head" then
				-- Remove the cheerful default Roblox smile decal so fallback zombies look grim until GLBs are imported
				local face = d:FindFirstChildOfClass("Decal")
				if face then
					face:Destroy()
				end
			end
		end
	end
	return model
end

local function prepareRig(model: Model, spec: ZData.Spec)
	-- Ensure Humanoid exists and is configured for NPC AI + custom ragdoll
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		hum.Parent = model
	end
	hum.MaxHealth = spec.health
	hum.Health = spec.health
	hum.WalkSpeed = spec.walk
	hum.JumpPower = 42
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.AutoRotate = true
	-- Disable unused states to lower server humanoid cost
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

	-- Ensure HumanoidRootPart exists (Blender R15 GLBs import with LowerTorso_Geo / Armature)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		local torso = (model:FindFirstChild("LowerTorso") or model:FindFirstChild("LowerTorso_Geo") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("UpperTorso_Geo")) :: BasePart?
		local box, size = model:GetBoundingBox()
		root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 2, 1)
		root.Transparency = 1
		root.CanCollide = true
		root.CanQuery = false
		root.CFrame = CFrame.new(box.Position)
		root.Parent = model
		if torso then
			local m6 = Instance.new("Motor6D")
			m6.Name = "Root"
			m6.Part0 = root
			m6.Part1 = torso
			m6.C0 = root.CFrame:ToObjectSpace(torso.CFrame)
			m6.Parent = torso
		end
		-- Ensure every sibling MeshPart in a skinned Blender GLB is welded to root if it has no joint yet
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d ~= root and d ~= torso then
				local hasJoint = d:FindFirstChildOfClass("Motor6D") or d:FindFirstChildOfClass("AnimationConstraint") or d:FindFirstChildOfClass("WeldConstraint") or d:FindFirstChildOfClass("Weld")
				if not hasJoint then
					local wc = Instance.new("WeldConstraint")
					wc.Part0 = torso or root
					wc.Part1 = d
					wc.Parent = d
				end
			end
		end
		hum.HipHeight = math.max(1.8, size.Y * 0.42)
	end
	model.PrimaryPart = root

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanQuery = d ~= root
			d.CollisionGroup = "Zombies"
			if d == root then
				d.CanCollide = true
			else
				d.CanCollide = false
			end
		end
	end
end

local function getTemplate(id: string): Model
	local cached = templates[id]
	if cached then
		return cached
	end
	local spec = ZData.ALL[id] or ZData.ALL.drifter
	local imported = findImportedModel(spec.model)
	local tpl: Model
	if imported then
		tpl = imported:Clone()
		for _, child in tpl:GetChildren() do
			if child:IsA("Script") or child:IsA("LocalScript") then
				child:Destroy()
			end
		end
	else
		if not warnedMissing then
			warnedMissing = true
			warn("ServerStorage.Zombies models not imported yet; using weathered R15 fallback rigs until upload_zombies/*.glb are placed in ServerStorage.Zombies")
		end
		tpl = buildFallbackTemplate(spec)
	end
	templates[id] = tpl
	return tpl
end

-- RAGDOLL & DEATH -----------------------------------------------------------------------------------------
local function ragdoll(model: Model, impulseDir: Vector3?)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum then
		hum.WalkSpeed = 0
		hum.AutoRotate = false
		hum.PlatformStand = true
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			if d.Name ~= "Root" then
				d.Enabled = false
			end
		elseif d:IsA("Motor6D") and d.Part0 and d.Part1 and d.Name ~= "Root" then
			local a0 = Instance.new("Attachment")
			a0.CFrame = d.C0
			a0.Parent = d.Part0
			local a1 = Instance.new("Attachment")
			a1.CFrame = d.C1
			a1.Parent = d.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = true
			socket.UpperAngle = 55
			socket.TwistLowerAngle = -35
			socket.TwistUpperAngle = 35
			socket.Parent = d.Part0
			d.Enabled = false
		elseif d:IsA("BasePart") then
			d.CanQuery = false
			d.CanCollide = d ~= root
		end
	end
	if root then
		root.CanCollide = false
		local push = if impulseDir and impulseDir.Magnitude > 0.05 then impulseDir.Unit else Vector3.new(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)).Unit
		root:ApplyImpulse((push * 210 + Vector3.new(0, 85, 0)) * (root.AssemblyMass / 12))
	end
end

local function dropZombieLoot(agent: Agent)
	if r:NextNumber() > agent.spec.lootChance then
		return
	end
	local tablePick = if agent.spec.id == "bloater" or agent.horde then LOOT_HEAVY else LOOT_COMMON
	local entry = tablePick[r:NextInteger(1, #tablePick)]
	local n = r:NextInteger(entry[2] :: number, entry[3] :: number)
	local pos = World.ground(agent.root.Position + Vector3.new(0, 2, 0), { folder })
	World.drop(Items.new(entry[1] :: string, n), pos)
end

local function killAgent(agent: Agent, killer: Player?, dir: Vector3?)
	if agent.state == "dead" then
		return
	end
	agent.state = "dead"
	agent.target = nil
	agent.attackTarget = nil
	agent.model:SetAttribute("State", "dead")
	agent.model:SetAttribute("DeadAt", workspace:GetServerTimeNow())
	if agent.humanoid.Health > 0 then
		agent.humanoid.Health = 0
	end
	if killer and killer.Parent then
		killer:SetAttribute("Kills", (killer:GetAttribute("Kills") or 0) + 1)
	end
	dropZombieLoot(agent)
	ragdoll(agent.model, dir)
	syncAttrs()
	local model = agent.model
	task.delay(8.5, function()
		if model.Parent then
			agents[model] = nil
			model:Destroy()
			syncAttrs()
		end
	end)
end

-- SPAWNING ------------------------------------------------------------------------------------------------
local function aliveCount(): number
	local n = 0
	for _, a in agents do
		if a.state ~= "dead" then
			n += 1
		end
	end
	return n
end

local function groundForSpawn(pos: Vector3): Vector3?
	local params = RaycastParams.new()
	local ignore: { Instance } = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local start = Vector3.new(pos.X, pos.Y + 45, pos.Z)
	local hit = workspace:Raycast(start, Vector3.new(0, -140, 0), params)
	if not hit then
		return nil
	end
	-- Avoid spawning on top of roofs or high ledges (> 16 studs above street)
	if hit.Position.Y > pos.Y + 14 then
		return nil
	end
	return hit.Position
end

function Zombies.spawn(kind: string?, at: Vector3, opts: { horde: boolean?, target: Player? }?): Model?
	if aliveCount() >= MAX_TOTAL then
		return nil
	end
	local id = if kind and ZData.ALL[kind] then kind else ZData.pick(r, opts and opts.horde)
	local spec = ZData.ALL[id]
	local tpl = getTemplate(id)
	local model = tpl:Clone()
	model.Name = spec.name
	prepareRig(model, spec)

	local root = model.PrimaryPart :: BasePart
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local ground = groundForSpawn(at) or at
	local spawnY = ground.Y + hum.HipHeight + root.Size.Y * 0.5 + 0.25
	local yaw = r:NextNumber(0, math.pi * 2)
	model:PivotTo(CFrame.new(ground.X, spawnY, ground.Z) * CFrame.Angles(0, yaw, 0))

	model:SetAttribute("Zombie", id)
	model:SetAttribute("ZombieName", spec.name)
	model:SetAttribute("MaxHealth", spec.health)
	model:SetAttribute("State", if opts and opts.horde then "chase" else "wander")
	model:SetAttribute("Horde", opts ~= nil and opts.horde == true)
	model:SetAttribute("Seed", r:NextNumber(0, 100))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local now = os.clock()
	local agent: Agent = {
		model = model,
		humanoid = hum,
		root = root,
		spec = spec,
		horde = opts ~= nil and opts.horde == true,
		state = if opts and (opts.horde or opts.target) then "chase" else "wander",
		target = opts and opts.target or nil,
		investigateAt = nil,
		wanderTo = nil,
		nextWander = now + r:NextNumber(1, 4),
		nextAttack = now + 0.6,
		windupEnds = 0,
		attackTarget = nil,
		attackBlock = nil,
		staggerUntil = 0,
		nextPath = now + r:NextNumber(0.1, 0.7),
		computingPath = false,
		waypoints = nil,
		wpIndex = 1,
		lastPos = root.Position,
		stuckTime = 0,
		lastAttacker = nil,
		spawnedAt = now,
	}
	agents[model] = agent

	hum.Died:Once(function()
		killAgent(agent, agent.lastAttacker, nil)
	end)
	syncAttrs()
	return model
end

function Zombies.spawnNear(player: Player, kind: string?, count: number, dist: number?): number
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return 0
	end
	local forward = (root.CFrame.LookVector * Vector3.new(1, 0, 1))
	forward = if forward.Magnitude > 0.05 then forward.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.yAxis:Cross(forward).Unit
	local baseDist = dist or 28
	local made = 0
	for i = 1, math.clamp(count, 1, 15) do
		local spread = if count == 1 then r:NextNumber(-6.5, 6.5) else (i - (count + 1) / 2) * 4.8 + r:NextNumber(-1.5, 1.5)
		local depth = baseDist + r:NextNumber(-3, 6)
		local pt = root.Position + forward * depth + right * spread
		local pickKind = if kind == "mixed" then ZData.pick(r, false) else kind
		if Zombies.spawn(pickKind, pt, { target = if frozenAI then nil else player }) then
			made += 1
		end
	end
	return made
end

function Zombies.clear(): number
	local removed = 0
	for model in table.clone(agents) do
		agents[model] = nil
		if model.Parent then
			model:Destroy()
		end
		removed += 1
	end
	if hordeActive then
		hordeToSpawn = 0
	end
	syncAttrs()
	return removed
end

-- DAMAGE & SENSES -----------------------------------------------------------------------------------------
function Zombies.isZombie(model: Instance?): boolean
	return model ~= nil and agents[model :: Model] ~= nil
end

function Zombies.hurt(model: Model, attacker: Player?, amount: number, headshot: boolean, hitPart: BasePart, at: Vector3, dir: Vector3?): (boolean, number, number, string)
	local agent = agents[model]
	if not agent or agent.state == "dead" then
		return false, 0, 0, ""
	end
	local dmg = math.max(1, math.round(amount))
	agent.lastAttacker = attacker
	agent.humanoid:TakeDamage(dmg)
	agent.model:SetAttribute("HitAt", workspace:GetServerTimeNow())
	agent.model:SetAttribute("HeadHit", headshot)

	-- Aggro onto attacker immediately from any distance
	if attacker then
		agent.target = attacker
		if agent.state ~= "attack" then
			agent.state = "chase"
			agent.model:SetAttribute("State", "chase")
		end
	end

	-- Stagger & knockback impulse (stronger on headshots, lighter on Bloaters)
	local now = os.clock()
	local stagger = agent.spec.stagger * (if headshot then 1.45 else 1)
	if stagger > 0.05 then
		agent.staggerUntil = math.max(agent.staggerUntil, now + stagger)
	end
	if dir and dir.Magnitude > 0.05 then
		local flat = (dir * Vector3.new(1, 0, 1))
		if flat.Magnitude > 0.05 then
			local force = (if headshot then 85 else 50) * (if agent.spec.id == "bloater" then 0.35 else 1)
			agent.root:ApplyImpulse(flat.Unit * force * (agent.root.AssemblyMass / 12))
		end
	end

	local hp = math.max(0, agent.humanoid.Health)
	local killed = hp <= 0
	if killed then
		killAgent(agent, attacker, dir)
	end
	return killed, hp, agent.spec.health, agent.spec.name
end

function Zombies.hurtWorld(model: Model, amount: number)
	local agent = agents[model]
	if not agent or agent.state == "dead" then
		return
	end
	agent.humanoid:TakeDamage(math.max(1, math.round(amount)))
	agent.model:SetAttribute("HitAt", workspace:GetServerTimeNow())
	agent.model:SetAttribute("HeadHit", false)
	if agent.humanoid.Health <= 0 then
		killAgent(agent, nil, nil)
	end
end

function Zombies.crushArea(pos: Vector3, radius: number, amount: number)
	for model, agent in table.clone(agents) do
		if agent.state ~= "dead" and (agent.root.Position - pos).Magnitude <= radius then
			Zombies.hurtWorld(model, amount)
		end
	end
end

function Zombies.alert(origin: Vector3, radius: number, source: Player?)
	if frozenAI then
		return
	end
	for _, agent in agents do
		if agent.state == "dead" then
			continue
		end
		local dist = (agent.root.Position - origin).Magnitude
		if dist <= radius then
			if source and (dist <= radius * 0.65 or agent.target == nil) then
				agent.target = source
				agent.state = "chase"
				agent.model:SetAttribute("State", "chase")
			elseif not agent.target then
				agent.investigateAt = origin
				agent.state = "investigate"
				agent.model:SetAttribute("State", "chase")
			end
		end
	end
end

-- CONTROLS ------------------------------------------------------------------------------------------------
function Zombies.setAutoSpawn(on: boolean)
	autoSpawn = on
	syncAttrs()
end

function Zombies.setFrozen(on: boolean)
	frozenAI = on
	if on then
		for _, agent in agents do
			if agent.state ~= "dead" then
				agent.humanoid:MoveTo(agent.root.Position)
				agent.humanoid.WalkSpeed = 0
				agent.windupEnds = 0
				agent.attackTarget = nil
				agent.state = "wander"
				agent.model:SetAttribute("State", "idle")
			end
		end
	end
	syncAttrs()
end

function Zombies.setHorde(on: boolean)
	if hordeActive == on then
		return
	end
	hordeActive = on
	if on then
		hordeWave = 1
		hordeToSpawn = 8
		nextHordeSpawn = os.clock() + 1.5
		if hooks then
			hooks.onSayAll("HORDE NIGHT — WAVE 1 INCOMING", "red")
		end
	else
		hordeWave = 0
		hordeToSpawn = 0
	end
	syncAttrs()
end

function Zombies.isHorde(): boolean
	return hordeActive
end

function Zombies.setAutoSpawnState(): boolean
	return autoSpawn
end

function Zombies.isFrozen(): boolean
	return frozenAI
end

-- AI LOOP -------------------------------------------------------------------------------------------------
local function activePlayers(): { { player: Player, root: BasePart, hum: Humanoid } }
	local list = {}
	for _, p in Players:GetPlayers() do
		if hooks and not hooks.isPlaying(p) then
			continue
		end
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			table.insert(list, { player = p, root = root, hum = hum })
		end
	end
	return list
end

local function hasClearPath(from: Vector3, to: Vector3, ignoreModel: Model, targetChar: Model?): boolean
	local diff = to - from
	local dist = diff.Magnitude
	if dist > 65 then
		return false
	end
	local params = RaycastParams.new()
	local ignore: { Instance } = { folder, ignoreModel }
	if targetChar then
		table.insert(ignore, targetChar)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(from + Vector3.new(0, 1.5, 0), diff, params)
	return hit == nil
end

local function requestPath(agent: Agent, dest: Vector3)
	if agent.computingPath or pathBudget <= 0 then
		return
	end
	pathBudget -= 1
	agent.computingPath = true
	agent.nextPath = os.clock() + r:NextNumber(1.1, 1.8)
	local startPos = agent.root.Position
	task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2.0,
			AgentHeight = 5.5,
			AgentCanJump = true,
			WaypointSpacing = 7,
		})
		local ok = pcall(function()
			path:ComputeAsync(startPos, dest)
		end)
		agent.computingPath = false
		if ok and path.Status == Enum.PathStatus.Success and agent.state ~= "dead" then
			local wps = path:GetWaypoints()
			if #wps >= 2 then
				agent.waypoints = wps
				agent.wpIndex = 2
			end
		end
	end)
end

local function spawnRingAround(playersList: { { player: Player, root: BasePart, hum: Humanoid } }, minR: number, maxR: number, isHorde: boolean): boolean
	if #playersList == 0 or aliveCount() >= MAX_TOTAL then
		return false
	end
	local pickP = playersList[r:NextInteger(1, #playersList)]
	for _ = 1, 6 do
		local angle = r:NextNumber(0, math.pi * 2)
		local dist = r:NextNumber(minR, maxR)
		local candidate = pickP.root.Position + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		-- Never spawn right on top of any other player
		local tooClose = false
		for _, other in playersList do
			if (other.root.Position - candidate).Magnitude < minR * 0.75 then
				tooClose = true
				break
			end
		end
		if not tooClose then
			local g = groundForSpawn(candidate)
			if g then
				local m = Zombies.spawn(nil, g, { horde = isHorde, target = if isHorde then pickP.player else nil })
				if m then
					return true
				end
			end
		end
	end
	return false
end

local function stepAgent(agent: Agent, dt: number, now: number, playersList: { { player: Player, root: BasePart, hum: Humanoid } }, fastNight: boolean)
	if agent.state == "dead" or not agent.model.Parent or not agent.root.Parent then
		return
	end
	if frozenAI then
		agent.humanoid.WalkSpeed = 0
		return
	end

	-- Stagger pause after taking a hit
	if now < agent.staggerUntil then
		agent.humanoid.WalkSpeed = agent.spec.walk * 0.25
		return
	end

	local pos = agent.root.Position

	-- Complete melee attack windup (against player OR against player-built base block)
	if agent.windupEnds > 0 then
		if now >= agent.windupEnds then
			agent.windupEnds = 0
			local victim = agent.attackTarget
			local blk = agent.attackBlock
			agent.attackTarget = nil
			agent.attackBlock = nil
			if victim and victim.Parent then
				local vChar = victim.Character
				local vRoot = vChar and vChar:FindFirstChild("HumanoidRootPart") :: BasePart?
				local vHum = vChar and vChar:FindFirstChildOfClass("Humanoid")
				if vRoot and vHum and vHum.Health > 0 and (vRoot.Position - pos).Magnitude <= agent.spec.attackRange + 1.8 then
					if not (hooks and hooks.isGod(victim)) then
						vHum:TakeDamage(agent.spec.damage)
						if hooks then
							hooks.onPlayerHit(victim, agent.spec.damage, pos)
						end
					end
				end
			elseif blk and blk.Parent then
				local wallDmg = if agent.spec.id == "bloater" then 52 elseif agent.spec.id == "farmer" then 22 else 15
				Base.damage(blk, wallDmg)
			end
			agent.state = if agent.target then "chase" else "wander"
			agent.model:SetAttribute("State", agent.state)
		else
			agent.humanoid.WalkSpeed = agent.spec.walk * 0.35
			return
		end
	end

	-- Pick or validate target player
	local senseDist = if agent.horde or hordeActive then 1200 elseif fastNight then 85 else 56
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDist = math.huge
	for _, entry in playersList do
		local d = (entry.root.Position - pos).Magnitude
		if d < bestDist then
			bestDist = d
			bestPlayer = entry.player
			bestRoot = entry.root
		end
	end

	-- Despawn far-away ambient zombies only when active players exist in-world
	if not agent.horde and #playersList > 0 and bestDist > DESPAWN_DIST and (now - agent.spawnedAt) > 15 then
		agents[agent.model] = nil
		agent.model:Destroy()
		syncAttrs()
		return
	end

	if bestPlayer and bestRoot and bestDist <= senseDist then
		if agent.target ~= bestPlayer then
			local wasPassive = agent.target == nil
			agent.target = bestPlayer
			agent.investigateAt = nil
			agent.state = "chase"
			agent.model:SetAttribute("State", "chase")
			if wasPassive then
				agent.model:SetAttribute("AlertAt", workspace:GetServerTimeNow())
			end
		end
	elseif agent.target then
		-- Drop target only if dead or escaped way outside range (non-horde)
		local tChar = agent.target.Character
		local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart") :: BasePart?
		local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
		if not tRoot or not tHum or tHum.Health <= 0 or (not agent.horde and (tRoot.Position - pos).Magnitude > senseDist * 1.6) then
			agent.target = nil
			agent.state = "wander"
			agent.model:SetAttribute("State", "wander")
		else
			bestRoot = tRoot
			bestDist = (tRoot.Position - pos).Magnitude
		end
	end

	-- CHASE & ATTACK
	if agent.target and bestRoot then
		local runMode = agent.horde or fastNight or agent.spec.id == "neighbor" or bestDist < 28
		local slowMult = if (agent.model:GetAttribute("WireSlowUntil") or 0) > now then 0.35 else 1
		agent.humanoid.WalkSpeed = (if runMode then agent.spec.run else agent.spec.walk * 1.35) * slowMult

		if bestDist <= agent.spec.attackRange and now >= agent.nextAttack then
			agent.state = "attack"
			agent.attackTarget = agent.target
			agent.attackBlock = nil
			agent.windupEnds = now + agent.spec.windup
			agent.nextAttack = now + agent.spec.attackRate
			agent.model:SetAttribute("State", "attack")
			agent.model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
			-- Face player as we swing
			local lookAt = Vector3.new(bestRoot.Position.X, pos.Y, bestRoot.Position.Z)
			if (lookAt - pos).Magnitude > 0.1 then
				agent.root.CFrame = CFrame.lookAt(pos, lookAt)
			end
			agent.humanoid:MoveTo(bestRoot.Position)
			return
		end

		-- Check if a player-built wall/door/pillar blocks our path toward the player (siege breach!)
		if now >= agent.nextAttack then
			local toPlayer = bestRoot.Position - pos
			local flatDir = Vector3.new(toPlayer.X, 0, toPlayer.Z)
			local blockTarget: Model? = nil
			if flatDir.Magnitude > 0.5 then
				local bp = RaycastParams.new()
				bp.FilterType = Enum.RaycastFilterType.Include
				bp.FilterDescendantsInstances = { Base.folder() }
				local bHit = workspace:Raycast(pos + Vector3.new(0, 0.5, 0), flatDir.Unit * 5.2, bp)
				if bHit then
					local blk = Base.getBlock(bHit.Instance)
					if blk and not (blk.piece.door and blk.open) then
						blockTarget = blk.model
					end
				end
			end
			-- Also attack nearby supports/walls if player is perched high above us or we are stuck against a base
			if not blockTarget and (bestRoot.Position.Y > pos.Y + 4.5 or agent.stuckTime > 0.7) then
				local nearBlk = Base.nearestTo(pos, 6.0)
				if nearBlk then
					blockTarget = nearBlk
				end
			end
			if blockTarget then
				agent.state = "attack"
				agent.attackTarget = nil
				agent.attackBlock = blockTarget
				agent.windupEnds = now + agent.spec.windup
				agent.nextAttack = now + agent.spec.attackRate
				agent.model:SetAttribute("State", "attack")
				agent.model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
				local bp2 = blockTarget:GetPivot().Position
				local lookAt = Vector3.new(bp2.X, pos.Y, bp2.Z)
				if (lookAt - pos).Magnitude > 0.1 then
					agent.root.CFrame = CFrame.lookAt(pos, lookAt)
				end
				agent.humanoid:MoveTo(pos)
				return
			end
		end

		-- Soft lateral separation so swarms surround the player cleanly instead of merging into one spot
		local sep = Vector3.zero
		for _, other in agents do
			if other ~= agent and other.state ~= "dead" then
				local diff = pos - other.root.Position
				local flat = Vector3.new(diff.X, 0, diff.Z)
				local d2 = flat.Magnitude
				if d2 > 0.05 and d2 < 3.6 then
					sep += flat.Unit * (3.6 - d2)
				end
			end
		end
		local aimDest = bestRoot.Position + if sep.Magnitude > 0.1 then sep.Unit * math.min(sep.Magnitude, 3.2) else Vector3.zero

		-- Direct steering when LOS is clear; otherwise PathfindingService
		if hasClearPath(pos, bestRoot.Position, agent.model, agent.target.Character) then
			agent.waypoints = nil
			agent.humanoid:MoveTo(aimDest)
		else
			if now >= agent.nextPath or not agent.waypoints then
				requestPath(agent, bestRoot.Position)
			end
			local wps = agent.waypoints
			if wps and agent.wpIndex <= #wps then
				local wp = wps[agent.wpIndex]
				if (wp.Position - pos).Magnitude < 4.5 then
					agent.wpIndex += 1
					wp = wps[agent.wpIndex]
				end
				if wp then
					if wp.Action == Enum.PathWaypointAction.Jump then
						agent.humanoid.Jump = true
					end
					agent.humanoid:MoveTo(wp.Position)
				else
					agent.humanoid:MoveTo(aimDest)
				end
			else
				agent.humanoid:MoveTo(aimDest)
			end
		end

		-- Anti-stuck nudge (only when genuinely blocked away from target, never when already in melee range)
		if bestDist > agent.spec.attackRange + 2.5 and (pos - agent.lastPos).Magnitude < 0.35 then
			agent.stuckTime += dt
			if agent.stuckTime > 1.6 then
				agent.stuckTime = 0
				agent.humanoid.Jump = true
				agent.waypoints = nil
				requestPath(agent, bestRoot.Position)
			end
		else
			agent.stuckTime = 0
		end
		agent.lastPos = pos
		return
	end

	-- INVESTIGATE GUNSHOT
	if agent.investigateAt then
		agent.humanoid.WalkSpeed = agent.spec.run * 0.85
		if (agent.investigateAt - pos).Magnitude < 7 then
			agent.investigateAt = nil
			agent.state = "wander"
			agent.model:SetAttribute("State", "wander")
		else
			agent.humanoid:MoveTo(agent.investigateAt)
		end
		return
	end

	-- AMBIENT WANDER
	agent.humanoid.WalkSpeed = agent.spec.walk * 0.72
	if now >= agent.nextWander or (agent.wanderTo and (agent.wanderTo - pos).Magnitude < 4) then
		agent.nextWander = now + r:NextNumber(4, 9)
		if r:NextNumber() < 0.7 then
			local ang = r:NextNumber(0, math.pi * 2)
			local d = r:NextNumber(12, 28)
			agent.wanderTo = pos + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
			agent.model:SetAttribute("State", "wander")
			agent.humanoid:MoveTo(agent.wanderTo)
		else
			agent.wanderTo = nil
			agent.model:SetAttribute("State", "idle")
			agent.humanoid:MoveTo(pos)
		end
	end
end

function Zombies.start(config: Hooks)
	hooks = config
	syncAttrs()

	-- Share one clean template per archetype with clients (used by the main menu diorama).
	task.spawn(function()
		local shared = ReplicatedStorage:FindFirstChild("ZombieModels")
		if not shared then
			shared = Instance.new("Folder")
			shared.Name = "ZombieModels"
			shared.Parent = ReplicatedStorage
		end
		for _, id in ZData.ORDER do
			if not shared:FindFirstChild(id) then
				local copy = getTemplate(id):Clone()
				copy.Name = id
				prepareRig(copy, ZData.ALL[id])
				copy.Parent = shared
			end
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.14 then
			return
		end
		local stepDt = acc
		acc = 0
		local now = os.clock()
		pathBudget = PATH_BUDGET_PER_TICK

		local playersList = activePlayers()
		local fastNight = hordeActive or (hooks ~= nil and hooks.isNight())

		local ambientAlive, hordeAlive = 0, 0
		local liveList: { { model: Model, pos: Vector3 } } = {}
		for _, agent in table.clone(agents) do
			stepAgent(agent, stepDt, now, playersList, fastNight)
			if agent.state ~= "dead" and agent.model.Parent and agent.root.Parent then
				table.insert(liveList, { model = agent.model, pos = agent.root.Position })
				if agent.horde then
					hordeAlive += 1
				else
					ambientAlive += 1
				end
			end
		end

		if #liveList > 0 then
			Base.stepTraps(liveList, Zombies.hurtWorld)
		end

		-- Horde wave director
		if hordeActive and #playersList > 0 then
			if hordeToSpawn > 0 and hordeAlive < MAX_HORDE_ALIVE and now >= nextHordeSpawn then
				nextHordeSpawn = now + r:NextNumber(0.55, 1.15)
				if spawnRingAround(playersList, 62, 108, true) then
					hordeToSpawn -= 1
					syncAttrs()
				end
			elseif hordeToSpawn == 0 and hordeAlive == 0 then
				if hordeWave < hordeWaves then
					hordeWave += 1
					hordeToSpawn = 6 + hordeWave * 4
					nextHordeSpawn = now + 4.0
					if hooks then
						hooks.onSayAll(`WAVE {hordeWave}/{hordeWaves} — THEY ARE COMING`, "red")
					end
					syncAttrs()
				else
					hordeActive = false
					hordeWave = 0
					if hooks then
						hooks.onSayAll("HORDE SURVIVED — DAWN BREAKS", "green")
					end
					syncAttrs()
				end
			end
		-- Ambient Harlow town population
		elseif autoSpawn and not frozenAI and #playersList > 0 and ambientAlive < MAX_AMBIENT and now >= nextAmbientSpawn then
			nextAmbientSpawn = now + r:NextNumber(2.2, 4.0)
			spawnRingAround(playersList, 58, 145, false)
		end
	end)
end

return Zombies
