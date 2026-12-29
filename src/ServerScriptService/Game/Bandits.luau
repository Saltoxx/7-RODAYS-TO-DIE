--!strict
-- Bandit packs: small camps at random places, new ones in every world. A camp's people are only there while a survivor is near.
-- They see and hear, shout to each other, look for cover, shoot or swing, follow for a while and go home. Everything counts here,
-- on the server; clients only show it. shortcut: camps are not saved, a world that is opened again has new ones.
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local Rules = require(GameFolder:WaitForChild("Rules"))
local Survivor = require(GameFolder:WaitForChild("Survivor"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Base = require(script.Parent.Base)
local Holding = require(script.Parent.Holding)
local Starts = require(script.Parent.Starts)
local World = require(script.Parent.World)
local Zombies = require(script.Parent.Zombies)

local Bandits = {}

local CAMPS, APART = 10, 1100 -- how many camps there are, and the least studs between two
local MAX_ALIVE = 10 -- shortcut: two full packs at a time on the whole server; raise it once measured with a full one
local WAKE, SLEEP = 420, 560 -- studs from the nearest survivor
local OUT_OF_SIGHT = 300 -- nearer than this they only appear behind everybody's back
local COOLDOWN = 600 -- seconds before another pack turns up somewhere else
local LEASH = 170 -- how far from their fire they go after somebody
local STEP = 0.2
local WALK, RUN = 7, 15

type Gun = { damage: number, every: number, burst: number, range: number, near: number, far: number }
local GUNS: { [string]: Gun } = {
	pistol = { damage = 9, every = 1.3, burst = 1, range = 95, near = 16, far = 42 },
	shotgun = { damage = 22, every = 2.4, burst = 1, range = 48, near = 9, far = 24 },
	rifle = { damage = 28, every = 3.4, burst = 1, range = 165, near = 38, far = 85 },
	ar = { damage = 7, every = 2.8, burst = 4, range = 115, near = 20, far = 52 },
}
local CLUBS = { woodclub = 9, club = 13, machete = 12, axe = 16 } -- what a hit takes, before armour
local AMMO = { pistol = { "bullets", 6, 14 }, shotgun = { "shells", 3, 7 }, rifle = { "rounds", 3, 8 }, ar = { "rounds", 5, 12 } }
local POCKETS = { { "can", 1, 1 }, { "water", 1, 1 }, { "bandage", 1, 2 }, { "cloth", 3, 6 }, { "nails", 4, 9 }, { "scrap", 5, 12 } }

export type Hooks = {
	isPlaying: (player: Player) -> boolean,
	isSpared: (player: Player) -> boolean,
	isGod: (player: Player) -> boolean,
	isNight: () -> boolean,
	getDay: () -> number,
	getPlayerDR: (player: Player) -> number,
	onPlayerHit: (player: Player, damage: number, fromPos: Vector3) -> (),
	onShot: (model: Model, id: string) -> (),
	safe: { { pos: Vector3, radius: number } }, -- the traders' yards
}
type Camp = { at: Vector3, left: number, live: boolean, found: boolean, props: Folder, clearedAt: number?, lastShot: number, waking: boolean }
type Agent = {
	model: Model, humanoid: Humanoid, root: BasePart, turn: AlignOrientation, tracks: { [string]: AnimationTrack }, playing: string,
	camp: Camp, id: string, item: Items.Item, clip: number, maxHealth: number, dead: boolean,
	target: Player?, seen: number, lastSeen: Vector3, notice: number, aimSince: number?, fired: boolean,
	busy: number, goTo: Vector3?, nextMove: number, look: Vector3?, lookUntil: number, homing: boolean,
	path: { PathWaypoint }?, step: number, nextPath: number, lastPos: Vector3, stuck: number,
}
type Mark = { player: Player, root: BasePart, hum: Humanoid }

local folder = Instance.new("Folder")
folder.Name = "Bandits"
folder.Parent = workspace
local sites = Instance.new("Folder")
sites.Name = "BanditCamps"
sites.Parent = workspace

local r = Random.new()
local hooks: Hooks
local tough = Rules.TOUGH[2]
local camps: { Camp } = {}
local agents: { [Model]: Agent } = {}

local FLAT = Vector3.new(1, 0, 1)
local function pick<T>(list: { T }): T
	return list[r:NextInteger(1, #list)]
end

local function publish()
	local list = {}
	for _, camp in camps do
		if camp.found and not camp.clearedAt then
			table.insert(list, { x = math.round(camp.at.X), z = math.round(camp.at.Z) })
		end
	end
	ReplicatedStorage:SetAttribute("Bandits", HttpService:JSONEncode(list))
end

local function survivors(): { Mark }
	local list = {}
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and hooks.isPlaying(player) then
			table.insert(list, { player = player, root = root, hum = hum })
		end
	end
	return list
end

local function nearest(list: { Mark }, at: Vector3): number
	local best = math.huge
	for _, mark in list do
		best = math.min(best, (mark.root.Position - at).Magnitude)
	end
	return best
end

local function safe(at: Vector3): boolean
	for _, zone in hooks.safe do
		if ((at - zone.pos) * FLAT).Magnitude < zone.radius then
			return true
		end
	end
	return false
end

-- PLACES ------------------------------------------------------------------------------------------------------------------------------------
local function flatEnough(x: number, z: number): Vector3?
	local y, road = Gen.survey(x, z)
	local at = if y > 4 and road > 9 then World.open(x, z) else nil
	if not at or math.abs(at.Y - y) > 1.5 then
		return nil
	end
	local clear = 0
	for i = 0, 7 do
		local a = i * math.pi / 4
		local p = World.open(x + math.cos(a) * 9, z + math.sin(a) * 9)
		if p and math.abs(p.Y - at.Y) < 2.5 then
			clear += 1
		end
	end
	return if clear >= 6 then at else nil
end

-- Beside a road, in the wild, or among the houses of a town, away from everybody and everything that should be left in peace.
local function place(): Vector3?
	local kind = pick({ "road", "wild", "wild", "town" })
	local x, z
	if kind == "road" then
		local road = pick(Gen.ROADS :: { { Vector2 } })
		local i = r:NextInteger(2, #road)
		local along = (road[i] - road[i - 1]).Unit
		local off = r:NextNumber(28, 60) * (if r:NextNumber() < 0.5 then -1 else 1)
		x, z = road[i].X - along.Y * off, road[i].Y + along.X * off
	elseif kind == "town" then
		local town = pick(Gen.TOWNS :: { any })
		x, z = town.x + r:NextNumber(-1, 1) * town.half, town.z + r:NextNumber(-1, 1) * town.half
	else
		local far = Gen.HALF - 500
		x, z = r:NextNumber(-far, far), r:NextNumber(-far, far)
	end
	local rough = Vector3.new(x, Gen.height(x, z), z)
	for _, camp in camps do
		if ((camp.at - rough) * FLAT).Magnitude < APART then
			return nil
		end
	end
	for _, s in Starts.list do
		if (s.x - x) ^ 2 + (s.z - z) ^ 2 < 260 ^ 2 then
			return nil
		end
	end
	for _, zone in hooks.safe do
		if ((zone.pos - rough) * FLAT).Magnitude < 340 then
			return nil
		end
	end
	if nearest(survivors(), rough) < WAKE + 80 or Base.isProtectedZone(rough) or Base.nearestTo(rough, 220) then
		return nil
	end
	return flatEnough(x, z)
end

local function prop(name: string, at: Vector3, turn: number, into: Instance): Model?
	local from = (ServerStorage:FindFirstChild("Buildings") :: Instance):FindFirstChild(name)
	if not from then
		return nil
	end
	local model = from:Clone() :: Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model:PivotTo(CFrame.new(at) * CFrame.Angles(0, turn, 0))
	local box, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + Vector3.new(at.X - box.X, at.Y - box.Y + size.Y / 2 - 0.05, at.Z - box.Z))
	model.Parent = into
	return model
end

local function newCamp(at: Vector3): Camp
	local props = Instance.new("Folder")
	props.Name = "Camp"
	local fire = prop("Campfire", at, r:NextNumber(0, 6), props)
	if fire then
		local spot = Instance.new("Attachment")
		spot.Position = at + Vector3.new(0, 1.2, 0)
		local holder = Instance.new("Part")
		holder.Size, holder.Transparency, holder.Anchored = Vector3.one * 0.2, 1, true
		holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
		holder.Position = at + Vector3.new(0, 1.2, 0)
		holder.Parent = fire
		spot.Position = Vector3.zero
		spot.Parent = holder
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range = Color3.fromRGB(255, 152, 68), 2.2, 26
		lamp.Parent = spot
		local flame = Instance.new("ParticleEmitter")
		flame.Texture = "rbxasset://textures/particles/fire_main.dds"
		flame.Color = ColorSequence.new(Color3.fromRGB(255, 200, 110), Color3.fromRGB(230, 80, 20))
		flame.LightEmission, flame.LightInfluence = 1, 0
		flame.Size = NumberSequence.new(1.1, 0.15)
		flame.Lifetime, flame.Rate, flame.Speed = NumberRange.new(0.35, 0.7), 24, NumberRange.new(2, 4)
		flame.Parent = spot
	end
	local start = r:NextNumber(0, math.pi * 2)
	for i, name in { "Bedroll", "SandbagWall", "Bedroll", "SandbagWall" } do
		local a, far = start + i * math.pi / 2, if name == "Bedroll" then 8 else 13
		local spot = World.open(at.X + math.cos(a) * far, at.Z + math.sin(a) * far)
		if spot and math.abs(spot.Y - at.Y) < 2.5 then
			prop(name, spot, math.pi / 2 - a, props)
		end
	end
	props.Parent = sites
	local day = hooks.getDay()
	local count = 3 + (if day >= 5 then r:NextInteger(0, 1) else 0) + (if day >= 12 then 1 else 0)
	local camp: Camp = { at = at, left = count, live = false, found = false, props = props, clearedAt = nil, lastShot = 0, waking = false }
	table.insert(camps, camp)
	return camp
end

-- PEOPLE ------------------------------------------------------------------------------------------------------------------------------------
local ANIMS = { idle = "rbxassetid://507766388", walk = "rbxassetid://507777826", run = "rbxassetid://507767714" } -- Roblox's own

local function arm(day: number, n: number): string -- the first of a pack has a gun; early on he is the only one
	local guns = if day < 5 then { "pistol" } elseif day < 12 then { "pistol", "pistol", "shotgun", "rifle" } else { "pistol", "shotgun", "rifle", "ar" }
	local clubs = if day < 5 then { "woodclub", "club", "machete" } else { "club", "machete", "axe" }
	local share = if n == 1 then 1 elseif day < 3 then 0 else math.min(0.6, 0.15 + day * 0.03)
	return if r:NextNumber() < share then pick(guns) else pick(clubs)
end

local function spawn(camp: Camp, n: number)
	local at: Vector3? = nil
	for _ = 1, 10 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(5, 15)
		local p = World.open(camp.at.X + math.cos(a) * d, camp.at.Z + math.sin(a) * d)
		if p and math.abs(p.Y - camp.at.Y) < 4 then
			at = p
			break
		end
	end
	if not at then
		return
	end
	local day = hooks.getDay()
	local id = arm(day, n)
	local model = Survivor.body()
	model.Name = "Bandit"
	Survivor.dressBandit(model, r)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model.PrimaryPart :: BasePart
	local health = math.round((80 + 5 * math.min(day, 24)) * tough[1])
	hum.MaxHealth, hum.Health, hum.WalkSpeed, hum.JumpPower = health, health, WALK, 40
	hum.UseJumpPower = true
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, state in { "Climbing", "Swimming", "Seated" } do
		hum:SetStateEnabled((Enum.HumanoidStateType :: any)[state], false)
	end
	model:PivotTo(CFrame.new(at + Vector3.new(0, Survivor.HIP + 1.1, 0)) * CFrame.Angles(0, r:NextNumber(0, 6), 0))
	Holding.set(model, id)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Zombies"
			d.CanCollide = d == root
			d.CanQuery = d.Parent == model and d ~= root -- a hit on clothing is a hit on the limb under it
		end
	end
	local pin = Instance.new("Attachment")
	pin.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode, turn.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, pin
	turn.MaxTorque, turn.Responsiveness, turn.Enabled = 1e6, 18, false
	turn.Parent = root
	model.Parent = folder
	root:SetNetworkOwner(nil)
	local tracks = {}
	local animator = hum:FindFirstChildOfClass("Animator") :: Animator
	for name, anim in ANIMS do
		local a = Instance.new("Animation")
		a.AnimationId = anim
		tracks[name] = animator:LoadAnimation(a)
		tracks[name].Looped = true
	end
	tracks.idle:Play()
	agents[model] = {
		model = model, humanoid = hum, root = root, turn = turn, tracks = tracks, playing = "idle",
		camp = camp, id = id, item = Items.ALL[id], clip = Items.ALL[id].clip or 0, maxHealth = health, dead = false,
		target = nil, seen = 0, lastSeen = at, notice = 0, aimSince = nil, fired = false,
		busy = 0, goTo = nil, nextMove = 0, look = nil, lookUntil = 0, homing = false,
		path = nil, step = 0, nextPath = 0, lastPos = at, stuck = 0,
	}
end

local function alive(camp: Camp?): number
	local n = 0
	for _, agent in agents do
		if not agent.dead and (not camp or agent.camp == camp) then
			n += 1
		end
	end
	return n
end

-- SENSES ------------------------------------------------------------------------------------------------------------------------------------
local EYE = Vector3.new(0, 1.7, 0)
local function clear(from: Vector3, mark: BasePart): boolean
	local params = RaycastParams.new()
	local ignore: { Instance } = { folder, mark.Parent :: Instance }
	for _, name in { "Zombies", "Drops" } do
		local loose = workspace:FindFirstChild(name)
		if loose then
			table.insert(ignore, loose)
		end
	end
	local hum = (mark.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	local cars = workspace:FindFirstChild("Vehicles")
	if hum and hum.SeatPart and cars then
		table.insert(ignore, cars)
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, mark.Position + Vector3.new(0, 0.8, 0) - from, params) == nil
end

local function shout(agent: Agent, words: string)
	local head = agent.model:FindFirstChild("Head") :: BasePart?
	if not head or head:FindFirstChild("Shout") then
		return
	end
	local board = Instance.new("BillboardGui")
	board.Name = "Shout"
	board.Size, board.StudsOffset, board.MaxDistance = UDim2.fromOffset(220, 30), Vector3.new(0, 1.9, 0), 130
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	text.Font, text.TextSize, text.Text = Enum.Font.GothamBold, 18, words
	text.TextColor3, text.TextStrokeTransparency = Color3.fromRGB(255, 226, 190), 0.3
	text.Parent = board
	board.Parent = head
	Debris:AddItem(board, 2)
end

local function acquire(agent: Agent, player: Player, at: Vector3)
	agent.target, agent.seen, agent.lastSeen = player, os.clock(), at
	agent.homing, agent.look, agent.aimSince, agent.fired, agent.goTo, agent.path = false, nil, nil, false, nil, nil
end

-- One has seen or felt somebody and tells the rest, who need a moment.
local function raise(agent: Agent, player: Player, at: Vector3, words: string)
	acquire(agent, player, at)
	shout(agent, words)
	for _, other in agents do
		if other ~= agent and other.camp == agent.camp and not other.target then
			task.delay(r:NextNumber(0.5, 1.4), function()
				if not other.dead and not other.target then
					acquire(other, player, at)
				end
			end)
		end
	end
end

local function calm(agent: Agent)
	agent.target, agent.aimSince, agent.goTo, agent.path, agent.look = nil, nil, nil, nil, nil
	agent.homing, agent.notice = true, 0
end

-- MOVING ------------------------------------------------------------------------------------------------------------------------------------
local pathsLeft = 0
local function walk(agent: Agent, to: Vector3, now: number, dt: number)
	local pos = agent.root.Position
	if (pos - agent.lastPos).Magnitude < 0.5 then
		agent.stuck += dt
	else
		agent.stuck, agent.lastPos = 0, pos
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder }
	local gap = (to - pos) * FLAT
	local open = agent.stuck < 0.8 and gap.Magnitude < 60 and not workspace:Spherecast(pos - Vector3.new(0, 0.5, 0), 0.9, gap, params)
	if open then
		agent.path = nil
		agent.humanoid:MoveTo(Vector3.new(to.X, pos.Y, to.Z))
		return
	end
	if agent.stuck > 1.2 then
		agent.stuck, agent.humanoid.Jump = 0, true
	end
	if now >= agent.nextPath and pathsLeft > 0 then
		pathsLeft -= 1
		agent.nextPath = now + r:NextNumber(1.6, 2.4)
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 7 })
			local ok = pcall(path.ComputeAsync, path, pos, to)
			if ok and path.Status == Enum.PathStatus.Success and not agent.dead then
				agent.path, agent.step = path:GetWaypoints(), 2
			end
		end)
	end
	local point = agent.path and agent.path[agent.step]
	if point and ((point.Position - pos) * FLAT).Magnitude < 4 then
		agent.step += 1
		point = (agent.path :: { PathWaypoint })[agent.step]
	end
	if point and point.Action == Enum.PathWaypointAction.Jump then
		agent.humanoid.Jump = true
	end
	agent.humanoid:MoveTo(if point then point.Position else Vector3.new(to.X, pos.Y, to.Z))
