--!strict
-- Server-authoritative Electricity Grid & Powered Horde Traps:
-- Generators burn gas to push watts across visible sagging Beams to Floodlights,
-- Shock Fence Posts (stun + shock arc), Floor Saws, Wall Darts, and Sentry Guns.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Building = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Building"))
local Sounds = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Sounds"))
local Base = require(script.Parent.Base)

local Electricity = {}

type GenState = {
	model: Model,
	fuel: number, -- 0..200
	on: boolean,
}

type Link = {
	from: Model,
	to: Model,
	beam: Beam,
	isFenceArc: boolean,
}

local generators: { [Model]: GenState } = {}
local links: { Link } = {}
local powered: { [Model]: boolean } = {}
local rested: { [Instance]: { [Instance]: number } } = {}
local onShotFx: ((fromPos: Vector3, toPos: Vector3, kind: string) -> ())? = nil

local WATTS_COST: { [string]: number } = {
	floodlight = 10,
	efence = 15,
	bladetrap = 25,
	darttrap = 20,
	turret = 45,
}

-- True once every `gap` seconds for this trap on this victim.
local function due(trap: Instance, victim: Instance, gap: number, now: number): boolean
	local by = rested[trap]
	if not by then
		by = {}
		rested[trap] = by
	end
	if (by[victim] or 0) > now then
		return false
	end
	for other, till in by do
		if till <= now then
			by[other] = nil
		end
	end
	by[victim] = now + gap
	return true
end

