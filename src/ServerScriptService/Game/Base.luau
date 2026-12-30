--!strict
-- Server-authoritative player base manager: placement by Placement's rules, in-place upgrades & repairs,
-- damaged mesh swapping, BFS structural integrity & real collapse, openable doors, ladders, lights,
-- player storage crates, and live spike/barbed-wire traps.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Building = require(GameFolder:WaitForChild("Building"))
local Items = require(GameFolder:WaitForChild("Items"))
local Placement = require(GameFolder:WaitForChild("Placement"))
local Remade = require(GameFolder:WaitForChild("Remade"))
local Sounds = require(GameFolder:WaitForChild("Sounds"))
local World = require(script.Parent.World)

local Base = {}

local GRID = Building.GRID
local buildings = ServerStorage:WaitForChild("Buildings")

local folder = Instance.new("Folder")
folder.Name = "PlayerBase"
folder.Parent = workspace

export type Block = {
	key: string,
	gx: number,
	gy: number,
	gz: number,
	rot: number,
	piece: Building.Piece,
	model: Model,
	hp: number,
	damaged: boolean,
	open: boolean,
	span: number,
	owner: number,
	mount: string?, -- how it sits, see Placement
	grounded: boolean?, -- held up by the world itself; nothing until it is next asked
	skirt: number?, -- studs of footing under it, down to uneven ground
	swing: number?, -- which way an open door stands: 1 to its back, -1 to its front
	upgradeMod: string?, -- "pot" on campfire | "crucible" on forge
	dewWater: number?, -- 0..4 stored Boiled Water in Dew Collector
	dewTimer: number?,
	crop: string?, -- "corn" | "yucca" | "herbs" on Farm Plot
	cropStage: number?, -- 0..100 growth progress
}

local byKey: { [string]: Block } = {} -- primary key -> Block
local byModel: { [Model]: Block } = {}
local bedrolls: { [number]: Block } = {} -- userId -> active Bedroll block
local claims: { [number]: Block } = {} -- userId -> active Base Marker
local onCollapseEffect: ((pos: Vector3, made: string) -> ())? = nil
local onZombieCrush: ((pos: Vector3, radius: number, damage: number) -> ())? = nil

local function syncPlayerMarker(userId: number, attrName: string, blk: Block?)
	local plr = Players:GetPlayerByUserId(userId)
	if plr then
		if blk and blk.model.Parent then
			plr:SetAttribute(attrName, Building.gridToWorld(blk.gx, blk.gy, blk.gz))
		else
			plr:SetAttribute(attrName, nil)
		end
	end
end

local function syncStats()
	local total, spikes = 0, 0
	for _, b in byKey do
		total += 1
		if b.piece.trap == "spikes" then
			spikes += 1
		end
	end
	ReplicatedStorage:SetAttribute("BaseBlocks", total)
	ReplicatedStorage:SetAttribute("BaseSpikes", spikes)
end
syncStats()

function Base.setHooks(collapseCb: (pos: Vector3, made: string) -> (), crushCb: (pos: Vector3, radius: number, damage: number) -> ())
	onCollapseEffect = collapseCb
	onZombieCrush = crushCb
end

function Base.folder(): Folder
	return folder
end

function Base.getBlock(inst: Instance?): Block?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and byModel[cur] then
			return byModel[cur]
		end
		cur = cur.Parent
	end
	return nil
end