end

local function face(agent: Agent, at: Vector3?)
	local flat = at and (at - agent.root.Position) * FLAT
	agent.turn.Enabled = flat ~= nil and flat.Magnitude > 0.5
	agent.humanoid.AutoRotate = not agent.turn.Enabled
	if flat and agent.turn.Enabled then
		agent.turn.CFrame = CFrame.lookAlong(Vector3.zero, flat.Unit)
	end
end

-- Somewhere near to shoot from: best behind something low, else apart from the others and at the right distance.
local function vantage(agent: Agent, foe: Vector3, near: number, far: number): Vector3?
	local pos, best, most = agent.root.Position, nil :: Vector3?, -math.huge
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder }
	for _ = 1, 8 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(5, 20)
		local p = World.open(pos.X + math.cos(a) * d, pos.Z + math.sin(a) * d)
		if p and math.abs(p.Y - pos.Y) < 9 and (p - agent.camp.at).Magnitude < LEASH * 0.6 and not safe(p) then
			local gap = (foe - p).Magnitude
			local score = r:NextNumber() - math.max(near - gap, gap - far, 0) / 6
			local way = ((foe - p) * FLAT).Unit * 7
			if workspace:Raycast(p + Vector3.new(0, 1.4, 0), way, params) and not workspace:Raycast(p + Vector3.new(0, 5, 0), way, params) then
				score += 4
			end
			for _, other in agents do
				if other ~= agent and not other.dead then
					score -= math.max(0, 9 - (other.root.Position - p).Magnitude) / 3
				end
			end
			if score > most then
				best, most = p, score
			end
		end
	end
	return best
