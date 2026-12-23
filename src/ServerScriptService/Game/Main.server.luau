--!strict
-- The server's side of the game: it owns every inventory and decides what each request really does.
-- Clients ask through Remotes.Act and are told through Remotes.Tell.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Building = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Building"))
local World = require(script.Parent.World)
local Base = require(script.Parent.Base)
local Dig = require(script.Parent.Dig)
local Zombies = require(script.Parent.Zombies)

local Tell = Instance.new("RemoteEvent")
Tell.Name = "Tell"
Tell.Parent = ReplicatedStorage
local Act = Instance.new("RemoteEvent")
Act.Name = "Act"
Act.Parent = ReplicatedStorage

local REACH = 12 -- how far away a thing may be used from; a little more than the client allows
local WALK, SPRINT, AIM_WALK = 13, 20, 9.5
local LIGHT = 36 -- bag places that can be filled before the load slows you down
local QUEUE = 4

type Job = { recipe: number, left: number, ends: number }
type Data = {
	belt: Items.Store, bag: Items.Store, held: number, queue: { Job }, open: Instance?,
	playing: boolean, sprint: boolean, aim: boolean, tired: number, ready: number, swing: Items.Stack?, reloading: number, tokens: number, dirty: boolean,
	god: boolean, infAmmo: boolean, speedMult: number,
}
local all: { [Player]: Data } = {}

local function isAdmin(player: Player): boolean
	return RunService:IsStudio() or (game.CreatorId > 0 and player.UserId == game.CreatorId)
end

-- World clock state (replicated via ReplicatedStorage attributes)
local worldDay = 1
local clockHour = 9.0 -- 0..24
local hordeEvery = 7
local pauseClock = false
local HOURS_PER_SEC = 24 / (16 * 60) -- 16 real minutes per full 24h game day

local function syncClock()
	ReplicatedStorage:SetAttribute("Day", worldDay)
	ReplicatedStorage:SetAttribute("ClockHour", math.floor(clockHour * 60 + 0.5) / 60)
	ReplicatedStorage:SetAttribute("HordeEvery", hordeEvery)
	ReplicatedStorage:SetAttribute("PauseClock", pauseClock)
end
syncClock()

local function say(player: Player, words: string, color: string?)
	Tell:FireClient(player, "say", words, color)
end

local function sync(player: Player)
	local data = all[player]
	if not data or data.dirty then
		return
	end
	data.dirty = true
	task.defer(function() -- one message however many things changed
		data.dirty = false
		if player.Parent then
			Tell:FireClient(player, "bag", Items.pack(data.belt), Items.pack(data.bag), data.queue)
		end
	end)
end

-- Everyone looking into the same box sees the same thing.
local function show(thing: Instance)
	local _, def = Items.thing(thing)
	local store = World.inside(thing)
	if store then
		World.mark(thing)
	end
	local title = if def then def.name else thing.Name
	for player, data in all do
		if data.open == thing and store then
			Tell:FireClient(player, "loot", title, Items.pack(store))
		end
	end
end

