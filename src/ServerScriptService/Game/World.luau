--!strict
-- Things in the world: what is inside them, how broken they are, and items lying on the ground.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Remade = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Remade"))
local Loot = require(script.Parent.Loot)
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))

local World = {}

local r = Random.new()
-- Not weak tables: those forget an Instance no script holds, even while it stands in the world.
local contents: { [Instance]: Items.Store } = {}
-- The town's own boxes stand still, so where one stands is its name in a save. `day` is when it was first searched.
local searched: { [string]: { day: number, store: Items.Store, thing: Instance? } } = {}
local today, refill = 1, 0
local lying: { [Instance]: Items.Stack } = {}

local function remember(list: { [Instance]: any }, thing: Instance, what: any)
	if not list[thing] then
		thing.Destroying:Once(function()
			list[thing] = nil
		end)
	end
	list[thing] = what
end

local drops = Instance.new("Folder")
drops.Name = "Drops"
drops.Parent = workspace

-- One clean copy of every item's model, where clients can reach it for pictures and hands.
local props = Instance.new("Folder")
props.Name = "Props"
local buildings = ServerStorage:WaitForChild("Buildings")
require(script.Parent.Assemble)
-- What moves on a gun is a model of its own, made in the same place as the gun so that all share one pivot. Moves names these parts.
local MOVING: { [string]: { [string]: string } } = {
	pistol = { Mag = "PistolMag", Slide = "PistolSlide" },
	ar = { Mag = "AssaultRifleMag", Bolt = "AssaultRifleBolt" },
	smg5 = { Mag = "SMG5Mag", Bolt = "SMG5Bolt" },
	magnum = { Cylinder = "Magnum44Cylinder", Crane = "Magnum44Crane", Hammer = "Magnum44Hammer" },
	shotgun = { Pump = "ShotgunPump" },
	rifle = { Bolt = "HuntingRifleBolt" },
	rocketlauncher = { Rocket = "RocketLauncherRocket" },
}
for id, item in Items.ALL do
	local remade, scale = Remade(buildings, id)
	local from = remade or buildings:FindFirstChild(item.model)
	if not from then
		warn(`{item.model} is not imported yet, {id} borrows the fire axe`)
		from = buildings:FindFirstChild("FireAxe")
	end
	local prop = from:Clone() :: Model
	prop.Name = id
	if not remade then
		scale = (item.scale or 1) * (if from.Name == item.model then 1 else 0.67)
	end
	prop:SetAttribute("Shown", scale)
	prop:ScaleTo(prop:GetScale() * scale)
	local savedPos = prop:GetPivot().Position
	local main = prop:FindFirstChildWhichIsA("BasePart", true)
	for name, model in MOVING[id] or {} do
		local made = buildings:FindFirstChild(model) :: Model?
		if made then
			local copy = made:Clone()
			copy:ScaleTo(copy:GetScale() * scale)
			copy:PivotTo(prop:GetPivot())
			local piece = copy:FindFirstChildWhichIsA("BasePart", true) :: BasePart
			piece.Name = name
			piece.Parent = prop
			copy:Destroy()
		end
	end
	for _, part in prop:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless, part.CastShadow = true, false, false, true, true, false
			-- Keep the Blender grip point for held tools/lights (with part's -Z forward, +Y up), or bottom-centre for loose items.
			if from:GetAttribute("Built") then -- made of several parts, and already stands on its own pivot
				continue
			elseif item.uses or item.light then
				part.PivotOffset = CFrame.new(part.CFrame:PointToObjectSpace(savedPos))
			else
				part.PivotOffset = CFrame.new(0, -part.Size.Y / 2, 0)
			end
			if part == main or not MOVING[id] then
				prop.PrimaryPart = part
			end
		elseif part:IsA("SurfaceAppearance") and item.tint and not remade then
			part.Color = item.tint
		end
	end
	prop.Parent = props
end
props.Parent = ReplicatedStorage

function World.prop(id: string): Model
	return (props:FindFirstChild(id) :: Model):Clone()
end

-- Studs from a point to the nearest side of a thing's box.
function World.distance(thing: Instance, from: Vector3): number
	local box, size = (thing :: Model):GetBoundingBox()
	local p = box:PointToObjectSpace(from)
	return (p - p:Min(size / 2):Max(-size / 2)).Magnitude
end

-- Whether a body can see any side of a thing. Half a step to either side counts, for reaching round a corner.
function World.sees(character: Model, thing: Instance): boolean
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return false
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local ignore: { Instance } = { character, thing }
	for _, body in workspace:GetPartBoundsInRadius(head.Position, 14) do -- nobody blocks a cupboard by standing at it
		local model = body:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, model)
		end
	end
	params.FilterDescendantsInstances = ignore
	local box, size = (thing :: Model):GetBoundingBox()
	local side = (box.Position - head.Position):Cross(Vector3.yAxis)
	side = if side.Magnitude > 0.1 then side.Unit * 1.5 else Vector3.xAxis * 1.5
	for _, step in { Vector3.zero, side, -side } do
		if step ~= Vector3.zero and workspace:Raycast(head.Position, step, params) then
			continue
		end
		local eye = head.Position + step
		for x = -1, 1 do
			for y = -1, 1 do
				for z = -1, 1 do
					if not workspace:Raycast(eye, box:PointToWorldSpace(size * Vector3.new(x, y, z) * 0.47) - eye, params) then
						return true
					end
				end
			end
		end
	end
	return false