end

-- FIGHTING ----------------------------------------------------------------------------------------------------------------------------------
local function wound(agent: Agent, player: Player, damage: number)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and not hooks.isGod(player) then
		local dealt = math.max(1, math.round(damage * tough[2] * math.min(0.55 + hooks.getDay() * 0.07, 1.3) * (1 - hooks.getPlayerDR(player))))
		hum:TakeDamage(dealt)
		hooks.onPlayerHit(player, dealt, agent.root.Position)
	end
end

local function held(agent: Agent): Instance?
	return agent.model:FindFirstChild("Held")
end

-- foe: a zombie, or nothing when it is a survivor
local function fire(agent: Agent, gun: Gun, mark: BasePart, player: Player?, foe: Model?)
	local first = not agent.fired
	agent.fired = true
	for i = 1, gun.burst do
		task.delay((i - 1) * 0.14, function()
			if agent.dead or not mark.Parent or agent.clip <= 0 then
				return
			end
			agent.clip -= 1
			hooks.onShot(agent.model, agent.id)
			local gap = (mark.Position - agent.root.Position).Magnitude
			if not clear(agent.root.Position + EYE, mark) then
				return
			end
			if foe then
				if r:NextNumber() < 0.7 then
					Zombies.hurtWorld(foe, (agent.item.damage :: number) * (if agent.item.pellets == 1 then 1 else 4))
				end
			elseif player then
				local chance = (0.32 + math.min(hooks.getDay(), 20) * 0.012) * math.clamp(1.2 - gap / gun.range, 0.25, 1)
				local hum = (mark.Parent :: Instance):FindFirstChildOfClass("Humanoid")
				chance *= if (mark.AssemblyLinearVelocity * FLAT).Magnitude > 12 then 0.6 else 1
				chance *= if player:GetAttribute("Crouching") then 0.8 else 1
				chance *= if hum and hum.SeatPart then 0.5 else 1
				chance *= if first then 0.5 else 1
				if r:NextNumber() < chance then
					wound(agent, player, gun.damage)
				end
			end
		end)
	end
	Zombies.alert(agent.root.Position, 110)
