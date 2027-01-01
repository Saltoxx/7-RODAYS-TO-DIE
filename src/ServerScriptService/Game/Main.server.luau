--!strict
-- The server's side of the game: it owns every inventory and decides what each request really does.
-- Clients ask through Remotes.Act and are told through Remotes.Tell.
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Building = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Building"))
local VSpecs = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Vehicles"))
local Progression = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Progression"))
local Rules = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Rules"))
local Servers = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Servers"))
local Survivor = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Survivor"))
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local World = require(script.Parent.World)
local Moves = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Moves"))
local Holding = require(script.Parent.Holding)
local Base = require(script.Parent.Base)
local Dig = require(script.Parent.Dig)
local Roadside = require(script.Parent.Roadside)
local Guard = require(script.Parent.Guard)
local Save = require(script.Parent.Save)
local Shared = require(script.Parent.Shared)
local Zombies = require(script.Parent.Zombies)
local Airdrops = require(script.Parent.Airdrops)
local Vehicles = require(script.Parent.Vehicles)
local Traders = require(script.Parent.Traders)
local Electricity = require(script.Parent.Electricity)
local Starts = require(script.Parent.Starts)
local Bandits = require(script.Parent.Bandits)
local Skins = require(script.Parent.Skins)
local Wildlife = require(script.Parent.Wildlife)
local Sleepers = require(script.Parent.Sleepers)

local Tell = Instance.new("RemoteEvent")
Tell.Name = "Tell"
Tell.Parent = ReplicatedStorage
local Act = Instance.new("RemoteEvent")
Act.Name = "Act"
Act.Parent = ReplicatedStorage

-- Everybody gets the same body with Roblox's stock movement on it. Nobody's own avatar is ever loaded.
do
	local body = Survivor.body()
	body.Name = "StarterCharacter"
	body:SetAttribute("Survivor", true)
	local stock = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	local animate = stock:FindFirstChild("Animate")
	if animate then
		animate.Parent = body
	end
	stock:Destroy()
	StarterPlayer.LoadCharacterAppearance = false
	body.Parent = StarterPlayer
end

local REACH = 12 -- how far away a thing may be used from; a little more than the client allows
local WALK, SPRINT, AIM_WALK = 13, 20, 9.5
local LIGHT = 36 -- bag places that can be filled before the load slows you down
local QUEUE = 4

type Job = { recipe: number, left: number, ends: number }
type Data = {
	belt: Items.Store, bag: Items.Store, armor: { [string]: Items.Stack }, held: number, queue: { Job }, open: Instance?,
	prog: Progression.State,
	playing: boolean, sprint: boolean, aim: boolean, crouch: boolean, tired: number, ready: number, swing: Items.Stack?, swingPower: boolean?, reloading: number, inHand: Items.Stack?, tokens: number, dirty: boolean,
	bleed: number, infection: number, brokenLeg: number, bruise: number, buffMask: number, buffSnack: number, buffCoffee: number, buffWarm: number, buffCool: number, lastFallVy: number,
	god: boolean, infAmmo: boolean, speedMult: number, fell: Vector3?, -- fell: where they died, until they are up again
	save: string, -- new, loading, or what Save.load answered
	entering: boolean, unsaved: boolean, -- unsaved: told their saves cannot be reached, and may play anyway
	lostJob: boolean?, -- the trader job in their save can no longer be done
	home: { day: number, clock: number, every: number, rules: Rules.Set? }?, -- their own world as they last left it, for the menu
	stamp: number, -- when the save they came from was made
	was: any, spot: Vector3?, health: number?,
	spared: number, -- until then no horde comes for them
	friends: { [number]: boolean }, -- on Roblox, as they were when they came in
	cosmetics: Skins.Collection, skinAt: number, -- skins they own, and when they last asked to change one
	look: Survivor.Look, settings: { [string]: any }, changed: boolean, -- changed: on the menu, so it has to be saved from there
}
local all: { [Player]: Data } = {}

local function isAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	elseif game.CreatorType == Enum.CreatorType.Group then -- CreatorId is the group's number here, which is also some stranger's
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rank == 255
	end
	return game.CreatorId > 0 and player.UserId == game.CreatorId
end

-- World clock, weather, horde recap & Co-op Squads state
local worldDay = 1
local clockHour = 9.0 -- 0..24
local hordeEvery = 7
local pauseClock = false
local hoursPerSec = 24 / (60 * 60)
local currentWeather = "clear" -- "clear" | "ashstorm" | "blizzard" | "heatwave"
local nextWeatherShift = 0
ReplicatedStorage:SetAttribute("Weather", currentWeather)

local hordeStats = { active = false, day = 1, waves = 0, kills = 0, xp = 0, blocksLost = 0, byPlayer = {} :: { [number]: number } }

type Squad = { id: number, leader: number, members: { number }, pin: Vector3? }
local nextSquadId = 1
local squads: { [number]: Squad } = {}
local playerSquad: { [number]: number } = {}
local squadInvites: { [number]: { from: number, fromName: string, squadId: number, expires: number } } = {}

local function sameSquad(u1: number, u2: number): boolean
	local s1 = playerSquad[u1]
	return s1 ~= nil and s1 == playerSquad[u2]
end

local function squadPeers(player: Player): { Player }
	local sid = playerSquad[player.UserId]
	local sq = if sid then squads[sid] else nil
	if not sq then
		return {}
	end
	local out = {}
	for _, uid in sq.members do
		if uid ~= player.UserId then
			local p = Players:GetPlayerByUserId(uid)
			if p then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function squadPayloadFor(player: Player): any
	local sid = playerSquad[player.UserId]
	local sq = if sid then squads[sid] else nil
	local members = {}
	if sq then
		for _, uid in sq.members do
			local p = Players:GetPlayerByUserId(uid)
			if p then
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				table.insert(members, {
					userId = uid,
					name = p.Name,
					leader = uid == sq.leader,
					hp = if hum then math.round(hum.Health / math.max(1, hum.MaxHealth) * 100) else 0,
					x = if root then math.round(root.Position.X) else 0,
					z = if root then math.round(root.Position.Z) else 0,
				})
			end
		end
	end
	local inv = squadInvites[player.UserId]
	if inv and os.clock() > inv.expires then
		squadInvites[player.UserId] = nil
		inv = nil
	end
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= player and not sameSquad(player.UserId, p.UserId) then
			table.insert(others, { userId = p.UserId, name = p.Name })
		end
	end
	return {
		inSquad = sq ~= nil,
		isLeader = sq ~= nil and sq.leader == player.UserId,
		members = members,
		pin = if sq and sq.pin then { x = math.round(sq.pin.X), y = math.round(sq.pin.Y), z = math.round(sq.pin.Z) } else nil,
		invite = if inv then { from = inv.from, fromName = inv.fromName } else nil,
		others = others,
	}
end

local function syncSquadFor(player: Player)
	if not player.Parent then
		return
	end
	local sid = playerSquad[player.UserId]
	local sq = if sid then squads[sid] else nil
	player:SetAttribute("SquadPin", if sq and sq.pin then sq.pin else nil)
	Tell:FireClient(player, "squad", squadPayloadFor(player))
end

local function syncSquadAll(sid: number?)
	if sid and squads[sid] then
		for _, uid in squads[sid].members do
			local p = Players:GetPlayerByUserId(uid)
			if p then
				syncSquadFor(p)
			end
		end
	else
		for _, p in Players:GetPlayers() do
			syncSquadFor(p)
		end
	end
end

local function leaveSquad(player: Player)
	local uid = player.UserId
	local sid = playerSquad[uid]
	if not sid then
		return
	end
	playerSquad[uid] = nil
	local sq = squads[sid]
	if sq then
		local idx = table.find(sq.members, uid)
		if idx then
			table.remove(sq.members, idx)
		end
		if #sq.members == 0 then
			squads[sid] = nil
		else
			if sq.leader == uid then
				sq.leader = sq.members[1]
			end
			syncSquadAll(sid)
		end
	end
	syncSquadFor(player)
end
-- none until the first survivor goes in; it is theirs, and it is saved under their key while this server holds it.
local world = { state = "none", key = nil :: string?, host = 0, id = "", rules = Rules.clean(nil), lost = false,
	people = {} :: { [string]: any }, missed = 0 } -- people: the newest copy of each survivor here, saved with the world

local function syncClock()
	World.setDay(worldDay)
	ReplicatedStorage:SetAttribute("Day", worldDay)
	ReplicatedStorage:SetAttribute("ClockHour", math.floor(clockHour * 60 + 0.5) / 60)
	ReplicatedStorage:SetAttribute("HordeEvery", hordeEvery)
	ReplicatedStorage:SetAttribute("PauseClock", pauseClock)
end
syncClock()

local function say(player: Player, words: string, color: string?)
	Tell:FireClient(player, "say", words, color)
end

-- What is in their hands shows the skin of the stack it is.
local function showSkin(player: Player)
	local data = all[player]
	local held = player.Character and player.Character:FindFirstChild("Held")
	local stack = data and data.belt[data.held]
	if held and stack and held:GetAttribute("Item") == stack.id then
		held:SetAttribute("Skin", stack.skin)
	end
end

local function sync(player: Player)
	local data = all[player]
	if not data or data.dirty then
		return
	end
	data.dirty = true
	task.defer(function() -- one message however many things changed
		data.dirty = false
		Skins.stamp({ data.belt, data.bag })
		if player.Parent then
			showSkin(player)
			Tell:FireClient(player, "bag", Items.pack(data.belt), Items.pack(data.bag), data.queue)
		end
	end)
end

local function syncProg(player: Player)
	local data = all[player]
	if data and player.Parent then
		player:SetAttribute("Level", data.prog.level)
		player:SetAttribute("Dukes", data.prog.dukes)
		Tell:FireClient(player, "prog", data.prog)
	end
end

local function syncSkins(player: Player)
	local data = all[player]
	if data and player.Parent then
		Tell:FireClient(player, "skins", Skins.list(data.cosmetics))
	end
end

-- The one way to give somebody a skin for good, whatever it is for: from is "admin", "quest", "achievement" and so on.
-- False if they had it, if there is no such skin, or if it could not be saved.
local function unlockSkin(player: Player, id: string, from: string): boolean
	local data = all[player]
	if not data or data.save ~= "ready" or not Skins.unlock(data.cosmetics, id, from, DateTime.now().UnixTimestampMillis) then
		return false
	end
	data.changed = true
	syncSkins(player)
	return true
end

local function syncStatus(player: Player, data: Data)
	if not player.Parent then
		return
	end
	player:SetAttribute("Crouching", data.crouch)
	player:SetAttribute("Bleed", math.ceil(math.max(0, data.bleed)))
	player:SetAttribute("Infection", math.floor(math.clamp(data.infection, 0, 100) * 10) / 10)
	player:SetAttribute("BrokenLeg", math.ceil(math.max(0, data.brokenLeg)))
	player:SetAttribute("Bruise", math.ceil(data.bruise))
	player:SetAttribute("BuffCoffee", math.ceil(math.max(0, data.buffCoffee)))
	player:SetAttribute("BuffMask", math.ceil(math.max(0, data.buffMask)))
	player:SetAttribute("BuffSnack", math.ceil(math.max(0, data.buffSnack)))
	player:SetAttribute("BuffWarm", math.ceil(math.max(0, data.buffWarm)))
	player:SetAttribute("BuffCool", math.ceil(math.max(0, data.buffCool)))
end

-- Bruises take from the top of the health bar until they are treated or fade.
local BRUISES = 25
local function setBruise(player: Player, data: Data, to: number)
	data.bruise = math.clamp(to, 0, BRUISES)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = 100 - math.ceil(data.bruise)
	end
end
local function knocked(player: Player, data: Data, damage: number)
	if data.god or math.random() > 0.3 then
		return
	end
	if data.bruise <= 0 then
		say(player, "BRUISED! Less top health until you treat it or it fades", "red")
	end
	setBruise(player, data, data.bruise + damage * 0.35)
	syncStatus(player, data)
end

local function syncArmor(player: Player)
	local data = all[player]
	if data and player.Parent then
		Tell:FireClient(player, "armor", data.armor)
		if player.Character then
			Survivor.dress(player.Character, data.look, data.armor)
		end
	end
end

local function armorSummary(data: Data?): (number, string?)
	if not data then
		return 0, nil
	end
	local dr = 0
	local setCounts: { [string]: number } = {}
	for _, slot in Progression.ARMOR_SLOTS do
		local st = data.armor[slot]
		if st then
			local item = Items.ALL[st.id]
			if item and item.armorDR then
				local qScale = 1 + ((st.grade or 1) - 1) * 0.06
				dr += item.armorDR * qScale
			end
			if item and item.armorSet then
				setCounts[item.armorSet] = (setCounts[item.armorSet] or 0) + 1
			end
		end
	end
	local fullSet: string? = nil
	for setId, count in setCounts do
		if count >= 4 then
			fullSet = setId
			break
		end
	end
	return math.clamp(dr, 0, 0.72), fullSet
end

local function hasMod(stack: Items.Stack?, modId: string): boolean
	if not stack or not stack.mods then
		return false
	end
	return table.find(stack.mods, modId) ~= nil
end

local function clipMax(stack: Items.Stack, item: Items.Item): number
	local base = item.clip or 0
	return if hasMod(stack, "mod_extmag") then math.ceil(base * 1.5) else base
end

local function addXp(player: Player, amount: number, noShare: boolean?)
	local data = all[player]
	if not data or amount <= 0 then
		return
	end
	local engRank = data.prog.perks.engineer or 0
	local _, fullSet = armorSummary(data)
	local setXp = if fullSet == "scav" then 1.15 else 1.0
	local gained = math.max(1, math.floor(amount * (1 + engRank * 0.10) * setXp + 0.5))
	data.prog.xp += gained
	if hordeStats.active then
		hordeStats.xp += gained
	end
	local leveled = false
	while data.prog.xp >= Progression.xpForNext(data.prog.level) do
		data.prog.xp -= Progression.xpForNext(data.prog.level)
		data.prog.level += 1
		data.prog.points += 1
		leveled = true
	end
	if leveled then
		say(player, `LEVEL UP! Level {data.prog.level} (+1 Skill Point)`, "green")
	end
	syncProg(player)
	-- Co-op Squad nearby XP share (50% within 120 studs)
	if not noShare then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			for _, mate in squadPeers(player) do
				local mRoot = mate.Character and mate.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if mRoot and (mRoot.Position - root.Position).Magnitude <= 120 then
					addXp(mate, math.max(5, math.round(amount * 0.5)), true)
				end
			end
		end
	end
end

local function firstStep(player: Player, data: Data, id: string)
	if not data.prog.first[id] then
		data.prog.first[id] = true
		addXp(player, 25)
	end