end

-- Lays an item down with its underside on `at`. Long things lie on their side.
function World.drop(stack: Items.Stack, at: Vector3, parent: Instance?): Model
	local model = World.prop(stack.id)
	model:SetAttribute("Item", stack.id)
	model:SetAttribute("N", stack.n)
	if stack.skin then
		model:SetAttribute("Skin", stack.skin)
		model:AddTag("Skinnable") -- clients paint it
	end
	local flat = if Items.ALL[stack.id].uses then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity
	model:PivotTo(CFrame.new(at) * CFrame.Angles(0, r:NextNumber(0, 2 * math.pi), 0) * flat)
	local box, size = model:GetBoundingBox()
	local tall = math.abs(box.XVector.Y) * size.X + math.abs(box.YVector.Y) * size.Y + math.abs(box.ZVector.Y) * size.Z
	model:PivotTo(model:GetPivot() + Vector3.new(at.X - box.X, at.Y - box.Y + tall / 2, at.Z - box.Z))
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false -- a tunnel full of rubble must stay open
		end
	end
	remember(lying, model, stack)
	model.Parent = parent or drops
	return model
end

-- Drops material onto a heap of the same that already lies near, so that digging with a full bag leaves one heap.
function World.heap(id: string, n: number, at: Vector3)
	for _, model in drops:GetChildren() do
		local stack = lying[model]
		if stack and stack.id == id and stack.n + n <= (Items.ALL[id].stack or 1) and (model:GetPivot().Position - at).Magnitude < 14 then
			stack.n += n
			model:SetAttribute("N", stack.n)
			return
		end
	end
	World.drop({ id = id, n = n }, at)
end