end

local function shoot(agent: Agent, now: number, dt: number, mark: BasePart, seen: boolean, player: Player?, foe: Model?)
	local gun, thing = GUNS[agent.id], held(agent)
	local gap = (mark.Position - agent.root.Position).Magnitude
	if thing then
		thing:SetAttribute("Aim", true)
	end
	face(agent, if seen then mark.Position else agent.lastSeen)
	if not agent.goTo or now >= agent.nextMove then
		agent.nextMove = now + r:NextNumber(5, 9)
		agent.goTo = if seen then vantage(agent, mark.Position, gun.near, gun.far) else agent.lastSeen
	end
	local to = agent.goTo
	agent.humanoid.WalkSpeed = if gap > gun.far * 1.3 or not seen then RUN * 0.85 else WALK * 1.5
	if to and ((to - agent.root.Position) * FLAT).Magnitude > 2.5 then
		walk(agent, to, now, dt)
	else
		agent.humanoid:MoveTo(agent.root.Position)
	end
	if not seen or gap > gun.range then
		agent.aimSince = nil
		return
	end
	agent.aimSince = agent.aimSince or now
	if agent.clip <= 0 then
		local long = (agent.item.reload or 2) * 1.6
		agent.clip, agent.busy = agent.item.clip or 1, now + long
		if thing then
			thing:SetAttribute("ReloadFor", long)
			thing:SetAttribute("Reload", workspace:GetServerTimeNow())
		end
		return
	end
	-- the gun is up for over a second before the first shot, and a pack takes turns
	local warn = if foe then 0.3 else math.max(0.9, 1.5 - hooks.getDay() * 0.03) -- the dead get no warning
	if now >= agent.busy and now - (agent.aimSince :: number) >= warn and now - agent.camp.lastShot > (if foe then 0.2 else 0.55) then
		agent.busy, agent.camp.lastShot = now + gun.every * r:NextNumber(0.85, 1.25) * (if foe then 0.6 else 1), now
		fire(agent, gun, mark, player, foe)
	end