end

local function nearStation(player: Player, stationName: string, upgradeReq: string?): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local params = OverlapParams.new()
	params.MaxParts = 140
	local parts = workspace:GetPartBoundsInRadius(root.Position, 18, params)
	for _, part in parts do
		local blk = Base.getBlock(part)
		if blk and blk.piece.station == stationName then
			if not upgradeReq or blk.upgradeMod == upgradeReq then
				return true
			end
		end
		if not upgradeReq then
			local _, def = Items.thing(part)
			if def and def.station == stationName then
				return true
			end
		end
	end
	return false
end

local function playerLootStage(player: Player, data: Data): number
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local region = if root then Gen.region(root.Position.X, root.Position.Z) else "forest"
	local stage = Progression.lootStage(data.prog.level, worldDay, region, data.prog.perks.looter or 0)
	local _, fullSet = armorSummary(data)
	if fullSet == "scav" then
		stage = math.floor(stage * 1.25)
	end
	return stage
end

-- Everyone looking into the same box sees the same thing.
local function show(thing: Instance, lootStage: number?)
	local _, def = Items.thing(thing)
	local store = World.inside(thing, lootStage)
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

-- Whoever is at the wheel has no free hands. Read from the seat itself, so every way out of it gives them back.
local function atWheel(player: Player): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and seat:IsA("VehicleSeat")
end

-- Others see a slide that stays back, or a tube without its rocket.
local function showEmpty(character: Model?, data: any, stack: Items.Stack?)
	local held = character and character:FindFirstChild("Held")
	if held and stack and Items.ALL[stack.id].ammo then
		held:SetAttribute("Empty", if (stack.clip or 0) < 1 and not data.infAmmo then true else nil)
	end
end

-- HANDS: the model is welded to the root; each client moves the weld, and IK brings the arms to it. ----------------------------------------
local function equip(player: Player)
	local data, character = all[player], player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or not character:GetAttribute("Survivor") then -- a Roblox avatar, for a moment, if they came in before our own body was made
		return
	end
	local stack = if atWheel(player) then nil else data.belt[data.held]
	local old = character:FindFirstChild("Held")
	if old and stack and old:GetAttribute("Item") == stack.id then
		if data.inHand ~= stack then -- another one of the same kind: what was begun with the last is off
			data.inHand, data.reloading, data.swing = stack, 0, nil
			old:SetAttribute("Reload", nil)
		end
		showEmpty(character, data, stack)
		return showSkin(player)
	end
	data.inHand, data.reloading, data.swing, data.aim = stack, 0, nil, false
	Holding.set(character, stack and stack.id)
	showSkin(player)
	showEmpty(character, data, stack)
end

-- Belt first for things you hold, bag for the rest. Whatever does not fit is returned.
local function give(player: Player, stack: Items.Stack): number
	local data = all[player]
	local item, n, left = Items.ALL[stack.id], stack.n, stack.n
	if item.uses or item.place or Items.count(data.belt, stack.id) > 0 then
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

-- May this survivor use and change what `owner` has built or owns? Themselves, their Roblox friends and their party may.
-- So may whoever's world it is, once the owner has left, or nobody could ever clear up after a guest.
local function trusted(player: Player, owner: number): boolean
	if owner == player.UserId or all[player].friends[owner] or sameSquad(player.UserId, owner) then
		return true
	end
	local other = Players:GetPlayerByUserId(owner)
	if not other then
		return world.host == player.UserId
	end
	return player.PartyId ~= "" and other.PartyId == player.PartyId
end

local function claimed(player: Player, at: Vector3): boolean
	return Base.claimed(at, function(owner)
		return trusted(player, owner)
	end)
end

-- For a first touch: in reach, and not through a wall.
local function reached(player: Player, thing: any): boolean
	return near(player, thing) ~= nil and World.sees(player.Character :: Model, thing)
end

local function whole(x: any, most: number): boolean
	return type(x) == "number" and x % 1 == 0 and x >= 1 and x <= most
end

-- NaN slips past every distance check, so anything a client sends as a coordinate goes through here.
local function finite(x: any): boolean
	return type(x) == "number" and math.abs(x) < 1e6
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
	local _, fullSet = armorSummary(data)
	local minerWear = if fullSet == "miner" then 1.25 else 1.0
	local uses = (Items.ALL[stack.id].uses :: number) * Progression.wearMult(stack.grade) * minerWear
	stack.wear = math.max(0, (stack.wear or 1) - 1 / uses)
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

-- Zombies and bandits both hear a noise and both feel a blast.
local function heard(at: Vector3, radius: number, player: Player)
	Zombies.alert(at, radius, player)
	Bandits.alert(at, radius, player)
end
local function blast(at: Vector3, radius: number, damage: number, player: Player?, knock: number): number
	return Zombies.blastArea(at, radius, damage, player, knock)
		+ Bandits.blastArea(at, radius, damage, player)
		+ Wildlife.blastArea(at, radius, damage, player)
end