-- The first solid ground under a point.
function World.ground(from: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { drops, table.unpack(ignore) }
	local hit = workspace:Raycast(from, Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else from
end

-- What lay on ground that was dug away falls to what is under it.
function World.settle(middle: Vector3)
	for _, model in drops:GetChildren() do
		local gap = model:GetPivot().Position - middle
		if math.abs(gap.X) < 2.8 and math.abs(gap.Z) < 2.8 and gap.Y > -2 and gap.Y < 4 then
			local box, size = model:GetBoundingBox()
			local tall = math.abs(box.XVector.Y) * size.X + math.abs(box.YVector.Y) * size.Y + math.abs(box.ZVector.Y) * size.Z
			local fall = box.Y - tall / 2 - World.ground(Vector3.new(middle.X, box.Y + 1, middle.Z), {}).Y
			model:PivotTo(model:GetPivot() + Vector3.new(middle.X - box.X, -math.max(0, fall), middle.Z - box.Z))
		end
	end
end

local solid = OverlapParams.new()
solid.RespectCanCollide = true

-- Bare ground with room for a body, or nothing where a roof, a wall, a tree or water is in the way.
function World.open(x: number, z: number): Vector3?
	local y = Gen.height(x, z)
	local hit = workspace:Raycast(Vector3.new(x, y + 150, z), Vector3.new(0, -170, 0))
	if not hit or hit.Position.Y - y >= 1.5 or hit.Material == Enum.Material.Water then
		return nil
	end
	local room = CFrame.new(hit.Position + Vector3.new(0, 4, 0))
	return if #workspace:GetPartBoundsInBox(room, Vector3.new(4, 5, 4), solid) == 0 then hit.Position else nil
end

-- What picking a thing up gives, or nothing if it is not that kind of thing.
function World.taken(thing: Instance): Items.Stack?
	local whole, def = Items.thing(thing)
	if not lying[thing] and def and whole == thing then -- a model inside it is not another one
		if def.takeMag then
			remember(lying, thing, Items.new(Loot.randomMag(r), 1))
		elseif def.take then
			remember(lying, thing, Items.new(def.take[1], def.take[2], 0.6))
		end
	end
	return lying[thing]
end

-- Nothing for crates, trunks, airdrops and dropped bags: those are saved with what they belong to, or not at all.
local function placeOf(thing: Instance): string?
	if thing:GetAttribute("Dropped") or thing:GetAttribute("BaseBlock") ~= nil or thing:GetAttribute("Vehicle") then
		return nil
	end
	local p = (thing :: Model):GetPivot().Position
	return `{thing.Name} {math.round(p.X)} {math.round(p.Y)} {math.round(p.Z)}`
end

function World.inside(thing: Instance, lootStage: number?): Items.Store?
	local whole, def = Items.thing(thing)
	if not contents[thing] and def and def.loot and whole == thing then
		local place = placeOf(thing)
		local was = place and searched[place]
		if was then
			remember(contents, thing, was.store)
			was.thing = thing
			World.mark(thing)
		else
			local stage = if thing.Name == "AirdropCrate" then math.max(lootStage or 50, 60) else lootStage
			local store = Loot.fill(def.loot, def.rolls :: { number }, r, stage)
			remember(contents, thing, store)
			if place then
				searched[place] = { day = today, store = store, thing = thing }
			end
		end
	end
	return contents[thing]
end

-- `days` after a box was searched it fills up again; 0 is never.
function World.setRefill(days: number)
	refill = days
end

function World.setDay(day: number)
	if day == today then
		return
	end
	today = day
	for place, was in table.clone(searched) do
		if refill > 0 and day - was.day >= refill then
			searched[place] = nil
			if was.thing then
				contents[was.thing] = nil
				was.thing:SetAttribute("Searched", nil)
				was.thing:SetAttribute("Empty", nil)
			end
		end
	end
end

-- Registers an empty persistent storage store for a player-placed crate.
function World.makeContainer(thing: Instance): Items.Store
	if not contents[thing] then
		remember(contents, thing, {})
	end
	return contents[thing]
end

-- Shows somebody where the bag they died with last is, or that it is gone.
function World.showBag(player: Player)
	local at: Vector3? = nil
	for _, bag in drops:GetChildren() do -- the newest one comes last
		if bag:GetAttribute("Owner") == player.UserId then
			at = (bag :: Model):GetPivot().Position
		end
	end
	player:SetAttribute("BagPos", at)
end

-- A bag somebody died with.
function World.bag(store: Items.Store, at: Vector3, owner: number?): Model
	local bag = (buildings:FindFirstChild("Backpack") :: Model):Clone()
	bag:SetAttribute("Dropped", true)
	bag:PivotTo(CFrame.new(at))
	local box, size = bag:GetBoundingBox()
	bag:PivotTo(bag:GetPivot() + Vector3.new(at.X - box.X, at.Y - box.Y + size.Y / 2, at.Z - box.Z))
	remember(contents, bag, store)
	bag.Parent = drops
	if owner then -- bags in older saves have none
		bag:SetAttribute("Owner", owner)
		local function show()
			local player = Players:GetPlayerByUserId(owner)
			if player then
				World.showBag(player)
			end
		end
		show()
		bag.Destroying:Once(function()
			task.defer(show)
		end)
	end
	return bag
end

function World.mark(thing: Instance)
	local store = contents[thing]
	if store then
		thing:SetAttribute("Searched", true)
		thing:SetAttribute("Empty", next(store) == nil)
	end
end

-- Tinkerer: a chance of one more magazine in a box nobody has searched.
function World.bonusMag(thing: Instance, chance: number)
	local store = contents[thing]
	if store and r:NextNumber() < chance then
		Items.add(store, Items.new(Loot.randomMag(r), 1), Items.LOOT)
	end
end

function World.emptied(thing: Instance)
	World.mark(thing)
	if thing:GetAttribute("Dropped") and contents[thing] and next(contents[thing]) == nil then
		thing:Destroy()
	end
end

-- Takes everything out of a thing that is about to go. Pour it out once whatever stood there has gone too.
function World.unload(thing: Instance): (Items.Store?, Vector3)
	local store = contents[thing]
	contents[thing] = nil
	return store, ((thing :: Model):GetBoundingBox()).Position
end

function World.pour(store: Items.Store?, from: Vector3, ignore: { Instance })
	if store and next(store) then
		local low = World.ground(from, ignore)
		for _, stack in store do
			World.drop(stack, low + Vector3.new(r:NextNumber(-1.5, 1.5), 0, r:NextNumber(-1.5, 1.5)))
		end
	end
end

-- Breaks a thing down a little. Returns how much material came off and whether that was the end of it.
function World.hurt(thing: Instance, def: Items.Thing, amount: number): (number, boolean)
	local most = def.health :: number
	local was = thing:GetAttribute("Health") or most
	if was <= 0 then
		return 0, false
	end
	local now = math.max(0, was - (amount or 1))
	thing:SetAttribute("Health", now)
	local total = (def.gives :: { any })[2]
	local came = math.floor(total * (1 - now / most)) - math.floor(total * (1 - was / most))
	if now > 0 then
		return came, false
	end
	World.inside(thing) -- fills it if nobody has looked in it yet
	local spilled, from = World.unload(thing)
	World.pour(spilled, from, { thing })
	local was = if spilled then searched[placeOf(thing) or ""] else nil
	if was then
		was.store = {}
	end
	for _, part in thing:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery = false, false
		end
	end
	task.delay(if def.falls then 3.2 else 0, thing.Destroy, thing)
	return came, true
end

function World.snapshot(): any
	local boxes, bags = {}, {}
	for place, was in searched do
		table.insert(boxes, { at = place, day = was.day, store = Items.pack(was.store) })
	end
	for thing, store in contents do
		if thing.Name == "Backpack" and thing.Parent == drops then
			local p = (thing :: Model):GetBoundingBox().Position
			table.insert(bags, { x = p.X, y = p.Y, z = p.Z, u = thing:GetAttribute("Owner"), store = Items.pack(store) })
		end
	end
	return { boxes = boxes, bags = bags }
end

function World.restore(saved: any)
	for _, box in saved.boxes do
		searched[box.at] = { day = box.day, store = Items.load(box.store, Items.LOOT) }
	end
	for _, bag in saved.bags do
		World.bag(Items.load(bag.store, Items.BAG), World.ground(Vector3.new(bag.x, bag.y, bag.z), {}), bag.u)
	end
end

-- Leaves tools and weapons on some of the town's tables, desks and benches.
function World.scatter(town: Instance)
	for _, model in town:GetDescendants() do
		local share = if model.Name == "Workbench" then 1 elseif model.Name == "TableWood" then 0.6 elseif model.Name == "Desk" then 0.4 else 0
		if share > 0 and model:IsA("Model") and r:NextNumber() < share then
			local box, size = model:GetBoundingBox()
			local spot = (box * CFrame.new(size.X * 0.18, 0, 0)).Position + Vector3.new(0, size.Y / 2 + 0.6, 0)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { model }
			local hit = workspace:Raycast(spot, Vector3.new(0, -3, 0), params)
			if hit then
				World.drop(Loot.one("lying", r), hit.Position)
			end
		end
	end
end

return World
