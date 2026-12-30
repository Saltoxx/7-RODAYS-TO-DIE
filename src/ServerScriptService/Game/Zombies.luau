--!strict
-- Server-authoritative zombie manager: loads custom Blender GLBs from ServerStorage.Zombies
-- (with gritty R15 fallback rigs until imported), drives AI, gunshot aggro, melee attacks, ragdolls,
-- ambient Harlow spawns, and Horde Night waves.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

pcall(function()
	PhysicsService:RegisterCollisionGroup("Zombies")
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Zombies", false)
	-- one that came down on a player's head, until it has slipped past them
	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:RegisterCollisionGroup("Slipping")
	PhysicsService:CollisionGroupSetCollidable("Slipping", "Zombies", false)
	PhysicsService:CollisionGroupSetCollidable("Slipping", "Slipping", false)
	PhysicsService:CollisionGroupSetCollidable("Slipping", "Players", false)
end)

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Items = require(GameFolder:WaitForChild("Items"))
local ZData = require(GameFolder:WaitForChild("Zombies"))
local ZombieLook = require(ReplicatedStorage.Game.ZombieLook)
local Rules = require(GameFolder:WaitForChild("Rules"))
local World = require(script.Parent.World)
local Base = require(script.Parent.Base)
local Electricity = require(script.Parent.Electricity)
local Dig = require(script.Parent.Dig)
local Digging = require(GameFolder:WaitForChild("Digging"))
local Placement = require(GameFolder:WaitForChild("Placement"))

local Zombies = {}

local r = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Zombies"
folder.Parent = workspace

-- Ambient pacing: keeps exploration tense without flooding the player.
local MAX_AMBIENT_CAP = 12 -- hard ceiling across all players
local AMBIENT_WILD_DAY, AMBIENT_WILD_NIGHT = 2, 3
local AMBIENT_SPAWN_DAY = { 16, 26 } -- seconds between ambient spawns in daytime
local AMBIENT_SPAWN_NIGHT = { 10, 17 } -- seconds between ambient spawns at night
local KILL_BREATHER_SEC = 10 -- pause before replacing a freshly killed ambient zombie
local AMBIENT_MIN_R, AMBIENT_MAX_R = 110, 210
-- shortcut: 32 of a horde alive at once however many survivors, the rest wait their turn; raise it once measured on a full server
local MAX_HORDE_ALIVE = 32
local MAX_TOTAL = 44
local DESPAWN_DIST = 320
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
	{ "wrap", 1, 1 },
	{ "tape", 1, 2 },
	{ "shells", 4, 8 },
	{ "rounds", 6, 14 },
	{ "bandage", 1, 2 },
	{ "can", 1, 2 },
}

export type Hooks = {
	isPlaying: (player: Player) -> boolean,
	isSpared: (player: Player) -> boolean,
	isGod: (player: Player) -> boolean,
	isNight: () -> boolean,
	getGameStage: (() -> number)?,
	getPlayerDR: ((player: Player) -> number)?,
	onPlayerHit: (player: Player, damage: number, fromPos: Vector3) -> (),
	onSayAll: (words: string, color: string?) -> (),
	onExplosion: ((pos: Vector3, kind: string) -> ())?,
	onDug: ((pos: Vector3) -> ())?,
	onHordeKill: ((attacker: Player?, xpValue: number) -> ())?,
	onHordeWave: ((wave: number) -> ())?,
}

type Agent = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	spec: ZData.Spec,
	variant: string, -- "normal" | "feral" | "radiated"
	maxHealth: number,
	damage: number,
	displayName: string,
	horde: boolean,
	state: string, -- "wander" | "chase" | "investigate" | "attack" | "dead"
	target: Player?,
	investigateAt: Vector3?,
	wanderTo: Vector3?,
	nextWander: number,
	nextAttack: number,
	nextSpecial: number,
	c4ArmedAt: number,
	copSwellAt: number,
	radBlockedUntil: number,
	burnUntil: number?,
	burnAttacker: Player?,
	sleeper: boolean?,
	windupEnds: number,
	attackTarget: Player?,
	attackBlock: Model?,
	attackCell: Vector3?, -- ground it is clawing at
	slip: Vector3?, -- which way it slides off the player it stands on
	staggerUntil: number,
	nextPath: number,
	computingPath: boolean,
	noWay: boolean?, -- no path reaches who they are after
	gotTo: Vector3?, -- the last place it made headway from, and when
	gotAt: number?,
	waypoints: { PathWaypoint }?,
	wpIndex: number,
	lastPos: Vector3,
	stuckTime: number,
	lastAttacker: Player?,
	spawnedAt: number,
}

local hooks: Hooks? = nil
local foeNear: ((at: Vector3, radius: number) -> (Model?, BasePart?))? = nil -- the living besides players: bandits
local hurtFoe: ((model: Model, damage: number) -> ())? = nil
local agents: { [Model]: Agent } = {}
local templates: { [string]: Model } = {}
local GRIME = Color3.fromRGB(200, 190, 172) -- over the clean colours of the models, so that they belong in this world
local warnedMissing = false

-- Runtime state (replicated via ReplicatedStorage attributes)
local autoSpawn = true
local frozenAI = false
local hordeActive = false
local hordeWave = 0
local hordeWaves = 5
local hordeToSpawn = 0
local perSurvivor = 8 -- horde size rule
local tough = Rules.TOUGH[2]
local nextAmbientSpawn = os.clock() + 10
local nextHordeSpawn = 0
local pathBudget = 0
-- Chunk Heatmap (128x128 world cells): noisy activity summons Howlers!
local chunkHeat: { [string]: { heat: number, pos: Vector3, cooldown: number } } = {}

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

local function buildPlainBody(spec: ZData.Spec): Model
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
		-- Burster is shirtless with grey-green mottled skin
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

-- ServerStorage's BlockyZombies attribute is false: the blocky models in ServerStorage.Zombies are used. Set it to true for the ones built from parts.
local function isBlocky(): boolean
	return ServerStorage:GetAttribute("BlockyZombies") ~= false
end