-- One hit from a swing or a pellet, on whatever part the client says it struck.
local function strike(player: Player, stack: Items.Stack, part: any, at: any, cell: any, isPower: boolean?)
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
	local data = all[player]
	local _, fullSet = armorSummary(data)
	local qMult = Progression.damageMult(stack.grade)
	local minerMult = (1 + (if data then (data.prog.perks.miner or 0) * 0.18 else 0)) * (if fullSet == "miner" then 1.35 else 1)
	local brawlerMult = 1 + (if data then (data.prog.perks.brawler or 0) * 0.14 else 0)
	local marksmanMult = (1 + (if data then (data.prog.perks.marksman or 0) * 0.12 else 0)) * (if fullSet == "cmd" then 1.20 else 1)

	if humanoid and body then
		if not Players:GetPlayerFromCharacter(body) then
			local headshot = part.Name:find("^Head") ~= nil
			local perkMult = if item.ammo then marksmanMult else brawlerMult
			local powerMult = if isPower and not item.ammo then 1.75 else 1.0
			local weightMod = not item.ammo and hasMod(stack, "mod_weightedhead")
			local burnMod = not item.ammo and hasMod(stack, "mod_burningshaft")
			local modDmgMult = if weightMod then 1.15 else 1.0
			local isZ = Zombies.isZombie(body)
			local isB = Bandits.isBandit(body)
			local isW = Wildlife.isAnimal(body)
			local sneak = data ~= nil and data.crouch and (isZ and Zombies.isUnaware(body, player) or isB and Bandits.isUnaware(body))
			local sneakMult = if sneak then (if fullSet == "rogue" then 3.1 else 2.5) else 1
			local dmg = math.round((item.damage :: number) * qMult * perkMult * powerMult * modDmgMult * sneakMult * (if headshot then 2.0 else 1))
			if isZ then
				local radRem = hasMod(stack, "mod_radremover")
				local stunProc = weightMod and (isPower == true or math.random() < 0.35)
				local killed, hp, maxHp, zName = Zombies.hurt(body, player, dmg, headshot, part, at, gap, radRem, {
					power = isPower == true,
					burn = burnMod,
					stun = stunProc,
				})
				Tell:FireClient(player, "zHit", zName, hp, maxHp, headshot, killed, sneak)
				if killed then
					local baseXp = math.max(40, math.round(maxHp * 0.45))
					local mult = if headshot then 1.25 elseif sneak then 1.2 else 1.0
					addXp(player, math.round(baseXp * mult))
				end
			elseif isB then
				local killed, hp, maxHp, name = Bandits.hurt(body, player, dmg, headshot, gap)
				Tell:FireClient(player, "zHit", name, hp, maxHp, headshot, killed, sneak)
				if killed then
					addXp(player, if headshot then 90 else 70)
				end
			elseif isW then
				local killed, hp, maxHp, wName, drops, wxp = Wildlife.hurt(body, player, dmg, headshot, gap, stack.id)
				Tell:FireClient(player, "zHit", wName, hp, maxHp, headshot, killed, sneak)
				if killed then
					addXp(player, wxp)
					for _, st in drops do
						local left = give(player, st)
						if left > 0 then
							st.n = left
							World.drop(st, World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
						end
					end
				end
			end -- anyone else standing there is a trader
		end
		return
	end
	-- Voxel Terrain Digging
	if isTerrain and item.dig then
		-- the client names the cell it showed; it has to be the ground next to the point that was hit
		if typeof(cell) ~= "Vector3" or cell ~= cell:Floor() or ((cell + Vector3.one / 2) * 4 - at).Magnitude > 6 then
			return
		elseif claimed(player, at) then
			return say(player, "Another survivor's Base Marker protects this ground", "red")
		end
		local res = Dig.strike(cell, math.round(item.dig * qMult * minerMult), math.round((item.rock or item.dig) * qMult * minerMult))
		if res.hp == res.maxHp and not res.carved then
			if res.reason then
				say(player, res.reason, "red")
			end
			return
		end
		Tell:FireClient(player, "bHit", res.label, res.hp, res.maxHp)
		if res.carved then
			addXp(player, 8)
			Traders.dug(player, at)
			local found: { { any } } = if res.hard then { { "stone", 10 } } else { { "dirt", 1 }, { "stone", 2 } }
			if res.hard and math.random() < 0.2 then
				table.insert(found, { "scrap", math.random(4, 9) }) -- ore
			end
			for _, one in found do
				local left = give(player, { id = one[1], n = one[2] })
				if left > 0 then
					World.heap(one[1], left, World.ground(head.Position, { player.Character :: Instance }))
				end
			end
		end
		return
	end
	-- Damaging Player-Built Base Blocks
	if baseBlock then
		local dmg = math.round(((item :: any)[baseBlock.piece.made] or item.damage or 5) * qMult * minerMult)
		if not trusted(player, baseBlock.owner) then
			local piece = baseBlock.piece
			if piece.storage or piece.isBedroll or piece.isClaim or claimed(player, baseBlock.model:GetPivot().Position) then
				return say(player, "That belongs to another survivor", "red")
			end
			dmg = math.max(1, math.floor(dmg * 0.25)) -- so that nobody can wall somebody in for good
		end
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
	local power = math.round(((item :: any)[def.made :: string] or item.damage or 1) * qMult * minerMult)
	local came, broken = World.hurt(thing, def, power)
	if came > 0 then
		addXp(player, math.clamp(math.floor(came * 0.35), 2, 16))
		if (def.gives :: { any })[1] == "wood" then
			firstStep(player, data, "wood")
		end
		local left = give(player, { id = (def.gives :: { any })[1], n = came })
		if left > 0 then
			World.drop({ id = (def.gives :: { any })[1], n = left }, World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
		end
	end
	if broken then
		if thing.Name == "Stump" and math.random() < 0.35 then
			local left = give(player, Items.new("honey", 1))
			if left > 0 then
				World.drop(Items.new("honey", left), World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
			end
			say(player, "Found a Jar of Honey inside the stump!", "green")
		end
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
	syncProg(player)
	syncArmor(player)
	syncSkins(player)
	equip(player)
end

-- SAVING -----------------------------------------------------------------------------------------------------------------------------------
-- Not kept: loose things on the ground, zombies, airdrops and felled trees.
local function starter(data: Data)
	data.belt = { Items.new("woodclub", 1), Items.new("torch", 1), Items.new("bandage", 2), Items.new("can", 1), Items.new("water", 2) }
	data.bag, data.armor, data.held, data.queue = { Items.new("cloth", 4) }, {}, 1, {}
	data.prog, data.was = Progression.defaultState(), nil
end

local function packSurvivor(player: Player, data: Data): any
	local queue = {}
	for _, job in data.queue do
		table.insert(queue, { recipe = job.recipe, id = Items.RECIPES[job.recipe].id, left = job.left })
	end
	if world.key == `World_{player.UserId}` then
		data.home = { day = worldDay, clock = clockHour, every = hordeEvery, rules = world.rules }
	end
	local at = data.spot
	return {
		stamp = DateTime.now().UnixTimestampMillis,
		belt = Items.pack(data.belt), bag = Items.pack(data.bag), armor = data.armor, held = data.held, queue = queue, prog = data.prog,
		kills = player:GetAttribute("Kills"), trader = Traders.progress(player), home = data.home,
		-- none of these for someone who left while dead: they start again like any other respawn
		health = data.health, food = player:GetAttribute("Food"), water = player:GetAttribute("Water"),
		bleed = data.bleed, infection = data.infection, brokenLeg = data.brokenLeg, bruise = data.bruise,
		mask = data.buffMask, snack = data.buffSnack, coffee = data.buffCoffee,
		look = data.look, settings = data.settings, cosmetics = data.cosmetics,
		at = if at then { x = at.X, y = at.Y, z = at.Z, world = world.id } else nil,
	}
end

local function unpackSurvivor(player: Player, data: Data, saved: any)
	-- Added to what is there and never put in its place: the world's copy and their own may each know of a skin the other does not
	data.cosmetics = Skins.merge(data.cosmetics, Skins.clean(saved.cosmetics))
	data.belt, data.bag = Items.load(saved.belt, Items.BELT), Items.load(saved.bag, Items.BAG)
	data.held, data.home, data.was, data.stamp = saved.held, saved.home, saved, saved.stamp or 0
	data.armor, data.queue = {}, {}
	for slot, stack in saved.armor do
		if Items.ALL[stack.id] then
			data.armor[slot] = stack
		end
	end
	for _, job in saved.queue do
		local at: number? = job.recipe
		local id = Items.RENAMED[job.id] or job.id
		if not Items.RECIPES[job.recipe] or Items.RECIPES[job.recipe].id ~= id then -- the list has changed since
			at = nil
			for i, recipe in Items.RECIPES do
				at = at or if recipe.id == id then i else nil
			end
		end
		if at then
			table.insert(data.queue, { recipe = at, left = job.left, ends = workspace:GetServerTimeNow() + Items.RECIPES[at].seconds })
		end
	end
	local prog: any = Progression.defaultState()
	for key, value in saved.prog do
		if type(value) == "table" then
			for name, rank in value do
				prog[key][name] = rank
			end
		else
			prog[key] = value
		end
	end
	if not saved.prog.first then -- saved before there were first steps: they know the game already
		for _, step in Progression.FIRST_STEPS do
			prog.first[step[1]] = true
		end
	end
	data.prog = prog
	data.look, data.settings = Survivor.clean(saved.look), Rules.pick(Rules.SETTINGS, saved.settings)
	player:SetAttribute("Kills", saved.kills)
	data.lostJob = not Traders.setProgress(player, saved.trader)
end

local function showHome(player: Player, data: Data)
	local home = data.home
	player:SetAttribute("SaveState", data.save)
	player:SetAttribute("SavedRules", if home and home.rules then Rules.words(home.rules) else nil)
	player:SetAttribute("SavedDay", home and home.day)
	player:SetAttribute("SavedHours", home and Rules.hoursToHorde(home.day, home.clock, home.every))
end

local leaving: { [string]: { record: any } } = {} -- gone, but not written yet

-- Runs when somebody joins, and again when they press play if it did not work the first time.
local function readSurvivor(player: Player, data: Data): string
	while data.save == "loading" do
		task.wait(0.1)
	end
	if data.save == "ready" then
		return "ready"
	end
	data.save = "loading"
	showHome(player, data)
	local key = `User_{player.UserId}`
	local status, saved = Save.load(key)
	if all[player] ~= data then
		Save.write(key, nil, true) -- they left while it loaded
		return "failed"
	end
	local id = tostring(player.UserId)
	if status == "ready" and leaving[id] then -- they left this very server during an outage, and what it remembers is newer
		saved, leaving[id] = leaving[id].record or saved, nil
	end
	if saved then
		local ok, err = pcall(unpackSurvivor, player, data, saved)
		if not ok then -- leave the save alone rather than write over what could not be read
			warn(`Could not read {key}: {err}`)
			Save.write(key, nil, true)
			starter(data)
			status = "failed"
		end
	end
	data.save = status
	player:SetAttribute("Look", HttpService:JSONEncode(data.look))
	player:SetAttribute("Settings", HttpService:JSONEncode(data.settings))
	syncArmor(player)
	showHome(player, data)
	DO.sync(player, data)
	Tell:FireClient(player, "held", data.held)
	return status
end

-- build 2: pieces have mounts and may stand off the whole grid. Older bases load as they are: whole numbers and no mounts.
local function packWorld(): any
	return {
		id = world.id, rules = world.rules, day = worldDay, clock = clockHour, horde = Zombies.isHorde(),
		build = 2, dug = Dig.snapshot(), base = Base.snapshot(), power = Electricity.snapshot(), vehicles = Vehicles.snapshot(), things = World.snapshot(),
		people = world.people, roadside = Roadside.gone,
	}
end

local NO_SAVES = "Your saves could not be reached. Press again to play without saving"

-- Opens the world of the first survivor in. Answers why not, if it cannot.
local function openWorld(player: Player, data: Data, sent: any, erase: any): string?
	local here = Shared.here
	local key = if here then `Shared_{here.id}` else `World_{player.UserId}`
	local status, saved = "failed", nil :: any
	if here or data.save == "ready" then
		status, saved = Save.load(key)
	end
	if here and status ~= "ready" then -- never played unsaved: everybody who came in after would lose it too
		return if status == "locked" then `{here.name} is just starting up again. Try again in a minute` else `{here.name} could not be reached. Try again in a minute`
	elseif status == "locked" then -- others still play in it, or that server is about to close
		if type(saved) == "string" and saved ~= "" and saved ~= game.JobId then
			local options = Instance.new("TeleportOptions")
			options.ServerInstanceId = saved
			local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, options)
			if ok then
				return "Your world is open on another server. Taking you there. If nothing happens, try again in a minute"
			end
			warn(`Could not send {player.UserId} to their world: {err}`)
		end
		return "Your world is still open on another server. Try again in a minute"
	elseif status == "failed" and not data.unsaved then
		data.unsaved = true
		return NO_SAVES
	end
	if saved and sent ~= nil and erase ~= true then
		Save.write(key, nil, true)
		data.home = { day = saved.day, clock = saved.clock, every = saved.rules.every, rules = Rules.clean(saved.rules) }
		showHome(player, data)
		return `You already have a world, on day {saved.day}. Press START again to erase it`
	end
	world.key, world.host = if status == "ready" then key else nil, if here then 0 else player.UserId
	world.people = {}
	if saved and sent == nil then
		local ok, err = pcall(function()
			world.id, world.rules, worldDay, clockHour = saved.id, Rules.clean(if here then here.rules else saved.rules), saved.day, saved.clock
			Roadside.open(saved)
			Dig.restore(saved.dug)
			Base.restore(saved.base)
			Electricity.restore(saved.power)
			Vehicles.restore(saved.vehicles)
			World.restore(saved.things)
			local people = {}
			for id, record in saved.people or {} do
				table.insert(people, { id = id, record = record })
			end
			table.sort(people, function(a, b) return a.record.stamp > b.record.stamp end)
			for i = 1, math.min(#people, Players.MaxPlayers) do -- guests from longer ago are dropped
				world.people[people[i].id] = people[i].record
			end
		end)
		if not ok then
			warn(`Could not open {key}: {err}`)
			Save.write(key, nil, true)
			world.key, world.state = nil, "broken"
			return nil
		end
	else
		world.id, world.rules, worldDay, clockHour = HttpService:GenerateGUID(false), Rules.clean(if here then here.rules else sent), 1, 7
		if saved then
			starter(data)
			player:SetAttribute("Kills", 0)
			data.lostJob = not Traders.setProgress(player, { tier = 1, inTier = 0, total = 0 })
		end
	end
	hordeEvery, hoursPerSec = world.rules.every, 24 / (world.rules.length * 60)
	Zombies.setRules(world.rules)
	Bandits.setRules(world.rules)
	World.setRefill(world.rules.loot)
	syncClock()
	if saved and sent == nil and saved.horde then
		Zombies.setHorde(true) -- from its first wave
	end
	return nil
end

local function enter(player: Player, data: Data, sent: any, erase: any): string?
	local here = Shared.here
	if here then
		sent, erase = nil, nil -- its rules are on the list, and nobody can erase it
	end
	local status = readSurvivor(player, data)
	if status == "locked" then
		return "Your survivor is still being saved on another server. Try again in a moment"
	elseif status == "failed" and not data.unsaved then
		data.unsaved = true
		return NO_SAVES
	end
	while world.state == "loading" do
		task.wait(0.1)
	end
	if all[player] ~= data then
		return "Gone"
	end
	local joined = world.state == "running"
	if world.state == "none" then
		world.state = "loading"
		local why = openWorld(player, data, sent, erase)
		if world.state == "loading" then
			world.state = if why then "none" else "running"
		end
		if why then
			return why
		end
		ReplicatedStorage:SetAttribute("WorldRunning", world.state == "running")
	end
	if world.state == "broken" then
		return "This world could not be opened. It was left as it was. Rejoin to try again"
	elseif all[player] ~= data then
		return "Gone"
	end
	-- The last save may have written the world but not the survivor. The world then has the newer copy.
	local kept = world.people[tostring(player.UserId)]
	if kept and world.key and data.save == "ready" and kept.stamp > data.stamp then
		local older, look, settings = data.was, data.look, data.settings
		local ok, err = pcall(unpackSurvivor, player, data, kept)
		if not ok then
			warn(`Could not read the world's copy of {player.UserId}: {err}`)
			if older then
				unpackSurvivor(player, data, older)
			else
				starter(data)
			end
		elseif data.changed then
			data.look, data.settings = look, settings
		end
		Tell:FireClient(player, "held", data.held)
	end
	if here or joined and world.host ~= player.UserId then
		local host = Players:GetPlayerByUserId(world.host)
		say(player, `You joined {if here then here.name elseif host then `{host.DisplayName}'s world` else "a world that was already running"}, on day {worldDay}`)
		if not (data.was and data.was.at and data.was.at.world == world.id) then
			data.spared = os.clock() + 600
		end
	end
	if joined and sent ~= nil then
		say(player, "This world was already running, so its own rules stay")
	end
	if data.save ~= "ready" or not world.key then
		say(player, "This world is not being saved", "red")
	end
	if data.lostJob then
		data.lostJob = nil
		say(player, "Your trader job can't be finished any more, so it was cancelled. Ask any trader for a new one", "red")
	end
	return nil
end

-- Moves a body far away. It is held there until the ground around it has reached the player, or they would fall through.
local function carry(player: Player, character: Model, to: CFrame)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	root.Anchored = true
	Guard.move(player, character, to)
	pcall(function()
		player:RequestStreamAroundAsync(to.Position, 6)
	end)
	root.Anchored = false
	Guard.move(player, character, to)
	Tell:FireClient(player, "face", to.LookVector)
end

-- Somebody already in this world that they came with: a friend, the same party, or one of them joined the other.
local function partner(player: Player): Vector3?
	for other, data in all do
		if other ~= player and data.playing and data.spot
			and (player.PartyId ~= "" and other.PartyId == player.PartyId or player.FollowUserId == other.UserId or other.FollowUserId == player.UserId or all[player].friends[other.UserId]) then
			return data.spot
		end
	end
	return nil
end

-- For a survivor with no place in this world: their bedroll, or a new start beside some road.
local function start(player: Player, character: Model, died: Vector3?)
	local bed = Base.getBedroll(player)
	if bed then
		carry(player, character, CFrame.new(bed + Vector3.new(0, 3.5, 0)))
		return say(player, if died then "Respawned at your Bedroll" else "You wake up at your Bedroll", "green")
	end
	local others = {}
	for other, data in all do
		if other ~= player and data.playing and data.spot then
			table.insert(others, data.spot)
		end
	end
	local to = Starts.pick(others, died or partner(player), died == nil)
	if to then
		carry(player, character, to)
	end
end

-- Puts a loaded survivor back how and where they were.
local function wake(player: Player, data: Data)
	local was, character = data.was, player.Character
	data.was = nil
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	elseif not was or not was.health then
		return start(player, character)
	end
	player:SetAttribute("Food", was.food)
	player:SetAttribute("Water", was.water)
	setBruise(player, data, was.bruise or 0)
	humanoid.Health = was.health
	data.bleed, data.infection, data.brokenLeg = was.bleed, was.infection, was.brokenLeg
	data.buffMask, data.buffSnack, data.buffCoffee = was.mask or was.vitamins, was.snack or was.steroids, was.coffee -- the second names are from older saves
	syncStatus(player, data)
	if was.at and was.at.world == world.id then
		-- the way they looked is not saved, so they look north
		carry(player, character, CFrame.new(was.at.x, was.at.y + 0.5, was.at.z))
	else
		start(player, character)
	end
end

function DO.play(player, data, sent, erase)
	if data.playing then -- back from a look at the menu
		return Tell:FireClient(player, "playing")
	elseif data.entering then
		return
	end
	data.entering = true
	local why = enter(player, data, sent, erase)
	if not why then
		wake(player, data)
		Base.syncMarkers(player)
		World.showBag(player)
		data.playing = true
		DO.sync(player, data)
	end
	data.entering = false
	if player.Parent then
		Tell:FireClient(player, if why then "refused" else "playing", why)
	end
end

local NO_WAY = "Could not get there. Try again in a moment"

-- To one of the listed servers, or from one of those back to their own world.
function DO.server(player, data, id)
	local entry = Servers.find("id", id)
	if data.entering or id ~= nil and not entry then
		return
	elseif entry and entry == Shared.here then
		return DO.play(player, data)
	end
	data.entering = true -- until they are gone: Roblox refuses a second try while the first is under way
	if Shared.send(player, entry) then
		task.wait(30)
	end
	if data.entering and all[player] == data then
		data.entering = false
		Tell:FireClient(player, "refused", NO_WAY)
	end
end

TeleportService.TeleportInitFailed:Connect(function(player, result)
	local data = all[player]
	if data then
		data.entering = false
		Tell:FireClient(player, "refused", if result == Enum.TeleportResult.GameFull then "That server is full. Pick another one" else NO_WAY)
	end
end)

-- Somebody still on the menu can only have changed their looks or settings. Writing nothing keeps their key theirs.
local function survivorRecord(player: Player, data: Data): any
	if data.save ~= "ready" then
		return nil -- what could not be read is never written over
	elseif data.playing then
		return packSurvivor(player, data)
	elseif data.changed then
		if data.was then -- where and how they were stays as it was saved
			data.was.look, data.was.settings, data.was.cosmetics = data.look, data.settings, data.cosmetics
		end
		return data.was or packSurvivor(player, data)
	end
	return nil
end

-- Nil if there is no world to save here.
local function writeWorld(release: boolean?): boolean?
	local key = world.key
	if not key or world.lost then
		return nil
	elseif not Save.owns(key) then
		world.lost = true
		if not Save.closing then
			Tell:FireAllClients("say", "This world was opened on another server. It is no longer saved here", "red")
		end
		return nil
	end
	local packed, record = true, nil
	if world.state == "running" then
		packed, record = pcall(packWorld)
		if not packed then
			warn(`Could not pack {key}: {record}`)
			record = nil
		end
	end
	return Save.write(key, record, release) and packed
end

-- One save of everything. All of it is packed in the same moment, so an item is in a box or in a bag and never in both.
-- The world goes first, with a copy of every survivor. If it does not get through, the survivors keep their older save as
-- well (three times at most: then losing hours is worse than an item in two places). True if all of it was written.
local function saveAll(release: boolean?): boolean
	type Job = { record: any, release: boolean, player: Player? }
	local jobs: { [string]: Job } = {}
	for player, data in all do
		local id = tostring(player.UserId)
		if Save.owns(`User_{id}`) then
			local ok, record = pcall(survivorRecord, player, data)
			if not ok then
				warn(`Could not pack {id}: {record}`)
				record = nil
			end
			jobs[id] = { record = record, release = release == true, player = player }
			if record and data.playing and world.key then
				world.people[id] = record
			end
		elseif data.save == "ready" and data.playing and not Save.closing then
			data.save = "lost"
			say(player, "Your survivor was opened on another server. It is no longer saved here", "red")
		end
	end
	for id, gone in leaving do
		jobs[id] = { record = gone.record, release = true }
	end
	local worldOk = writeWorld(release)
	world.missed = if worldOk == false then world.missed + 1 else 0
	local waiting, allOk = 0, worldOk ~= false
	for id, job in jobs do
		waiting += 1
		task.spawn(function()
			local hold = worldOk == false and world.missed < 3
			local ok = Save.write(`User_{id}`, if hold then nil else job.record, job.release and not (hold and not Save.closing))
			allOk = allOk and ok
			if job.player then
				job.player:SetAttribute("SaveTrouble", not ok or worldOk == false)
			elseif not hold and (ok or not Save.owns(`User_{id}`)) and leaving[id] and leaving[id].record == job.record then
				leaving[id] = nil
				if world.people[id] == job.record then
					world.people[id] = nil
				end
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	return allOk
end

-- One round at a time. Asking while one runs gets you the next one, and everybody who asked meanwhile shares it.
local begun, saving, healthy = 0, false, true
local function saveRound(release: boolean?)
	local mine = begun + 1
	while saving do
		task.wait(0.05)
	end
	if begun >= mine and not release then
		return
	end
	begun += 1
	saving = true
	local ran, ok = pcall(saveAll, release)
	if not ran then
		warn(`Saving stopped: {ok}`)
	end
	healthy = ran and ok
	saving = false
end

function DO.look(player, data, sent)
	data.look, data.changed = Survivor.clean(sent), true
	if player.Character then
		Survivor.dress(player.Character, data.look, data.armor)
	end
end

function DO.settings(_, data, sent)
	data.settings, data.changed = Rules.pick(Rules.SETTINGS, sent), true
end

task.spawn(function()
	while true do
		task.wait(if game:GetService("ServerStorage"):GetAttribute("TestSaves") == "mock" then 4 elseif healthy then Save.EVERY else 10)
		saveRound()
	end
end)

task.spawn(function()
	while true do
		if world.state == "running" then
			Shared.report(worldDay)
		end
		Shared.read()
		task.wait(Shared.EVERY)
	end
end)

game:BindToClose(function()
	local started = os.clock()
	Save.closing = true
	if world.state == "running" then
		task.spawn(Shared.report, worldDay)
	end
	repeat
		saveRound(true)
		task.wait(0.1)
	until healthy and not next(leaving) or os.clock() - started > 20 -- a round can take 8 seconds, and Roblox waits 30
end)

function DO.hold(player, data, place)
	if whole(place, Items.BELT) then
		data.held = place
		equip(player)
	end
end

function DO.sprint(_, data, on)
	data.sprint = on == true and data.brokenLeg <= 0
	if data.sprint then
		data.aim = false
		if data.crouch then
			data.crouch = false
		end
	end
end

function DO.crouch(player, data, on)
	data.crouch = on == true
	if data.crouch then
		data.sprint = false
	end
	player:SetAttribute("Crouching", data.crouch)
end

function DO.aim(player, data, on)
	data.aim = on == true
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held then
		held:SetAttribute("Aim", data.aim)
	end
	if data.aim then
		data.sprint = false
	end
end

function DO.take(player, _, thing)
	local stack = if reached(player, thing) then World.taken(thing) else nil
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
	if not reached(player, thing) then
		return
	end
	if thing:GetAttribute("Locked") == true then
		local hasPick = Items.count(data.bag, "lockpick") + Items.count(data.belt, "lockpick") > 0
		if not hasPick then
			return say(player, "LOCKED! Craft Lockpicks or throw a Timed Charge (C4) to breach it", "red")
		end
		local skill = (data.prog.perks.looter or 0) + (data.prog.perks.engineer or 0)
		local unlocked, broke, msg = Sleepers.tryLockpick(thing, skill)
		if broke then
			if Items.remove(data.bag, "lockpick", 1) == 0 then
				Items.remove(data.belt, "lockpick", 1)
			end
			sync(player)
			heard(thing:GetPivot().Position, 20, player)
			return say(player, msg, "red")
		end
		if not unlocked then
			return say(player, msg, "red")
		end
		say(player, msg, "green")
		addXp(player, 25)
	end
	local owner = thing:GetAttribute("Owner") or thing:GetAttribute("OwnerId")
	if owner and not trusted(player, owner) then
		return say(player, "That belongs to another survivor", "red")
	end
	local yours = thing:GetAttribute("Dropped") or thing:GetAttribute("BaseBlock") or thing:GetAttribute("Vehicle")
	local fresh = not yours and not thing:GetAttribute("Searched")
	local bonus = (thing:GetAttribute("StashBonus") :: number?) or 0
	local stage = playerLootStage(player, data) + bonus
	if World.inside(thing, stage) then
		if fresh then
			World.bonusMag(thing, (data.prog.perks.engineer or 0) * 0.04)
		end
		data.open = thing
		show(thing, stage)
		if fresh then
			addXp(player, 10)
			firstStep(player, data, "search")
		end
	end
end

function DO.station(player, _, thing)
	if not reached(player, thing) then
		return
	end
	local _, def = Items.thing(thing)
	if def and def.station then
		Tell:FireClient(player, "station", def.station)
	end
end

function DO.perk(player, data, perkId)
	if type(perkId) ~= "string" then
		return
	end
	local def = Progression.PERKS[perkId]
	if not def then
		return
	end
	local cur = data.prog.perks[perkId] or 0
	if data.prog.points < 1 then
		return say(player, "No skill points available", "red")
	end
	if cur >= def.maxRank then
		return say(player, `{def.name} is already max rank`)
	end
	data.prog.points -= 1
	data.prog.perks[perkId] = cur + 1
	say(player, `Upgraded {def.name} to Rank {cur + 1}/{def.maxRank}`, "green")
	syncProg(player)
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
	if item.armorSlot then
		local slotName = item.armorSlot
		local prev = data.armor[slotName]
		data.armor[slotName] = stack
		list[place] = prev
		sync(player)
		syncArmor(player)
		local dr, fullSet = armorSummary(data)
		local bonusMsg = if fullSet then ` — 4/4 {Progression.ARMOR_SETS[fullSet].name} ACTIVE!` else ""
		say(player, `Equipped {item.name} (Armor DR: {math.round(dr * 100)}%{bonusMsg})`, "green")
		return
	end
	if item.modEffect then
		local target = data.belt[data.held]
		local tItem = target and Items.ALL[target.id]
		if not target or not tItem or not tItem.uses then
			return say(player, "Hold a weapon or tool in your belt first to install this mod", "red")
		end
		local maxSlots = Progression.modSlots(target.grade)
		target.mods = target.mods or {}
		if table.find(target.mods :: { string }, stack.id) then
			return say(player, `{item.name} is already installed on {tItem.name}`, "red")
		end
		if #(target.mods :: { string }) >= maxSlots then
			return say(player, `{tItem.name} (Q{target.grade or 1}) only has {maxSlots} mod slot(s)`, "red")
		end
		table.insert(target.mods :: { string }, stack.id)
		stack.n -= 1
		if stack.n <= 0 then
			list[place] = nil
		end
		sync(player)
		say(player, `Installed {item.name} onto {tItem.name}`, "green")
		return
	end
	if type(item.mag) == "string" then -- on a gun, mag is where the hand goes to reload
		local magId = item.mag
		stack.n -= 1
		if stack.n <= 0 then
			list[place] = nil
		end
		data.prog.mags[magId] = (data.prog.mags[magId] or 0) + 1
		local rank = data.prog.mags[magId]
		say(player, `Read {Progression.magazineName(magId)} (Rank {rank})`, "green")
		Tell:FireClient(player, "used", stack.id)
		addXp(player, 35)
		sync(player)
		equip(player)
		return
	end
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
		local hasEffect = (item.food ~= nil) or (item.water ~= nil) or (item.buff ~= nil)
			or (item.cureBleed and (data.bleed > 0 or data.bruise > 0))
			or (item.cureInfect ~= nil and data.infection > 0)
			or (item.cureLeg and data.brokenLeg > 0)
			or (item.health ~= nil and humanoid.Health < humanoid.MaxHealth)
		if not hasEffect then
			if item.cureLeg then
				return say(player, "Your legs are fine")
			elseif item.cureInfect then
				return say(player, "You are not infected")
			end
			return say(player, "You don't need that right now")
		end
		stack.n -= 1
		if stack.n == 0 then
			list[place] = nil
		end
		feed(player, "Food", item.food)
		feed(player, "Water", item.water)
		if item.cureBleed then
			data.bleed = 0
			setBruise(player, data, data.bruise - (item.health or 0) * 0.4)
		end
		if item.health then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + item.health)
		end
		if item.cureInfect then
			data.infection = math.max(0, data.infection - item.cureInfect)
		end
		if item.cureLeg then
			data.brokenLeg = 0
		end
		if item.buff == "coffee" then
			data.buffCoffee = math.max(data.buffCoffee, item.buffDur or 180)
		elseif item.buff == "mask" then
			data.buffMask = math.max(data.buffMask, item.buffDur or 180)
		elseif item.buff == "snack" then
			data.buffSnack = math.max(data.buffSnack, item.buffDur or 120)
		elseif item.buff == "warm" then
			data.buffWarm = math.max(data.buffWarm, item.buffDur or 180)
		elseif item.buff == "cool" then
			data.buffCool = math.max(data.buffCool, item.buffDur or 240)
		end
		syncStatus(player, data)
		say(player, item.said, "green")
		Tell:FireClient(player, "used", stack.id)
	end
	sync(player)
	equip(player)
end

function DO.unequipArmor(player, data, slotName)
	if type(slotName) ~= "string" then
		return
	end
	local piece = data.armor[slotName]
	if not piece then
		return
	end
	local left = Items.add(data.bag, piece, Items.BAG)
	if left > 0 then
		return say(player, "No room in your bag to unequip armor", "red")
	end
	data.armor[slotName] = nil
	sync(player)
	syncArmor(player)
	say(player, `Unequipped {Items.ALL[piece.id].name}`)
end

function DO.removeMod(player, data, modIndex)
	local target = data.belt[data.held]
	if not target or not target.mods or type(modIndex) ~= "number" then
		return
	end
	local modId = target.mods[modIndex]
	if not modId then
		return
	end
	local left = Items.add(data.bag, Items.new(modId, 1), Items.BAG)
	if left > 0 then
		return say(player, "No room in your bag to remove mod", "red")
	end
	table.remove(target.mods, modIndex)
	sync(player)
	say(player, `Removed {Items.ALL[modId].name}`)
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
	if recipe.magReq then
		local magId, req = recipe.magReq[1] :: string, recipe.magReq[2] :: number
		local have = data.prog.mags[magId] or 0
		if have < req then
			return say(player, `Requires {Progression.magazineName(magId)} Rank {req} (you have {have})`, "red")
		end
	end
	if recipe.station and not nearStation(player, recipe.station, recipe.stationUpgrade) then
		local stName = if recipe.station == "cementmixer" then "Cement Mixer" elseif recipe.station == "chemstation" then "Chemistry Station" else (recipe.station:sub(1, 1):upper() .. recipe.station:sub(2))
		if recipe.stationUpgrade == "pot" then
			return say(player, `Stand near a Campfire upgraded with a Cooking Pot to craft this`, "red")
		elseif recipe.stationUpgrade == "crucible" then
			return say(player, `Stand near a Forge upgraded with a Crucible to craft this`, "red")
		end
		return say(player, `Stand near a {stName} to craft this`, "red")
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
	local speedMult = 1 + (data.prog.perks.engineer or 0) * 0.15
	local secs = math.max(0.5, recipe.seconds / speedMult)
	table.insert(data.queue, { recipe = index, left = amount, ends = workspace:GetServerTimeNow() + secs })
	sync(player)
	equip(player)
end

-- A swing opens a short window in which one hit may land.
function DO.swing(player, data, n)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	local stamina = player:GetAttribute("Stamina") or 0
	local gripMult = if hasMod(stack, "mod_grip") then 0.82 else 1.0
	local effort = if item and item.effort then item.effort * math.max(0.42, (1 - (data.prog.perks.brawler or 0) * 0.08) * gripMult) else 0
	if not stack or not item or not item.effort or stack.wear == 0 or now < data.ready or stamina < effort or item.tank and not data.infAmmo and (stack.fuel or 0) < 1 then
		return
	end
	data.ready = now + (item.seconds :: number) * 0.85 * gripMult
	data.tired = now + 0.9
	data.swing = stack
	data.swingPower = false
	player:SetAttribute("Stamina", stamina - effort)
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held then
		held:SetAttribute("Power", nil)
		held:SetAttribute("Swings", if whole(n, 1e6) then n else 0)
		held:SetAttribute("Swing", workspace:GetServerTimeNow())
	end
end

function DO.powerSwing(player, data)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	local stamina = player:GetAttribute("Stamina") or 0
	local gripMult = if hasMod(stack, "mod_grip") then 0.82 else 1.0
	local effort = if item and item.effort then item.effort * 1.85 * math.max(0.42, (1 - (data.prog.perks.brawler or 0) * 0.08) * gripMult) else 0
	if not stack or not item or not item.effort or item.ammo or item.tank or stack.wear == 0 or now < data.ready or stamina < effort then
		return
	end
	data.ready = now + (item.seconds :: number) * 1.15 * gripMult
	data.tired = now + 1.25
	data.swing = stack
	data.swingPower = true
	player:SetAttribute("Stamina", stamina - effort)
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held then
		held:SetAttribute("Power", true)
		held:SetAttribute("Swing", workspace:GetServerTimeNow())
	end
end

function DO.hit(player, data, part, at, cell, _powerFlag)
	local stack = data.swing
	if stack and stack == data.belt[data.held] and os.clock() < data.ready + 0.7 then
		local isPower = data.swingPower == true
		data.swing = nil
		data.swingPower = false
		local drill = Items.ALL[stack.id].tank ~= nil
		if drill and not data.infAmmo then
			stack.fuel = math.max(0, (stack.fuel or 0) - 1)
		end
		wearDown(player, stack)
		strike(player, stack, part, at, cell, isPower)
		if typeof(at) == "Vector3" and at.Magnitude < 1e5 then
			heard(at, if drill then 72 elseif isPower then 34 else 24, player)
			if drill then
				Zombies.addHeat(at, 1.4, player)
			end
		end
	end
end

function DO.shoot(player, data, hits)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	if not stack or not item or not item.ammo or (not data.infAmmo and (stack.clip or 0) < 1) or stack.wear == 0 or now < data.ready or data.reloading > 0 or type(hits) ~= "table" then
		return
	end
	local gripMult = if hasMod(stack, "mod_grip") then 0.85 else 1.0
	data.ready = now + (item.seconds :: number) * 0.8 * gripMult
	if not data.infAmmo then
		stack.clip = (stack.clip :: number) - 1
	end
	showEmpty(player.Character, data, stack)
	wearDown(player, stack)
	if item.explosive then
		local hit = hits[1]
		local impactPos: Vector3? = if type(hit) == "table" and typeof(hit[2]) == "Vector3" then hit[2] else nil
		local eye = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
		if impactPos and eye and finite(impactPos.Magnitude) and (impactPos - eye.Position).Magnitude <= (item.reach :: number) + 5 then
			local seen = RaycastParams.new()
			seen.FilterDescendantsInstances = { player.Character :: Instance }
			local wall = workspace:Raycast(eye.Position, impactPos - eye.Position, seen)
			impactPos = if wall then wall.Position else impactPos -- it goes off at the first thing in its way
			local qMult = Progression.damageMult(stack.grade)
			local marksmanMult = 1 + (data.prog.perks.marksman or 0) * 0.12
			local rDmg = math.round((item.damage :: number) * qMult * marksmanMult)
			Tell:FireAllClients("boom", impactPos, "rocket")
			heard(impactPos, 230, player)
			Zombies.addHeat(impactPos, 18, player)
			local kills = blast(impactPos, 24, rDmg, player, 185)
			if kills > 0 then
				addXp(player, kills * 55)
			end
			local breached = Sleepers.breachNear(impactPos, 14)
			if breached > 0 then
				say(player, `Rocket blasted open {breached} Locked Safe(s)!`, "green")
			end
		end
	else
		for i = 1, item.pellets :: number do
			local hit = hits[i]
			if type(hit) == "table" then
				strike(player, stack, hit[1], hit[2])
			end
		end
	end
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if head then
		local suppressed = hasMod(stack, "mod_suppressor")
		local baseNoise = if item.silent then 14 elseif stack.id == "pistol" then 110 elseif stack.id == "shotgun" then 145 else 175
		local noise = if suppressed then math.max(18, math.floor(baseNoise * 0.25)) else baseNoise
		heard(head.Position, noise, player)
		local heatAmt = if item.silent then 0.8 elseif suppressed then 1.4 else 5.5
		Zombies.addHeat(head.Position, heatAmt, player)
	end
	for other in all do
		if other ~= player then
			Tell:FireClient(other, "shot", player.Character, stack.id)
		end
	end
end

-- Only for the eye: lets everyone else see a throw, a bite or a bandage from its start.
function DO.gesture(player, _, name)
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held and type(name) == "string" and Moves.GESTURES[name] then
		held:SetAttribute("Move", name)
		held:SetAttribute("MoveAt", workspace:GetServerTimeNow())
	end
end

function DO.throw(player, data, origin, dir)
	local stack, now = data.belt[data.held], os.clock()
	local item = stack and Items.ALL[stack.id]
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not stack or not item or not item.throwable or not head or now < data.ready then
		return
	end
	if typeof(dir) ~= "Vector3" or not finite(dir.Magnitude) or dir.Magnitude < 0.05 then
		return
	end
	data.ready = now + 0.8
	local kind = item.throwable
	if not data.infAmmo then
		stack.n -= 1
		if stack.n <= 0 then
			data.belt[data.held] = nil
		end
		sync(player)
		equip(player)
	end

	local startPos = if typeof(origin) == "Vector3" and (origin - head.Position).Magnitude < 8 then origin else head.Position + dir.Unit * 2.2
	local proj = Instance.new("Part")
	proj.Name = "Thrown_" .. kind
	proj.CustomPhysicalProperties = PhysicalProperties.new(2, 1, 0.15, 10, 1) -- lands and stays, a ball rolled off down the hill
	proj.Size = Vector3.new(0.75, 0.75, 0.75)
	proj.CFrame = CFrame.new(startPos)
	proj.CanCollide = true
	proj.Transparency = 1
	local shown = World.prop(stack.id)
	shown:PivotTo(proj.CFrame)
	for _, piece in shown:GetDescendants() do
		if piece:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = proj, piece, piece
			piece.Anchored = false
		end
	end
	shown.Parent = proj
	proj.Parent = workspace
	proj.AssemblyAngularVelocity = head.CFrame.RightVector * -9
	proj.AssemblyLinearVelocity = dir.Unit * 72 + Vector3.new(0, 15, 0)

	local spark = Instance.new("ParticleEmitter")
	spark.Texture = "rbxasset://textures/particles/fire_main.dds"
	spark.Color = ColorSequence.new(Color3.fromRGB(255, 196, 80), Color3.fromRGB(220, 68, 22))
	spark.LightEmission = 1
	spark.Size = NumberSequence.new(0.28, 0.05)
	spark.Lifetime = NumberRange.new(0.15, 0.3)
	spark.Rate = 40
	spark.Speed = NumberRange.new(1, 3)
	spark.Parent = proj

	if kind == "molotov" then
		local triggered = false
		local function ignite(atPos: Vector3)
			if triggered then
				return
			end
			triggered = true
			if proj.Parent then
				proj:Destroy()
			end
			local groundPos = World.ground(atPos + Vector3.new(0, 3, 0), { player.Character :: Instance })
			Tell:FireAllClients("boom", groundPos, "fire")
			heard(groundPos, 95, player)
			local pool = Instance.new("Part")
			pool.Name = "FirePool"
			pool.Anchored = true
			pool.CanCollide = false
			pool.CanQuery = false
			pool.Transparency = 1
			pool.Size = Vector3.new(14, 1, 14)
			pool.Position = groundPos + Vector3.new(0, 0.6, 0)
			pool.Parent = workspace
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 128, 42)
			pl.Brightness = 3.5
			pl.Range = 28
			pl.Parent = pool
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 210, 96), Color3.fromRGB(210, 42, 12))
			fire.LightEmission = 1
			fire.Size = NumberSequence.new(2.2, 0.4)
			fire.Lifetime = NumberRange.new(0.45, 0.85)
			fire.Rate = 55
			fire.Speed = NumberRange.new(4, 9)
			fire.SpreadAngle = Vector2.new(35, 35)
			fire.Parent = pool
			Debris:AddItem(pool, 10.5)
			task.spawn(function()
				for _ = 1, 20 do
					if not pool.Parent then
						break
					end
					local kills = blast(groundPos, 11.5, 20, player, 0)
					if kills > 0 then
						addXp(player, kills * 45)
					end
					task.wait(0.5)
				end
			end)
		end
		proj.Touched:Connect(function(hit)
			if not hit:IsDescendantOf(player.Character :: Instance) then
				ignite(proj.Position)
			end
		end)
		task.delay(1.8, function()
			if proj.Parent then
				ignite(proj.Position)
			end
		end)
	elseif kind == "c4" then
		proj.Size = Vector3.new(1.1, 0.55, 0.85)
		proj.Shape = Enum.PartType.Block
		local led = Instance.new("PointLight")
		led.Color = Color3.fromRGB(255, 38, 28)
		led.Brightness = 4
		led.Range = 16
		led.Parent = proj
		local stuck = false
		proj.Touched:Connect(function(hit)
			if not stuck and not hit:IsDescendantOf(player.Character :: Instance) then
				stuck = true
				proj.Anchored = true
				proj.CanCollide = false
			end
		end)
		task.delay(3.0, function()
			if not proj.Parent then
				return
			end
			local pos = proj.Position
			proj:Destroy()
			Tell:FireAllClients("boom", pos, "c4")
			heard(pos, 185, player)
			Zombies.addHeat(pos, 26, player)
			local breached = Sleepers.breachNear(pos, 14)
			if breached > 0 then
				say(player, `TIMED CHARGE BREACHED {breached} LOCKED SAFE(S)!`, "green")
			end
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { Base.folder() }
			local seenBlk: { [Model]: boolean } = {}
			for _, bp in workspace:GetPartBoundsInRadius(pos, 10, params) do
				local blk = Base.getBlock(bp)
				if blk and not seenBlk[blk.model] and trusted(player, blk.owner) then
					seenBlk[blk.model] = true
					Base.damage(blk.model, 950)
				end
			end
			local kills = blast(pos, 18, 260, player, 160)
			if kills > 0 then
				addXp(player, kills * 55)
			end
		end)
	else
		local fuse = if kind == "pipebomb" then 2.4 else 2.0
		local radius = if kind == "pipebomb" then 16 else 22
		local dmg = if kind == "pipebomb" then 185 else 330
		local kb = if kind == "pipebomb" then 110 else 190
		task.delay(fuse, function()
			if not proj.Parent then
				return
			end
			local pos = proj.Position
			proj:Destroy()
			Tell:FireAllClients("boom", pos, kind)
			heard(pos, if kind == "pipebomb" then 155 else 195, player)
			Zombies.addHeat(pos, 22, player)
			local kills = blast(pos, radius, dmg, player, kb)
			if kills > 0 then
				addXp(player, kills * 50)
			end
		end)
	end
end

function DO.reload(player, data)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	if stack and item and item.tank then
		local tank = item.tank
		if (stack.fuel or 0) > tank * 0.9 then
			return say(player, `{item.name} is full`)
		elseif Items.remove(data.bag, "gas", 1) == 0 and Items.remove(data.belt, "gas", 1) == 0 then
			return say(player, "Need a Gas Can to fill it", "red")
		end
		stack.fuel = tank
		say(player, `{item.name} filled up`, "green")
		return sync(player)
	end
	local maxClip = if stack and item and item.clip then clipMax(stack, item) else 0
	if not stack or not item or not item.ammo or data.reloading > 0 or stack.clip == maxClip then
		return
	end
	if Items.count(data.bag, item.ammo) + Items.count(data.belt, item.ammo) == 0 then
		return say(player, `No {item.name:lower()} ammo left`, "red")
	end
	local mark = os.clock()
	data.reloading = mark
	local reloadTime = (item.reload :: number) / (1 + (data.prog.perks.marksman or 0) * 0.10)
	Tell:FireClient(player, "reload", reloadTime)
	local held = player.Character and player.Character:FindFirstChild("Held")
	if held then
		held:SetAttribute("ReloadFor", reloadTime)
		held:SetAttribute("Reload", workspace:GetServerTimeNow())
	end
	task.wait(reloadTime)
	if data.reloading ~= mark or data.belt[data.held] ~= stack then
		return -- switched away before it was done
	end
	data.reloading = 0
	local want = maxClip - (stack.clip or 0)
	local got = Items.remove(data.bag, item.ammo, want)
	got += Items.remove(data.belt, item.ammo, want - got)
	stack.clip = (stack.clip or 0) + got
	showEmpty(player.Character, data, stack)
	sync(player)
end

-- BASE BUILDING ACTIONS (place, repair/upgrade, door/crate/frame interact) --------------------------------
function DO.place(player, data, gx, gy, gz, rot, mount)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	if not stack or not item or not item.place then
		return
	end
	if not (finite(gx) and finite(gy) and finite(gz) and finite(rot)) then
		return
	end
	if mount ~= nil and type(mount) ~= "string" then
		return
	end
	gx, gy, gz, rot = math.round(gx * 32) / 32, math.round(gy * 32) / 32, math.round(gz * 32) / 32, math.round(rot) % 4
	local at, new = Building.gridToWorld(gx, gy, gz), Building.PIECES[item.place]
	if claimed(player, at) then
		return say(player, "This is another survivor's base. Build further away", "red")
	elseif new.isClaim and Base.strangers(at, new.claimRadius or 110, function(owner)
		return trusted(player, owner)
	end) then
		return say(player, "Another survivor has built here. Put your Base Marker further away", "red")
	end
	local ok, msg, model = Base.place(player, item.place, gx, gy, gz, rot, mount)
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
	if item.place == "frame" or item.place == "bedroll" then
		firstStep(player, data, item.place)
	end
	local piece = Building.PIECES[item.place]
	if model and piece.electric then
		Electricity.registerBlock(model, piece, stack.fuel)
	end
	Tell:FireAllClients("built", Building.gridToWorld(gx, gy, gz) + Vector3.new(0, 2, 0), piece.made)
end

-- Dirt goes back into the hole it came from.
function DO.fill(player, data, cell)
	local stack, now = data.belt[data.held], os.clock()
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not stack or not Items.ALL[stack.id].fills or not head or now < data.ready then
		return
	elseif typeof(cell) ~= "Vector3" or cell ~= cell:Floor() or ((cell + Vector3.one / 2) * 4 - head.Position).Magnitude > Building.REACH / 2 + 5 then
		return
	end
	data.ready = now + 0.25
	local why = if claimed(player, (cell + Vector3.one / 2) * 4) then "Another survivor's Base Marker protects this ground" else Dig.refill(cell)
	if why then
		return say(player, why, "red")
	end
	if not data.infAmmo then
		stack.n -= 1
		if stack.n <= 0 then
			data.belt[data.held] = nil
		end
		sync(player)
		equip(player)
	end
	Tell:FireAllClients("built", (cell + Vector3.one / 2) * 4, "dirt")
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
		addXp(player, if status == "upgraded" then 14 else 6)
		say(player, msg, "green")
		Tell:FireAllClients("built", center, block.piece.made)
		Tell:FireClient(player, "bHit", block.piece.name, block.hp, block.piece.health)
	elseif msg ~= "" then
		say(player, msg, if status == "short" then "red" else nil)
	end
end

-- The block, if this player can reach and see it.
local function usable(player: Player, target: any): (any, Vector3, BasePart)
	local block = if typeof(target) == "Instance" then Base.getBlock(target) else nil
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not block or not head then
		return nil :: any, nil :: any, nil :: any
	end
	local center = block.model:GetPivot().Position + Vector3.new(0, 2, 0)
	if (center - head.Position).Magnitude > REACH + 4 or not World.sees(player.Character :: Model, block.model) then
		return nil :: any, nil :: any, nil :: any
	end
	return block, center, head
end

local function pickUp(player: Player, block: any)
	local fuel = Electricity.fuelIn(block.model)
	local fitted = if block.upgradeMod == "pot" then "cookingpot" else block.upgradeMod -- what was put on it comes back too
	local itemId = Base.pickup(block.model)
	if itemId then
		if fitted and give(player, Items.new(fitted, 1)) > 0 then
			local root = (player.Character :: Model).PrimaryPart :: BasePart
			World.drop(Items.new(fitted, 1), World.ground(root.Position + root.CFrame.LookVector * 4, { player.Character :: Instance }))
		end
		local stack = Items.new(itemId, 1)
		stack.fuel = fuel -- a generator keeps what is in its tank
		if fuel then
			Electricity.recalcPower()
		end
		if give(player, stack) > 0 then
			local head = (player.Character :: Model):FindFirstChild("Head") :: BasePart
			World.drop(stack, World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
		end
	end
end

function DO.interact(player, data, target)
	local block, center, head = usable(player, target)
	if not block then
		return
	elseif not block.piece.station and not trusted(player, block.owner) then -- anybody may cook at a fire
		return say(player, "That belongs to another survivor", "red")
	end
	if block.piece.door then
		Base.toggleDoor(block.model, head.Position)
		Tell:FireAllClients("built", center, block.piece.made)
	elseif block.piece.electric == "generator" then
		local held = data.belt[data.held]
		local holdingGas = held ~= nil and held.id == "gas"
		local function takeGas(): boolean
			local got = Items.remove(data.bag, "gas", 1)
			if got == 0 then
				got = Items.remove(data.belt, "gas", 1)
			end
			if got > 0 then
				sync(player)
				equip(player)
				return true
			end
			return false
		end
		local ok, msg = Electricity.interactGenerator(block.model, holdingGas, data.infAmmo, takeGas)
		say(player, msg, if ok then "green" else "red")
	elseif block.piece.station == "dew" then
		local qty = Base.collectDew(block.model)
		if qty <= 0 then
			return say(player, "Dew Collector is condensing water outdoors — check back soon")
		end
		local left = give(player, Items.new("water", qty))
		if left > 0 then
			World.drop(Items.new("water", left), World.ground(head.Position + head.CFrame.LookVector * 3, { player.Character :: Instance }))
		end
		say(player, `Collected {qty}x Boiled Water from Dew Collector`, "green")
	elseif block.piece.station == "farm" then
		local held = data.belt[data.held]
		local hItem = held and Items.ALL[held.id]
		if hItem and hItem.plantCrop then
			local ok, msg = Base.plantCrop(block.model, hItem.plantCrop)
			if ok and not data.infAmmo then
				held.n -= 1
				if held.n <= 0 then
					data.belt[data.held] = nil
				end
				sync(player)
				equip(player)
			end
			say(player, msg, if ok then "green" else "red")
		else
			local cropId, qty, err = Base.harvestCrop(block.model)
			if not cropId then
				return say(player, err or "Hold Corn, Yucca, or Herb Seeds to plant on this Farm Plot")
			end
			local itemMap = { corn = "corn", yucca = "yuccafruit", herbs = "herbs" }
			local seedMap = { corn = "corn_seed", yucca = "yucca_seed", herbs = "herbs_seed" }
			local yieldId = itemMap[cropId] or "corn"
			local seedId = seedMap[cropId] or "corn_seed"
			local left1 = give(player, Items.new(yieldId, qty))
			if left1 > 0 then
				World.drop(Items.new(yieldId, left1), World.ground(head.Position, { player.Character :: Instance }))
			end
			local left2 = give(player, Items.new(seedId, 1))
			if left2 > 0 then
				World.drop(Items.new(seedId, left2), World.ground(head.Position, { player.Character :: Instance }))
			end
			addXp(player, 18)
			say(player, `Harvested {qty}x {Items.ALL[yieldId].name} + 1x Seed!`, "green")
		end
	elseif block.piece.station then
		local held = data.belt[data.held]
		local hItem = held and Items.ALL[held.id]
		if hItem and hItem.stationUpgrade and ((hItem.stationUpgrade == "pot" and block.piece.station == "campfire") or (hItem.stationUpgrade == "crucible" and block.piece.station == "forge")) then
			local ok, msg = Base.installStationUpgrade(block.model, hItem.stationUpgrade)
			if ok and not data.infAmmo then
				held.n -= 1
				if held.n <= 0 then
					data.belt[data.held] = nil
				end
				sync(player)
				equip(player)
			end
			return say(player, msg, if ok then "green" else "red")
		end
		Tell:FireClient(player, "station", block.piece.station)
	elseif block.piece.storage then
		data.open = block.model
		local store = World.makeContainer(block.model)
		Tell:FireClient(player, "loot", block.piece.name, Items.pack(store))
	elseif block.piece.pickupItem then
		pickUp(player, block)
	end
end

-- E held down: for what a press of E opens or starts.
function DO.pack(player, _, target)
	local block = usable(player, target)
	if not block or not block.piece.pickupItem or not (block.piece.station or block.piece.electric == "generator") then
		return
	elseif not trusted(player, block.owner) then
		return say(player, "That belongs to another survivor", "red")
	end
	pickUp(player, block)
end

function DO.wire(player, data, fromModel, toModel)
	local held = data.belt[data.held]
	if not held or held.id ~= "wiretool" then
		return say(player, "Equip a Wire Tool to connect power cables", "red")
	end
	if typeof(fromModel) ~= "Instance" or typeof(toModel) ~= "Instance" or not fromModel:IsA("Model") or not toModel:IsA("Model") then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (toModel:GetPivot().Position - root.Position).Magnitude > REACH + 8 then
		return
	end
	for _, model in { fromModel, toModel } do
		local block = Base.getBlock(model)
		if block and not trusted(player, block.owner) then
			return say(player, "That belongs to another survivor", "red")
		end
	end
	local ok, msg = Electricity.wire(fromModel, toModel)
	say(player, msg, if ok then "green" else "red")
end

-- VEHICLE ACTIONS (deploy, mount, trunk, refuel, lights, pack up) ----------------------------------------
function DO.deployVehicle(player, data)
	local stack = data.belt[data.held]
	local item = stack and Items.ALL[stack.id]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not stack or not item or not item.vehicle or not root then
		return
	end
	local fwd = (root.CFrame.LookVector * Vector3.new(1, 0, 1))
	fwd = if fwd.Magnitude > 0.05 then fwd.Unit else Vector3.new(0, 0, -1)
	local spawnPos = root.Position + fwd * 12
	local yaw = math.atan2(-fwd.X, -fwd.Z) + math.pi * 0.5
	local spec = VSpecs.SPECS[item.vehicle]
	local startHp = if spec and stack.wear then math.round(spec.maxHp * stack.wear) else nil
	local m, err = Vehicles.spawn(player, item.vehicle, spawnPos, yaw, player.UserId, stack.fuel,
		if data.infAmmo then nil else stack.uid, stack.skin, startHp) -- with infinite items the one in hand stays, and keeps its mark
	if not m then
		return say(player, err or "Could not deploy vehicle", "red")
	end
	if not data.infAmmo then
		stack.n -= 1
		if stack.n <= 0 then
			data.belt[data.held] = nil
		end
		sync(player)
		equip(player)
	end
	say(player, `Deployed {item.name}. Look at it to drive, refuel or pack it up`, "green")
end

function DO.vehicle(player, data, action, target)
	if type(action) ~= "string" then
		return
	end
	if action == "lights" then
		Vehicles.toggleLights(player)
		return
	elseif action == "climb" and type(target) == "number" then
		Vehicles.setClimb(player, target)
		return
	end
	if typeof(target) ~= "Instance" then
		return
	end
	local entry = Vehicles.getEntry(target)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not entry or not root or (entry.chassis.Position - root.Position).Magnitude > 18 then
		return
	end
	-- Beside whoever drives it anybody may sit, and anybody may give it gas
	if (action == "trunk" or action == "pack" or action == "mount" and not entry.seat.Occupant) and not trusted(player, entry.ownerId) then
		return say(player, "That belongs to another survivor", "red")
	end
	if action == "mount" then
		if not Vehicles.mount(player, entry.model) then
			say(player, "Vehicle seats are full", "red")
		end
	elseif action == "trunk" then
		if not World.sees(player.Character :: Model, entry.model) then
			return
		end
		data.open = entry.model
		local store = World.makeContainer(entry.model)
		Tell:FireClient(player, "loot", `{entry.spec.name} Trunk`, Items.pack(store))
	elseif action == "refuel" then
		if entry.spec.fuelMax <= 0 then
			return say(player, "Bicycle runs on stamina, not gas")
		end
		if entry.fuel >= entry.spec.fuelMax - 1 then -- before a can is taken
			return say(player, "Fuel tank is already full", "red")
		end
		if not data.infAmmo then
			local took = Items.remove(data.bag, "gas", 1)
			if took == 0 then
				took = Items.remove(data.belt, "gas", 1)
			end
			if took == 0 then
				return say(player, "Need a Gas Can to refuel", "red")
			end
			sync(player)
		end
		local ok, msg = Vehicles.refuel(entry.model, 65)
		say(player, msg, if ok then "green" else "red")
	elseif action == "repair" then
		if entry.hp >= entry.spec.maxHp - 1 then
			return say(player, `{entry.spec.name} is already at full hull HP`)
		end
		if not data.infAmmo then
			local took = Items.remove(data.bag, "repairkit", 1)
			if took == 0 then
				took = Items.remove(data.belt, "repairkit", 1)
			end
			if took == 0 then
				return say(player, "Need a Repair Kit to fix vehicle hull", "red")
			end
			sync(player)
		end
		local ok, msg = Vehicles.repair(entry.model, 0.55)
		say(player, msg, if ok then "green" else "red")
	elseif action == "pack" then
		local kind, err, fuel, uid, skin, hpFrac = Vehicles.packUp(entry.model)
		if not kind then
			return say(player, err or "Cannot pack vehicle", "red")
		end
		local packed = Items.new(kind, 1)
		packed.fuel = fuel -- so packing it up is not a free refill
		packed.wear = hpFrac
		packed.uid, packed.skin = uid, skin
		if give(player, packed) > 0 then
			World.drop(packed, World.ground(root.Position + Vector3.new(0, 2, 0), { player.Character :: Instance }))
		end
		say(player, `Packed {Items.ALL[kind].name} into inventory`, "green")
	end
end

-- SKINS: looks only. The client says which thing and which skin id, and nothing else it sends is used.
-- kind: "belt" or "bag", with a place and the item's uid; or "vehicle", with its model and VehicleId.
function DO.skin(player, data, kind, at, mark, id)
	local now = os.clock()
	if not Skins.rested(data.skinAt, now) then
		return
	end
	data.skinAt = now
	if type(id) ~= "string" then
		return
	end
	local dev = RunService:IsStudio() or player:GetAttribute("IsAdmin") == true
	local new = if id == "default" then nil else id
	if kind == "vehicle" then
		local entry = if typeof(at) == "Instance" then Vehicles.getEntry(at) else nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not entry or not root or entry.id ~= mark or (entry.chassis.Position - root.Position).Magnitude > 18 then
			return
		elseif entry.ownerId ~= player.UserId then -- friends may drive it, but not repaint it
			return say(player, "Only its owner can change the skin", "red")
		elseif entry.skin == new then
			return
		end
		local ok, why = Skins.check(data.cosmetics, id, entry.kind, dev)
		if not ok then
			return say(player, why :: string, "red")
		end
		Vehicles.setSkin(entry, new)
		return
	end
	local list, stack = store(data, kind, at)
	if not list or not stack or type(mark) ~= "string" or stack.uid ~= mark or stack.skin == new then
		return
	end
	local ok, why = Skins.check(data.cosmetics, id, stack.id, dev)
	if not ok then
		return say(player, why :: string, "red")
	end
	stack.skin = new
	sync(player)
end

-- TRADER OUTPOST & QUEST ACTIONS ------------------------------------------------------------------------
function DO.trader(player, data, action, traderId, arg)
	if type(action) ~= "string" or type(traderId) ~= "string" then
		return
	end
	if not Traders.nearTrader(player, traderId) then
		return say(player, "Move closer to the Trader", "red")
	end
	if action == "open" then
		local payload = Traders.payload(player, traderId)
		if payload then
			firstStep(player, data, "trader")
			Tell:FireClient(player, "trader", payload)
		end
	elseif action == "buy" and type(arg) == "number" then
		local ok, msg, cost, stack = Traders.buy(player, traderId, arg, data.prog.dukes)
		if not ok or not stack then
			return say(player, msg, "red")
		end
		data.prog.dukes -= cost
		local left = give(player, stack)
		if left > 0 then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				stack.n = left
				World.drop(stack, World.ground(root.Position + Vector3.new(0, 2, 0), { player.Character :: Instance }))
			end
		end
		syncProg(player)
		say(player, msg, "green")
		Tell:FireClient(player, "trader", Traders.payload(player, traderId))
	elseif action == "sell" and type(arg) == "number" then
		local list, stack = store(data, "bag", arg)
		if not list or not stack then
			return
		end
		local iName = Items.ALL[stack.id].name
		local qty, payout = Traders.sell(player, traderId, stack)
		if qty == 0 then
			return say(player, "They can't pay that much today. Come back tomorrow, or try another trader", "red")
		end
		stack.n -= qty
		if stack.n == 0 then
			list[arg] = nil
		end
		data.prog.dukes += payout
		sync(player)
		syncProg(player)
		say(player, `Sold {qty}x {iName} for +{payout} Scrip`, "green")
		Tell:FireClient(player, "trader", Traders.payload(player, traderId))
	elseif action == "accept" and type(arg) == "string" then
		local ok, msg = Traders.acceptQuest(player, traderId, arg)
		say(player, msg, if ok then "green" else "red")
		Tell:FireClient(player, "trader", Traders.payload(player, traderId))
	elseif action == "abandon" then
		local ok, msg = Traders.abandonQuest(player)
		say(player, msg, if ok then nil else "red")
		Tell:FireClient(player, "trader", Traders.payload(player, traderId))
	elseif action == "turnIn" then
		local ok, msg, dukes, xp, rewards = Traders.turnIn(player, traderId, data.prog.mags)
		if not ok then
			return say(player, msg, "red")
		end
		data.prog.dukes += dukes
		addXp(player, xp)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, rew in rewards do
			local left = give(player, rew)
			if left > 0 and root then
				rew.n = left
				World.drop(rew, World.ground(root.Position + Vector3.new(0, 2, 0), { player.Character :: Instance }))
			end
		end
		syncProg(player)
		say(player, msg, "green")
		Tell:FireClient(player, "trader", Traders.payload(player, traderId))
	end
end

-- CO-OP SQUAD / PARTY ACTIONS ----------------------------------------------------------------------------
function DO.squad(player, _, action, arg)
	if type(action) ~= "string" then
		return
	end
	if action == "sync" then
		syncSquadFor(player)
	elseif action == "invite" and type(arg) == "number" then
		local target = Players:GetPlayerByUserId(arg)
		if not target or target == player then
			return say(player, "Survivor not found on server", "red")
		end
		if sameSquad(player.UserId, target.UserId) then
			return say(player, `{target.Name} is already in your Squad`)
		end
		local sid = playerSquad[player.UserId]
		if not sid then
			sid = nextSquadId
			nextSquadId += 1
			squads[sid] = { id = sid, leader = player.UserId, members = { player.UserId }, pin = nil }
			playerSquad[player.UserId] = sid
		elseif squads[sid].leader ~= player.UserId then
			return say(player, "Only the Squad leader can send invites", "red")
		end
		if #squads[sid].members >= 4 then
			return say(player, "Squad is full (max 4 survivors)", "red")
		end
		squadInvites[target.UserId] = { from = player.UserId, fromName = player.Name, squadId = sid, expires = os.clock() + 45 }
		say(player, `Sent Squad invite to {target.Name}`, "green")
		say(target, `{player.Name} invited you to their Squad! Open [Tab] → SQUAD to accept`, "green")
		syncSquadFor(player)
		syncSquadFor(target)
	elseif action == "accept" then
		local inv = squadInvites[player.UserId]
		if not inv or os.clock() > inv.expires then
			squadInvites[player.UserId] = nil
			return say(player, "No pending Squad invite", "red")
		end
		squadInvites[player.UserId] = nil
		local sq = squads[inv.squadId]
		if not sq or #sq.members >= 4 then
			return say(player, "Squad is no longer available", "red")
		end
		leaveSquad(player)
		table.insert(sq.members, player.UserId)
		playerSquad[player.UserId] = sq.id
		for _, uid in sq.members do
			local p = Players:GetPlayerByUserId(uid)
			if p then
				say(p, `{player.Name} joined the Squad! (Shared LCB, Quests, Compass Pins & Kill XP)`, "green")
			end
		end
		syncSquadAll(sq.id)
	elseif action == "decline" then
		squadInvites[player.UserId] = nil
		syncSquadFor(player)
		say(player, "Declined Squad invite")
	elseif action == "leave" then
		leaveSquad(player)
		say(player, "Left the Squad")
	elseif action == "kick" and type(arg) == "number" then
		local sid = playerSquad[player.UserId]
		local sq = if sid then squads[sid] else nil
		if not sq or sq.leader ~= player.UserId or arg == player.UserId then
			return
		end
		local target = Players:GetPlayerByUserId(arg)
		if target then
			leaveSquad(target)
			say(target, "You were removed from the Squad", "red")
		end
	elseif action == "pin" then
		local sid = playerSquad[player.UserId]
		local sq = if sid then squads[sid] else nil
		if not sq then
			return say(player, "Join or form a Squad to share compass pins", "red")
		end
		if typeof(arg) == "Vector3" and finite(arg.Magnitude) then
			sq.pin = arg
			for _, uid in sq.members do
				local p = Players:GetPlayerByUserId(uid)
				if p then
					say(p, `{player.Name} set a shared Squad waypoint on compass & map`, "green")
				end
			end
		else
			sq.pin = nil
		end
		syncSquadAll(sq.id)
	end
end

function DO.takeSatchel(player, _, satchel)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or typeof(satchel) ~= "Instance" or not satchel:IsA("Model") or not satchel:GetAttribute("QuestSatchel") then
		return
	end
	if (satchel:GetPivot().Position - root.Position).Magnitude > 16 then
		return
	end
	local ok, msg = Traders.takeSatchel(player, satchel)
	say(player, msg, if ok then "green" else "red")
end

-- ADMIN / DEV TESTING PANEL ACTIONS (strictly validated on server) ----------------------------------------
local TELEPORTS: { [string]: Vector3 } = {
	spawn = Vector3.new(3, 114, 60),
	street = Vector3.new(0, 114, -12),
	garage = Vector3.new(-108, 114, 28),
	tower = Vector3.new(124, 114, -140),
}
local TELEPORT_NAMES: { [string]: string } = {
	spawn = "Harlow Spawn",
	street = "Harlow Main St",
	garage = "Harlow Garage",
	tower = "Harlow Tower",
}
for _, city in Town.CITIES do
	TELEPORTS[city.id] = Vector3.new(city.x + 2, city.y + 3, city.z + 34)
	TELEPORT_NAMES[city.id] = `{city.displayName} ({city.id})`
end
for _, tid in Traders.ORDER do
	local t = Traders.ALL[tid]
	TELEPORTS["trader_" .. tid] = Vector3.new(t.x, Gen.height(t.x, t.z) + 3, t.z + 18)
	TELEPORT_NAMES["trader_" .. tid] = t.name
end

local function makeLoaded(id: string, n: number): Items.Stack
	local s = Items.new(id, n)
	local item = Items.ALL[id]
	if item and item.clip then
		s.clip = item.clip
	end
	return s
end

function DO.admin(player, data, cmd, a, b)
	if player:GetAttribute("IsAdmin") ~= true or type(cmd) ~= "string" then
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
	elseif cmd == "skin" and type(a) == "string" then -- b: true takes it back
		if b == true then
			if data.save == "ready" and Skins.revoke(data.cosmetics, a, DateTime.now().UnixTimestampMillis) then
				data.changed = true
				syncSkins(player)
				say(player, `Skin {a} taken back`)
			end
		elseif unlockSkin(player, a, "admin") then
			say(player, `Skin {a} unlocked`, "green")
		else
			say(player, `Could not unlock {a}`, "red")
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
			local list = { "axe", "sledge", "machete", "knife", "spear", "club", "shovel", "pickaxe", "auger" }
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
			give(player, Items.new("firstaid", 3))
			give(player, Items.new("wrap", 5))
			give(player, Items.new("honey", 3))
			give(player, Items.new("honeysoup", 2))
			give(player, Items.new("splint", 2))
			give(player, Items.new("coffee", 3))
			give(player, Items.new("stew", 4))
			give(player, Items.new("water", 5))
			say(player, "Added first aid, buff & food supplies", "green")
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
		local variant: string? = nil
		if kind:sub(1, 6) == "feral:" then
			variant = "feral"
			kind = kind:sub(7)
		elseif kind:sub(1, 4) == "rad:" then
			variant = "radiated"
			kind = kind:sub(5)
		end
		local made = Zombies.spawnNear(player, kind, count, 28, variant)
		say(player, `Spawned {made} zombie{if made == 1 then "" else "s"}`, "green")
	elseif cmd == "clearZombies" then
		local n = Zombies.clear()
		say(player, `Cleared {n} zombies`)
	elseif cmd == "bandits" then
		say(player, if Bandits.summon(player) then "Bandits nearby" else "No room for a camp here", "green")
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
		setBruise(player, data, 0)
		if hum then
			hum.Health = hum.MaxHealth
		end
		data.bleed, data.infection, data.brokenLeg = 0, 0, 0
		syncStatus(player, data)
		player:SetAttribute("Food", 100)
		player:SetAttribute("Water", 100)
		player:SetAttribute("Stamina", 100)
		say(player, "Vitals & status effects restored to 100%", "green")
	elseif cmd == "speed" then
		data.speedMult = if data.speedMult < 1.5 then 1.8 elseif data.speedMult < 2.5 then 3 else 1
		player:SetAttribute("SpeedMult", data.speedMult)
		say(player, `Speed boost: {data.speedMult}x`)
	elseif cmd == "tp" and a == "start" then
		if player.Character then
			task.spawn(start, player, player.Character)
		end
	elseif cmd == "tp" and type(a) == "string" and TELEPORTS[a] then
		local char = player.Character
		if char then
			local targetPos = TELEPORTS[a]
			local dest = World.ground(targetPos + Vector3.new(0, 25, 0), { char }) + Vector3.new(0, 4, 0)
			local label = TELEPORT_NAMES[a] or a
			say(player, `Traveling to {label}...`)
			task.spawn(function()
				pcall(function()
					player:RequestStreamAroundAsync(dest, 8)
				end)
				if char.Parent then
					Guard.move(player, char, CFrame.new(dest))
					say(player, `Teleported to {label}`, "green")
				end
			end)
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
	elseif cmd == "airdrop" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		Airdrops.trigger(if root then root.Position else nil)
	elseif cmd == "allMags" then
		for _, mid in Progression.MAG_ORDER do
			data.prog.mags[mid] = math.max(data.prog.mags[mid] or 0, 10)
		end
		data.prog.points += 10
		data.prog.dukes += 5000
		syncProg(player)
		say(player, "Unlocked all magazines (Rank 10), +10 Skill Points, +5,000 Scrip", "green")
	elseif cmd == "addXp" then
		addXp(player, 500)
		say(player, "+500 XP granted", "green")
	end
end

local MENU = { play = true, server = true, sync = true, look = true, settings = true } -- may be asked before, or while dead
local WHEEL_NEVER = {} -- what needs the hands
for _, what in { "hold", "aim", "swing", "hit", "shoot", "throw", "reload", "place", "fill", "upgrade", "wire", "deployVehicle", "removeMod" } do
	WHEEL_NEVER[what] = true
end
local WHEEL_BAG = { move = true, put = true, drop = true, use = true } -- fine at the wheel, but not from or to the belt

Act.OnServerEvent:Connect(function(player, what, ...)
	local data = all[player]
	local run = type(what) == "string" and DO[what]
	if not data or not run or data.tokens < 1 then
		return
	end
	data.tokens -= 1
	local first, _, third = ...
	if (WHEEL_NEVER[what] or WHEEL_BAG[what] and (first == "belt" or third == "belt")) and atWheel(player) then
		if what == "hold" then
			Tell:FireClient(player, "held", data.held)
		end
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if MENU[what] or data.playing and (what == "admin" or (humanoid and humanoid.Health > 0)) then
		run(player, data, ...)
	end
end)

-- PLAYERS ---------------------------------------------------------------------------------------------------------------------------------
local function join(player: Player)
	local fresh: Data = {
		belt = {}, bag = {}, armor = {}, held = 1, queue = {}, open = nil,
		prog = Progression.defaultState(),
		playing = false, sprint = false, aim = false, crouch = false, tired = 0, ready = 0, swing = nil, swingPower = false, reloading = 0, tokens = 40, dirty = false,
		bleed = 0, infection = 0, brokenLeg = 0, bruise = 0, buffMask = 0, buffSnack = 0, buffCoffee = 0, buffWarm = 0, buffCool = 0, lastFallVy = 0,
		god = false, infAmmo = false, speedMult = 1, fell = nil,
		save = "new", entering = false, unsaved = false, home = nil, stamp = 0, was = nil, spot = nil, health = nil, friends = {}, spared = 0,
		look = Survivor.clean(nil), settings = Rules.pick(Rules.SETTINGS, nil), changed = false,
		cosmetics = Skins.fresh(), skinAt = 0,
	}
	starter(fresh)
	Shared.arrived(player)
	all[player] = fresh
	task.spawn(function() -- asking for the rank can take a moment
		player:SetAttribute("IsAdmin", isAdmin(player))
	end)
	task.spawn(function()
		local ok, err = pcall(function()
			local pages = Players:GetFriendsAsync(player.UserId)
			while true do
				for _, friend in pages:GetCurrentPage() do
					fresh.friends[friend.Id] = true
				end
				if pages.IsFinished then
					break
				end
				pages:AdvanceToNextPageAsync()
			end
		end)
		if not ok then
			warn(`Could not read the friends of {player.UserId}: {err}`)
		end
	end)
	player:SetAttribute("GodMode", false)
	player:SetAttribute("InfAmmo", false)
	player:SetAttribute("SpeedMult", 1)
	player:SetAttribute("Kills", 0)
	task.spawn(readSurvivor, player, fresh)
	local function spawned(character: Model)
		if not character:GetAttribute("Survivor") then -- came in before the body above was ready, and nothing can be held with a Roblox avatar
			task.defer(player.LoadCharacterAsync, player)
			return
		end
		local data = all[player]
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		character:WaitForChild("RightHand")
		character:WaitForChild("LeftHand")
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.CollisionGroup = "Players" -- zombies that land on their head slip past, see Zombies.slipOff
			end
		end
		player:SetAttribute("Food", math.max(player:GetAttribute("Food") or 80, 40))
		player:SetAttribute("Water", math.max(player:GetAttribute("Water") or 80, 40))
		player:SetAttribute("Stamina", 100)
		equip(player)
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if player.Character == character and all[player] then
				equip(player)
			end
		end)
		sync(player)
		syncProg(player)
		syncArmor(player)
		data.bleed, data.infection, data.brokenLeg, data.crouch, data.lastFallVy = 0, 0, 0, false, 0
		setBruise(player, data, 0)
		syncStatus(player, data)
		if data.fell then
			task.spawn(start, player, character, data.fell)
			data.fell = nil
		end
		humanoid.Died:Once(function()
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			data.fell = if data.playing then data.spot or root and root.Position else nil
			data.spot, data.health = nil, nil
			data.open, data.swing, data.reloading, data.aim = nil, nil, 0, false
			if root and next(data.bag) then -- the belt stays with you, the bag stays where you fell
				World.bag(data.bag, World.ground(root.Position, { character }), player.UserId)
				say(player, "Your bag is still where you fell. It is marked on your map")
				data.bag = {}
				sync(player)
			end
		end)
	end
	player.CharacterAdded:Connect(spawned)
	local character = player.Character
	if character then
		spawned(character)
	end
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	local data = all[player]
	all[player] = nil
	if data then
		local id = tostring(player.UserId)
		if Save.owns(`User_{id}`) then
			leaving[id] = { record = survivorRecord(player, data) } -- packed now, before the traders forget them
			if data.playing and world.key then
				world.people[id] = leaving[id].record
			end
			task.spawn(saveRound)
		end
	end
	Traders.cleanupPlayer(player)
	leaveSquad(player)
	squadInvites[player.UserId] = nil
	Guard.forget(player)
end)

