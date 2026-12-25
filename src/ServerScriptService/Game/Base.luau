--!strict
-- Server-authoritative player base manager: 4-stud voxel grid placement, in-place upgrades & repairs,
-- damaged mesh swapping, BFS structural integrity & real collapse, openable doors, ladders, lights,
-- player storage crates, and live spike/barbed-wire traps.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Building = require(GameFolder:WaitForChild("Building"))
local Items = require(GameFolder:WaitForChild("Items"))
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
	cells: { string }, -- every grid cell occupied (1 for 4x4x4, 2 for 4x8 doors / 8-wide walls)
}

local byKey: { [string]: Block } = {} -- primary key -> Block
local occupied: { [string]: Block } = {} -- any occupied cell key -> Block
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

function Base.occupiedCells(gx: number, gy: number, gz: number, rot: number, piece: Building.Piece): { { number } }
	local cells = {}
	local w = piece.width or 1
	local h = piece.height or 1
	local stepX, stepZ = 1, 0
	if rot % 2 == 1 then
		stepX, stepZ = 0, 1
	end
	for dy = 0, h - 1 do
		if w == 1 then
			table.insert(cells, { gx, gy + dy, gz })
		else
			-- 8-stud wide pieces span two adjacent grid cells centered on (gx, gz)
			table.insert(cells, { gx, gy + dy, gz })
			table.insert(cells, { gx + stepX, gy + dy, gz + stepZ })
		end
	end
	return cells
end

local function isGroundedCell(gx: number, gy: number, gz: number): boolean
	local pos = Building.gridToWorld(gx, gy, gz)
	local params = RaycastParams.new()
	local ignore: { Instance } = { folder }
	local zf = workspace:FindFirstChild("Zombies")
	if zf then
		table.insert(ignore, zf)
	end
	local df = workspace:FindFirstChild("Drops")
	if df then
		table.insert(ignore, df)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	-- Raycast down from slightly above the bottom face to detect terrain or world floor/building below
	local hit = workspace:Raycast(pos + Vector3.new(0, 1.2, 0), Vector3.new(0, -2.8, 0), params)
	return hit ~= nil
end

-- Decorate newly spawned model with collision, lights, climbable truss, door hinge, etc.
local function buildModel(piece: Building.Piece, gx: number, gy: number, gz: number, rot: number, useDamaged: boolean, isOpen: boolean): Model
	local modelName = if useDamaged and piece.damagedModel then piece.damagedModel else piece.model
	local remade = Remade(buildings, piece.id)
	local src = remade or buildings:FindFirstChild(modelName) or buildings:FindFirstChild(piece.model)
	assert(src and src:IsA("Model"), `Missing building model {modelName}`)
	local model = src:Clone()
	model.Name = piece.name

	local baseCF = Building.cellCFrame(gx, gy, gz, rot)
	if (piece.width or 1) == 2 then
		-- Center 8-stud wide wall across its 2 occupied cells
		baseCF *= CFrame.new(GRID * 0.5, 0, 0)
	end
	if piece.door and isOpen then
		-- Swing open 90 degrees around the left hinge edge (-2 studs local X)
		local hinge = baseCF * CFrame.new(-GRID * 0.5, 0, 0)
		baseCF = hinge * CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(GRID * 0.5, 0, 0)
	end
	model:PivotTo(baseCF)

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanQuery = true
			if piece.trap or piece.isBedroll then -- solid spikes were a step up onto the wall behind them
				d.CanCollide = false
			elseif piece.door then
				d.CanCollide = not isOpen
			else
				d.CanCollide = true
			end
			if not model.PrimaryPart then
				model.PrimaryPart = d
			end
		elseif d:IsA("SurfaceAppearance") and piece.tint and not remade then
			d.Color = piece.tint
		end
	end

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
		truss.CFrame = baseCF * CFrame.new(0, GRID * 0.5, 0)
		truss.Parent = model
	end

	-- Campfire flame & warm light
	if piece.light == "fire" then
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
	model:SetAttribute("MaxHealth", piece.health)
	model:SetAttribute("Damaged", useDamaged)
	model:SetAttribute("Open", isOpen)
	model.Parent = folder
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
end