local function buildFallbackTemplate(spec: ZData.Spec): Model
	local blocky = isBlocky()
	local model = if blocky then ZombieLook.build(spec) else buildPlainBody(spec)
	-- Special Infected visual signatures on fallback R15 rigs
	local torso = model:FindFirstChild("UpperTorso") :: BasePart?
	if torso then
		if spec.id == "cop" then
			local belly = Instance.new("Part")
			belly.Name = "AcidBelly"
			belly.Shape = if blocky then Enum.PartType.Block else Enum.PartType.Ball
			belly.Size = Vector3.new(1.75, 1.55, 1.55)
			belly.Material = Enum.Material.Neon
			belly.Color = Color3.fromRGB(118, 224, 52)
			belly.CanCollide, belly.CanQuery, belly.Massless = false, false, true
			belly.CFrame = torso.CFrame * CFrame.new(0, -0.38, -0.52)
			belly.Parent = model
			local wc = Instance.new("WeldConstraint")
			wc.Part0, wc.Part1 = torso, belly
			wc.Parent = belly
		elseif spec.id == "demolisher" then
			local c4 = Instance.new("Part")
			c4.Name = "C4Trigger"
			c4.Size = Vector3.new(0.85, 0.55, 0.35)
			c4.Material = Enum.Material.Neon
			c4.Color = Color3.fromRGB(64, 242, 86)
			c4.CanCollide, c4.CanQuery, c4.Massless = false, true, true
			c4.CFrame = torso.CFrame * CFrame.new(0, 0.15, if blocky then -1.12 else -0.78)
			c4.Parent = model
			local pl = Instance.new("PointLight")
			pl.Name = "C4Light"
			pl.Color = Color3.fromRGB(64, 242, 86)
			pl.Brightness = 0.7
			pl.Range = 6
			pl.Parent = c4
			local wc = Instance.new("WeldConstraint")
			wc.Part0, wc.Part1 = torso, c4
			wc.Parent = c4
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
	hum.JumpPower = 34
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
			d.CanQuery = if model:GetAttribute("Rigged") then d.Name:find("Box$") ~= nil else d ~= root and d.Name ~= "Wear" -- a hit on clothing is a hit on the limb under it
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
	local imported = if isBlocky() then nil else findImportedModel(spec.model)
	local tpl: Model
	if imported then
		tpl = imported:Clone()
		for _, child in tpl:GetChildren() do
			if child:IsA("Script") or child:IsA("LocalScript") then
				child:Destroy()
			end
		end
		for _, d in tpl:GetDescendants() do
			if d:IsA("SurfaceAppearance") then
				d.Color = GRIME
			end
		end
	else
		if not warnedMissing and not isBlocky() then
			warnedMissing = true
			warn("ServerStorage.Zombies models not imported yet; using weathered R15 fallback rigs until realistic models are placed in ServerStorage.Zombies")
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
	if root and hum and model:GetAttribute("Rigged") then -- it has a clip for this (ZombieClips): stays where it is, on the ground
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { folder }
		params.RespectCanCollide = true
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -60, 0), params)
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local at = if hit then hit.Position + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0) else root.Position
		root.Anchored = true
		root.CFrame = if look.Magnitude > 0.05 then CFrame.lookAlong(at, look) else CFrame.new(at)
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") then
				d.CanQuery, d.CanCollide = false, false
			end
		end
		return
	end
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