task.spawn(function()
	for _, place in Town.PLACES do
		local folder = workspace:FindFirstChild(place.id)
		if folder then
			World.scatter(folder)
			task.wait()
		end
	end
end)

Base.setHooks(
	function(pos: Vector3, made: string)
		if hordeStats.active then
			hordeStats.blocksLost += 1
		end
		Tell:FireAllClients("collapsed", pos, made)
	end,
	function(pos: Vector3, radius: number, damage: number)
		Zombies.crushArea(pos, radius, damage)
		Bandits.blastArea(pos, radius, damage)
	end
)

local function beginHordeTracking()
	hordeStats.active = true
	hordeStats.day = worldDay
	hordeStats.waves = 1
	hordeStats.kills = 0
	hordeStats.xp = 0
	hordeStats.blocksLost = 0
	table.clear(hordeStats.byPlayer)
end

local function finishHordeRecap()
	if not hordeStats.active then
		return
	end
	hordeStats.active = false
	for p in all do
		Tell:FireClient(p, "hordeRecap", {
			day = hordeStats.day,
			waves = hordeStats.waves,
			kills = hordeStats.kills,
			myKills = hordeStats.byPlayer[p.UserId] or 0,
			xp = hordeStats.xp,
			blocksLost = hordeStats.blocksLost,
		})
	end