-- A door that stands open. Its hinge is the left corner on the side it swings to, so the open leaf stays inside the doorway.
local function openLeaf(shut: CFrame, size: Vector3, swing: number?): CFrame
	if not swing then -- saved before doors knew which way they swing
		return shut * CFrame.new(-GRID / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(GRID / 2, 0, 0)
	end
	local hinge = CFrame.new(-size.X / 2, 0, swing * size.Z / 2)
	return shut * hinge * CFrame.Angles(0, -swing * math.pi / 2, 0) * hinge:Inverse()
end

-- Puts a door or a pair of shutters the way it should stand.
local function pose(model: Model, piece: Building.Piece, shut: CFrame, size: Vector3, open: boolean, swing: number?)
	if piece.shutter then
		for _, leaf in model:GetChildren() do
			local side = if leaf.Name == "Left" then -1 elseif leaf.Name == "Right" then 1 else 0
			if side ~= 0 and leaf:IsA("BasePart") then
				local hinge = CFrame.new(side * size.X / 2, size.Y / 2, -size.Z / 2)
				local at = hinge * (if open then CFrame.Angles(0, side * math.rad(100), 0) else CFrame.identity) * CFrame.new(-side * size.X / 4, 0, size.Z / 2)
				leaf.CFrame = shut * at * (leaf:GetAttribute("Turn") :: CFrame? or CFrame.identity)
			end
		end
	else
		model:PivotTo(if open then openLeaf(shut, size, swing) else shut)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = not open or d.Name == "Jamb"
			if d.Name == "Jamb" then -- the leaf turns, its posts do not
				d.CFrame = shut * (d:GetAttribute("At") :: CFrame)
			end
		end
	end
end

-- A part cut from the block of the same stuff.
local function offcut(piece: Building.Piece, name: string, size: Vector3, at: CFrame, model: Model): BasePart?
	local from = buildings:FindFirstChild(if piece.made == "wood" then "PlankBlock" elseif piece.made == "stone" then "ConcreteBlock" else "SteelBlock")
	local source = from and from:FindFirstChildWhichIsA("BasePart", true)
	if not source then
		return nil
	end
	local part = source:Clone()
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery = true, true, true
	part.Size, part.CFrame = size, at
	part.Parent = model
	return part
end

-- The ground beside a dug hole is never quite flat, so doors, bars and boards get posts that reach into it.
local function wedge(model: Model, piece: Building.Piece, shut: CFrame, size: Vector3, mount: string?)
	for _, old in model:GetChildren() do
		if old.Name == "Jamb" then
			old:Destroy()
		end
	end
	if mount ~= "edge" or piece.climbable then
		return
	end
	local function post(at: Vector3, big: Vector3, earth: Vector3) -- earth: where there must be ground for it
		if Placement.inGround((shut * CFrame.new(earth)).Position) then
			local part = offcut(piece, "Jamb", big, shut * CFrame.new(at), model)
			if part then
				part:SetAttribute("At", CFrame.new(at))
			end
		end
	end
	for level = 0, piece.height - 1 do
		for side = -1, 1, 2 do
			local up = level * GRID + 2
			post(Vector3.new(side * (size.X / 2 + 0.7), up, 0), Vector3.new(1.7, GRID + 0.04, size.Z - 0.1), Vector3.new(side * 3.9, up, 0))
		end
	end
	post(Vector3.new(0, size.Y + 0.4, 0), Vector3.new(size.X + 3, 1.1, size.Z - 0.12), Vector3.new(0, size.Y + 1.5, 0))
end

-- Decorate newly spawned model with collision, lights, climbable truss, door hinge, etc.
local function buildModel(piece: Building.Piece, gx: number, gy: number, gz: number, rot: number, useDamaged: boolean, isOpen: boolean, mount: string?, skirt: number?, swing: number?): Model
	local modelName = if useDamaged and piece.damagedModel then piece.damagedModel else piece.model
	local remade = Remade(buildings, piece.id)
	local src = remade or buildings:FindFirstChild(modelName) or buildings:FindFirstChild(piece.model)
	assert(src and src:IsA("Model"), `Missing building model {modelName}`)
	local model = src:Clone()
	model.Name = piece.name

	local baseCF = Placement.pivot(piece, gx, gy, gz, rot, mount)
	local size = Placement.size(piece, mount)
	if not model.PrimaryPart then -- a primary part brings its own pivot, so give it the model's
		local part = model:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		part.PivotOffset = part.CFrame:ToObjectSpace(model:GetPivot())
		model.PrimaryPart = part
	end
	model:PivotTo(baseCF)
	Placement.stretch(model, piece, mount, rot)

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanQuery = true
			if piece.trap or piece.isBedroll or piece.light == "torch" or piece.light == "lamp" then -- solid spikes were a step up onto the wall behind them
				d.CanCollide = false
			else
				d.CanCollide = true
			end
		elseif d:IsA("SurfaceAppearance") and piece.tint and not remade then
			d.Color = piece.tint
		end
	end

	if piece.door then
		pose(model, piece, baseCF, size, isOpen, swing)
	end

	-- A block over uneven ground stands on a footing of its own stuff that reaches down into it
	if skirt then
		offcut(piece, "Footing", Vector3.new(size.X - 0.05, skirt, size.Z - 0.05), baseCF * CFrame.new(0, -skirt / 2, 0), model)
	end
	wedge(model, piece, baseCF, size, mount)

	-- The blade trap's blades are a model of their own, so only they turn
	local blades = if remade and piece.id == "bladetrap" then buildings:FindFirstChild("BladeTrapRotor") else nil
	if blades and blades:IsA("Model") then
		local rotor = blades:Clone()
		rotor.Name = "Rotor"
		rotor:PivotTo(baseCF * CFrame.new(0, 1.2, 0))
		for _, d in rotor:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide = true, false
			end
		end
		rotor.Parent = model
	end

	-- Subtle green beacon glow on Base Markers so players spot their claim easily
	if piece.isClaim and model.PrimaryPart then
		local spot = Instance.new("Attachment")
		spot.Name = "ClaimGlow"
		spot.Position = Vector3.new(0, 2.2, 0)
		spot.Parent = model.PrimaryPart
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(92, 232, 128)
		glow.Brightness = 1.6
		glow.Range = 18
		glow.Parent = spot
	end

	-- Climbable invisible truss on ladders
	if piece.climbable then
		local truss = Instance.new("TrussPart")
		truss.Name = "ClimbZone"
		truss.Size = Vector3.new(2, GRID, 2)
		truss.Transparency = 1
		truss.Anchored = true
		truss.CanCollide = true
		truss.CanQuery = false
		-- 0.6 in front of the middle, so that a body has room in a shaft of one cell; the rest of its 2 studs is inside the wall
		truss.CFrame = baseCF * CFrame.new(0, GRID * 0.5, if mount then 0.38 else 0)
		truss.Parent = model
	end

	-- Campfire flame & warm light
	if piece.light == "torch" or piece.light == "lamp" then
		local flame = piece.light == "torch"
		local spot = Instance.new("Attachment")
		spot.Name = "FlameSpot"
		spot.Parent = model.PrimaryPart
		spot.WorldPosition = (baseCF * CFrame.new(0, if flame then size.Y + 0.1 else size.Y * 0.45, if flame then -0.25 else 0)).Position
		local lamp = Instance.new("PointLight")
		lamp.Color = if flame then Color3.fromRGB(255, 170, 92) else Color3.fromRGB(255, 190, 110)
		lamp.Brightness, lamp.Range, lamp.Shadows = if flame then 2 else 1.7, if flame then 26 else 30, true
		lamp.Parent = spot
		if flame then
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 200, 110), Color3.fromRGB(230, 80, 20))
			fire.LightEmission, fire.LightInfluence = 1, 0
			fire.Size = NumberSequence.new(0.4, 0.05)
			fire.Lifetime = NumberRange.new(0.25, 0.45)
			fire.Rate = 22
			fire.Speed = NumberRange.new(1, 2)
			fire.Parent = spot
		end
	elseif piece.light == "fire" then
		local spot = Instance.new("Attachment")
		spot.Name = "FireSpot"
		spot.Position = Vector3.new(0, 1.3, 0)
		spot.Parent = model.PrimaryPart
		local lamp = Instance.new("PointLight")
		lamp.Color = Color3.fromRGB(255, 152, 68)
		lamp.Brightness = 2.6
		lamp.Range = 32
		lamp.Shadows = true
		lamp.Parent = spot
		local fire = Instance.new("ParticleEmitter")
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 130)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 128, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 26, 8)),
		})
		fire.LightEmission = 1
		fire.LightInfluence = 0
		fire.Size = NumberSequence.new(0.65, 0.1)
		fire.Lifetime = NumberRange.new(0.35, 0.65)
		fire.Rate = 28
		fire.Speed = NumberRange.new(1.5, 3.2)
		fire.Acceleration = Vector3.new(0, 4, 0)
		fire.Parent = spot
		Sounds.loop("fire", spot)
	elseif piece.light == "spot" then
		local spot = Instance.new("Attachment")
		spot.Name = "BeamSpot"
		spot.CFrame = CFrame.new(0, 6.4, -0.8)
		spot.Parent = model.PrimaryPart
		local beam = Instance.new("SpotLight")
		beam.Color = Color3.fromRGB(255, 242, 214)
		beam.Brightness = 4.2
		beam.Range = 64
		beam.Angle = 78
		beam.Face = Enum.NormalId.Front
		beam.Shadows = true
		beam.Parent = spot
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 236, 198)
		glow.Brightness = 1.4
		glow.Range = 16
		glow.Parent = spot
		beam.Enabled, glow.Enabled = false, false -- until it is wired to a running generator
	end

	model:SetAttribute("BaseBlock", true)
	model:SetAttribute("Piece", piece.id)
	model:SetAttribute("GX", gx)
	model:SetAttribute("GY", gy)
	model:SetAttribute("GZ", gz)
	model:SetAttribute("Rot", rot)
	model:SetAttribute("Mount", mount)
	model:SetAttribute("MaxHealth", piece.health)
	model:SetAttribute("Damaged", useDamaged)
	model:SetAttribute("Open", isOpen)
	model.Parent = folder
	Placement.add(model)
	return model