-- A fallen zombie crumbles: a little dust, and the body fades out.
local FADE = TweenInfo.new(1.2)
local function crumble(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			TweenService:Create(d, FADE, { Transparency = 1 }):Play()
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") then
			d.Enabled = false
		end
	end
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("TorsoBox")
	if torso then
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
		dust.Color = ColorSequence.new(Color3.fromRGB(138, 130, 112))
		dust.Size = NumberSequence.new(0.8, 2.2)
		dust.Transparency = NumberSequence.new(0.65, 1)
		dust.Lifetime = NumberRange.new(0.6, 1)
		dust.Speed = NumberRange.new(0.5, 2)
		dust.SpreadAngle = Vector2.new(180, 180)
		dust.Rate = 14
		dust.Parent = torso
	end
end

Zombies.ragdoll, Zombies.crumble = ragdoll, crumble -- bandits go down the same way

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
	if not agent.horde then
		nextAmbientSpawn = math.max(nextAmbientSpawn, os.clock() + KILL_BREATHER_SEC)
	end
	dropZombieLoot(agent)
	ragdoll(agent.model, dir)
	syncAttrs()
	local model = agent.model
	local lie = math.max(2, (model:GetAttribute("DeathSeconds") or 0) + 0.4) -- the big ones take longer to go down
	task.delay(lie, crumble, model)
	task.delay(lie + 1.4, function()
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

local function attachVariantFX(model: Model, variant: string)
	local head = (model:FindFirstChild("Head") or model:FindFirstChild("Head_Geo")) :: BasePart?
	local torso = (model:FindFirstChild("UpperTorso") or model:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if variant == "feral" or variant == "radiated" then
		local eyeColor = if variant == "radiated" then Color3.fromRGB(92, 255, 78) else Color3.fromRGB(255, 196, 38)
		if head then
			for _, side in { -0.24, 0.24 } do
				local eye = Instance.new("Part")
				eye.Name = "GlowEye"
				eye.Shape = Enum.PartType.Ball
				eye.Size = Vector3.new(0.18, 0.18, 0.18)
				eye.Material = Enum.Material.Neon
				eye.Color = eyeColor
				eye.CanCollide, eye.CanQuery, eye.Massless = false, false, true
				eye.CFrame = head.CFrame * CFrame.new(side, 0.12, -0.52)
				if head:FindFirstChild("Wear") then -- square, over the clouded ones, which sit further out on a blocky face
					local by = model:GetScale()
					eye.Shape, eye.Size = Enum.PartType.Block, Vector3.new(0.22, 0.2, 0.06) * by
					eye.CFrame = head.CFrame * CFrame.new(Vector3.new(0.27 * math.sign(side), 0.05, -0.64) * by)
				end
				eye.Parent = model
				local wc = Instance.new("WeldConstraint")
				wc.Part0, wc.Part1 = head, eye
				wc.Parent = eye
			end
		end
		if model:GetAttribute("Rigged") then -- its own eyes light up
			for _, d in model:GetChildren() do
				if d:IsA("MeshPart") and (d.Name:find("^Eyes?$") or d.Name:find("EyeMesh$") or d.Name == "EyeWhites") then
					local skin = d:FindFirstChildOfClass("SurfaceAppearance")
					if skin then
						skin:Destroy()
					end
					d.TextureID, d.Material, d.Color = "", Enum.Material.Neon, eyeColor
				end
			end
		end
		if variant == "radiated" and torso then
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(84, 255, 72)
			pl.Brightness = 0.8 -- a glow on itself, not green paint on the street
			pl.Range = 9
			pl.Parent = torso
			local aura = Instance.new("ParticleEmitter")
			aura.Texture = "rbxasset://textures/particles/smoke_main.dds"
			aura.Color = ColorSequence.new(Color3.fromRGB(88, 255, 68), Color3.fromRGB(32, 132, 24))
			aura.LightEmission = 0.85
			aura.Size = NumberSequence.new(0.7, 0.1)
			aura.Transparency = NumberSequence.new(0.55, 1)
			aura.Lifetime = NumberRange.new(0.6, 1.1)
			aura.Rate = 12
			aura.Speed = NumberRange.new(1, 3)
			aura.Parent = torso
		end
	end
end

local function rollVariant(at: Vector3, isHorde: boolean): string
	local region = Gen.region(at.X, at.Z)
	local stage = if hooks and hooks.getGameStage then hooks.getGameStage() else 5
	local radChance, feralChance = 0, 0
	if region == "waste" then
		radChance, feralChance = 0.34, 0.44
	elseif region == "snow" then
		radChance, feralChance = 0.18, 0.38
	elseif region == "desert" then
		radChance, feralChance = 0.08, 0.26
	elseif region == "burnt" then
		radChance, feralChance = 0.02, 0.18
	else
		radChance, feralChance = if stage >= 40 then 0.04 else 0, if stage >= 18 then 0.10 else 0
	end
	if isHorde then
		radChance += math.min(0.25, stage * 0.005)
		feralChance += 0.22
	end
	local roll = r:NextNumber()
	if roll < radChance then
		return "radiated"
	elseif roll < radChance + feralChance then
		return "feral"
	end
	return "normal"
end

-- How many hordes this world has been through, by the calendar.
local function hordesBefore(): number
	return math.floor((ReplicatedStorage:GetAttribute("Day") or 1) / (ReplicatedStorage:GetAttribute("HordeEvery") or 7)) - 1
end

function Zombies.spawn(kind: string?, at: Vector3, opts: { horde: boolean?, target: Player?, variant: string?, skulls: number?, sleeper: boolean? }?): Model?
	if aliveCount() >= MAX_TOTAL then
		return nil
	end
	local isHorde = opts ~= nil and opts.horde == true
	local isSleeper = opts ~= nil and opts.sleeper == true and not isHorde
	local id = if kind and ZData.ALL[kind] then kind else ZData.pick(r, isHorde, opts and opts.skulls)
	if isHorde and not kind and hordesBefore() < 1 and (id == "demolisher" or id == "cop" and r:NextNumber() < 0.5) then
		id = "farmer" -- the first horde has no Breachers and half the Patrolmen, whose spit reaches over any wall
	end
	local spec = ZData.ALL[id]
	local variant = if opts and opts.variant then opts.variant elseif isHorde and hordesBefore() < 1 then "normal" else rollVariant(at, isHorde) -- no Rabid or Toxic in the first horde
	local hpMult = if variant == "radiated" then 2.75 elseif variant == "feral" then 1.75 else 1.0
	local dmgMult = if variant == "radiated" then 1.4 elseif variant == "feral" then 1.25 else 1.0
	local maxHp = math.round(spec.health * hpMult * tough[1])
	local dmg = math.round(spec.damage * dmgMult * tough[2])
	local displayName = if variant == "radiated" then `Toxic {spec.name}` elseif variant == "feral" then `Rabid {spec.name}` else spec.name

	local tpl = getTemplate(id)
	local model = tpl:Clone()
	model.Name = displayName
	prepareRig(model, spec)
	if isBlocky() then
		ZombieLook.vary(model, r)
	end

	local root = model.PrimaryPart :: BasePart
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.MaxHealth = maxHp
	hum.Health = maxHp
	local ground = groundForSpawn(at) or at
	local spawnY = ground.Y + hum.HipHeight + root.Size.Y * 0.5 + 0.25
	local yaw = r:NextNumber(0, math.pi * 2)
	model:PivotTo(CFrame.new(ground.X, spawnY, ground.Z) * CFrame.Angles(0, yaw, 0))
	attachVariantFX(model, variant)

	model:SetAttribute("Zombie", id)
	model:SetAttribute("Variant", variant)
	model:SetAttribute("ZombieName", displayName)
	model:SetAttribute("MaxHealth", maxHp)
	model:SetAttribute("State", if isHorde then "chase" elseif isSleeper then "sleep" else "wander")
	model:SetAttribute("Horde", isHorde)
	model:SetAttribute("Sleeper", isSleeper)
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
		variant = variant,
		maxHealth = maxHp,
		damage = dmg,
		displayName = displayName,
		horde = isHorde,
		state = if opts and (opts.horde or opts.target) then "chase" elseif isSleeper then "sleep" else "wander",
		target = opts and opts.target or nil,
		sleeper = isSleeper,
		investigateAt = nil,
		wanderTo = nil,
		nextWander = now + r:NextNumber(1, 4),
		nextAttack = now + 0.6,
		nextSpecial = now + r:NextNumber(2.0, 4.0),
		c4ArmedAt = 0,
		copSwellAt = 0,
		radBlockedUntil = 0,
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

function Zombies.spawnNear(player: Player, kind: string?, count: number, dist: number?, variant: string?): number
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
		if Placement.inGround(pt) then -- the player is in a tunnel: come from the surface above
			pt = World.open(pt.X, pt.Z) or pt
		end
		local pickKind = if kind == "mixed" then ZData.pick(r, false, 4) else kind
		if Zombies.spawn(pickKind, pt, { target = if frozenAI then nil else player, variant = variant }) then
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

function Zombies.setFoes(near: (at: Vector3, radius: number) -> (Model?, BasePart?), hurt: (model: Model, damage: number) -> ())
	foeNear, hurtFoe = near, hurt
end

function Zombies.nearest(at: Vector3, radius: number): (Model?, BasePart?)
	local best, found = radius, nil :: Agent?
	for _, agent in agents do
		local gap = if agent.state ~= "dead" and agent.root.Parent then (agent.root.Position - at).Magnitude else math.huge
		if gap < best then
			best, found = gap, agent
		end
	end
	if found then
		return found.model, found.root
	end
	return nil, nil
end

function Zombies.near(at: Vector3, radius: number): boolean
	for _, agent in agents do
		if agent.state ~= "dead" and agent.root.Parent and (agent.root.Position - at).Magnitude < radius then
			return true
		end
	end
	return false
end

function Zombies.isUnaware(model: Model, attacker: Player?): boolean
	local agent = agents[model]
	if not agent or agent.state == "dead" then
		return false
	end
	return agent.target ~= attacker and agent.state ~= "chase" and agent.state ~= "attack"
end

function Zombies.hurt(model: Model, attacker: Player?, amount: number, headshot: boolean, hitPart: BasePart, at: Vector3, dir: Vector3?, radRemove: boolean?, fx: { power: boolean?, burn: boolean?, stun: boolean? }?): (boolean, number, number, string)
	local agent = agents[model]
	if not agent or agent.state == "dead" then
		return false, 0, 0, ""
	end
	local dmg = math.max(1, math.round(amount))
	if radRemove and agent.variant == "radiated" then
		agent.radBlockedUntil = os.clock() + 12
	end
	if fx and fx.burn then
		agent.burnUntil = math.max(agent.burnUntil or 0, os.clock() + 5.0)
		agent.burnAttacker = attacker
		if not agent.root:FindFirstChild("BurnFX") then
			local fire = Instance.new("ParticleEmitter")
			fire.Name = "BurnFX"
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 210, 96), Color3.fromRGB(210, 42, 12))
			fire.LightEmission = 1
			fire.Size = NumberSequence.new(1.1, 0.25)
			fire.Lifetime = NumberRange.new(0.25, 0.5)
			fire.Rate = 28
			fire.Speed = NumberRange.new(2, 5)
			fire.Parent = agent.root
		end
	end
	-- Breacher C4 chest weakpoint trigger!
	if agent.spec.id == "demolisher" and agent.c4ArmedAt == 0 and (hitPart.Name == "C4Trigger" or hitPart.Name == "UpperTorso" or hitPart.Name == "TorsoBox") then
		agent.c4ArmedAt = os.clock()
		local c4 = agent.model:FindFirstChild("C4Trigger") :: BasePart?
		if c4 then
			c4.Color = Color3.fromRGB(255, 38, 28)
			local pl = c4:FindFirstChildOfClass("PointLight")
			if pl then
				pl.Color = Color3.fromRGB(255, 38, 28)
				pl.Brightness = 5
			end
		end
		if hooks then
			hooks.onSayAll("BREACHER C4 ARMED — TAKE COVER!", "red")
		end
	end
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

	-- Stagger & knockback impulse (stronger on headshots, melee power attacks, and Weighted Head mod)
	local now = os.clock()
	local stagger = agent.spec.stagger * (if headshot then 1.45 else 1)
	if fx and fx.power then
		stagger = math.max(stagger, 1.35)
	end
	if fx and fx.stun then
		stagger = math.max(stagger, 2.2)
	end
	if stagger > 0.05 then
		agent.staggerUntil = math.max(agent.staggerUntil, now + stagger)
	end
	if dir and dir.Magnitude > 0.05 then
		local flat = (dir * Vector3.new(1, 0, 1))
		if flat.Magnitude > 0.05 then
			local heavyResist = if agent.spec.id == "bloater" or agent.spec.id == "demolisher" then 0.3 else 1
			local force = (if headshot then 85 else 50) * (if fx and fx.power then 2.2 else 1) * heavyResist
			agent.root:ApplyImpulse(flat.Unit * force * (agent.root.AssemblyMass / 12))
		end
	end

	local hp = math.max(0, agent.humanoid.Health)
	local killed = hp <= 0
	if killed then
		if (agent.horde or hordeActive) and hooks and hooks.onHordeKill then
			hooks.onHordeKill(attacker, math.max(40, math.round(agent.maxHealth * 0.45)))
		end
		killAgent(agent, attacker, dir)
	end
	return killed, hp, agent.maxHealth, agent.displayName
end

function Zombies.heatAt(pos: Vector3): number
	local cx, cz = math.floor(pos.X / 128), math.floor(pos.Z / 128)
	local cell = chunkHeat[`{cx},{cz}`]
	return if cell then math.clamp(math.round(cell.heat), 0, 100) else 0
end

-- Chunk Heatmap: noisy base/combat activity summons a Howler when chunk heat hits 100!
function Zombies.addHeat(pos: Vector3, amount: number, source: Player?)
	if frozenAI or not autoSpawn or amount <= 0 then
		return
	end
	local cx, cz = math.floor(pos.X / 128), math.floor(pos.Z / 128)
	local key = `{cx},{cz}`
	local now = os.clock()
	local cell = chunkHeat[key]
	if not cell then
		cell = { heat = 0, pos = pos, cooldown = 0 }
		chunkHeat[key] = cell
	end
	cell.pos = pos
	if now < cell.cooldown then
		return
	end
	cell.heat = math.min(120, cell.heat + amount)
	if cell.heat >= 100 then
		cell.heat = 20
		cell.cooldown = now + 90
		local ang = r:NextNumber(0, math.pi * 2)
		local pt = pos + Vector3.new(math.cos(ang) * 85, 0, math.sin(ang) * 85)
		local g = groundForSpawn(pt)
		if g then
			local m = Zombies.spawn("screamer", g, { target = source })
			if m and hooks then
				hooks.onSayAll("A HOWLER heard your activity nearby!", "red")
			end
		end
	end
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

function Zombies.blastArea(pos: Vector3, radius: number, amount: number, attacker: Player?, knockback: number?): number
	local kills = 0
	for model, agent in table.clone(agents) do
		if agent.state ~= "dead" then
			local diff = agent.root.Position - pos
			local dist = diff.Magnitude
			if dist <= radius then
				local falloff = math.clamp(1 - (dist / radius) * 0.55, 0.35, 1)
				local dmg = math.max(5, math.round(amount * falloff))
				local dir = if dist > 0.1 then diff.Unit else Vector3.new(0, 1, 0)
				local killed = Zombies.hurt(model, attacker, dmg, false, agent.root, agent.root.Position, dir)
				if knockback and knockback > 0 and agent.state ~= "dead" then
					agent.root:ApplyImpulse((dir * knockback + Vector3.new(0, knockback * 0.35, 0)) * (agent.root.AssemblyMass / 12))
				end
				if killed then
					kills += 1
				end
			end
		end
	end
	return kills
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

function Zombies.setRules(rules: Rules.Set)
	perSurvivor, tough = rules.size, Rules.TOUGH[rules.difficulty]
end

-- The first horde has three waves, about what a first week's ammunition can stop, the second four and the rest five.
-- From the fourth on each is a little bigger than the last, up to half as many again.
local function waveSize(wave: number): number
	local here = 0
	for _, p in Players:GetPlayers() do
		if hooks and hooks.isPlaying(p) then
			here += 1
		end
	end
	local grown = 1 + math.clamp(hordesBefore() - 2, 0, 4) * 0.125
	return math.round((if wave == 1 then 8 else 6 + wave * 4) * grown * perSurvivor / 8) * math.max(1, here)
end

function Zombies.setHorde(on: boolean)
	if hordeActive == on then
		return
	end
	hordeActive = on
	if on then
		hordeWave, hordeWaves = 1, 3 + math.clamp(hordesBefore(), 0, 2)
		hordeToSpawn = waveSize(1)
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
	local cars = workspace:FindFirstChild("Vehicles")
	if cars and dist < 12 then
		table.insert(ignore, cars) -- they reach in and drag at whoever sits there
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(from + Vector3.new(0, 1.5, 0), diff, params)
	return hit == nil
end

-- One right above or below a player passes through them instead of standing on their head or lifting them up.
-- From above it comes down beside them, on the side with the most room.
local function slipOff(agent: Agent, target: BasePart, gap: Vector3)
	local flat, tall = (gap * Vector3.new(1, 0, 1)).Magnitude, math.abs(gap.Y)
	if flat > 3 then
		agent.slip = nil
		agent.root.CollisionGroup = "Zombies"
	elseif flat < 2.6 and tall > 2.5 and tall < 8 and hasClearPath(agent.root.Position, target.Position, agent.model, target.Parent :: Model) then -- not on the roof above them
		agent.root.CollisionGroup = "Slipping"
		if gap.Y > 0 or agent.slip then
			return
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { folder, target.Parent :: Instance }
		local best = -1
		for turn = 0, 7 do
			local way = Vector3.new(math.cos(turn * math.pi / 4), 0, math.sin(turn * math.pi / 4))
			local hit = workspace:Raycast(target.Position, way * 8, params)
			local room = (if hit then hit.Distance else 8) + r:NextNumber() -- not all to the same side
			if room > best then
				best, agent.slip = room, way
			end
		end
	end
end

-- Over one block, never two: against a taller wall their feet catch the lip between blocks and they would hop all the way up.
local function hop(agent: Agent)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder }
	local ahead = agent.root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if ahead.Magnitude > 0.1 and not workspace:Spherecast(agent.root.Position + Vector3.new(0, 2.5, 0), 0.8, ahead.Unit * 5, params) then
		agent.humanoid.Jump = true
	end