end

Zombies.start({
	isPlaying = function(player: Player): boolean
		local d = all[player]
		return d ~= nil and d.playing
	end,
	isSpared = function(player: Player): boolean
		return all[player] ~= nil and os.clock() < all[player].spared
	end,
	isGod = function(player: Player): boolean
		local d = all[player]
		return d ~= nil and d.god
	end,
	isNight = function(): boolean
		return clockHour >= 20 or clockHour < 5
	end,
	getGameStage = function(): number
		local bestLvl = 1
		for _, d in all do
			if d.prog and d.prog.level > bestLvl then
				bestLvl = d.prog.level
			end
		end
		return bestLvl * 2 + worldDay * 2
	end,
	getPlayerDR = function(player: Player): number
		local dr = armorSummary(all[player])
		return dr
	end,
	onExplosion = function(pos: Vector3, kind: string)
		Tell:FireAllClients("boom", pos, kind)
	end,
	onPlayerHit = function(player: Player, damage: number, fromPos: Vector3)
		Tell:FireClient(player, "hurt", damage, fromPos)
		local d = all[player]
		if d and not d.god then
			knocked(player, d, damage)
			local changed = false
			if math.random() < 0.16 then
				if d.bleed <= 0 then
					say(player, "INJURED! Use a Bandage", "red")
				end
				d.bleed = math.max(d.bleed, 14)
				changed = true
			end
			if d.buffMask <= 0 and math.random() < 0.12 then
				if d.infection <= 0 then
					say(player, "INFECTED! Have some Honey or Hot Broth", "red")
				end
				d.infection = math.min(100, d.infection + 4.0)
				changed = true
			end
			if changed then
				syncStatus(player, d)
			end
		end
	end,
	onSayAll = function(words: string, color: string?)
		Tell:FireAllClients("say", words, color)
	end,
	onDug = function(pos: Vector3)
		Tell:FireAllClients("built", pos, "dirt")
	end,
	onHordeKill = function(attacker: Player?, _xpValue: number)
		if hordeStats.active then
			hordeStats.kills += 1
			if attacker then
				hordeStats.byPlayer[attacker.UserId] = (hordeStats.byPlayer[attacker.UserId] or 0) + 1
			end
		end
	end,
	onHordeWave = function(wave: number)
		if hordeStats.active then
			hordeStats.waves = math.max(hordeStats.waves, wave)
		end
		if wave >= 3 then
			for p, d in all do
				if d.playing and p.Character and p.Character.PrimaryPart then
					Wildlife.spawnHordePack(p.Character.PrimaryPart.Position, p)
					break
				end
			end
		end
	end,
})