end

local function writeAttrs(block: Block)
	local m = block.model
	m:SetAttribute("Piece", block.piece.id)
	m:SetAttribute("Health", math.ceil(block.hp))
	m:SetAttribute("MaxHealth", block.piece.health)
	m:SetAttribute("Damaged", block.damaged)
	m:SetAttribute("Open", block.open)
	m:SetAttribute("Span", block.span)
	m:SetAttribute("Owner", block.owner)
	if block.upgradeMod then
		m:SetAttribute("StationUpgrade", block.upgradeMod)
	end
	if block.piece.station == "dew" then
		m:SetAttribute("DewWater", block.dewWater or 0)
	end
	if block.piece.station == "farm" then
		m:SetAttribute("FarmCrop", block.crop or "")
		m:SetAttribute("FarmStage", math.floor(block.cropStage or 0))
	end
end

local CROP_COLORS: { [string]: Color3 } = {
	corn = Color3.fromRGB(236, 206, 72),
	yucca = Color3.fromRGB(212, 112, 138),
	herbs = Color3.fromRGB(134, 198, 72),
}

-- blender/models/homestead.py. Until they are imported a plain block stands in for the plants.
local CROP_MODELS = { corn = "CropCorn", yucca = "CropYucca", herbs = "CropHerbs" }
local SOIL = 0.95 -- height of the soil in the farm plot's model