-- HANDS: the model is welded to the root; each client moves the weld, and IK brings the arms to it. ----------------------------------------
local function equip(player: Player)
	local data, character = all[player], player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid then
		return
	end
	local stack = data.belt[data.held]
	local old = character:FindFirstChild("Held")
	if old and stack and old:GetAttribute("Item") == stack.id then
		return
	end
	data.reloading, data.swing, data.aim = 0, nil, false
	if old then
		old:Destroy()
	end
	for _, name in { "HoldRight", "HoldLeft" } do
		local ik = humanoid:FindFirstChild(name)
		if ik then
			ik:Destroy()
		end
	end
	if not stack then
		return
	end
	local item = Items.ALL[stack.id]
	local held = World.prop(stack.id)
	held.Name = "Held"
	held:SetAttribute("Item", stack.id)
	local part = held.PrimaryPart :: BasePart
	local grip = part.CFrame:ToObjectSpace(held:GetPivot())
	part.Anchored, part.CanQuery = false, false
	local weld = Instance.new("Weld")
	weld.Name = "Hold"
	weld.Part0, weld.Part1 = root, part
	weld.C0, weld.C1 = CFrame.new(0.6, 0.4, -1.5), grip
	weld.Parent = part
	local palm = CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, -math.pi / 2) -- small things sit on an open hand
	local torso = character:FindFirstChild("UpperTorso") :: BasePart?
	for _, side in { { "Right", if item.uses or item.light then item.hand or CFrame.identity else palm, 1 }, { "Left", item.left, -1 } } :: { { any } } do
		local hand = character:FindFirstChild(side[1] .. "Hand")
		local root2 = character:FindFirstChild(side[1] .. "UpperArm")
		local touch = hand and hand:FindFirstChild(side[1] .. "GripAttachment")
		if side[2] and touch and root2 then
			local at = Instance.new("Attachment")
			at.Name = side[1]
			at.CFrame = grip * side[2]
			at.Parent = part
			local pole: Attachment? = nil
			if torso then
				local poleName = side[1] .. "ElbowPole"
				pole = torso:FindFirstChild(poleName) :: Attachment?
				if not pole then
					pole = Instance.new("Attachment")
					pole.Name = poleName
					pole.Position = Vector3.new(1.5 * side[3], -0.9, 1.1)
					pole.Parent = torso
				end
			end
			local ik = Instance.new("IKControl")
			ik.Name = "Hold" .. side[1]
			ik.Type = Enum.IKControlType.Transform
			ik.Priority = 1
			ik.ChainRoot, ik.EndEffector, ik.Target = root2, touch, at
			ik.Pole = pole
			ik.SmoothTime = 0.05
			ik.Parent = humanoid
		end
	end
	if item.light then
		local glowSpot = Instance.new("Attachment")
		glowSpot.Name = "LightSpot"
		glowSpot.CFrame = grip * CFrame.new(0, if stack.id == "torch" then 1.48 elseif stack.id == "lantern" then -0.68 else 0.5, 0)
		glowSpot.Parent = part
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range, lamp.Shadows = item.light, 2.4, 28, true
		lamp.Parent = glowSpot
		if stack.id == "torch" then
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 130)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 132, 34)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 28, 8)),
			})
			fire.LightEmission = 1
			fire.LightInfluence = 0
			fire.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.34),
				NumberSequenceKeypoint.new(0.5, 0.24),
				NumberSequenceKeypoint.new(1, 0.04),
			})
			fire.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(0.7, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			fire.Lifetime = NumberRange.new(0.24, 0.45)
			fire.Rate = 36
			fire.Speed = NumberRange.new(1.3, 2.6)
			fire.SpreadAngle = Vector2.new(15, 15)
			fire.Acceleration = Vector3.new(0, 4.5, 0)
			fire.RotSpeed = NumberRange.new(-120, 120)
			fire.Rotation = NumberRange.new(0, 360)
			fire.LockedToPart = true
			fire.Parent = glowSpot
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Color = ColorSequence.new(Color3.fromRGB(48, 44, 40))
			smoke.Size = NumberSequence.new(0.18, 0.55)
			smoke.Transparency = NumberSequence.new(0.75, 1)
			smoke.Lifetime = NumberRange.new(0.5, 1.0)
			smoke.Rate = 8
			smoke.Speed = NumberRange.new(1.5, 2.8)
			smoke.SpreadAngle = Vector2.new(16, 16)
			smoke.Acceleration = Vector3.new(0, 3, 0)
			smoke.Parent = glowSpot
		end
	end
	held:SetAttribute("Since", workspace:GetServerTimeNow())
	held.Parent = character
end

-- Belt first for things you hold, bag for the rest. Whatever does not fit is returned.
local function give(player: Player, stack: Items.Stack): number
	local data = all[player]
	local item, n, left = Items.ALL[stack.id], stack.n, stack.n
	if item.uses or Items.count(data.belt, stack.id) > 0 then
		left = Items.add(data.belt, stack, Items.BELT)
	end
	if left > 0 then
		local rest = table.clone(stack)
		rest.n = left
		left = Items.add(data.bag, rest, Items.BAG)
	end
	if left < n then
		Tell:FireClient(player, "pickup", stack.id, n - left)
		sync(player)
		equip(player)
	end
	return left
end

local function near(player: Player, thing: any): Vector3?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and typeof(thing) == "Instance" and thing:IsA("Model") and thing:IsDescendantOf(workspace) and World.distance(thing, root.Position) <= REACH then
		return root.Position
	end
	return nil
end

local function whole(x: any, most: number): boolean
	return type(x) == "number" and x % 1 == 0 and x >= 1 and x <= most
end

local function store(data: Data, which: any, place: any): (Items.Store?, Items.Stack?)
	local list = if which == "belt" then data.belt elseif which == "bag" then data.bag else nil
	if list and whole(place, if which == "belt" then Items.BELT else Items.BAG) then
		return list, list[place]
	end
	return nil, nil
end

-- Uses up a tool a little. False once it is broken.
local function wearDown(player: Player, stack: Items.Stack)
	local data = all[player]
	if data and data.infAmmo then
		return
	end
	stack.wear = math.max(0, (stack.wear or 1) - 1 / (Items.ALL[stack.id].uses :: number))
	if stack.wear == 0 then
		say(player, `Your {Items.ALL[stack.id].name} broke. Fix it with duct tape`, "red")
	end
	sync(player)
end

local function feed(player: Player, name: string, by: number?)
	if by then
		player:SetAttribute(name, math.clamp((player:GetAttribute(name) or 100) + by, 0, 100))
	end
end

-- One hit from a swing or a pellet, on whatever part the client says it struck.
local function strike(player: Player, stack: Items.Stack, part: any, at: any)
	local item = Items.ALL[stack.id]
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not head or typeof(part) ~= "Instance" or typeof(at) ~= "Vector3" or at ~= at or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	local body = part:FindFirstAncestorOfClass("Model")
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	local baseBlock = Base.getBlock(part)
	local isTerrain = part:IsA("Terrain")
	local thing, def = Items.thing(part)
	if not humanoid and not baseBlock and not (isTerrain and item.dig) and not (def and def.health) then
		return
	end
	local gap = at - head.Position
	if not isTerrain then
		local p = part.CFrame:PointToObjectSpace(at)
		if gap.Magnitude > (item.reach :: number) + 5 or (p - p:Min(part.Size / 2):Max(-part.Size / 2)).Magnitude > 5 then
			return
		end
	elseif gap.Magnitude > (item.reach :: number) + 5 then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: Instance }
	local wall = workspace:Raycast(head.Position, gap, params)
	local owner: Instance = body or (baseBlock and baseBlock.model) or thing or part
	if wall and (wall.Position - at).Magnitude > 5 and wall.Instance ~= owner and not wall.Instance:IsDescendantOf(owner) then
		return -- something solid stands between them
	end
	if humanoid and body then
		if not Players:GetPlayerFromCharacter(body) then
			local headshot = part.Name:find("^Head") ~= nil
			local dmg = (item.damage :: number) * (if headshot then 2.5 else 1)
			if Zombies.isZombie(body) then
				local killed, hp, maxHp, zName = Zombies.hurt(body, player, dmg, headshot, part, at, gap)
				Tell:FireClient(player, "zHit", zName, hp, maxHp, headshot, killed)
			else
				humanoid:TakeDamage(dmg)
			end
		end
		return
	end
	-- Voxel Terrain Digging
	if isTerrain and item.dig then
		local res = Dig.strike(at, gap, item.dig)
		if not res.ok then
			if res.reason then
				say(player, res.reason, "red")
			end
			return
		end
		Tell:FireClient(player, "bHit", res.label, res.hp, res.maxHp)
		if res.carved and res.yieldId and res.yieldAmount > 0 then
			local left = give(player, { id = res.yieldId, n = res.yieldAmount })
			if left > 0 then
				World.drop({ id = res.yieldId, n = left }, World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
			end
		end
		return
	end
	-- Damaging Player-Built Base Blocks
	if baseBlock then
		local dmg = (item :: any)[baseBlock.piece.made] or item.damage or 5
		local broken, hp, maxHp, bName = Base.damage(baseBlock.model, dmg)
		Tell:FireClient(player, "bHit", bName, hp, maxHp)
		if broken then
			for p, d in all do
				if d.open == baseBlock.model then
					d.open = nil
					Tell:FireClient(p, "shut")
				end
			end
		end
		return
	end
	if not thing or not def then
		return
	end
	local came, broken = World.hurt(thing, def, (item :: any)[def.made :: string] or item.damage or 1)
	if came > 0 then
		local left = give(player, { id = (def.gives :: { any })[1], n = came })
		if left > 0 then
			World.drop({ id = (def.gives :: { any })[1], n = left }, World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
		end
	end
	if broken then
		for p, d in all do
			if d.open == thing then
				d.open = nil
				Tell:FireClient(p, "shut")
			end
		end
		Tell:FireAllClients("broke", thing, def.falls == true, gap * Vector3.new(1, 0, 1), at)
	end
end

-- ACTIONS --------------------------------------------------------------------------------------------------------------------------------
local DO: { [string]: (player: Player, data: Data, ...any) -> () } = {}

function DO.sync(player)
	sync(player)
	equip(player)
end

function DO.play(player, data)
	data.playing = true
	sync(player)
	equip(player)
end

function DO.hold(player, data, place)
	if whole(place, Items.BELT) then
		data.held = place
		equip(player)
	end
end

function DO.sprint(_, data, on)
	data.sprint = on == true
	if data.sprint then
		data.aim = false
	end
end

function DO.aim(_, data, on)
	data.aim = on == true
	if data.aim then
		data.sprint = false
	end
end

function DO.take(player, _, thing)
	local stack = near(player, thing) and World.taken(thing)
	if not stack then
		return
	end
	local left = give(player, stack)
	if left == 0 then
		thing:Destroy()
	else
		say(player, "No room in your bag", "red")
		stack.n = left
		thing:SetAttribute("Item", stack.id)
		thing:SetAttribute("N", left)
	end
end

function DO.open(player, data, thing)
	if near(player, thing) and World.inside(thing) then
		data.open = thing
		show(thing)
	end
end

function DO.close(_, data)
	data.open = nil
end

-- One stack out of the open box, or everything.
function DO.loot(player, data, place)
	local thing = data.open
	local inside = thing and near(player, thing) and World.inside(thing)
	if not thing or not inside or not (place == nil or whole(place, Items.LOOT)) then
		return
	end
	for i = place or 1, place or Items.LOOT do
		local stack = inside[i]
		if stack then
			local left = give(player, stack)
			if left > 0 then
				stack.n = left
				say(player, "No room in your bag", "red")
				break
			end
			inside[i] = nil
		end
	end
	show(thing)
	World.emptied(thing)
end

function DO.put(player, data, which, place)
	local thing = data.open
	local inside = thing and near(player, thing) and World.inside(thing)
	local list, stack = store(data, which, place)
	if thing and inside and list and stack then
		local left = Items.add(inside, stack, Items.LOOT)
		if left > 0 then
			say(player, "No room in there", "red")
			stack.n = left
		else
			list[place] = nil
		end
		show(thing)
		sync(player)
		equip(player)
	end
end

function DO.drop(player, data, which, place)
	local list, stack = store(data, which, place)
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if list and stack and head then
		list[place] = nil
		World.drop(stack, World.ground(head.Position + head.CFrame.LookVector * Vector3.new(3, 0, 3), { player.Character :: Instance }))
		say(player, `Dropped {Items.ALL[stack.id].name}`)
		sync(player)
		equip(player)
	end
end

function DO.use(player, data, which, place)
	local list, stack = store(data, which, place)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not list or not stack or not humanoid or humanoid.Health <= 0 then
		return
	end
	local item = Items.ALL[stack.id]
	if item.uses then
		if (stack.wear or 1) > 0.95 then
			return say(player, "It is in good shape")
		end
		local took = Items.remove(data.bag, "tape", 1)
		if took == 0 then
			took = Items.remove(data.belt, "tape", 1)
		end
		if took == 0 then
			return say(player, "You need duct tape to fix this", "red")
		end
		stack.wear = 1
		say(player, `Fixed the {item.name}`, "green")
	elseif item.said then
		if item.health and not item.food and humanoid.Health >= humanoid.MaxHealth then
			return say(player, "You are not hurt")
		end
		stack.n -= 1
		if stack.n == 0 then
			list[place] = nil
		end
		feed(player, "Food", item.food)
		feed(player, "Water", item.water)
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + (item.health or 0))
		say(player, item.said, "green")
		Tell:FireClient(player, "used", stack.id)
	end
	sync(player)
	equip(player)
end

-- Swaps two places, or joins two stacks of the same thing.
function DO.move(player, data, from, a, to, b)
	local one, stack = store(data, from, a)
	local two, other = store(data, to, b)
	if not one or not two or not stack or (one == two and a == b) then
		return
	end
	local most = Items.ALL[stack.id].stack or 1
	if other and other.id == stack.id and not Items.ALL[stack.id].uses and other.n < most then
		local moved = math.min(stack.n, most - other.n)
		other.n += moved
		stack.n -= moved
		one[a] = if stack.n > 0 then stack else nil
	else
		one[a], two[b] = other, stack
	end
	sync(player)
	equip(player)
end

function DO.sort(player, data, which)
	local list: Items.Store? = data.bag
	local places = Items.BAG
	if which == "loot" then
		list = data.open and near(player, data.open) and World.inside(data.open) or nil
		places = Items.LOOT
	end
	if not list then
		return
	end
	local stacks = {}
	for _, stack in list do
		table.insert(stacks, stack)
	end
	table.sort(stacks, function(a, b)
		if (a.grade ~= nil) ~= (b.grade ~= nil) then
			return a.grade ~= nil
		end
		return if a.id == b.id then a.n > b.n else Items.ALL[a.id].name < Items.ALL[b.id].name
	end)
	table.clear(list)
	for _, stack in stacks do
		Items.add(list, stack, places)
	end
	if which == "loot" then
		show(data.open :: Instance)
	else
		sync(player)
	end
end

function DO.make(player, data, index, amount)
	local recipe = if whole(index, #Items.RECIPES) then Items.RECIPES[index] else nil
	if not recipe or not whole(amount, 99) or recipe.locked then
		return
	end
	if #data.queue >= QUEUE then
		return say(player, "Crafting queue is full", "red")
	end
	for _, need in recipe.needs do
		local have = Items.count(data.bag, need[1]) + Items.count(data.belt, need[1])
		amount = math.min(amount, have // need[2])
	end
	if amount == 0 then
		return say(player, "Not enough materials", "red")
	end
	for _, need in recipe.needs do
		local want = need[2] * amount
		local got = Items.remove(data.bag, need[1], want)
		if got < want then
			Items.remove(data.belt, need[1], want - got)
		end
	end
	table.insert(data.queue, { recipe = index, left = amount, ends = workspace:GetServerTimeNow() + recipe.seconds })
	sync(player)
	equip(player)
end

-- A swing opens a short window in which one hit may land.
function DO.swing(player, data)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	local stamina = player:GetAttribute("Stamina") or 0
	if not stack or not item or not item.effort or stack.wear == 0 or now < data.ready or stamina < item.effort then
		return
	end
	data.ready = now + (item.seconds :: number) * 0.85
	data.tired = now + 0.9
	data.swing = stack
	player:SetAttribute("Stamina", stamina - item.effort)
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held then
		held:SetAttribute("Swing", workspace:GetServerTimeNow())
	end
end

function DO.hit(player, data, part, at)
	local stack = data.swing
	if stack and stack == data.belt[data.held] and os.clock() < data.ready + 0.6 then
		data.swing = nil
		wearDown(player, stack)
		strike(player, stack, part, at)
		if typeof(at) == "Vector3" then
			Zombies.alert(at, 24, player)
		end
	end
end

function DO.shoot(player, data, hits)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	if not stack or not item or not item.ammo or (not data.infAmmo and (stack.clip or 0) < 1) or stack.wear == 0 or now < data.ready or data.reloading > 0 or type(hits) ~= "table" then
		return
	end
	data.ready = now + (item.seconds :: number) * 0.8
	if not data.infAmmo then
		stack.clip = (stack.clip :: number) - 1
	end
	wearDown(player, stack)
	for i = 1, item.pellets :: number do
		local hit = hits[i]
		if type(hit) == "table" then
			strike(player, stack, hit[1], hit[2])
		end
	end
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if head then
		local noise = if stack.id == "pistol" then 110 elseif stack.id == "shotgun" then 145 else 175
		Zombies.alert(head.Position, noise, player)
	end
	for other in all do
		if other ~= player then
			Tell:FireClient(other, "shot", player.Character, stack.id)
		end
	end
end

function DO.reload(player, data)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	if not stack or not item or not item.ammo or data.reloading > 0 or stack.clip == item.clip then
		return
	end
	if Items.count(data.bag, item.ammo) + Items.count(data.belt, item.ammo) == 0 then
		return say(player, `No {item.name:lower()} ammo left`, "red")
	end
	local mark = os.clock()
	data.reloading = mark
	Tell:FireClient(player, "reload", item.reload)
	task.wait(item.reload)
	if data.reloading ~= mark or data.belt[data.held] ~= stack then
		return -- switched away before it was done
	end
	data.reloading = 0
	local want = (item.clip :: number) - (stack.clip or 0)
	local got = Items.remove(data.bag, item.ammo, want)
	got += Items.remove(data.belt, item.ammo, want - got)
	stack.clip = (stack.clip or 0) + got
	sync(player)
end

-- BASE BUILDING ACTIONS (place, repair/upgrade, door/crate/frame interact) --------------------------------
function DO.place(player, data, gx, gy, gz, rot)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	if not stack or not item or not item.place then
		return
	end
	if type(gx) ~= "number" or type(gy) ~= "number" or type(gz) ~= "number" or type(rot) ~= "number" then
		return
	end
	gx, gy, gz, rot = math.round(gx), math.round(gy), math.round(gz), math.round(rot) % 4
	local ok, msg = Base.place(player, item.place, gx, gy, gz, rot)
	if not ok then
		if msg then
			say(player, msg, "red")
		end
		return
	end
	if not data.infAmmo then
		stack.n -= 1
		if stack.n <= 0 then
			data.belt[data.held] = nil
		end
		sync(player)
		equip(player)
	end
	local piece = Building.PIECES[item.place]
	Tell:FireAllClients("built", Building.gridToWorld(gx, gy, gz) + Vector3.new(0, 2, 0), piece.made)
end

function DO.upgrade(player, data, target)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not stack or not item or not item.upgradePower or not head or typeof(target) ~= "Instance" then
		return
	end
	local block = Base.getBlock(target)
	if not block then
		return
	end
	local center = block.model:GetPivot().Position + Vector3.new(0, 2, 0)
	if (center - head.Position).Magnitude > Building.REACH + 4 then
		return say(player, "Move closer to work on that", "red")
	end
	local now = os.clock()
	if now < data.ready then
		return
	end
	data.ready = now + 0.4
	local function countMat(id: string): number
		return Items.count(data.bag, id) + Items.count(data.belt, id)
	end
	local function takeMat(id: string, n: number)
		local got = Items.remove(data.bag, id, n)
		if got < n then
			Items.remove(data.belt, id, n - got)
		end
	end
	local status, msg = Base.work(block.model, item.upgradePower, data.infAmmo, countMat, takeMat)
	if status == "repaired" or status == "upgraded" then
		wearDown(player, stack)
		sync(player)
		say(player, msg, "green")
		Tell:FireAllClients("built", center, block.piece.made)
		Tell:FireClient(player, "bHit", block.piece.name, block.hp, block.piece.health)
	elseif msg ~= "" then
		say(player, msg, if status == "short" then "red" else nil)
	end
end

function DO.interact(player, data, target)
	if typeof(target) ~= "Instance" then
		return
	end
	local block = Base.getBlock(target)
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not block or not head then
		return
	end
	local center = block.model:GetPivot().Position + Vector3.new(0, 2, 0)
	if (center - head.Position).Magnitude > REACH + 4 then
		return
	end
	if block.piece.door then
		Base.toggleDoor(block.model)
		Tell:FireAllClients("built", center, block.piece.made)
	elseif block.piece.storage then
		data.open = block.model
		local store = World.makeContainer(block.model)
		Tell:FireClient(player, "loot", block.piece.name, Items.pack(store))
	elseif block.piece.pickupItem then
		local itemId = Base.pickup(block.model)
		if itemId then
			local left = give(player, Items.new(itemId, 1))
			if left > 0 then
				World.drop(Items.new(itemId, left), World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
			end
		end
	end
end

-- ADMIN / DEV TESTING PANEL ACTIONS (strictly validated on server) ----------------------------------------
local TELEPORTS: { [string]: Vector3 } = {
	spawn = Vector3.new(3, 114, 60),
	street = Vector3.new(0, 114, -12),
	garage = Vector3.new(-108, 114, 28),
	tower = Vector3.new(124, 114, -140),
}

local function makeLoaded(id: string, n: number): Items.Stack
	local s = Items.new(id, n)
	local item = Items.ALL[id]
	if item and item.clip then
		s.clip = item.clip
	end
	return s
end

function DO.admin(player, data, cmd, a, b)
	if not isAdmin(player) or type(cmd) ~= "string" then
		return
	end
	if cmd == "give" and type(a) == "string" and Items.ALL[a] then
		local count = if type(b) == "number" then math.clamp(math.floor(b), 1, 500) else 1
		local item = Items.ALL[a]
		local stack = makeLoaded(a, if item.uses then 1 else count)
		local left = give(player, stack)
		if left > 0 then
			say(player, "Inventory full", "red")
		else
			say(player, `Spawned {item.name}`, "green")
		end
	elseif cmd == "preset" and type(a) == "string" then
		if a == "guns" then
			local guns = { "pistol", "shotgun", "ar", "rifle" }
			for i, gid in guns do
				data.belt[i] = makeLoaded(gid, 1)
			end
			data.held = 1
			give(player, Items.new("bullets", 150))
			give(player, Items.new("shells", 100))
			give(player, Items.new("rounds", 150))
			Tell:FireClient(player, "held", data.held)
			sync(player)
			equip(player)
			say(player, "Equipped all firearms + ammo", "green")
		elseif a == "melee" then
			local list = { "axe", "sledge", "machete", "knife", "spear", "club", "crowbar", "torch" }
			for i, mid in list do
				data.belt[i] = Items.new(mid, 1)
			end
			data.held = 1
			Tell:FireClient(player, "held", data.held)
			sync(player)
			equip(player)
			say(player, "Equipped all melee tools", "green")
		elseif a == "meds" then
			give(player, Items.new("bandage", 5))
			give(player, Items.new("pills", 5))
			give(player, Items.new("can", 5))
			give(player, Items.new("water", 5))
			say(player, "Added meds & food", "green")
		elseif a == "mats" then
			for _, pair in { { "wood", 250 }, { "stone", 250 }, { "scrap", 250 }, { "nails", 100 }, { "cloth", 50 }, { "tape", 10 }, { "gas", 5 }, { "spikes", 20 } } do
				give(player, Items.new(pair[1] :: string, pair[2] :: number))
			end
			say(player, "Added building materials", "green")
		elseif a == "build" then
			local beltLoad = {
				Items.new("hammer", 1),
				Items.new("sledge", 1),
				Items.new("frame", 50),
				Items.new("stairs", 20),
				Items.new("door", 4),
				Items.new("bars", 20),
				Items.new("spikes", 20),
				Items.new("wire", 10),
				Items.new("crate", 4),
				Items.new("floodlight", 4),
			}
			for i, st in beltLoad do
				data.belt[i] = st
			end
			data.held = 3 -- start holding Wood Frame ready to place!
			for _, pair in { { "wood", 500 }, { "stone", 500 }, { "scrap", 500 }, { "nails", 200 }, { "panel", 20 }, { "ladder", 12 }, { "campfire", 4 }, { "sandbag", 10 }, { "palisade", 8 } } do
				give(player, Items.new(pair[1] :: string, pair[2] :: number))
			end
			Tell:FireClient(player, "held", data.held)
			sync(player)
			equip(player)
			say(player, "Equipped Base Build Kit + 500 mats", "green")
		end
	elseif cmd == "clearBase" then
		local n = Base.clearAll()
		say(player, `Cleared {n} base blocks`)
	elseif cmd == "refill" then
		for _, storeList in { data.belt, data.bag } do
			for _, stack in storeList do
				local item = Items.ALL[stack.id]
				if item.uses then
					stack.wear = 1
				end
				if item.clip then
					stack.clip = item.clip
				end
			end
		end
		sync(player)
		say(player, "All gear repaired & magazines topped off", "green")
	elseif cmd == "clearBag" then
		table.clear(data.bag)
		sync(player)
		say(player, "Bag cleared")
	elseif cmd == "spawn" then
		local kind = if type(a) == "string" then a else "mixed"
		local count = if type(b) == "number" then math.clamp(math.floor(b), 1, 15) else 1
		local made = Zombies.spawnNear(player, kind, count, 28)
		say(player, `Spawned {made} zombie{if made == 1 then "" else "s"}`, "green")
	elseif cmd == "clearZombies" then
		local n = Zombies.clear()
		say(player, `Cleared {n} zombies`)
	elseif cmd == "freezeAI" then
		local nextState = not Zombies.isFrozen()
		Zombies.setFrozen(nextState)
		say(player, if nextState then "Zombie AI frozen (Target Dummy mode)" else "Zombie AI resumed", "green")
	elseif cmd == "autoSpawn" then
		local nextState = not Zombies.setAutoSpawnState()
		Zombies.setAutoSpawn(nextState)
		say(player, if nextState then "Ambient zombie spawning ON" else "Ambient zombie spawning OFF")
	elseif cmd == "horde" then
		local on = if type(a) == "boolean" then a else not Zombies.isHorde()
		if on then
			clockHour = 22.25
			syncClock()
		end
		Zombies.setHorde(on)
	elseif cmd == "god" then
		data.god = not data.god
		player:SetAttribute("GodMode", data.god)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if data.god and hum then
			hum.Health = hum.MaxHealth
		end
		say(player, if data.god then "God Mode ON" else "God Mode OFF", "green")
	elseif cmd == "infAmmo" then
		data.infAmmo = not data.infAmmo
		player:SetAttribute("InfAmmo", data.infAmmo)
		say(player, if data.infAmmo then "Infinite Ammo & Durability ON" else "Infinite Ammo & Durability OFF", "green")
	elseif cmd == "heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		player:SetAttribute("Food", 100)
		player:SetAttribute("Water", 100)
		player:SetAttribute("Stamina", 100)
		say(player, "Vitals restored to 100%", "green")
	elseif cmd == "speed" then
		data.speedMult = if data.speedMult < 1.5 then 1.8 elseif data.speedMult < 2.5 then 3 else 1
		player:SetAttribute("SpeedMult", data.speedMult)
		say(player, `Speed boost: {data.speedMult}x`)
	elseif cmd == "tp" and type(a) == "string" and TELEPORTS[a] then
		local char = player.Character
		if char then
			local dest = World.ground(TELEPORTS[a] + Vector3.new(0, 25, 0), { char }) + Vector3.new(0, 4, 0)
			char:PivotTo(CFrame.new(dest))
			say(player, `Teleported to {a}`)
		end
	elseif cmd == "time" and type(a) == "number" then
		clockHour = a % 24
		syncClock()
		say(player, string.format("Time set to %02d:%02d", math.floor(clockHour), math.floor((clockHour % 1) * 60)))
	elseif cmd == "addHour" then
		clockHour = (clockHour + (if type(a) == "number" then a else 1)) % 24
		if clockHour < 1 then
			worldDay += 1
		end
		syncClock()
	elseif cmd == "nextDay" then
		worldDay += 1
		clockHour = 7.0
		if Zombies.isHorde() then
			Zombies.setHorde(false)
		end
		syncClock()
		say(player, `Advanced to Day {worldDay}`)
	elseif cmd == "pauseClock" then
		pauseClock = not pauseClock
		syncClock()
		say(player, if pauseClock then "Day clock paused" else "Day clock running")
	end
end

Act.OnServerEvent:Connect(function(player, what, ...)
	local data = all[player]
	local run = type(what) == "string" and DO[what]
	if not data or not run or data.tokens < 1 then
		return
	end
	data.tokens -= 1
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if what == "play" or what == "sync" or what == "admin" or (humanoid and humanoid.Health > 0) then
		run(player, data, ...)
	end
end)

-- PLAYERS ---------------------------------------------------------------------------------------------------------------------------------
local function join(player: Player)
	all[player] = {
		belt = { Items.new("woodclub", 1), Items.new("torch", 1), Items.new("bandage", 2), Items.new("can", 1), Items.new("water", 2) },
		bag = { Items.new("cloth", 4) }, held = 1, queue = {}, open = nil,
		playing = false, sprint = false, aim = false, tired = 0, ready = 0, swing = nil, reloading = 0, tokens = 40, dirty = false,
		god = false, infAmmo = false, speedMult = 1,
	}
	player:SetAttribute("IsAdmin", isAdmin(player))
	player:SetAttribute("GodMode", false)
	player:SetAttribute("InfAmmo", false)
	player:SetAttribute("SpeedMult", 1)
	player:SetAttribute("Kills", 0)
	local function spawned(character: Model)
		local data = all[player]
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		character:WaitForChild("RightHand")
		character:WaitForChild("LeftHand")
		player:SetAttribute("Food", math.max(player:GetAttribute("Food") or 80, 40))
		player:SetAttribute("Water", math.max(player:GetAttribute("Water") or 80, 40))
		player:SetAttribute("Stamina", 100)
		equip(player)
		sync(player)
		humanoid.Died:Once(function()
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			data.open, data.swing, data.reloading, data.aim = nil, nil, 0, false
			if root and next(data.bag) then -- the belt stays with you, the bag stays where you fell
				World.bag(data.bag, World.ground(root.Position, { character }))
				data.bag = {}
				sync(player)
			end
		end)
	end
	player.CharacterAdded:Connect(spawned)
	if player.Character then
		spawned(player.Character)
	end
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	all[player] = nil
end)

task.spawn(World.scatter, workspace:WaitForChild("Harlow"))

Base.setHooks(
	function(pos: Vector3, made: string)
		Tell:FireAllClients("collapsed", pos, made)
	end,
	function(pos: Vector3, radius: number, damage: number)
		Zombies.crushArea(pos, radius, damage)
	end
)

Zombies.start({
	isPlaying = function(player: Player): boolean
		local d = all[player]
		return d ~= nil and d.playing
	end,
	isGod = function(player: Player): boolean
		local d = all[player]
		return d ~= nil and d.god
	end,
	isNight = function(): boolean
		return clockHour >= 20 or clockHour < 5
	end,
	onPlayerHit = function(player: Player, damage: number, fromPos: Vector3)
		Tell:FireClient(player, "hurt", damage, fromPos)
	end,
	onSayAll = function(words: string, color: string?)
		Tell:FireAllClients("say", words, color)
	end,
})

local FOOD, WATER = 100 / (40 * 60), 100 / (28 * 60) -- a full stomach lasts 40 minutes, a full drink 28
local clockSync = 0
while true do
	local dt = task.wait(0.2)
	local now = os.clock()

	-- Advance day/night clock when at least one player is in-world and clock isn't paused
	local anyPlaying = false
	for _, d in all do
		if d.playing then
			anyPlaying = true
			break
		end
	end
	if anyPlaying and not pauseClock then
		local prev = clockHour
		clockHour += HOURS_PER_SEC * dt
		if clockHour >= 24 then
			clockHour -= 24
			worldDay += 1
		end
		if worldDay % hordeEvery == 0 and prev < 22 and clockHour >= 22 and not Zombies.isHorde() then
			Zombies.setHorde(true)
		elseif prev < 4 and clockHour >= 4 and Zombies.isHorde() then
			Zombies.setHorde(false)
			Tell:FireAllClients("say", "DAWN BREAKS — THE HORDE RETREATS", "green")
		end
		clockSync += dt
		if clockSync >= 1.0 then
			clockSync = 0
			syncClock()
		end
	end
	for player, data in all do
		data.tokens = math.min(40, data.tokens + 30 * dt)
		local job = data.queue[1]
		if job and workspace:GetServerTimeNow() >= job.ends then
			local recipe = Items.RECIPES[job.recipe]
			local made = Items.new(recipe.id, recipe.makes)
			made.n = give(player, made)
			local body = player.Character
			if made.n > 0 and body then -- a full bag never costs you what you made
				World.drop(made, World.ground(body:GetPivot().Position, { body }))
				say(player, "Your bag is full. It is on the ground")
			end
			job.left -= 1
			if job.left == 0 then
				table.remove(data.queue, 1)
			end
			local nextJob = data.queue[1]
			if nextJob then
				nextJob.ends = workspace:GetServerTimeNow() + Items.RECIPES[nextJob.recipe].seconds
			end
			sync(player)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not data.playing or not humanoid or not root or humanoid.Health <= 0 then
			continue
		end
		if data.open and not near(player, data.open) then
			data.open = nil
			Tell:FireClient(player, "shut")
		end
		local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 3
		local stamina = player:GetAttribute("Stamina") :: number
		local running = data.sprint and moving and stamina > 0
		if running then
			data.tired = now + 0.8
			stamina -= 9 * dt
			if stamina <= 0 then
				data.sprint = false
			end
		elseif now > data.tired then
			stamina += 16 * dt
		end
		player:SetAttribute("Stamina", math.clamp(stamina, 0, 100))
		local used = 0
		for _ in data.bag do
			used += 1
		end
		local baseSpeed = if running then SPRINT elseif data.aim then AIM_WALK else WALK
		humanoid.WalkSpeed = baseSpeed * data.speedMult * (if used > LIGHT then 0.7 else 1)
		if data.god then
			humanoid.Health = humanoid.MaxHealth
			player:SetAttribute("Food", 100)
			player:SetAttribute("Water", 100)
			player:SetAttribute("Stamina", 100)
		else
			feed(player, "Food", -FOOD * dt)
			feed(player, "Water", -WATER * dt)
			if player:GetAttribute("Food") == 0 or player:GetAttribute("Water") == 0 then
				humanoid:TakeDamage(0.6 * dt)
			elseif (player:GetAttribute("Food") :: number) > 50 then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 0.15 * dt)
			end
		end
	end
end