Wildlife.start({
	isPlaying = function(player: Player): boolean
		return all[player] ~= nil and all[player].playing
	end,
	isGod = function(player: Player): boolean
		return all[player] ~= nil and all[player].god
	end,
	getPlayerDR = function(player: Player): number
		return (armorSummary(all[player]))
	end,
	onPlayerHit = function(player: Player, damage: number, fromPos: Vector3, bleedChance: number, infectChance: number)
		Tell:FireClient(player, "hurt", damage, fromPos)
		local d = all[player]
		if d and not d.god then
			knocked(player, d, damage)
			local changed = false
			if bleedChance > 0 and math.random() < bleedChance then
				if d.bleed <= 0 then
					say(player, "BLEEDING! Use a Bandage", "red")
				end
				d.bleed = math.max(d.bleed, 14)
				changed = true
			end
			if infectChance > 0 and d.buffMask <= 0 and math.random() < infectChance then
				if d.infection <= 0 then
					say(player, "INFECTED! Have some Honey or Goldenrod Tea", "red")
				end
				d.infection = math.min(100, d.infection + 4.0)
				changed = true
			end
			if changed then
				syncStatus(player, d)
			end
		end
	end,
	onSayAll = function(words: string, color: string?)
		Tell:FireAllClients("say", words, color)
	end,
})