local function updateCropVisual(block: Block)
	local old = block.model:FindFirstChild("_CropVisual")
	if old then
		old:Destroy()
	end
	if not block.crop or block.crop == "" then
		return
	end
	local stage = math.clamp((block.cropStage or 0) / 100, 0.1, 1)
	local grown = buildings:FindFirstChild(if stage >= 1 then CROP_MODELS[block.crop] or "" else "CropSprouts")
	if grown and grown:IsA("Model") then
		local plants = grown:Clone()
		plants.Name = "_CropVisual"
		if stage < 1 then
			plants:ScaleTo(0.7 + stage * 0.6)
		end
		plants:PivotTo(block.model:GetPivot() * CFrame.new(0, SOIL, 0))
		for _, d in plants:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery = true, false, false
			end
		end
		plants.Parent = block.model
		return
	end
	local basePos = Building.gridToWorld(block.gx, block.gy, block.gz)
	local sprout = Instance.new("Part")
	sprout.Name = "_CropVisual"
	sprout.Anchored = true
	sprout.CanCollide = false
	sprout.CanQuery = false
	sprout.Material = Enum.Material.Grass
	sprout.Color = if stage >= 1 then (CROP_COLORS[block.crop] or Color3.fromRGB(120, 190, 72)) else Color3.fromRGB(78, 138, 56)
	local h = 0.6 + stage * 2.2
	sprout.Size = Vector3.new(1.4 + stage * 1.2, h, 1.4 + stage * 1.2)
	sprout.CFrame = CFrame.new(basePos + Vector3.new(0, 1.1 + h * 0.5, 0))
	sprout.Parent = block.model
end

local function unregister(block: Block)
	Placement.remove(block.model)
	byKey[block.key] = nil
	byModel[block.model] = nil
	if bedrolls[block.owner] == block then
		bedrolls[block.owner] = nil
		syncPlayerMarker(block.owner, "BedrollPos", nil)
	end
	if claims[block.owner] == block then
		claims[block.owner] = nil
		syncPlayerMarker(block.owner, "ClaimPos", nil)
	end
end

local function collapseBlock(block: Block)
	local pos = block.model:GetPivot().Position + Vector3.new(0, 2, 0)
	local made = block.piece.made
	unregister(block)
	local model = block.model
	model:SetAttribute("BaseBlock", false)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanCollide = false
			d.Anchored = false
			d.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 8, -4, (math.random() - 0.5) * 8)
			d.AssemblyAngularVelocity = Vector3.new((math.random() - 0.5) * 4, (math.random() - 0.5) * 4, (math.random() - 0.5) * 4)
		end
	end
	Debris:AddItem(model, 2.0)
	if onCollapseEffect then
		onCollapseEffect(pos, made)
	end
	if onZombieCrush then
		onZombieCrush(pos, 5.5, 40)
	end
end

-- STRUCTURAL INTEGRITY: how many blocks out from solid ground each piece hangs. What hangs on nothing falls. ---------------------------------
local TOUCH = Vector3.new(0.3, 0.3, 0.3)
local swapModel: (Block, Building.Piece, boolean) -> ()

-- `near` is where the ground itself has just changed: only there is it felt for again.
function Base.recalcStability(near: Vector3?): number
	local spanOf: { [Block]: number } = {}
	local queue: { Block } = {}
	for _, block in byKey do
		if block.grounded == nil or near and (Building.gridToWorld(block.gx, block.gy, block.gz) - near).Magnitude < 14 then
			local held, gap = Placement.grounded(block.piece, block.gx, block.gy, block.gz, block.rot, block.mount)
			block.grounded = held
			if held and block.skirt and gap > block.skirt - 0.2 then -- the ground under its footing was dug away
				block.skirt = gap + 0.4
				swapModel(block, block.piece, block.damaged)
			end
		end
		if block.grounded then
			spanOf[block] = 0
			table.insert(queue, block)
		end
	end
	local head = 1
	while head <= #queue do
		local cur = queue[head]
		head += 1
		local climb = cur.piece.climbable
		if not cur.piece.canSupport and not climb or cur.mount and Building.FIT[cur.mount] then
			continue
		end
		local rec = Placement.recOf(cur.model) :: Placement.Rec
		for other in Placement.near(rec.clo - TOUCH, rec.chi + TOUCH) do
			local nb = byModel[other.model]
			if not nb or nb == cur or climb and not nb.piece.climbable then
				continue
			end
			local how = Placement.touch(rec.clo, rec.chi, other.clo, other.chi)
			if how then
				local span = spanOf[cur] + (if how == "side" or how == "in" then 1 else 0)
				if (how == "over" or span <= math.min(cur.piece.maxSpan, nb.piece.maxSpan)) and (spanOf[nb] == nil or span < spanOf[nb]) then
					spanOf[nb] = span
					table.insert(queue, nb)
				end
			end
		end
	end

	local fell = 0
	local spills: { { any } } = {}
	for _, block in table.clone(byKey) do
		local s = spanOf[block]
		if s == nil then
			if block.piece.storage then
				table.insert(spills, { World.unload(block.model) })
			end
			collapseBlock(block)
			fell += 1
		else
			block.span = s
			block.model:SetAttribute("Span", s)
		end
	end
	for _, spill in spills do -- only now is it known which floors are left to land on
		World.pour(spill[1], spill[2], {})
	end
	if fell > 0 then
		syncStats()
	end
	return fell
end