local function unregister(block: Block)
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
	for _, ck in block.cells do
		if occupied[ck] == block then
			occupied[ck] = nil
		end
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

-- STRUCTURAL INTEGRITY SOLVER (BFS from grounded columns -> collapses unsupported overhangs) --------------
function Base.recalcStability(): number
	local spanOf: { [Block]: number } = {}
	local queue: { Block } = {}
	local qHead = 1

	-- Pass 1: find directly grounded blocks (span = 0)
	for _, block in byKey do
		if isGroundedCell(block.gx, block.gy, block.gz) then
			spanOf[block] = 0
			table.insert(queue, block)
		end
	end

	-- Pass 2: propagate vertical columns upward (unbroken column to ground stays span = 0)
	while qHead <= #queue do
		local cur = queue[qHead]
		qHead += 1
		if cur.piece.canSupport then
			local topY = cur.gy + (cur.piece.height or 1)
			local above = occupied[Building.key(cur.gx, topY, cur.gz)]
			if above and spanOf[above] == nil then
				spanOf[above] = 0
				table.insert(queue, above)
			end
		end
	end

	-- Pass 3: BFS horizontally from grounded/column blocks up to material maxSpan
	local bfs: { Block } = {}
	for b in spanOf do
		table.insert(bfs, b)
	end
	local head = 1
	local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 0, 1, 0 }, { 0, -1, 0 } }
	while head <= #bfs do
		local cur = bfs[head]
		head += 1
		local curSpan = spanOf[cur]
		if not cur.piece.canSupport then
			continue
		end
		for _, dir in DIRS do
			local nx, ny, nz = cur.gx + dir[1], cur.gy + dir[2], cur.gz + dir[3]
			local nb = occupied[Building.key(nx, ny, nz)]
			if nb and nb ~= cur then
				local stepCost = if dir[2] ~= 0 then 0 else 1
				local nextSpan = curSpan + stepCost
				local limit = math.min(cur.piece.maxSpan, nb.piece.maxSpan)
				-- Non-column upward extension still requires parent to be within span
				if nextSpan <= limit and (spanOf[nb] == nil or nextSpan < spanOf[nb]) then
					spanOf[nb] = nextSpan
					table.insert(bfs, nb)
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