Sleepers.start(Zombies.spawn)
Traders.setSquadPeers(squadPeers)

Airdrops.start(
	function(words: string, color: string?)
		Tell:FireAllClients("say", words, color)
	end,
	function(): number
		return clockHour
	end,
	function(): boolean
		for _, d in all do
			if d.playing then
				return true
			end
		end
		return false
	end
)

Vehicles.start(function(pos: Vector3, radius: number, dmg: number, driver: Player?): number
	local kills = blast(pos, radius, dmg, driver, 120)
	if kills > 0 and driver then
		addXp(driver, kills * 40)
	end
	return kills
end)

Traders.start(Zombies.spawn, say)
Base.setStaticZones(Traders.getSafeZones())
Bandits.start({
	isPlaying = function(player: Player): boolean
		return all[player] ~= nil and all[player].playing
	end,
	isSpared = function(player: Player): boolean
		return all[player] ~= nil and os.clock() < all[player].spared
	end,
	isGod = function(player: Player): boolean
		return all[player] ~= nil and all[player].god
	end,
	isNight = function(): boolean
		return clockHour >= 20 or clockHour < 5
	end,
	getDay = function(): number
		return worldDay
	end,
	getPlayerDR = function(player: Player): number
		return (armorSummary(all[player]))
	end,
	onPlayerHit = function(player: Player, damage: number, fromPos: Vector3)
		Tell:FireClient(player, "hurt", damage, fromPos)
		local d = all[player]
		if d then
			knocked(player, d, damage)
		end
		if d and math.random() < 0.12 then
			if d.bleed <= 0 then
				say(player, "INJURED! Use a Bandage", "red")
			end
			d.bleed = math.max(d.bleed, 12)
			syncStatus(player, d)
		end
	end,
	onShot = function(model: Model, id: string)
		Tell:FireAllClients("shot", model, id)
	end,
	safe = Traders.getSafeZones(),
})
Electricity.setShotFx(function(fromPos: Vector3, _toPos: Vector3, kind: string)
	Tell:FireAllClients("turretShot", fromPos, kind)
end)