local function register(piece: Building.Piece, gx: number, gy: number, gz: number, rot: number, owner: number, hp: number, open: boolean, span: number, mount: string?, skirt: number?, swing: number?): Block
	local damaged = piece.damagedModel ~= nil and hp / piece.health <= 0.55
	local model = buildModel(piece, gx, gy, gz, rot, damaged, open, mount, skirt, swing)
	if piece.storage then
		World.makeContainer(model)
	end
	local block: Block = {
		key = Building.key(gx, gy, gz) .. (if mount then `,{rot}{mount}` else ""), -- four walls can share a cell
		gx = gx,
		gy = gy,
		gz = gz,
		rot = rot,
		piece = piece,
		model = model,
		hp = hp,
		damaged = damaged,
		open = open,
		span = span,
		owner = owner,
		mount = mount,
		skirt = skirt,
		swing = swing,
	}
	byKey[block.key] = block
	byModel[model] = block
	if piece.isBedroll then
		bedrolls[owner] = block
		syncPlayerMarker(owner, "BedrollPos", block)
	elseif piece.isClaim then
		claims[owner] = block
		syncPlayerMarker(owner, "ClaimPos", block)
	end
	writeAttrs(block)
	return block
end

-- PLACEMENT -----------------------------------------------------------------------------------------------
function Base.place(player: Player, pieceId: string, gx: number, gy: number, gz: number, rot: number, mount: string?): (boolean, string?, Model?)
	local piece = Building.PIECES[pieceId]
	if not piece then
		return false, "Unknown piece"
	end
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not head then
		return false, nil
	end
	local center = Building.gridToWorld(gx, gy, gz) + Vector3.new(0, GRID * 0.5, 0)
	if (center - head.Position).Magnitude > Building.REACH + 6 then
		return false, "Too far away"
	end
	local status, why, span = Placement.check(piece, gx, gy, gz, rot, mount)
	if status == "blocked" or status == "collapse" then
		return false, why
	end
	local skirt = nil
	if piece.canSupport and (mount == nil or mount == "edge") or mount == "floor" then
		local held, gap = Placement.grounded(piece, gx, gy, gz, rot, mount)
		skirt = if held and gap > 0.15 then gap + 0.4 else nil
	end

	-- One active Bedroll or Base Marker per player (placing a new one removes the old one cleanly)
	if piece.isBedroll and bedrolls[player.UserId] then
		local prev = bedrolls[player.UserId]
		unregister(prev)
		if prev.model.Parent then
			prev.model:Destroy()
		end
	elseif piece.isClaim and claims[player.UserId] then
		local prev = claims[player.UserId]
		unregister(prev)
		if prev.model.Parent then
			prev.model:Destroy()
		end
	end

	local block = register(piece, gx, gy, gz, rot, player.UserId, piece.health, false, span, mount, skirt)
	syncStats()
	return true, piece.name, block.model
end

function swapModel(block: Block, newPiece: Building.Piece, useDamaged: boolean)
	local oldModel = block.model
	local oldStore = if block.piece.storage then World.inside(oldModel) else nil
	byModel[oldModel] = nil
	local newModel = buildModel(newPiece, block.gx, block.gy, block.gz, block.rot, useDamaged, block.open, block.mount, block.skirt, block.swing)
	if oldStore then
		local nextStore = World.makeContainer(newModel)
		for k, v in oldStore do
			nextStore[k] = v
		end
	end
	Placement.remove(oldModel)
	oldModel:Destroy()
	block.piece = newPiece
	block.damaged = useDamaged
	block.model = newModel
	byModel[newModel] = block
	writeAttrs(block)
end

-- DAMAGE, REPAIR, UPGRADE, PICKUP, DOORS ------------------------------------------------------------------
function Base.damage(model: Instance, amount: number): (boolean, number, number, string)
	local block = Base.getBlock(model)
	if not block then
		return false, 0, 0, ""
	end
	block.hp = math.max(0, block.hp - math.max(1, amount))
	if block.hp <= 0 then
		local name = block.piece.name
		local maxHp = block.piece.health
		local pos = block.model:GetPivot().Position + Vector3.new(0, 2, 0)
		local made = block.piece.made
		local spilled, from = World.unload(block.model)
		unregister(block)
		block.model:Destroy()
		if onCollapseEffect then
			onCollapseEffect(pos, made)
		end
		Base.recalcStability()
		World.pour(spilled, from, {})
		syncStats()
		return true, 0, maxHp, name
	end
	local wantDamaged = block.piece.damagedModel ~= nil and (block.hp / block.piece.health) <= 0.55
	if wantDamaged ~= block.damaged then
		swapModel(block, block.piece, wantDamaged)
	else
		block.model:SetAttribute("Health", math.ceil(block.hp))
	end
	return false, block.hp, block.piece.health, block.piece.name
end