-- Nothing solid between a trap and a zombie.
local function clearShot(trap: Model, from: Vector3, zombie: Model, at: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { trap, zombie.Parent :: Instance }
	params.RespectCanCollide = true
	return workspace:Raycast(from, at + Vector3.new(0, 1.5, 0) - from, params) == nil
end

local function setPowered(model: Model, on: boolean)
	model:SetAttribute("Powered", on)
	if model:GetAttribute("Piece") == "floodlight" then
		for _, d in model:GetDescendants() do
			if d:IsA("Light") then
				d.Enabled = on
			end
		end
	end
end

local function getAttach(model: Model): Attachment?
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return nil
	end
	local name = "PowerAtt"
	local att = part:FindFirstChild(name) :: Attachment?
	if not att then
		att = Instance.new("Attachment")
		att.Name = name
		att.Position = Vector3.new(0, part.Size.Y / 2 - 0.15, 0) -- the top of the thing itself
		att.Parent = part
	end
	return att
end

local function ensureGen(model: Model, fuel: number?): GenState
	local g = generators[model]
	if not g then
		g = { model = model, fuel = fuel or 80, on = false }
		generators[model] = g
		model:SetAttribute("GenOn", false)
		model:SetAttribute("GenFuel", math.round(g.fuel))
		model:SetAttribute("GenLoad", 0)
	end
	return g
end

function Electricity.fuelIn(model: Model): number?
	local g = generators[model]
	return if g then g.fuel else nil
end

function Electricity.registerBlock(model: Model, piece: Building.Piece, fuel: number?)
	if piece.electric == "generator" then
		ensureGen(model, fuel)
	elseif piece.electric then
		setPowered(model, false)
	end
end

function Electricity.recalcPower()
	table.clear(powered)
	-- Prune dead links
	local wired: { [Model]: boolean } = {}
	for i = #links, 1, -1 do
		local lk = links[i]
		wired[lk.from], wired[lk.to] = true, true
		if not lk.from.Parent or not lk.to.Parent then
			if lk.beam.Parent then
				lk.beam:Destroy()
			end
			table.remove(links, i)
		end
	end

	-- Adjacency map (undirected for relay chaining from generators)
	local adj: { [Model]: { Model } } = {}
	for _, lk in links do
		adj[lk.from] = adj[lk.from] or {}
		adj[lk.to] = adj[lk.to] or {}
		table.insert(adj[lk.from], lk.to)
		table.insert(adj[lk.to], lk.from)
	end

	for model, g in table.clone(generators) do
		if not model.Parent then
			generators[model] = nil
			continue
		end
		local wattsUsed = 0
		if g.on and g.fuel > 0 then
			powered[model] = true
			local q: { Model } = { model }
			local visited: { [Model]: boolean } = { [model] = true }
			local head = 1
			while head <= #q do
				local cur = q[head]
				head += 1
				local nbs = adj[cur]
				if nbs then
					for _, nb in nbs do
						if not visited[nb] and nb.Parent then
							visited[nb] = true
							local pid = nb:GetAttribute("Piece") :: string?
							local piece = if pid then Building.PIECES[pid] else nil
							local cost = if piece and piece.electric then (WATTS_COST[piece.electric] or 10) else 10
							if wattsUsed + cost <= 300 then
								wattsUsed += cost
								powered[nb] = true
								table.insert(q, nb)
							end
						end
					end
				end
			end
		end
		model:SetAttribute("GenOn", g.on and g.fuel > 0)
		local hum = model.PrimaryPart and model.PrimaryPart:FindFirstChild("engine") :: Sound?
		if hum then
			hum.Playing = g.on and g.fuel > 0
		elseif g.on and g.fuel > 0 and model.PrimaryPart then
			Sounds.loop("engine", model.PrimaryPart, 1.25)
		end
		model:SetAttribute("GenFuel", math.round(g.fuel))
		model:SetAttribute("GenLoad", wattsUsed)
	end

	-- Update visuals & Powered attribute on all linked devices
	for _, lk in links do
		local isP = powered[lk.from] == true and powered[lk.to] == true
		if lk.isFenceArc then
			lk.beam.Enabled = isP
		end
	end
	for model in wired do
		if model.Parent then
			setPowered(model, powered[model] == true)
		end
	end
end

function Electricity.interactGenerator(model: Model, holdingGas: boolean, free: boolean, takeGas: () -> boolean): (boolean, string)
	local g = ensureGen(model)
	if holdingGas or g.fuel < 5 then
		if g.fuel >= 198 then
			return true, "Generator tank is full (200/200)"
		end
		if free or takeGas() then
			g.fuel = math.min(200, g.fuel + 100)
			g.on = true
			Electricity.recalcPower()
			return true, `Refueled Generator ({math.round(g.fuel)}/200) — Power ON`
		else
			return false, "Generator out of gas! Need a Gas Can"
		end
	end
	g.on = not g.on
	Electricity.recalcPower()
	return true, if g.on then `Generator ON (Fuel {math.round(g.fuel)}/200)` else "Generator OFF"
end

function Electricity.wire(fromModel: Model, toModel: Model): (boolean, string)
	if fromModel == toModel then
		return false, "Select a second electric block to connect"
	end
	local b1 = Base.getBlock(fromModel)
	local b2 = Base.getBlock(toModel)
	if not b1 or not b2 or not b1.piece.electric or not b2.piece.electric then
		return false, "Both blocks must be electrical (Generator, Fence, Floor Saw, Wall Darts, Turret, Floodlight)"
	end
	local p1, p2 = fromModel:GetPivot().Position, toModel:GetPivot().Position
	if (p1 - p2).Magnitude > 52 then
		return false, "Too far apart (max wire length: 52 studs)"
	end
	for _, lk in links do
		if (lk.from == fromModel and lk.to == toModel) or (lk.from == toModel and lk.to == fromModel) then
			return false, "Already wired together"
		end
	end
	local a0 = getAttach(fromModel)
	local a1 = getAttach(toModel)
	if not a0 or not a1 then
		return false, "Could not attach wire"
	end

	local isFenceArc = b1.piece.electric == "efence" and b2.piece.electric == "efence"
	local beam = Instance.new("Beam")
	beam.Name = if isFenceArc then "ElectricArc" else "PowerWire"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	if isFenceArc then
		beam.Color = ColorSequence.new(Color3.fromRGB(92, 224, 255))
		beam.Width0, beam.Width1 = 0.24, 0.24
		beam.LightEmission = 1
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Enabled = false
	else
		beam.Color = ColorSequence.new(Color3.fromRGB(36, 36, 38))
		beam.Width0, beam.Width1 = 0.14, 0.14
		beam.CurveSize0, beam.CurveSize1 = -1.6, 1.6
	end
	beam.Parent = fromModel

	table.insert(links, { from = fromModel, to = toModel, beam = beam, isFenceArc = isFenceArc })
	Electricity.recalcPower()
	return true, if isFenceArc then "Connected Electric Fence Arc!" else `Wired {b1.piece.name} -> {b2.piece.name}`
end

function Electricity.snapshot(): any
	local gens, wires = {}, {}
	for model, g in generators do
		local block = Base.getBlock(model)
		if block then
			table.insert(gens, { at = block.key, fuel = g.fuel, on = g.on })
		end
	end
	for _, lk in links do
		local a, b = Base.getBlock(lk.from), Base.getBlock(lk.to)
		if a and b then
			table.insert(wires, { a.key, b.key })
		end
	end
	return { gens = gens, wires = wires }
end

-- Call once the base is back.
function Electricity.restore(saved: any)
	for _, gen in saved.gens do
		local block = Base.at(gen.at)
		if block then
			local g = ensureGen(block.model)
			g.fuel, g.on = gen.fuel, gen.on
		end
	end
	for _, wire in saved.wires do
		local a, b = Base.at(wire[1]), Base.at(wire[2])
		if a and b then
			Electricity.wire(a.model, b.model)
		end
	end
	Electricity.recalcPower()
end

local function distToSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local lenSq = ab:Dot(ab)
	if lenSq < 0.001 then
		return (p - a).Magnitude
	end
	local t = math.clamp((p - a):Dot(ab) / lenSq, 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function showTracer(fromPos: Vector3, toPos: Vector3, color: Color3, width: number)
	local a0 = Instance.new("Attachment")
	a0.Position = fromPos
	a0.Parent = workspace.Terrain
	local a1 = Instance.new("Attachment")
	a1.Position = toPos
	a1.Parent = workspace.Terrain
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(color)
	b.LightEmission = 1
	b.Width0, b.Width1 = width, width * 0.5
	b.FaceCamera = true
	b.Parent = a0
	Debris:AddItem(a0, 0.12)
	Debris:AddItem(a1, 0.12)
end

function Electricity.setShotFx(cb: (fromPos: Vector3, toPos: Vector3, kind: string) -> ())
	onShotFx = cb
end

function Electricity.step(dt: number, liveZombies: { { model: Model, pos: Vector3 } }, hurtZombie: (model: Model, dmg: number) -> ())
	local now = os.clock()
	local needRecalc = false

	-- 1. Burn fuel on active generators
	for model, g in table.clone(generators) do
		if not model.Parent then
			generators[model] = nil
			needRecalc = true
			continue
		end
		if g.on and g.fuel > 0 then
			local load = (model:GetAttribute("GenLoad") :: number?) or 0
			local burn = 0.18 + 0.35 * math.clamp(load / 300, 0, 1)
			g.fuel = math.max(0, g.fuel - burn * dt)
			model:SetAttribute("GenFuel", math.round(g.fuel))
			if g.fuel <= 0 then
				g.on = false
				needRecalc = true
			end
		end
	end
	for _, lk in links do
		if not lk.from.Parent or not lk.to.Parent then -- a broken post cuts off everything behind it
			needRecalc = true
			break
		end
	end
	if needRecalc then
		Electricity.recalcPower()
	end

	-- 2. Electric Fence Arcs shock zombies crossing between posts
	for _, lk in links do
		if lk.isFenceArc and lk.beam.Enabled and lk.from.Parent and lk.to.Parent then
			local pA = lk.from:GetPivot().Position + Vector3.new(0, 2, 0)
			local pB = lk.to:GetPivot().Position + Vector3.new(0, 2, 0)
			for _, z in liveZombies do
				if distToSegment(z.pos, pA, pB) <= 3.6 then
					z.model:SetAttribute("ShockUntil", now + 1.8)
					if due(lk.from, z.model, 0.75, now) then
						hurtZombie(z.model, 20)
						showTracer(pA, z.pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(110, 232, 255), 0.32)
					end
				end
			end
		end
	end

	-- 3. Powered Traps (Floor Saw, Wall Darts, Sentry Gun)
	for model, isOn in table.clone(powered) do
		if not isOn or not model.Parent then
			powered[model] = nil
			continue
		end
		local pid = model:GetAttribute("Piece") :: string?
		local piece = if pid then Building.PIECES[pid] else nil
		if not piece or not piece.electric then
			continue
		end
		local pos = model:GetPivot().Position + Vector3.new(0, math.min(2.2, piece.size.Y / 2), 0)
		local kind = piece.electric

		if kind == "bladetrap" then
			-- Spin blade trap smoothly & slice nearby zombies
			local blades = model:FindFirstChild("Rotor") :: Model? or model
			blades:PivotTo(blades:GetPivot() * CFrame.Angles(0, dt * 9.5, 0))
			for _, z in liveZombies do
				if (z.pos - pos).Magnitude <= 5.6 and due(model, z.model, 0.45, now) then
					hurtZombie(z.model, 52)
				end
			end
		elseif kind == "darttrap" then
			local fwd = model:GetPivot().LookVector
			for _, z in liveZombies do
				local diff = z.pos - pos
				local dist = diff.Magnitude
				if dist <= 30 and dist > 1 and diff.Unit:Dot(fwd) > 0.88 and clearShot(model, pos, z.model, z.pos) then
					if due(model, model, 0.45, now) then
						hurtZombie(z.model, 62)
						showTracer(pos, z.pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 224, 150), 0.16)
					end
					break
				end
			end
		elseif kind == "turret" then
			local base = model:GetPivot().Position
			local muzzle = base + Vector3.new(0, model:GetExtentsSize().Y * 0.8, 0)
			local bestZ: { model: Model, pos: Vector3 }? = nil
			local bestD = 56
			for _, z in liveZombies do
				local d = (z.pos - pos).Magnitude
				if d < bestD and clearShot(model, muzzle, z.model, z.pos) then
					bestD = d
					bestZ = z
				end
			end
			if bestZ and due(model, model, 0.34, now) then
				hurtZombie(bestZ.model, 22)
				model:PivotTo(CFrame.lookAt(base, Vector3.new(bestZ.pos.X, base.Y, bestZ.pos.Z)))
				local targetPt = bestZ.pos + Vector3.new(0, 2.2, 0)
				showTracer(muzzle, targetPt, Color3.fromRGB(255, 214, 96), 0.22)
				if onShotFx then
					onShotFx(muzzle, targetPt, "pistol")
				end
			end
		end
	end
end

return Electricity