local FOOD, WATER = 100 / (36 * 60), 100 / (24 * 60) -- resting stomach lasts 36m, water 24m; sprinting/healing burns faster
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
		clockHour += hoursPerSec * dt
		if clockHour >= 24 then
			clockHour -= 24
			worldDay += 1
		end
		if worldDay % hordeEvery == 0 and prev < 22 and clockHour >= 22 and not Zombies.isHorde() then
			beginHordeTracking()
			Zombies.setHorde(true)
		elseif prev < 4 and clockHour >= 4 and Zombies.isHorde() then
			Zombies.setHorde(false)
			Tell:FireAllClients("say", "DAWN BREAKS — THE HORDE RETREATS", "green")
			finishHordeRecap()
		elseif hordeStats.active and not Zombies.isHorde() then
			finishHordeRecap()
		end
		if now >= nextWeatherShift then
			nextWeatherShift = now + math.random(210, 360)
			local roll = math.random()
			currentWeather = if roll < 0.58 then "clear" elseif roll < 0.74 then "ashstorm" elseif roll < 0.88 then "blizzard" else "heatwave"
			ReplicatedStorage:SetAttribute("Weather", currentWeather)
		end
		clockSync += dt
		if clockSync >= 1.0 then
			clockSync = 0
			syncClock()
		end
	end
	Base.stepStations(dt, function(pos, amt)
		Zombies.addHeat(pos, amt, nil)
	end)
	for player, data in all do
		data.tokens = math.min(40, data.tokens + 30 * dt)
		local job = data.queue[1]
		if job and workspace:GetServerTimeNow() >= job.ends then
			local recipe = Items.RECIPES[job.recipe]
			local rItem = Items.ALL[recipe.id]
			local grade: number? = nil
			if rItem and (rItem.uses or rItem.armorSlot) then
				local rank = if recipe.magReq then (data.prog.mags[recipe.magReq[1] :: string] or 0) else math.floor(data.prog.level / 2)
				grade = Progression.craftedGrade(rank)
			end
			local made = Items.new(recipe.id, recipe.makes, 1, grade)
			made.n = give(player, made)
			local body = player.Character
			if made.n > 0 and body then -- a full bag never costs you what you made
				World.drop(made, World.ground(body:GetPivot().Position, { body }))
				say(player, "Your bag is full. It is on the ground")
			end
			addXp(player, recipe.seconds) -- by the time it takes, or a queue of quick things would level you up on its own
			if recipe.id == "stoneaxe" then
				firstStep(player, data, "stoneaxe")
			end
			job.left -= 1
			if job.left == 0 then
				table.remove(data.queue, 1)
			end
			local nextJob = data.queue[1]
			if nextJob then
				local speedMult = 1 + (data.prog.perks.engineer or 0) * 0.15
				nextJob.ends = workspace:GetServerTimeNow() + math.max(0.5, Items.RECIPES[nextJob.recipe].seconds / speedMult)
			end
			sync(player)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not data.playing or not humanoid or not root or humanoid.Health <= 0 then
			continue
		end
		if Guard.step(player, character :: Model, root, humanoid, Vehicles.movingNear(root.Position)) then
			player:SetAttribute("PutBack", (player:GetAttribute("PutBack") or 0) + 1)
		end
		data.spot, data.health = root.Position, humanoid.Health
		if data.open and not near(player, data.open) then
			data.open = nil
			Tell:FireClient(player, "shut")
		end
		local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 3
		local stamina = player:GetAttribute("Stamina") :: number
		local coffeeOn = data.buffCoffee > 0
		local _, fullSet = armorSummary(data)
		-- Live Biome Temperature, Weather & Chunk Heatmap
		local _, _, baseTemp = Town.infoAt(root.Position.X, root.Position.Z)
		local region = Gen.region(root.Position.X, root.Position.Z)
		local daySwing = math.sin((clockHour - 6) / 24 * math.pi * 2) * 5.5
		local weatherDelta = if currentWeather == "blizzard" and region == "snow" then -10
			elseif currentWeather == "heatwave" and region == "desert" then 8
			elseif currentWeather == "ashstorm" and (region == "burnt" or region == "waste") then 4
			else 0
		local campWarm = Base.warmthAt(root.Position)
		local heldSt = data.belt[data.held]
		local heldWarm = if heldSt and (heldSt.id == "torch" or heldSt.id == "lantern" or hasMod(heldSt, "mod_burningshaft")) then 10 else 0
		local gearInsul = if fullSet == "miner" or fullSet == "cmd" then 9 elseif fullSet == "scav" then 5 else 0
		local drinkTemp = (if data.buffWarm > 0 then 12 else 0) - (if data.buffCool > 0 then 12 else 0)
		local liveTemp = math.round(baseTemp + daySwing + weatherDelta + campWarm + heldWarm + (if baseTemp < 4 then gearInsul else 0) + drinkTemp)
		local freezing = liveTemp <= 2
		local scorching = liveTemp >= 33
		player:SetAttribute("TempC", liveTemp)
		player:SetAttribute("ColdRisk", freezing)
		player:SetAttribute("HeatRisk", scorching)
		player:SetAttribute("ChunkHeat", Zombies.heatAt(root.Position))

		local running = data.sprint and moving and stamina > 0 and not data.crouch and data.brokenLeg <= 0
		if running then
			data.tired = now + 0.8
			stamina -= (if coffeeOn then 6.5 else 9) * (if freezing then 1.25 else 1.0) * dt
			if stamina <= 0 then
				data.sprint = false
			end
		elseif now > data.tired then
			local infectPenalty = 1 - math.min(0.6, data.infection / 140)
			local cmdStam = if fullSet == "cmd" then 1.15 else 1.0
			local coldStam = if freezing then 0.65 else 1.0
			stamina += (if coffeeOn then 24 else 16) * infectPenalty * cmdStam * coldStam * dt
		end
		local maxStam = math.max(35, 100 - data.infection * 0.5)
		player:SetAttribute("Stamina", math.clamp(stamina, 0, maxStam))

		-- Fall damage & Sprained/Broken Leg detection
		local vy = root.AssemblyLinearVelocity.Y
		if humanoid.SeatPart then -- a vehicle takes its own knocks
			data.lastFallVy = 0
		elseif humanoid.FloorMaterial == Enum.Material.Air then
			if vy < data.lastFallVy then
				data.lastFallVy = vy
			end
		else
			if data.lastFallVy < -64 and not data.god then -- over ten studs; from fifteen a leg breaks
				local fallDmg = math.floor((math.abs(data.lastFallVy) - 58) * 1.6)
				humanoid:TakeDamage(fallDmg)
				Tell:FireClient(player, "hurt", fallDmg, root.Position)
				if data.lastFallVy < -78 then
					if data.brokenLeg <= 0 then
						say(player, "BROKEN LEG! Craft & use a Splint", "red")
					end
					data.brokenLeg = math.max(data.brokenLeg, 90)
				end
			end
			data.lastFallVy = 0
		end

		-- Tick status effects & active buffs
		local hadStatus = data.bleed > 0 or data.infection > 0 or data.brokenLeg > 0 or data.bruise > 0 or data.buffCoffee > 0 or data.buffMask > 0 or data.buffSnack > 0 or data.buffWarm > 0 or data.buffCool > 0
		if data.god then
			data.bleed, data.infection, data.brokenLeg = 0, 0, 0
			setBruise(player, data, 0)
		else
			if data.bruise > 0 then
				setBruise(player, data, data.bruise - dt / 36) -- the worst are gone in a quarter of an hour
			end
			if data.bleed > 0 then
				data.bleed = math.max(0, data.bleed - dt)
				humanoid:TakeDamage(1.8 * dt)
			end
			if data.infection > 0 then
				data.infection = math.min(100, data.infection + 0.014 * dt)
				if data.infection >= 100 then
					humanoid.Health = 0
					say(player, "The infection won this time", "red")
				end
			end
			if data.brokenLeg > 0 then
				data.brokenLeg = math.max(0, data.brokenLeg - dt)
			end
		end
		if data.buffCoffee > 0 then
			data.buffCoffee = math.max(0, data.buffCoffee - dt)
		end
		if data.buffMask > 0 then
			data.buffMask = math.max(0, data.buffMask - dt)
		end
		if data.buffSnack > 0 then
			data.buffSnack = math.max(0, data.buffSnack - dt)
		end
		if data.buffWarm > 0 then
			data.buffWarm = math.max(0, data.buffWarm - dt)
		end
		if data.buffCool > 0 then
			data.buffCool = math.max(0, data.buffCool - dt)
		end
		if hadStatus then
			syncStatus(player, data)
		end

		local used = 0
		for _ in data.bag do
			used += 1
		end
		local baseSpeed = if running then SPRINT elseif data.crouch then WALK * 0.54 elseif data.aim then AIM_WALK else WALK
		local encumber = if used > LIGHT and data.buffSnack <= 0 then 0.7 else 1
		local legMult = if data.brokenLeg > 0 then 0.52 else 1
		local snackMult = if data.buffSnack > 0 then 1.22 else 1
		local rogueMult = if fullSet == "rogue" then 1.15 else 1
		humanoid.WalkSpeed = baseSpeed * data.speedMult * encumber * legMult * snackMult * rogueMult
		if data.god then
			humanoid.Health = humanoid.MaxHealth
			player:SetAttribute("Food", 100)
			player:SetAttribute("Water", 100)
			player:SetAttribute("Stamina", 100)
		else
			local exert = if running then 1.45 else 1.0
			local coldFood = if freezing then 1.85 else 1.0
			local hotWater = if scorching then 2.1 else 1.0
			local foodCur = (player:GetAttribute("Food") :: number?) or 0
			local waterCur = (player:GetAttribute("Water") :: number?) or 0
			local healing = foodCur > 50 and waterCur > 25 and humanoid.Health < humanoid.MaxHealth
			feed(player, "Food", -(FOOD * exert * coldFood + (if healing then 0.04 else 0)) * dt)
			feed(player, "Water", -(WATER * exert * hotWater + (if healing then 0.03 else 0)) * dt)
			if player:GetAttribute("Food") == 0 or player:GetAttribute("Water") == 0 then
				humanoid:TakeDamage(0.6 * dt)
			elseif healing then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 0.18 * dt)
			end
		end
	end
end