-- Repair if damaged, otherwise upgrade to next tier. `hasMat`/`takeMat` access player's inventory.
function Base.work(
	model: Instance,
	power: number,
	free: boolean,
	countMat: (id: string) -> number,
	takeMat: (id: string, n: number) -> ()
): (string, string)
	local block = Base.getBlock(model)
	if not block then
		return "none", ""
	end
	local piece = block.piece

	-- 1. REPAIR if below max HP
	if block.hp < piece.health then
		local healShare = math.clamp(0.25 * power, 0.2, 0.6)
		local missingShare = (piece.health - block.hp) / piece.health
		local actualShare = math.min(missingShare, healShare)
		local matCost = math.max(1, math.ceil(piece.repairFull * actualShare))
		if not free and countMat(piece.repairItem) < matCost then
			local matName = Items.ALL[piece.repairItem].name
			return "short", `Need {matCost} {matName} to repair`
		end
		if not free then
			takeMat(piece.repairItem, matCost)
		end
		block.hp = math.min(piece.health, block.hp + piece.health * actualShare)
		local wantDamaged = piece.damagedModel ~= nil and (block.hp / piece.health) <= 0.55
		if wantDamaged ~= block.damaged then
			swapModel(block, piece, wantDamaged)
		else
			block.model:SetAttribute("Health", math.ceil(block.hp))
		end
		return "repaired", `Repaired {piece.name} ({math.ceil(block.hp)}/{piece.health})`
	end

	-- 2. UPGRADE if at full health and next tier exists
	local up = piece.upgrade
	if not up then
		return "max", `{piece.name} is already max tier`
	end
	if not free then
		for _, need in up.cost do
			local needId, needN = need[1] :: string, need[2] :: number
			if countMat(needId) < needN then
				return "short", `Need {needN} {Items.ALL[needId].name} to upgrade`
			end
		end
		for _, need in up.cost do
			takeMat(need[1] :: string, need[2] :: number)
		end
	end

	local nextPiece = Building.PIECES[up.to]
	block.hp = nextPiece.health
	swapModel(block, nextPiece, false)
	Base.recalcStability()
	return "upgraded", `Upgraded to {nextPiece.name}`
end

-- Opens a door away from whoever stands at `from`, or toward them where something is in the way behind it.
function Base.toggleDoor(model: Instance, from: Vector3?): boolean
	local block = Base.getBlock(model)
	if not block or not block.piece.door then
		return false
	end
	local shut = Placement.pivot(block.piece, block.gx, block.gy, block.gz, block.rot, block.mount)
	local size = Placement.size(block.piece, block.mount)
	block.open = not block.open
	if block.open and from then
		local away = if shut:PointToObjectSpace(from).Z > 0 then -1 else 1
		block.swing = away
		for _, swing in { away, -away } do
			local leaf = openLeaf(shut, size, swing) * CFrame.new(0, size.Y / 2, 0)
			local right, back = leaf.RightVector * size.X / 2, leaf.LookVector * size.Z / 2
			local half = Vector3.new(math.abs(right.X) + math.abs(back.X), size.Y / 2, math.abs(right.Z) + math.abs(back.Z))
			local lo, hi = leaf.Position - half, leaf.Position + half
			local free = Placement.clash(lo, hi, false) == nil
			for rec in Placement.near(lo, hi) do
				local over = hi:Min(rec.hi) - lo:Max(rec.lo)
				if rec.model ~= block.model and over.X > 0.2 and over.Y > 0.2 and over.Z > 0.2 then
					free = false
				end
			end
			if free then
				block.swing = swing
				break
			end
		end
	end
	pose(block.model, block.piece, shut, size, block.open, block.swing)
	block.model:SetAttribute("Open", block.open)
	return true
end

function Base.pickup(model: Instance): string?
	local block = Base.getBlock(model)
	if not block or not block.piece.pickupItem then
		return nil
	end
	local itemId = block.piece.pickupItem
	unregister(block)
	block.model:Destroy()
	Base.recalcStability()
	syncStats()
	return itemId
end

function Base.clearAll(): number
	local count = 0
	for _, block in table.clone(byKey) do
		unregister(block)
		if block.model.Parent then
			block.model:Destroy()
		end
		count += 1
	end
	syncStats()
	return count
end

-- After digging or filling next to them.
function Base.refit(at: Vector3)
	for _, block in byKey do
		if block.mount == "edge" and (block.model:GetPivot().Position - at).Magnitude < 12 then
			wedge(block.model, block.piece, Placement.pivot(block.piece, block.gx, block.gy, block.gz, block.rot, block.mount), Placement.size(block.piece, block.mount), block.mount)
		end
	end
end

-- SAVING --------------------------------------------------------------------------------------------------
function Base.at(key: string): Block?
	return byKey[key]
end

function Base.snapshot(): { any }
	local list = {}
	for _, b in byKey do
		local inside = if b.piece.storage then World.inside(b.model) else nil
		table.insert(list, {
			p = b.piece.id, x = b.gx, y = b.gy, z = b.gz, r = b.rot, h = b.hp, o = b.open, u = b.owner, n = b.span,
			s = if inside then Items.pack(inside) else nil,
			m = b.mount, f = b.skirt, w = b.swing, -- only pieces placed since mounts exist have these
			um = b.upgradeMod, dw = b.dewWater, cr = b.crop, cs = b.cropStage,
		})
	end
	return list
end