end

local function swing(agent: Agent, now: number, dt: number, mark: BasePart, seen: boolean, player: Player?, foe: Model?)
	local gap = mark.Position - agent.root.Position
	agent.humanoid.WalkSpeed = RUN
	if gap.Magnitude > 5 or not seen then
		face(agent, nil)
		walk(agent, if seen or foe then mark.Position else agent.lastSeen, now, dt)
		return
	end
	face(agent, mark.Position)
	agent.humanoid:MoveTo(agent.root.Position)
	if now >= agent.busy and now - agent.camp.lastShot > (if foe then 0.2 else 0.8) then
		agent.camp.lastShot = now
		agent.busy = now + (agent.item.seconds :: number) + (if foe then 0.4 else r:NextNumber(0.9, 1.5))
		task.delay(0.35, function() -- squares up first, so there is time to step back
			local thing = held(agent)
			if agent.dead or not thing then
				return
			end
			thing:SetAttribute("Swing", workspace:GetServerTimeNow())
			task.wait((agent.item.seconds :: number) * 0.45)
			if not agent.dead and mark.Parent and (mark.Position - agent.root.Position).Magnitude < 6.5 and clear(agent.root.Position + EYE, mark) then
				if foe then
					Zombies.hurtWorld(foe, agent.item.damage :: number)
				elseif player then
					wound(agent, player, (CLUBS :: any)[agent.id])
				end
			end
		end)
	end