end

local UP = Vector3.yAxis
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType, terrainOnly.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
-- Whether there is ground over their head.
local function buried(root: BasePart): boolean
	return workspace:Raycast(root.Position + UP * 80, UP * -78, terrainOnly) ~= nil
end

-- The next step of a tunnel towards someone under the ground: the cell to claw out, or where to walk if it is open.
local function burrow(from: Vector3, to: Vector3): (Vector3?, Vector3)
	local feet, goal = Digging.cellAt(from - UP * 1.5), Digging.cellAt(to - UP * 1.5)
	local way = goal - feet
	local far = math.max(math.abs(way.X), math.abs(way.Z))
	local ahead = if math.abs(way.X) >= math.abs(way.Z) then Vector3.new(math.sign(way.X), 0, 0) else Vector3.new(0, 0, math.sign(way.Z))
	local step, cells
	if far == 0 or -way.Y > far then
		step = feet - UP
		cells = { step }
	else
		step = feet + ahead + UP * math.sign(way.Y)
		cells = { step + UP, step }
		table.insert(cells, 1, if way.Y > 0 then feet + UP * 2 elseif way.Y < 0 then step + UP * 2 else step + UP)
	end
	for _, cell in cells do
		if Digging.fill(cell) > 0 then
			return cell, Digging.middle(step)
		end
	end
	return nil, Digging.middle(step)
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
		-- no way up to them last time: head for open ground beside them and break in from there
		local goal = dest
		if agent.noWay and not (agent.target and agent.target.Character and agent.target.Character.PrimaryPart and buried(agent.target.Character.PrimaryPart)) then
			local a = r:NextNumber(0, math.pi * 2)
			goal = World.open(dest.X + math.cos(a) * 9, dest.Z + math.sin(a) * 9) or dest
		end
		local ok = pcall(function()
			path:ComputeAsync(startPos, goal)
		end)
		agent.computingPath = false
		if goal == dest then
			agent.noWay = not ok or path.Status ~= Enum.PathStatus.Success
		end
		if ok and path.Status == Enum.PathStatus.Success and agent.state ~= "dead" then
			local wps = path:GetWaypoints()
			if #wps >= 2 then
				agent.waypoints = wps
				agent.wpIndex = 2
			end
		end
	end)