-- Puts a saved base back as it stood. Nothing is tested for support, so loading never knocks anything down.
function Base.restore(list: { any })
	for i, b in list do
		local piece = Building.PIECES[b.p]
		if piece then
			local block = register(piece, b.x, b.y, b.z, b.r, b.u, b.h, b.o, b.n, b.m, b.f, b.w)
			block.upgradeMod = b.um
			block.dewWater = b.dw
			block.crop = b.cr
			block.cropStage = b.cs
			writeAttrs(block)
			if block.crop then
				updateCropVisual(block)
			end
			if b.s then
				local store = World.makeContainer(block.model)
				for place, stack in Items.load(b.s, Items.LOOT) do
					store[place] = stack
				end
			end
		end
		if i % 40 == 0 then
			task.wait()
		end
	end
	syncStats()
end

-- Shows somebody who has just come in where their own bedroll and claim are.
function Base.syncMarkers(player: Player)
	syncPlayerMarker(player.UserId, "BedrollPos", bedrolls[player.UserId])
	syncPlayerMarker(player.UserId, "ClaimPos", claims[player.UserId])
end

-- Returns player's active Bedroll world position (if placed), for custom respawn.
function Base.getBedroll(player: Player): Vector3?
	local blk = bedrolls[player.UserId]
	if blk and blk.model.Parent then
		return Building.gridToWorld(blk.gx, blk.gy, blk.gz)
	end
	return nil
end

local staticSafeZones: { { pos: Vector3, radius: number } } = {}

function Base.setStaticZones(zones: { { pos: Vector3, radius: number } })
	staticSafeZones = zones
end

-- True when pos falls inside any active Bedroll, Base Marker, or Trader Outpost ambient spawn deadzone.
function Base.isProtectedZone(pos: Vector3): boolean
	for _, z in staticSafeZones do
		if (pos.X - z.pos.X) ^ 2 + (pos.Z - z.pos.Z) ^ 2 <= z.radius * z.radius then
			return true
		end
	end
	for _, blk in bedrolls do
		if blk.model.Parent then
			local c = Building.gridToWorld(blk.gx, blk.gy, blk.gz)
			local r = blk.piece.claimRadius or 72
			if (pos.X - c.X) ^ 2 + (pos.Z - c.Z) ^ 2 <= r * r then
				return true
			end
		end
	end
	for _, blk in claims do
		if blk.model.Parent then
			local c = Building.gridToWorld(blk.gx, blk.gy, blk.gz)
			local r = blk.piece.claimRadius or 110
			if (pos.X - c.X) ^ 2 + (pos.Z - c.Z) ^ 2 <= r * r then
				return true
			end
		end
	end
	return false
end

-- True where a Base Marker stands whose owner has not let this survivor in. `may` answers who has.
function Base.claimed(pos: Vector3, may: (owner: number) -> boolean): boolean
	for owner, claim in claims do
		if claim.model.Parent and not may(owner) then
			local c = Building.gridToWorld(claim.gx, claim.gy, claim.gz)
			if (pos.X - c.X) ^ 2 + (pos.Z - c.Z) ^ 2 <= (claim.piece.claimRadius or 110) ^ 2 then
				return true
			end
		end
	end
	return false
end

-- True if somebody who has not let this survivor in has built that close.
function Base.strangers(pos: Vector3, radius: number, may: (owner: number) -> boolean): boolean
	for _, block in byKey do
		if not may(block.owner) then
			local c = Building.gridToWorld(block.gx, block.gy, block.gz)
			if (pos.X - c.X) ^ 2 + (pos.Z - c.Z) ^ 2 <= radius * radius then
				return true
			end
		end
	end
	return false
end

-- Finds the closest blocking or supporting base block near a zombie position (for siege attacks).
function Base.nearestTo(pos: Vector3, maxDist: number): (Model?, number)
	local best: Model? = nil
	local bestD = maxDist
	for _, block in byKey do
		if block.piece.door and block.open then
			continue
		end
		if block.piece.trap == "wire" then
			continue
		end
		local center = Building.gridToWorld(block.gx, block.gy, block.gz) + Vector3.new(0, GRID * 0.5, 0)
		local d = (center - pos).Magnitude
		if d < bestD then
			bestD = d
			best = block.model
		end
	end
	return best, bestD
end