-- Predicts stability of a hypothetical placement at (gx, gy, gz) WITHOUT mutating world state:
-- returns "ok" | "strain" | "collapse" | "blocked"
function Base.previewSupport(gx: number, gy: number, gz: number, rot: number, piece: Building.Piece): (string, number)
	local cells = Base.occupiedCells(gx, gy, gz, rot, piece)
	for _, c in cells do
		if occupied[Building.key(c[1], c[2], c[3])] then
			return "blocked", 99
		end
	end
	if isGroundedCell(gx, gy, gz) then
		return "ok", 0
	end
	local bestSpan = 999
	-- Check below first (column)
	local below = occupied[Building.key(gx, gy - 1, gz)]
	if below and below.piece.canSupport then
		bestSpan = math.min(bestSpan, below.span)
	end
	-- Check 4 horizontal neighbors
	for _, dir in { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
		local nb = occupied[Building.key(gx + dir[1], gy + dir[2], gz + dir[3])]
		if nb and nb.piece.canSupport then
			local cand = nb.span + 1
			if cand <= math.min(nb.piece.maxSpan, piece.maxSpan) then
				bestSpan = math.min(bestSpan, cand)
			end
		end
	end
	if bestSpan > piece.maxSpan then
		return "collapse", bestSpan
	elseif bestSpan >= math.max(1, piece.maxSpan - 1) then
		return "strain", bestSpan
	end
	return "ok", bestSpan
end

local function register(piece: Building.Piece, gx: number, gy: number, gz: number, rot: number, owner: number, hp: number, open: boolean, span: number): Block
	local cellKeys = {}
	for _, c in Base.occupiedCells(gx, gy, gz, rot, piece) do
		table.insert(cellKeys, Building.key(c[1], c[2], c[3]))
	end
	local damaged = piece.damagedModel ~= nil and hp / piece.health <= 0.55
	local model = buildModel(piece, gx, gy, gz, rot, damaged, open)
	if piece.storage then
		World.makeContainer(model)
	end
	local block: Block = {
		key = Building.key(gx, gy, gz),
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
		cells = cellKeys,
	}
	byKey[block.key] = block
	byModel[model] = block
	for _, ck in cellKeys do
		occupied[ck] = block
	end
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
function Base.place(player: Player, pieceId: string, gx: number, gy: number, gz: number, rot: number): (boolean, string?)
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

	local status, span = Base.previewSupport(gx, gy, gz, rot, piece)
	if status == "blocked" then
		return false, "Space is occupied"
	end
	if status == "collapse" then
		return false, "No support — build a pillar or wall underneath"
	end

	-- Prevent entombing a player inside a solid block
	if not piece.trap and not piece.door and not piece.isBedroll then
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and (r.Position - center).Magnitude < 2.6 then
				return false, "Too close to stand here"
			end
		end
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

	register(piece, gx, gy, gz, rot % 4, player.UserId, piece.health, false, span)
	syncStats()
	return true, piece.name
end

local function swapModel(block: Block, newPiece: Building.Piece, useDamaged: boolean)
	local oldModel = block.model
	local oldStore = if block.piece.storage then World.inside(oldModel) else nil
	byModel[oldModel] = nil
	local newModel = buildModel(newPiece, block.gx, block.gy, block.gz, block.rot, useDamaged, block.open)
	if oldStore then
		local nextStore = World.makeContainer(newModel)
		for k, v in oldStore do
			nextStore[k] = v
		end
	end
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

function Base.toggleDoor(model: Instance): boolean
	local block = Base.getBlock(model)
	if not block or not block.piece.door then
		return false
	end
	block.open = not block.open
	local baseCF = Building.cellCFrame(block.gx, block.gy, block.gz, block.rot)
	if block.open then
		local hinge = baseCF * CFrame.new(-GRID * 0.5, 0, 0)
		baseCF = hinge * CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(GRID * 0.5, 0, 0)
	end
	block.model:PivotTo(baseCF)
	for _, d in block.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = not block.open
		end
	end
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
		})
	end
	return list
end

-- Puts a saved base back as it stood. Nothing is tested for support, so loading never knocks anything down.
function Base.restore(list: { any })
	for i, b in list do
		local piece = Building.PIECES[b.p]
		if piece then
			local block = register(piece, b.x, b.y, b.z, b.r, b.u, b.h, b.o, b.n)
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

-- Reduces PvP damage against another player's claimed blocks by 75%.
function Base.isClaimedByOther(model: Instance, attacker: Player?): boolean
	if not attacker then
		return false
	end
	local blk = Base.getBlock(model)
	if not blk or blk.owner == attacker.UserId then
		return false
	end
	local claim = claims[blk.owner]
	if not claim or not claim.model.Parent then
		return false
	end
	local bc = Building.gridToWorld(blk.gx, blk.gy, blk.gz)
	local cc = Building.gridToWorld(claim.gx, claim.gy, claim.gz)
	local r = claim.piece.claimRadius or 110
	return (bc.X - cc.X) ^ 2 + (bc.Z - cc.Z) ^ 2 <= r * r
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
local trapCooldown: { [string]: number } = {}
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
				local cdKey = block.key .. ":" .. tostring(z.model)
				if (trapCooldown[cdKey] or 0) <= now then
					trapCooldown[cdKey] = now + (if trap == "spikes" then 0.75 else 0.9)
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

-- The campfires that came with the map crackle like the ones players build.
for _, spot in workspace:QueryDescendants("#FireSpot") do
	Sounds.loop("fire", spot)
end

return Base