end

local function ambientCapFor(playersList: { { player: Player, root: BasePart, hum: Humanoid } }, isNight: boolean): (number, number)
	local bestSkulls = 0
	local anyInTown = false
	for _, entry in playersList do
		local _, skulls, _, cityId = Town.infoAt(entry.root.Position.X, entry.root.Position.Z)
		if cityId then
			anyInTown = true
			if skulls > bestSkulls then
				bestSkulls = skulls
			end
		end
	end
	local base: number
	if not anyInTown then
		base = if isNight then AMBIENT_WILD_NIGHT else AMBIENT_WILD_DAY
	elseif bestSkulls <= 2 then
		base = if isNight then 5 else 3
	elseif bestSkulls == 3 then
		base = if isNight then 6 else 4
	else
		base = if isNight then 8 else 6
	end
	local extra = math.max(0, #playersList - 1) * 2
	return math.min(MAX_AMBIENT_CAP, base + extra), bestSkulls
end

local function spawnRingAround(playersList: { { player: Player, root: BasePart, hum: Humanoid } }, minR: number, maxR: number, isHorde: boolean): boolean
	if #playersList == 0 or aliveCount() >= MAX_TOTAL then
		return false
	end
	local pickP = playersList[r:NextInteger(1, #playersList)]
	local lookFlat = pickP.root.CFrame.LookVector * Vector3.new(1, 0, 1)
	lookFlat = if lookFlat.Magnitude > 0.05 then lookFlat.Unit else Vector3.new(0, 0, -1)
	for attempt = 1, 8 do
		local angle = r:NextNumber(0, math.pi * 2)
		local dist = r:NextNumber(minR, maxR)
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		-- On ambient spawns, prefer flanks/behind so zombies don't materialize right down the player's sightline
		if not isHorde and attempt <= 5 and dir:Dot(lookFlat) > 0.65 then
			continue
		end
		local candidate = pickP.root.Position + dir * dist
		-- Never spawn right on top of any other player
		local tooClose = false
		for _, other in playersList do
			if (other.root.Position - candidate).Magnitude < minR * 0.85 then
				tooClose = true
				break
			end
		end
		if not tooClose and (isHorde or not Base.isProtectedZone(candidate)) then
			local g = groundForSpawn(candidate)
			if g then
				local _, sk = Town.infoAt(g.X, g.Z)
				local m = Zombies.spawn(nil, g, { horde = isHorde, target = if isHorde then pickP.player else nil, skulls = sk })
				if m then
					return true
				end
			end
		end
	end
	return false
end

local function detonateZombie(agent: Agent, radius: number, playerDmg: number, blockDmg: number, kind: string)
	local pos = agent.root.Position
	if hooks and hooks.onExplosion then
		hooks.onExplosion(pos, kind)
	end
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local d = (hrp.Position - pos).Magnitude
			if d <= radius and not (hooks and hooks.isGod(p)) then
				local dr = if hooks and hooks.getPlayerDR then hooks.getPlayerDR(p) else 0
				local dmg = math.max(1, math.round(playerDmg * math.clamp(1 - d / radius * 0.6, 0.35, 1) * (1 - dr)))
				hum:TakeDamage(dmg)
				if hooks then
					hooks.onPlayerHit(p, dmg, pos)
				end
			end
		end
	end
	-- Blast nearby base blocks!
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Base.folder() }
	local hitModels: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(pos, radius * 0.85, params) do
		local blk = Base.getBlock(part)
		if blk and not hitModels[blk.model] then
			hitModels[blk.model] = true
			Base.damage(blk.model, blockDmg)
		end
	end
	killAgent(agent, agent.lastAttacker, Vector3.yAxis)
end

local function fireCopSpit(agent: Agent, targetPos: Vector3)
	local startPos = agent.root.Position + Vector3.new(0, 1.8, 0)
	local diff = targetPos - startPos
	local dist = diff.Magnitude
	if dist < 2 then
		return
	end
	local glob = Instance.new("Part")
	glob.Name = "AcidSpit"
	glob.Shape = Enum.PartType.Ball
	glob.Size = Vector3.new(0.85, 0.85, 0.85)
	glob.Material = Enum.Material.Neon
	glob.Color = Color3.fromRGB(118, 255, 56)
	glob.CanCollide = false
	glob.CFrame = CFrame.new(startPos)
	glob.Parent = workspace
	local flight = math.clamp(dist / 64, 0.25, 1.1)
	glob.AssemblyLinearVelocity = Vector3.new(diff.X / flight, (diff.Y + 0.5 * workspace.Gravity * flight * flight * 0.45) / flight, diff.Z / flight)
	local hitDone = false
	glob.Touched:Connect(function(part)
		if hitDone or part:IsDescendantOf(agent.model) or part:IsDescendantOf(folder) then
			return
		end
		hitDone = true
		local pos = glob.Position
		glob:Destroy()
		local victim = Players:GetPlayerFromCharacter(part:FindFirstAncestorOfClass("Model"))
		if victim and not (hooks and hooks.isGod(victim)) then
			local hum = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local dr = if hooks and hooks.getPlayerDR then hooks.getPlayerDR(victim) else 0
				local dmg = math.max(1, math.round(22 * (1 - dr)))
				hum:TakeDamage(dmg)
				if hooks then
					hooks.onPlayerHit(victim, dmg, pos)
				end
			end
		else
			local blk = Base.getBlock(part)
			if blk then
				Base.damage(blk.model, math.round(110 * tough[2]))
			end
		end
	end)
	Debris:AddItem(glob, 2.2)
end

local function stepAgent(agent: Agent, dt: number, now: number, playersList: { { player: Player, root: BasePart, hum: Humanoid } }, fastNight: boolean)
	if agent.state == "dead" or not agent.model.Parent or not agent.root.Parent then
		return
	end
	-- Burning Shaft fire DoT (12 DPS for 5s)
	if agent.burnUntil and now < agent.burnUntil then
		agent.humanoid:TakeDamage(12 * dt)
		if agent.humanoid.Health <= 0 then
			if (agent.horde or hordeActive) and hooks and hooks.onHordeKill then
				hooks.onHordeKill(agent.burnAttacker, math.max(40, math.round(agent.maxHealth * 0.45)))
			end
			killAgent(agent, agent.burnAttacker, nil)
			return
		end
	elseif agent.burnUntil then
		agent.burnUntil = nil
		local fx = agent.root:FindFirstChild("BurnFX")
		if fx then
			fx:Destroy()
		end
	end
	-- Dormant Sleeper POI zombie: stays completely silent until woken by loud noise, light, or close intrusion
	if agent.state == "sleep" then
		agent.humanoid.WalkSpeed = 0
		local pos = agent.root.Position
		for _, p in playersList do
			local d = (p.root.Position - pos).Magnitude
			local crouched = p.player:GetAttribute("Crouching") == true
			local char = p.player.Character
			local hasLight = char ~= nil and (char:FindFirstChildOfClass("PointLight", true) ~= nil or char:FindFirstChildOfClass("SpotLight", true) ~= nil)
			local wakeDist = if hasLight then 22 elseif crouched then 8.5 else 15.5
			if d <= wakeDist then
				agent.state = "chase"
				agent.target = p.player
				agent.model:SetAttribute("State", "chase")
				break
			end
		end
		if agent.state == "sleep" then
			return
		end
	end
	-- Toxic passive HP regeneration (2.5% max HP/s, min 10 HP/s, unless suppressed by Neutralizer mod)
	if agent.variant == "radiated" and now > agent.radBlockedUntil and agent.humanoid.Health < agent.maxHealth then
		local regen = math.max(10, agent.maxHealth * 0.025)
		agent.humanoid.Health = math.min(agent.maxHealth, agent.humanoid.Health + regen * dt)
	end
	-- Breacher C4 countdown
	if agent.c4ArmedAt > 0 and now - agent.c4ArmedAt >= 2.5 then
		detonateZombie(agent, 22, 78, math.round(2600 * tough[2]), "demolisher")
		return
	end
	-- Patrolman low-health burst (< 28% HP)
	if agent.spec.id == "cop" and agent.copSwellAt == 0 and agent.humanoid.Health <= agent.maxHealth * 0.28 and agent.target then
		agent.copSwellAt = now
		agent.model:SetAttribute("AlertAt", workspace:GetServerTimeNow())
		if hooks then
			hooks.onSayAll("INFECTED COP IS ABOUT TO BLOW!", "red")
		end
	elseif agent.copSwellAt > 0 and now - agent.copSwellAt >= 2.2 then
		detonateZombie(agent, 16, 56, math.round(650 * tough[2]), "cop")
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
			local blk, cell = agent.attackBlock, agent.attackCell
			agent.attackTarget = nil
			agent.attackBlock, agent.attackCell = nil, nil
			if victim and victim.Parent then
				local vChar = victim.Character
				local vRoot = vChar and vChar:FindFirstChild("HumanoidRootPart") :: BasePart?
				local vHum = vChar and vChar:FindFirstChildOfClass("Humanoid")
				if vRoot and vHum and vHum.Health > 0 and (vRoot.Position - pos).Magnitude <= agent.spec.attackRange + 1.8 then
					if not (hooks and hooks.isGod(victim)) then
						local dr = if hooks and hooks.getPlayerDR then hooks.getPlayerDR(victim) else 0
						local dmg = math.max(1, math.round(agent.damage * (1 - dr)))
						vHum:TakeDamage(dmg)
						if hooks then
							hooks.onPlayerHit(victim, dmg, pos)
						end
					end
				end
			elseif blk and blk.Parent then
				local baseWall = if agent.spec.id == "demolisher" then 240 elseif agent.spec.id == "cop" then 80 elseif agent.spec.id == "bloater" then 75 elseif agent.spec.id == "farmer" then 36 else 24
				local vWall = if agent.variant == "radiated" then 1.55 elseif agent.variant == "feral" then 1.3 else 1.0
				Base.damage(blk, math.round(baseWall * vWall * tough[2]))
			elseif cell then
				local claws = if agent.spec.id == "demolisher" then 3 else 1
				Dig.strike(cell, 18 * claws, 16 * claws)
				if hooks and hooks.onDug then
					hooks.onDug(Digging.middle(cell))
				end
			end
			agent.state = if agent.target then "chase" else "wander"
			agent.model:SetAttribute("State", agent.state)
		else
			agent.humanoid.WalkSpeed = agent.spec.walk * 0.35
			return
		end
	end

	-- Pick or validate target player (crouching players reduce zombie sight range by 58%)
	local senseDist = if agent.horde or hordeActive then 1200 elseif fastNight then 62 else 42
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDist = math.huge
	local bestSense = senseDist
	for _, entry in playersList do
		local d = (entry.root.Position - pos).Magnitude
		local crouching = entry.player:GetAttribute("Crouching") == true
		local pSense = if (agent.horde or hordeActive) then senseDist elseif crouching then senseDist * 0.42 else senseDist
		if d < bestDist then
			bestDist = d
			bestPlayer = entry.player
			bestRoot = entry.root
			bestSense = pSense
		end
	end

	-- Despawn far-away ambient zombies only when active players exist in-world
	if not agent.horde and #playersList > 0 and bestDist > DESPAWN_DIST and (now - agent.spawnedAt) > 15 then
		agents[agent.model] = nil
		agent.model:Destroy()
		syncAttrs()
		return
	end

	if bestPlayer and bestRoot and bestDist <= bestSense then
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
		local runMode = agent.horde or fastNight or agent.variant ~= "normal" or agent.spec.id == "neighbor" or agent.spec.id == "spider" or bestDist < 28
		local slowMult = if (agent.model:GetAttribute("WireSlowUntil") or 0) > now then 0.35 elseif (agent.model:GetAttribute("ShockUntil") or 0) > now then 0.08 else 1
		agent.humanoid.WalkSpeed = (if runMode then agent.spec.run else agent.spec.walk * 1.35) * slowMult

		-- Special Infected Abilities!
		if now >= agent.nextSpecial and slowMult > 0.2 then
			if agent.spec.id == "cop" and bestDist > 12 and bestDist <= 54 then
				agent.nextSpecial = now + 3.8
				agent.model:SetAttribute("SpecialAt", workspace:GetServerTimeNow())
				agent.model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
				fireCopSpit(agent, bestRoot.Position + Vector3.new(0, 1.2, 0))
			elseif agent.spec.id == "spider" and bestDist > 8 and bestDist <= 28 then
				agent.nextSpecial = now + 4.0
				agent.model:SetAttribute("SpecialAt", workspace:GetServerTimeNow())
				local leapDir = (bestRoot.Position - pos)
				leapDir = Vector3.new(leapDir.X, 0, leapDir.Z)
				if leapDir.Magnitude > 0.1 then
					agent.humanoid.Jump = true
					agent.root:ApplyImpulse((leapDir.Unit * 55 + Vector3.new(0, 42, 0)) * (agent.root.AssemblyMass / 12))
				end
			elseif agent.spec.id == "screamer" and bestDist <= 58 then
				agent.nextSpecial = now + 18.0
				agent.model:SetAttribute("SpecialAt", workspace:GetServerTimeNow())
				agent.model:SetAttribute("AlertAt", workspace:GetServerTimeNow())
				if hooks then
					hooks.onSayAll("HOWLER SHRIEK — REINFORCEMENTS INCOMING!", "red")
				end
				for _ = 1, 4 do
					local ang = r:NextNumber(0, math.pi * 2)
					local pt = pos + Vector3.new(math.cos(ang) * r:NextNumber(22, 42), 0, math.sin(ang) * r:NextNumber(22, 42))
					local g = groundForSpawn(pt)
					if g then
						Zombies.spawn(nil, g, { target = agent.target })
					end
				end
			end
		end

		local gap = bestRoot.Position - pos
		slipOff(agent, bestRoot, gap)
		local flatGap = gap * Vector3.new(1, 0, 1)
		local close = flatGap.Magnitude < 3 and math.abs(gap.Y) < 4 -- near enough: walking on would shove them along
		local stand = if agent.slip then bestRoot.Position + agent.slip * 3.5 elseif close then pos else bestRoot.Position
		local inReach = bestDist <= agent.spec.attackRange or math.abs(gap.Y) < 6 and (gap * Vector3.new(1, 0, 1)).Magnitude < 2 -- on their head in a shaft
		if inReach and now >= agent.nextAttack and hasClearPath(pos, bestRoot.Position, agent.model, agent.target.Character) then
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
			agent.humanoid:MoveTo(stand)
			return
		end
		if agent.slip then
			agent.humanoid:MoveTo(stand)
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
			if not blockTarget and (inReach or bestRoot.Position.Y > pos.Y + 4.5 or agent.stuckTime > 0.7) then
				local nearBlk = Base.nearestTo(pos, 6.0)
				if nearBlk then
					blockTarget = nearBlk
				end
			end
			if blockTarget then
				agent.state = "attack"
				agent.gotAt = now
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

		-- They hide under the ground and no way leads there: claw one out
		if (agent.noWay or agent.stuckTime > 0.7) and bestDist < 80 and now >= agent.nextAttack and buried(bestRoot) then
			if now >= agent.nextPath then
				requestPath(agent, bestRoot.Position) -- someone may have opened a way
			end
			local cell, on = burrow(pos, bestRoot.Position)
			if cell then
				agent.stuckTime = 1 -- keeps at it until it is through
				agent.gotAt = now
				agent.state = "attack"
				agent.attackTarget, agent.attackBlock, agent.attackCell = nil, nil, cell
				agent.windupEnds = now + agent.spec.windup
				agent.nextAttack = now + agent.spec.attackRate
				agent.model:SetAttribute("State", "attack")
				agent.model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
			end
			agent.humanoid:MoveTo(on)
			if cell then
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
		if gap.Y < -6 and flatGap.Magnitude < 5 then
			sep = Vector3.zero -- in a shaft it would press them against the walls and they would hang there
		elseif close and sep:Dot(flatGap) > 0 then
			sep -= flatGap * sep:Dot(flatGap) / flatGap:Dot(flatGap)
		end
		local aimDest = stand + if sep.Magnitude > 0.1 then sep.Unit * math.min(sep.Magnitude, 3.2) else Vector3.zero

		-- Direct steering when LOS is clear; otherwise PathfindingService
		if hasClearPath(pos, bestRoot.Position, agent.model, agent.target.Character) then
			agent.waypoints, agent.noWay = nil, nil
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
						hop(agent)
					end
					agent.humanoid:MoveTo(wp.Position)
				else
					agent.humanoid:MoveTo(aimDest)
				end
			else
				agent.humanoid:MoveTo(aimDest)
			end
		end

		-- A wave only ends when all of it has fallen: one wedged somewhere goes back in line and comes in from another side.
		if not agent.gotTo or (pos - agent.gotTo).Magnitude > 5 or bestDist < 14 then
			agent.gotTo, agent.gotAt = pos, now
		elseif agent.horde and hordeActive and now - (agent.gotAt :: number) > 10 then
			agents[agent.model] = nil
			agent.model:Destroy()
			hordeToSpawn += 1
			syncAttrs()
			return
		end

		-- Anti-stuck nudge (only when genuinely blocked away from target, never when already in melee range)
		if bestDist > agent.spec.attackRange + 2.5 and (pos - agent.lastPos).Magnitude < 0.35 then
			agent.stuckTime += dt
			if agent.stuckTime > 1.6 then
				agent.stuckTime = 0
				hop(agent)
				agent.waypoints = nil
				requestPath(agent, bestRoot.Position)
			end
		else
			agent.stuckTime = 0
		end
		agent.lastPos = pos
		return
	end

	-- No survivor about, but a bandit is
	local foe, foeRoot = nil :: Model?, nil :: BasePart?
	if foeNear then
		foe, foeRoot = foeNear(pos, 40)
	end
	if foe and foeRoot then
		agent.humanoid.WalkSpeed = agent.spec.run * 0.9
		agent.humanoid:MoveTo(foeRoot.Position)
		if (foeRoot.Position - pos).Magnitude <= agent.spec.attackRange and now >= agent.nextAttack then
			agent.nextAttack = now + agent.spec.attackRate
			agent.model:SetAttribute("State", "chase")
			agent.model:SetAttribute("AttackAt", workspace:GetServerTimeNow())
			task.delay(agent.spec.windup, function()
				if agent.state ~= "dead" and foeRoot.Parent and hurtFoe and (foeRoot.Position - agent.root.Position).Magnitude <= agent.spec.attackRange + 1.8 then
					hurtFoe(foe, agent.damage)
				end
			end)
		end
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
		Electricity.step(stepDt, liveList, Zombies.hurtWorld)

		-- Decay chunk heatmap gradually over time
		for key, cell in table.clone(chunkHeat) do
			cell.heat = math.max(0, cell.heat - 1.15 * stepDt)
			if cell.heat <= 0 and now >= cell.cooldown then
				chunkHeat[key] = nil
			end
		end

		-- Horde wave director
		local hunted = {} -- whoever has only just come into this world is left out, unless there is nobody else
		for _, entry in playersList do
			if hooks and not hooks.isSpared(entry.player) then
				table.insert(hunted, entry)
			end
		end
		if #hunted == 0 then
			hunted = playersList
		end
		if hordeActive and #playersList > 0 then
			if hordeToSpawn > 0 and hordeAlive < math.min(MAX_HORDE_ALIVE, perSurvivor * #hunted) and now >= nextHordeSpawn then
				nextHordeSpawn = now + r:NextNumber(0.55, 1.15)
				if spawnRingAround(hunted, 62, 108, true) then
					hordeToSpawn -= 1
					syncAttrs()
				end
			elseif hordeToSpawn == 0 and hordeAlive == 0 then
				if hordeWave < hordeWaves then
					hordeWave += 1
					hordeToSpawn = waveSize(hordeWave)
					nextHordeSpawn = now + 4.0
					if hooks and hooks.onHordeWave then
						hooks.onHordeWave(hordeWave)
					end
					if hooks then
						hooks.onSayAll(`WAVE {hordeWave}/{hordeWaves} — THEY ARE COMING`, "red")
					end
					syncAttrs()
				else
					hordeActive = false
					hordeWave = 0
					if hooks then
						hooks.onSayAll("HORDE SURVIVED", "green")
					end
					syncAttrs()
				end
			end
		-- Ambient town & wilderness population (scaled by biome danger and day/night)
		elseif autoSpawn and not frozenAI and #playersList > 0 and now >= nextAmbientSpawn then
			local cap, skulls = ambientCapFor(playersList, fastNight)
			if ambientAlive < cap then
				local range = if fastNight then AMBIENT_SPAWN_NIGHT else AMBIENT_SPAWN_DAY
				local pace = if skulls >= 4 then 0.8 else 1.0
				nextAmbientSpawn = now + r:NextNumber(range[1], range[2]) * pace
				spawnRingAround(playersList, AMBIENT_MIN_R, AMBIENT_MAX_R, false)
			else
				nextAmbientSpawn = now + 4.0
			end
		end
	end)
end

return Zombies