end

local function step(agent: Agent, now: number, dt: number, list: { Mark })
	local pos = agent.root.Position
	local home = ((pos - agent.camp.at) * FLAT).Magnitude
	-- eyes: far ahead, little behind, less at night and of somebody crouching
	local sight = if hooks.isNight() then 55 else 90
	local mark: Mark? = nil
	local seen = false
	for _, m in list do
		local gap = m.root.Position - pos
		local far = gap.Magnitude
		if m.player == agent.target then
			mark = m
			seen = far < 190 and clear(pos + EYE, m.root)
		elseif not agent.target and not agent.homing and not hooks.isSpared(m.player) and not safe(m.root.Position) then
			local reach = sight * (if m.player:GetAttribute("Crouching") then 0.45 else 1)
			local ahead = far < 14 or agent.root.CFrame.LookVector:Dot(gap.Unit) > 0.15
			if far < reach and ahead and clear(pos + EYE, m.root) then
				agent.notice += dt * (if far < reach * 0.4 then 2.5 else 1.4)
				if agent.notice > 0.8 then
					raise(agent, m.player, m.root.Position, pick({ "OVER THERE!", "WE'VE GOT COMPANY!", "HEY! YOU!", "GET THEM!" }))
					return
				end
			end
		end
	end
	agent.notice = math.max(0, agent.notice - dt * 0.4)

	if agent.target then
		if seen and mark then
			agent.seen, agent.lastSeen = now, mark.root.Position
		end
		if not mark or now - agent.seen > 9 or safe(mark.root.Position) or ((mark.root.Position - agent.camp.at) * FLAT).Magnitude > LEASH or home > LEASH then
			calm(agent)
			shout(agent, "LEAVE IT.")
			mark = nil
		end
	end

	-- the dead come first when they are close
	local foe, foeRoot = Zombies.nearest(pos, if agent.target then 12 else 48)
	if foe and foeRoot and clear(pos + EYE, foeRoot) then
		(if GUNS[agent.id] then shoot else swing)(agent, now, dt, foeRoot, true, nil, foe)
	elseif agent.target and mark then
		(if GUNS[agent.id] then shoot else swing)(agent, now, dt, mark.root, seen, mark.player, nil)
	else
		local thing = held(agent)
		if thing then
			thing:SetAttribute("Aim", nil)
		end
		agent.aimSince = nil
		face(agent, nil)
		if agent.homing then
			agent.humanoid.WalkSpeed = WALK * 1.4
			walk(agent, agent.camp.at, now, dt)
			agent.homing = home > 16
		elseif agent.look then -- a noise
			agent.humanoid.WalkSpeed = WALK * 1.5
			if now > agent.lookUntil or home > LEASH * 0.7 then
				agent.look, agent.homing = nil, true
			elseif ((agent.look - pos) * FLAT).Magnitude > 9 then
				walk(agent, agent.look, now, dt)
			end
		else
			agent.humanoid.WalkSpeed = WALK
			if now >= agent.nextMove then
				agent.nextMove = now + r:NextNumber(5, 13)
				local a, d = r:NextNumber(0, math.pi * 2), if r:NextNumber() < 0.55 then r:NextNumber(5, 9) else r:NextNumber(14, 30)
				agent.goTo = World.open(agent.camp.at.X + math.cos(a) * d, agent.camp.at.Z + math.sin(a) * d)
			end
			if agent.goTo and ((agent.goTo - pos) * FLAT).Magnitude > 2 then
				walk(agent, agent.goTo, now, dt)
			else
				agent.humanoid:MoveTo(pos)
			end
		end
	end