-- Checks traps (SpikeTrap & BarbedWire) against active zombie positions.
local trapCooldown: { [Model]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any -- by zombie, then by trap
function Base.stepTraps(zombies: { { model: Model, pos: Vector3 } }, hurtZombie: (model: Model, dmg: number) -> ())
	local now = os.clock()
	for _, block in table.clone(byKey) do
		local trap = block.piece.trap
		if not trap or not block.model.Parent then
			continue
		end
		local center = Building.gridToWorld(block.gx, block.gy, block.gz) + Vector3.new(0, 1.5, 0)
		local radius = if trap == "wire" then 4.6 else 3.5
		for _, z in zombies do
			if (z.pos - center).Magnitude <= radius then
				if trap == "wire" then
					z.model:SetAttribute("WireSlowUntil", now + 0.9)
				end
				local rest = trapCooldown[z.model] or {}
				trapCooldown[z.model] = rest
				if (rest[block.key] or 0) <= now then
					rest[block.key] = now + (if trap == "spikes" then 0.75 else 0.9)
					if trap == "spikes" then
						hurtZombie(z.model, 34)
						Base.damage(block.model, 30)
						if not byKey[block.key] then
							break
						end
					elseif trap == "wire" then
						hurtZombie(z.model, 5)
						Base.damage(block.model, 4)
						if not byKey[block.key] then
							break
						end
					end
				end
			end
		end
	end
end

-- Workstation upgrades (Cooking Pot on Campfire, Crucible on Forge), Dew Collectors, Farm Plots & Warmth ----
function Base.installStationUpgrade(model: Instance, modId: string): (boolean, string)
	local block = Base.getBlock(model)
	if not block then
		return false, "Invalid station"
	end
	if modId == "pot" and block.piece.station ~= "campfire" then
		return false, "Cooking Pot only installs on a Campfire"
	elseif modId == "crucible" and block.piece.station ~= "forge" then
		return false, "Crucible only installs on a Forge"
	end
	if block.upgradeMod == modId then
		return false, "This station already has that upgrade installed"
	end
	block.upgradeMod = modId
	writeAttrs(block)
	return true, if modId == "pot" then "Installed Cooking Pot onto Campfire! Boiled Meat & Stew unlocked" else "Installed Crucible onto Forge! Bulk Forged Steel unlocked"
end

function Base.collectDew(model: Instance): number
	local block = Base.getBlock(model)
	if not block or block.piece.station ~= "dew" then
		return 0
	end
	local amt = math.floor(block.dewWater or 0)
	if amt <= 0 then
		return 0
	end
	block.dewWater = 0
	writeAttrs(block)
	return amt
end

function Base.plantCrop(model: Instance, cropId: string): (boolean, string)
	local block = Base.getBlock(model)
	if not block or block.piece.station ~= "farm" then
		return false, "Plant seeds on a Farm Plot"
	end
	if block.crop and block.crop ~= "" then
		return false, "Something is already growing in this Farm Plot"
	end
	block.crop = cropId
	block.cropStage = 0
	writeAttrs(block)
	updateCropVisual(block)
	return true, `Planted {cropId:sub(1, 1):upper() .. cropId:sub(2)}! Wait for it to mature`
end

function Base.harvestCrop(model: Instance): (string?, number, string?)
	local block = Base.getBlock(model)
	if not block or block.piece.station ~= "farm" or not block.crop or block.crop == "" then
		return nil, 0, "Nothing planted here"
	end
	if (block.cropStage or 0) < 100 then
		return nil, 0, `Crop is {math.floor(block.cropStage or 0)}% grown`
	end
	local crop = block.crop
	block.crop = nil
	block.cropStage = 0
	writeAttrs(block)
	updateCropVisual(block)
	return crop, 3, nil
end

function Base.warmthAt(pos: Vector3): number
	local warm = 0
	for _, block in byKey do
		if not block.model.Parent then
			continue
		end
		local st = block.piece.station
		local lt = block.piece.light
		if st == "campfire" or st == "forge" or lt == "fire" or lt == "torch" or lt == "lamp" then
			local c = Building.gridToWorld(block.gx, block.gy, block.gz)
			local d = (c - pos).Magnitude
			if (st == "campfire" or st == "forge" or lt == "fire") and d <= 24 then
				warm = math.max(warm, 20 * (1 - d / 28))
			elseif d <= 14 then
				warm = math.max(warm, 8 * (1 - d / 16))
			end
		end
	end
	return warm
end

local function hasSkyAbove(pos: Vector3, ignoreModel: Model): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ignoreModel }
	params.RespectCanCollide = true
	return workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, 90, 0), params) == nil
end

function Base.stepStations(dt: number, onHeat: ((pos: Vector3, amount: number) -> ())?)
	for _, block in byKey do
		if not block.model.Parent then
			continue
		end
		local st = block.piece.station
		local worldPos = Building.gridToWorld(block.gx, block.gy, block.gz)
		if st == "dew" then
			local cur = block.dewWater or 0
			if cur < 4 and hasSkyAbove(worldPos, block.model) then
				block.dewTimer = (block.dewTimer or 0) + dt
				if (block.dewTimer :: number) >= 300 then -- twelve a day, enough for two
					block.dewTimer = 0
					block.dewWater = math.min(4, cur + 1)
					writeAttrs(block)
				end
			end
		elseif st == "farm" and block.crop and block.crop ~= "" then
			local cur = block.cropStage or 0
			if cur < 100 then
				local rate = if hasSkyAbove(worldPos, block.model) then (100 / 900) else (100 / 2400) -- a quarter of a usual day
				local nextStage = math.min(100, cur + rate * dt)
				local prevStep = math.floor(cur / 20)
				block.cropStage = nextStage
				if math.floor(nextStage / 20) ~= prevStep or nextStage >= 100 then
					writeAttrs(block)
					updateCropVisual(block)
				end
			end
		elseif onHeat and (st == "forge" or st == "campfire" or st == "cementmixer" or st == "chemstation") then
			local hRate = if st == "forge" or st == "cementmixer" then 0.22 elseif st == "chemstation" then 0.16 else 0.1
			onHeat(worldPos, hRate * dt)
		end
	end
end

-- The campfires that came with the map crackle like the ones players build.
for _, spot in workspace:QueryDescendants("#FireSpot") do
	Sounds.loop("fire", spot)
end

return Base