end

local function animate(agent: Agent)
	local pace = (agent.root.AssemblyLinearVelocity * FLAT).Magnitude
	local want = if pace < 1 then "idle" elseif pace < 11 then "walk" else "run"
	if want ~= agent.playing then
		agent.tracks[agent.playing]:Stop(0.2)
		agent.tracks[want]:Play(0.2)
		agent.playing = want
	end
	if want ~= "idle" then
		agent.tracks[want]:AdjustSpeed(pace / (if want == "walk" then 9 else 16))
	end
end

-- FALLING -----------------------------------------------------------------------------------------------------------------------------------
local function pockets(agent: Agent)
	local store: Items.Store = {}
	local ammo = (AMMO :: any)[agent.id]
	for _, line in { ammo or pick(POCKETS), pick(POCKETS) } do
		Items.add(store, Items.new(line[1], r:NextInteger(line[2], line[3])), Items.LOOT)
	end
	if r:NextNumber() < 0.12 then -- mostly their weapon is as broken as they are
		Items.add(store, Items.new(agent.id, 1, r:NextNumber(0.12, 0.35), 1), Items.LOOT)
	end
	Debris:AddItem(World.bag(store, World.ground(agent.root.Position + Vector3.new(0, 1, 0), { folder })), 600)
end

local function fall(agent: Agent, dir: Vector3?)
	agent.dead = true
	local camp, model = agent.camp, agent.model
	for _, track in agent.tracks do
		track:Stop(0)
	end
	pockets(agent)
	Holding.set(model, nil)
	agent.turn:Destroy()
	Zombies.ragdoll(model, dir)
	for _, d in model:GetDescendants() do
		if d.Name == "Wear" then
			(d :: BasePart).CanCollide = false
		end
	end
	task.delay(2, Zombies.crumble, model)
	task.delay(3.4, function()
		agents[model] = nil
		model:Destroy()
	end)
	camp.left -= 1
	if camp.left <= 0 then
		camp.clearedAt = os.clock()
		publish()
	end
end

function Bandits.isBandit(model: Instance?): boolean
	return model ~= nil and agents[model :: Model] ~= nil
end

function Bandits.isUnaware(model: Model): boolean
	local agent = agents[model]
	return agent ~= nil and not agent.dead and agent.target == nil
end

-- Killed or not, health left, most health, and what to call them.
function Bandits.hurt(model: Model, attacker: Player?, amount: number, headshot: boolean, dir: Vector3?): (boolean, number, number, string)
	local agent = agents[model]
	if not agent or agent.dead then
		return false, 0, 0, ""
	end
	agent.humanoid:TakeDamage(math.max(1, math.round(amount)))
	local char = attacker and attacker.Character
	local from = char and char.PrimaryPart
	if attacker and from and agent.target ~= attacker then
		if ((from.Position - agent.camp.at) * FLAT).Magnitude < LEASH then
			raise(agent, attacker, from.Position, pick({ "I'M HIT!", "SHOOTER!", "TAKE COVER!" }))
		else -- from too far to go after: everybody down, looking that way
			for _, other in agents do
				if other.camp == agent.camp and not other.dead and not other.target then
					other.homing, other.look, other.lookUntil = false, vantage(other, from.Position, 0, 1e4), os.clock() + 12
				end
			end
			shout(agent, "TAKE COVER!")
		end
	end
	if dir and (dir * FLAT).Magnitude > 0.05 then
		agent.root:ApplyImpulse((dir * FLAT).Unit * (if headshot then 9 else 5) * agent.root.AssemblyMass)
	end
	if attacker then
		agent.aimSince = nil -- it spoils their aim
	end
	local hp = math.max(0, agent.humanoid.Health)
	if hp <= 0 then
		fall(agent, dir)
	end
	return hp <= 0, hp, agent.maxHealth, "Bandit"
end

function Bandits.blastArea(at: Vector3, radius: number, amount: number, attacker: Player?): number
	local kills = 0
	for model, agent in table.clone(agents) do
		local gap = agent.root.Position - at
		if not agent.dead and gap.Magnitude <= radius then
			local killed = Bandits.hurt(model, attacker, amount * math.clamp(1 - gap.Magnitude / radius * 0.55, 0.35, 1), false, gap)
			kills += if killed then 1 else 0
		end
	end
	return kills
end

function Bandits.alert(origin: Vector3, radius: number, source: Player?)
	if safe(origin) then -- nobody goes looking in a trader's yard
		return
	end
	for _, agent in agents do
		local gap = (agent.root.Position - origin).Magnitude
		if agent.dead or agent.target or gap > radius then
			continue
		end
		if source and gap < radius * 0.35 then
			raise(agent, source, origin, "WHO'S THERE?")
		else
			agent.homing, agent.look, agent.lookUntil = false, origin, os.clock() + r:NextNumber(9, 14)
		end
	end
end

function Bandits.setRules(rules: Rules.Set)
	tough = Rules.TOUGH[rules.difficulty]
end

-- For testing: a pack near a survivor, wherever they are.
function Bandits.summon(player: Player): boolean
	local root = player.Character and player.Character.PrimaryPart
	for _ = 1, 60 do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(110, 170)
		local at = root and flatEnough(root.Position.X + math.cos(a) * d, root.Position.Z + math.sin(a) * d)
		if at then
			local camp = newCamp(at)
			camp.live = true
			for n = 1, camp.left do
				spawn(camp, n)
			end
			camp.left = alive(camp)
			return true
		end
	end
	return false
end

-- RUNNING -----------------------------------------------------------------------------------------------------------------------------------
-- Whether anybody could watch them appear.
local function watched(at: Vector3, list: { Mark }): boolean
	for _, m in list do
		local gap = at - m.root.Position
		local head = (m.root.Parent :: Instance):FindFirstChild("Head") :: BasePart?
		if gap.Magnitude < 140 or gap.Magnitude < OUT_OF_SIGHT and (head or m.root).CFrame.LookVector:Dot(gap.Unit) > 0.35 then
			return true
		end
	end
	return false
end

local function tend(list: { Mark }, now: number)
	for i = #camps, 1, -1 do
		local camp = camps[i]
		local near = nearest(list, camp.at)
		if camp.clearedAt then
			if now - camp.clearedAt > COOLDOWN and near > 260 then
				camp.props:Destroy()
				table.remove(camps, i)
			end
		elseif camp.live then
			if not camp.found and near < 100 then
				camp.found = true
				publish()
			end
			if near > SLEEP and not camp.waking then
				camp.live = false
				for model, agent in table.clone(agents) do
					if agent.camp == camp then
						agents[model] = nil
						model:Destroy()
					end
				end
			end
		elseif near < WAKE and alive() + camp.left <= MAX_ALIVE and not watched(camp.at, list) then
			camp.live, camp.waking = true, true
			task.spawn(function()
				for n = 1, camp.left do
					spawn(camp, n)
					task.wait(0.2) -- dressing one takes a few milliseconds
				end
				camp.left, camp.waking = alive(camp), false
				if camp.left == 0 then -- no room for anybody: try somewhere else
					camp.clearedAt = now - COOLDOWN
				end
			end)
		end
	end
end

function Bandits.start(config: Hooks)
	hooks = config
	publish()
	Zombies.setFoes(function(at: Vector3, radius: number): (Model?, BasePart?)
		local best, found = radius, nil :: Agent?
		for _, agent in agents do
			local gap = (agent.root.Position - at).Magnitude
			if not agent.dead and gap < best then
				best, found = gap, agent
			end
		end
		if found then
			return found.model, found.root
		end
		return nil, nil
	end, function(model: Model, damage: number)
		Bandits.hurt(model, nil, damage, false)
	end)
	task.spawn(function() -- keeps the number of camps up; one try costs a few raycasts
		while true do
			if #camps < CAMPS then
				local at = place()
				if at then
					newCamp(at)
				end
			end
			task.wait(if #camps < CAMPS then 0.05 else 5)
		end
	end)
	local since, tended = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < STEP then
			return
		end
		local now, passed = os.clock(), since
		since, pathsLeft = 0, 1
		local list = survivors()
		if now - tended > 1 then
			tended = now
			tend(list, now)
		end
		for _, agent in table.clone(agents) do
			if agent.dead then
				continue
			elseif not agent.root.Parent or agent.root.Position.Y < -200 or agent.humanoid.Health <= 0 then
				fall(agent) -- fell out of the world
			elseif Zombies.isFrozen() then
				agent.humanoid:MoveTo(agent.root.Position)
			else
				step(agent, now, passed, list)
				animate(agent)
			end
		end
	end)
end

return Bandits
