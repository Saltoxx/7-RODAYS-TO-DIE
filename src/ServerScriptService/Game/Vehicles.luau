--!strict
-- Server-authoritative drivable vehicle controller: spawns detailed multi-part vehicles,
-- runs smooth spring-held terrain-following physics, fuel/stamina consumption, headlights,
-- trunk storage, zombie roadkill, and inventory pack-up.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local VSpecs = require(GameFolder:WaitForChild("Vehicles"))
local Items = require(GameFolder:WaitForChild("Items"))
local World = require(script.Parent.World)

local Vehicles = {}

local folder = Instance.new("Folder")
folder.Name = "Vehicles"
folder.Parent = workspace

type Entry = {
	id: number,
	kind: string,
	spec: VSpecs.Spec,
	ownerId: number,
	model: Model,
	chassis: BasePart,
	seat: VehicleSeat,
	headlight: SpotLight,
	fuel: number,
	hp: number,
	lightsOn: boolean,
	speed: number,
	yaw: number,
	climbInput: number,
	rotorAngle: number,
	rotorMotor: Motor6D?,
	pusherMotor: Motor6D?,
	smoke: ParticleEmitter?,
	linVel: LinearVelocity,
	alignOri: AlignOrientation,
	nextRoadkill: number,
	uid: string?, skin: string?, -- of the item it was set down from; both go back into it
}

local DRIVE_FORCE = 180000
local LIFT_FORCE = 1e6 -- plenty: it only has to hold the springs, and too little makes the ride bounce
local nextId = 1
local active: { [Model]: Entry } = {}
local onRoadkill: ((pos: Vector3, radius: number, dmg: number, driver: Player?) -> number)? = nil

local function publishMap()
	local out = {}
	for _, e in active do
		if e.model.Parent and e.chassis.Parent then
			local p = e.chassis.Position
			table.insert(out, { id = e.id, kind = e.kind, name = e.spec.name, x = math.round(p.X), z = math.round(p.Z) })
		end
	end
	ReplicatedStorage:SetAttribute("Vehicles", HttpService:JSONEncode(out))
end

local function weldPart(parent: Model, root: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	if shape then
		p.Shape = shape
	end
	if transparency then
		p.Transparency = transparency
	end
	p.CanCollide = false
	p.Massless = true
	p.CFrame = root.CFrame * offset
	p.Parent = parent
	local wc = Instance.new("WeldConstraint")
	wc.Part0, wc.Part1 = root, p
	wc.Parent = p
	return p
end

-- The vehicle's own models out of ServerStorage.Buildings, by name; nothing while one of them is still to be imported.
local warned: { [string]: boolean } = {}
local function rigModels(id: string): { [string]: BasePart }?
	local store = ServerStorage:WaitForChild("Buildings")
	local rig = VSpecs.RIGS[id]
	if not rig then
		return nil
	end
	local names = table.clone(rig.body)
	table.insert(names, rig.glass)
	for _, joint in rig.joints do
		table.insert(names, joint.model)
	end
	for _, spin in rig.spins or {} do
		table.insert(names, spin.model)
	end
	local found = {}
	for _, name in names do
		local model = store:FindFirstChild(name)
		local part = model and model:FindFirstChildWhichIsA("BasePart", true)
		if not part then
			if not warned[id] then
				warned[id] = true
				warn(`[Vehicles] {name} is not imported yet, so the {id} uses its stand-in`)
			end
			return nil
		end
		found[name] = part
	end
	return found
end

-- One of those models, joined to the chassis. `at` is where the model's own zero goes, measured from the chassis.
local function join(model: Model, chassis: BasePart, template: BasePart, at: CFrame, jointName: string)
	local part = template:Clone()
	part.Anchored, part.CanCollide, part.Massless = false, false, true
	part.CFrame = chassis.CFrame * at * template.CFrame
	part.Parent = model
	local motor = Instance.new("Motor6D")
	motor.Name = jointName
	motor.Part0, motor.Part1 = chassis, part
	motor.C0, motor.C1 = at, template.CFrame:Inverse()
	motor.Parent = chassis
	return part
end

-- Roblox sits every body the same height above a seat, so riders float. This rests them on the cushion, whatever their size,
-- and leans them forward only as far as their arms need to reach the bars.
local CUSHION = 0.42 -- the top of every seat model, above the middle of its Seat
local function fitRider(seat: BasePart, character: Instance, grip: Vector3?)
	local weld = seat:WaitForChild("SeatWeld", 2) :: Weld?
	if not weld then
		return
	end
	local function part(name: string): any
		return character:FindFirstChild(name)
	end
	local function joint(limb: string, name: string): CFrame
		return part(limb)[name .. "RigAttachment"].CFrame
	end
	local ok, err = pcall(function()
		local hips = weld.C0 * weld.C1:Inverse() * joint("HumanoidRootPart", "Root") * joint("LowerTorso", "Root"):Inverse()
		local bottom = hips.Y - part("LowerTorso").Size.Y / 2
		local sit = CFrame.new(0, CUSHION, 0)
		if grip then
			local shoulder = (hips * joint("LowerTorso", "Waist") * joint("UpperTorso", "Waist"):Inverse() * joint("UpperTorso", "RightShoulder")).Position - Vector3.new(0, bottom, 0)
			local reach = (joint("RightUpperArm", "RightElbow").Position - joint("RightUpperArm", "RightShoulder").Position).Magnitude
				+ (joint("RightLowerArm", "RightWrist").Position - joint("RightLowerArm", "RightElbow").Position).Magnitude
				+ (part("RightHand").RightGripAttachment.Position - joint("RightHand", "RightWrist").Position).Magnitude
			for lean = 0, 30, 3 do
				sit = CFrame.new(0, CUSHION, -0.4 * lean / 30) * CFrame.Angles(-math.rad(lean), 0, 0)
				if (sit * shoulder - grip).Magnitude <= reach * 0.97 then
					break
				end
			end
		end
		weld.C0 = sit * CFrame.new(0, -bottom, 0) * weld.C0
	end)
	if not ok then
		warn(`[Vehicles] rider keeps the plain sitting height: {err}`) -- not an R15 body
	end
end

local function fitRiders(seat: Seat | VehicleSeat, grip: Vector3?)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		if humanoid and humanoid.Parent then
			fitRider(seat, humanoid.Parent, grip)
		end
	end)
end

-- On a bike the rider holds the bars and puts their feet on the pegs; the plain sitting pose sticks the legs straight out.
local function poseRider(seat: VehicleSeat, chassis: BasePart, spec: VSpecs.Spec)
	local rig = VSpecs.RIGS[spec.id]
	if not rig.grip or not rig.feet then
		return
	end
	local fork = (chassis:FindFirstChild("Joint1") :: Motor6D).Part1 :: BasePart
	local ground = chassis.CFrame * CFrame.new(0, -spec.rideHeight, 0)
	local function spot(part: BasePart, at: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = "RiderSpot"
		a.CFrame = part.CFrame:ToObjectSpace(ground * CFrame.new(at))
		a.Parent = part
		return a
	end
	local limbs = {}
	for i, side in { "Left", "Right" } do
		local x = if i == 1 then -1 else 1
		local seatAt = rig.seats[1]
		table.insert(limbs, { side .. "UpperArm", side .. "Hand", side .. "GripAttachment", spot(fork, rig.grip * Vector3.new(x, 1, 1)), spot(chassis, seatAt + Vector3.new(3 * x, -1, 1)) })
		table.insert(limbs, { side .. "UpperLeg", side .. "Foot", side .. "FootAttachment", spot(chassis, rig.feet[i]), spot(chassis, seatAt + Vector3.new(x, 0.5, -5)) })
	end
	local controls: { Instance } = {}
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		for _, ik in controls do
			ik:Destroy()
		end
		table.clear(controls)
		local humanoid = seat.Occupant
		local character = humanoid and humanoid.Parent
		if not humanoid or not character then
			return
		end
		for _, limb in limbs do
			local upper, tip = character:FindFirstChild(limb[1]), character:FindFirstChild(limb[2])
			if upper and tip then
				local ik = Instance.new("IKControl")
				ik.Name = "Ride" .. limb[2]
				ik.Type = Enum.IKControlType.Position
				ik.Priority = 2 -- over the arms that hold an item
				ik.ChainRoot, ik.EndEffector = upper, tip:FindFirstChild(limb[3]) or tip
				ik.Target, ik.Pole = limb[4], limb[5]
				ik.Parent = humanoid
				table.insert(controls, ik)
			end
		end
	end)
end

local function buildVehicleModel(spec: VSpecs.Spec, cf: CFrame): (Model, BasePart, VehicleSeat, SpotLight)
	local model = Instance.new("Model")
	model.Name = spec.name

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(spec.size.X * 0.72, 1.0, spec.size.Z * 0.78)
	chassis.Color = spec.color
	chassis.Material = Enum.Material.Metal
	chassis.CFrame = cf
	chassis.RootPriority = 127 -- so only the chassis has weight, not the big body welded to it
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0.2, 0.1, 1, 1)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local rubber = Color3.fromRGB(28, 28, 30)
	local chrome = Color3.fromRGB(168, 172, 178)
	local dark = spec.accent

	local rig, models = VSpecs.RIGS[spec.id], rigModels(spec.id)
	local wreck = if models or spec.id ~= "truck" then nil else ServerStorage.Buildings:FindFirstChild("WreckedPickup")
	if models then
		chassis.Transparency = 1
		model:SetAttribute("Rigged", true)
		local middle = CFrame.new(0, -spec.rideHeight, 0) * CFrame.Angles(0, math.pi, 0)
		for _, name in rig.body do
			join(model, chassis, models[name], middle, name)
		end
		if rig.glass then
			local glass = join(model, chassis, models[rig.glass], middle, rig.glass)
			glass.Material, glass.Transparency, glass.CastShadow = Enum.Material.Glass, 0.75, false
		end
		for i, joint in rig.joints do
			join(model, chassis, models[joint.model], VSpecs.pose(spec, joint, 0, 0), "Joint" .. i)
		end
		for _, spin in rig.spins or {} do
			join(model, chassis, models[spin.model], CFrame.new(0, -spec.rideHeight, 0) * CFrame.new(spin.at) * CFrame.Angles(0, math.pi, 0), spin.motor)
		end
		for _, l in rig.lamps do
			weldPart(model, chassis, "Lens", Vector3.new(0.06, l[4] * 2, l[4] * 2), CFrame.new(l[1], l[2] - spec.rideHeight, l[3]) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 244, 206), Enum.Material.Neon, Enum.PartType.Cylinder)
		end
	elseif wreck then
		chassis.Transparency = 1
		local shell = wreck:Clone() :: Model
		shell:PivotTo(cf * CFrame.new(0, -spec.rideHeight, 0) * CFrame.Angles(0, math.pi, 0))
		local body = shell:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		body.Name = "Body"
		body.Anchored, body.CanCollide, body.Massless = false, false, true
		body.Parent = model
		shell:Destroy()
		local bw = Instance.new("WeldConstraint")
		bw.Part0, bw.Part1 = chassis, body
		bw.Parent = body
	end
	if spec.id == "truck" then
		weldPart(model, chassis, "Bumper", Vector3.new(6.8, 2.4, 16.6), CFrame.new(0, 1, 0), dark, Enum.Material.Metal, nil, 1).CanCollide = true
	end
	if wreck then
		-- Stand-in: the town's own pickup. One back wheel is missing, so it gets a new one
		local hub = CFrame.new(2.5, 1.23 - spec.rideHeight, 4.22)
		weldPart(model, chassis, "Wheel", Vector3.new(0.9, 2.46, 2.46), hub, rubber, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		weldPart(model, chassis, "Rim", Vector3.new(0.96, 1.4, 1.4), hub, dark, Enum.Material.CorrodedMetal, Enum.PartType.Cylinder)
	elseif spec.id == "gyrocopter" and not models then
		-- Stand-in: open-frame 2-seat Gyrocopter: landing skids, fuselage pod, roll cage, tail boom + twin fins, spinning overhead rotor & rear pusher prop
		weldPart(model, chassis, "SkidL", Vector3.new(0.38, 0.38, 9.6), CFrame.new(-2.4, -1.9, 0), dark, Enum.Material.Metal)
		weldPart(model, chassis, "SkidR", Vector3.new(0.38, 0.38, 9.6), CFrame.new(2.4, -1.9, 0), dark, Enum.Material.Metal)
		for _, sx in { -2.4, 2.4 } do
			for _, sz in { -2.6, 2.4 } do
				weldPart(model, chassis, "Strut", Vector3.new(0.28, 2.1, 0.28), CFrame.new(sx * 0.82, -1.0, sz) * CFrame.Angles(0, 0, sx * -0.18), chrome, Enum.Material.Metal)
			end
		end
		weldPart(model, chassis, "NosePod", Vector3.new(3.8, 1.8, 4.2), CFrame.new(0, 0.9, -4.1), spec.color, Enum.Material.Metal)
		weldPart(model, chassis, "Windshield", Vector3.new(3.4, 1.9, 0.2), CFrame.new(0, 2.4, -3.4) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(162, 208, 224), Enum.Material.Glass, nil, 0.55)
		weldPart(model, chassis, "EngineBlock", Vector3.new(2.4, 2.0, 2.4), CFrame.new(0, 1.4, 2.4), dark, Enum.Material.CorrodedMetal)
		weldPart(model, chassis, "TailBoom", Vector3.new(0.8, 0.8, 5.2), CFrame.new(0, 1.3, 5.8), spec.color, Enum.Material.Metal)
		weldPart(model, chassis, "TailFinL", Vector3.new(0.22, 2.6, 1.8), CFrame.new(-1.3, 2.2, 7.6), spec.color, Enum.Material.Metal)
		weldPart(model, chassis, "TailFinR", Vector3.new(0.22, 2.6, 1.8), CFrame.new(1.3, 2.2, 7.6), spec.color, Enum.Material.Metal)
		weldPart(model, chassis, "TailBar", Vector3.new(2.8, 0.24, 1.1), CFrame.new(0, 1.4, 7.6), dark, Enum.Material.Metal)
		weldPart(model, chassis, "RotorMast", Vector3.new(0.48, 4.8, 0.48), CFrame.new(0, 3.6, 1.0), chrome, Enum.Material.Metal)

		local rotorHub = Instance.new("Part")
		rotorHub.Name = "MainRotor"
		rotorHub.Size = Vector3.new(16.0, 0.16, 0.85)
		rotorHub.Color = dark
		rotorHub.Material = Enum.Material.Metal
		rotorHub.CanCollide = false
		rotorHub.Massless = true
		rotorHub.CFrame = chassis.CFrame * CFrame.new(0, 6.1, 1.0)
		rotorHub.Parent = model
		local rMotor = Instance.new("Motor6D")
		rMotor.Name = "MainRotorMotor"
		rMotor.Part0, rMotor.Part1 = chassis, rotorHub
		rMotor.C0 = CFrame.new(0, 6.1, 1.0)
		rMotor.Parent = chassis
		weldPart(model, rotorHub, "CrossBlade", Vector3.new(0.85, 0.16, 16.0), CFrame.identity, dark, Enum.Material.Metal)

		local pusher = Instance.new("Part")
		pusher.Name = "PusherProp"
		pusher.Size = Vector3.new(4.2, 0.42, 0.18)
		pusher.Color = chrome
		pusher.Material = Enum.Material.Metal
		pusher.CanCollide = false
		pusher.Massless = true
		pusher.CFrame = chassis.CFrame * CFrame.new(0, 1.6, 3.8)
		pusher.Parent = model
		local pMotor = Instance.new("Motor6D")
		pMotor.Name = "PusherPropMotor"
		pMotor.Part0, pMotor.Part1 = chassis, pusher
		pMotor.C0 = CFrame.new(0, 1.6, 3.8)
		pMotor.Parent = chassis
	elseif not models then
		-- Stand-in two-wheeler until its model is imported (Bicycle / Minibike / Motorcycle)
		local wheelD = if spec.id == "bicycle" then 2.3 elseif spec.id == "minibike" then 1.9 else 2.4
		local wheelW = if spec.id == "bicycle" then 0.35 elseif spec.id == "minibike" then 0.7 else 0.9
		local halfZ = spec.size.Z * 0.36
		weldPart(model, chassis, "FrontWheel", Vector3.new(wheelW, wheelD, wheelD), CFrame.new(0, -0.5, -halfZ), rubber, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		weldPart(model, chassis, "RearWheel", Vector3.new(wheelW, wheelD, wheelD), CFrame.new(0, -0.5, halfZ), rubber, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		weldPart(model, chassis, "Tank", Vector3.new(if spec.id == "bicycle" then 0.45 else 1.2, 0.95, 2.2), CFrame.new(0, 0.9, -0.4), spec.color, Enum.Material.Metal)
		weldPart(model, chassis, "Fork", Vector3.new(0.4, 2.4, 0.4), CFrame.new(0, 0.8, -halfZ + 0.5) * CFrame.Angles(math.rad(-22), 0, 0), chrome, Enum.Material.Metal)
		weldPart(model, chassis, "Handlebars", Vector3.new(2.5, 0.22, 0.22), CFrame.new(0, 1.85, -halfZ + 0.85), chrome, Enum.Material.Metal)
		weldPart(model, chassis, "RearBasket", Vector3.new(1.5, 0.9, 1.4), CFrame.new(0, 0.95, halfZ - 0.1), dark, Enum.Material.Metal)
	end

	-- Headlight block + SpotLight
	local lampZ = -spec.size.Z * 0.46
	local lampPart = weldPart(model, chassis, "Headlamp", Vector3.new(if spec.id == "truck" then 4.8 else 0.7, 0.55, 0.35), CFrame.new(0, if spec.id == "truck" then 1.4 else 1.45, lampZ), Color3.fromRGB(255, 244, 206), Enum.Material.Neon, nil, if models or wreck then 1 else 0)
	local spot = Instance.new("SpotLight")
	spot.Name = "Headlight"
	spot.Face = Enum.NormalId.Front
	spot.Angle = 58
	spot.Range = 60
	spot.Brightness = 4.2
	spot.Color = Color3.fromRGB(255, 242, 208)
	spot.Enabled = true
	spot.Parent = lampPart

	-- Driver VehicleSeat (plus passenger Seat on Pickup Truck)
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2.0, 0.6, 2.0)
	seat.Color = Color3.fromRGB(48, 42, 36)
	seat.Material = Enum.Material.Leather
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = spec.maxSpeed
	seat.CanCollide, seat.CanTouch = false, false -- you get on by choice, not by brushing past
	seat.Massless = true
	local down = Vector3.new(0, -spec.rideHeight, 0)
	local seatOffset = if models then CFrame.new(rig.seats[1] + down) elseif spec.id == "truck" then CFrame.new(1.4, -0.8, -0.6) elseif spec.id == "gyrocopter" then CFrame.new(0, 1.1, -1.6) else CFrame.new(0, 1.25, 0.5)
	seat.Transparency = chassis.Transparency
	seat.CFrame = chassis.CFrame * seatOffset
	seat.Parent = model
	local sw = Instance.new("WeldConstraint")
	sw.Part0, sw.Part1 = chassis, seat
	sw.Parent = seat
	if models then
		fitRiders(seat, rig.grip and rig.grip - rig.seats[1])
		poseRider(seat, chassis, spec)
	end

	if spec.seats >= 2 then
		local pass = Instance.new("Seat")
		pass.Name = "PassengerSeat"
		pass.Size = Vector3.new(2.0, 0.6, 2.0)
		pass.Color = Color3.fromRGB(48, 42, 36)
		pass.Material = Enum.Material.Leather
		pass.CanCollide, pass.CanTouch = false, false
		pass.Massless = true
		pass.CFrame = chassis.CFrame * if models then CFrame.new(rig.seats[2] + down) elseif spec.id == "gyrocopter" then CFrame.new(0, 1.2, 0.5) else CFrame.new(-1.4, -0.8, -0.6)
		pass.Transparency = chassis.Transparency
		pass.Parent = model
		if models then
			fitRiders(pass)
		end
		local pw = Instance.new("WeldConstraint")
		pw.Part0, pw.Part1 = chassis, pass
		pw.Parent = pass
	end

	-- Physics actuators (LinearVelocity + AlignOrientation keep terrain driving silky smooth and flip-proof)
	local att = Instance.new("Attachment")
	att.Name = "DriveAttachment"
	att.Parent = chassis

	local lv = Instance.new("LinearVelocity")
	lv.Name = "DriveVelocity"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(DRIVE_FORCE, 0, DRIVE_FORCE)
	lv.VectorVelocity = Vector3.zero
	lv.Parent = chassis

	local ao = Instance.new("AlignOrientation")
	ao.Name = "Upright"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.RigidityEnabled = false
	ao.Responsiveness = 18
	ao.MaxTorque = 400000
	ao.CFrame = cf
	ao.Parent = chassis

	-- Damage smoke emitter (activates below 35% hull HP)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "DamageSmoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(54, 52, 50), Color3.fromRGB(24, 22, 22))
	smoke.Size = NumberSequence.new(0.8, 2.6)
	smoke.Transparency = NumberSequence.new(0.3, 1)
	smoke.Lifetime = NumberRange.new(0.8, 1.6)
	smoke.Rate = 18
	smoke.Speed = NumberRange.new(3, 7)
	smoke.Enabled = false
	smoke.Parent = chassis

	return model, chassis, seat, spot
end

local function syncHealthAttr(e: Entry)
	e.model:SetAttribute("Health", math.ceil(e.hp))
	e.model:SetAttribute("MaxHealth", e.spec.maxHp)
	if e.smoke then
		e.smoke.Enabled = e.hp < e.spec.maxHp * 0.35
	end
end

-- With no player it is one out of a save: it goes back exactly where it stood.
function Vehicles.spawn(player: Player?, kind: string, atPos: Vector3, yawRad: number, ownerId: number, fuel: number?, uid: string?, skin: string?, hp: number?): (Model?, string?)
	local spec = VSpecs.SPECS[kind]
	if not spec then
		return nil, "Unknown vehicle"
	end
	local at = if player then World.ground(atPos + Vector3.new(0, 10, 0), { folder, player.Character :: Instance }) + Vector3.new(0, spec.rideHeight, 0) else atPos
	local cf = CFrame.new(at) * CFrame.Angles(0, yawRad, 0)
	local model, chassis, seat, spot = buildVehicleModel(spec, cf)
	local id = nextId
	nextId += 1

	local startFuel = fuel or math.round(spec.fuelMax * 0.65)
	local startHp = math.clamp(hp or spec.maxHp, 0, spec.maxHp)
	model:SetAttribute("Vehicle", kind)
	model:SetAttribute("VehicleId", id)
	model:SetAttribute("VehicleName", spec.name)
	model:SetAttribute("Fuel", math.round(startFuel))
	model:SetAttribute("FuelMax", spec.fuelMax)
	model:SetAttribute("Health", math.ceil(startHp))
	model:SetAttribute("MaxHealth", spec.maxHp)
	model:SetAttribute("Flying", spec.flying == true)
	model:SetAttribute("Lights", true)
	model:SetAttribute("Speed", 0)
	model:SetAttribute("OwnerId", ownerId)
	model:SetAttribute("Skin", skin)
	model.Parent = folder
	pcall(function()
		chassis:SetNetworkOwner(nil)
	end)

	-- Register trunk storage container
	World.makeContainer(model)

	local lv = chassis:FindFirstChild("DriveVelocity") :: LinearVelocity
	local ao = chassis:FindFirstChild("Upright") :: AlignOrientation
	local entry: Entry = {
		id = id,
		kind = kind,
		spec = spec,
		ownerId = ownerId,
		model = model,
		chassis = chassis,
		seat = seat,
		headlight = spot,
		fuel = startFuel,
		hp = startHp,
		lightsOn = true,
		speed = 0,
		yaw = yawRad,
		climbInput = 0,
		rotorAngle = 0,
		rotorMotor = chassis:FindFirstChild("MainRotorMotor") :: Motor6D?,
		pusherMotor = chassis:FindFirstChild("PusherPropMotor") :: Motor6D?,
		smoke = chassis:FindFirstChild("DamageSmoke") :: ParticleEmitter?,
		linVel = lv,
		alignOri = ao,
		nextRoadkill = 0,
		uid = uid,
		skin = skin,
	}
	syncHealthAttr(entry)
	active[model] = entry
	publishMap()
	return model, nil
end

function Vehicles.snapshot(): { any }
	local list = {}
	for model, e in active do
		local p = e.chassis.Position
		table.insert(list, { kind = e.kind, x = p.X, y = p.Y, z = p.Z, yaw = e.yaw, fuel = e.fuel, hp = e.hp, owner = e.ownerId, uid = e.uid, skin = e.skin, trunk = Items.pack(World.makeContainer(model)) })
	end
	return list
end

function Vehicles.restore(list: { any })
	for _, v in list do
		local model = Vehicles.spawn(nil, v.kind, Vector3.new(v.x, v.y + 0.5, v.z), v.yaw, v.owner, v.fuel,
			if type(v.uid) == "string" then v.uid else nil, if type(v.skin) == "string" then v.skin else nil, v.hp)
		if model then
			local trunk = World.makeContainer(model)
			for place, stack in Items.load(v.trunk, Items.LOOT) do
				trunk[place] = stack
			end
		end
	end
end

function Vehicles.getEntry(inst: Instance?): Entry?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and active[cur] then
			return active[cur]
		end
		cur = cur.Parent
	end
	return nil
end

-- A vehicle on the move close by carries or shoves whoever is beside it.
function Vehicles.movingNear(at: Vector3): boolean
	for _, e in active do
		if (e.chassis.Position - at).Magnitude < 16 and e.chassis.AssemblyLinearVelocity.Magnitude > 3 then
			return true
		end
	end
	return false
end

function Vehicles.findDrivenBy(player: Player): Entry?
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or not hum.SeatPart then
		return nil
	end
	return Vehicles.getEntry(hum.SeatPart)
end

function Vehicles.mount(player: Player, model: Model): boolean
	local e = active[model]
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not e or not hum or hum.Health <= 0 then
		return false
	end
	if not e.seat.Occupant then
		e.seat:Sit(hum)
		return true
	end
	local pass = model:FindFirstChild("PassengerSeat") :: Seat?
	if pass and not pass.Occupant then
		pass:Sit(hum)
		return true
	end
	return false
end

function Vehicles.refuel(model: Model, amount: number): (boolean, string)
	local e = active[model]
	if not e then
		return false, "No vehicle"
	end
	if e.spec.fuelMax <= 0 then
		return false, "Bicycle runs on stamina, not gas"
	end
	if e.fuel >= e.spec.fuelMax - 1 then
		return false, "Fuel tank is already full"
	end
	e.fuel = math.min(e.spec.fuelMax, e.fuel + amount)
	e.model:SetAttribute("Fuel", math.round(e.fuel))
	return true, `Refueled {e.spec.name} ({math.round(e.fuel)}/{e.spec.fuelMax})`
end

function Vehicles.toggleLights(player: Player)
	local e = Vehicles.findDrivenBy(player)
	if not e then
		return
	end
	e.lightsOn = not e.lightsOn
	e.headlight.Enabled = e.lightsOn
	e.model:SetAttribute("Lights", e.lightsOn)
	for _, part in e.model:GetChildren() do
		if part.Name == "Lens" then
			(part :: BasePart).Transparency = if e.lightsOn then 0 else 1
		end
	end
end

-- The caller has checked that it is allowed. Nil is Default. Only the look: clients paint what the attribute says.
function Vehicles.setSkin(entry: Entry, skin: string?)
	entry.skin = skin
	entry.model:SetAttribute("Skin", skin)
end

function Vehicles.repair(model: Model, frac: number): (boolean, string)
	local e = active[model]
	if not e then
		return false, "No vehicle"
	end
	if e.hp >= e.spec.maxHp - 1 then
		return false, `{e.spec.name} hull is already at full health`
	end
	local add = math.max(80, math.round(e.spec.maxHp * frac))
	e.hp = math.min(e.spec.maxHp, e.hp + add)
	syncHealthAttr(e)
	return true, `Repaired {e.spec.name} ({math.ceil(e.hp)}/{e.spec.maxHp} HP)`
end

function Vehicles.damage(model: Model, amount: number)
	local e = active[model]
	if not e or amount <= 0 then
		return
	end
	e.hp = math.max(0, e.hp - amount)
	syncHealthAttr(e)
end

function Vehicles.setClimb(player: Player, dir: number)
	local e = Vehicles.findDrivenBy(player)
	if e and e.spec.flying then
		e.climbInput = math.clamp(dir, -1, 1)
	end
end

-- Answers what it was, why not, and what the item keeps: fuel, uid, skin, and hull wear.
function Vehicles.packUp(model: Model): (string?, string?, number?, string?, string?, number?)
	local e = active[model]
	if not e then
		return nil, "Not a vehicle"
	end
	local pass = model:FindFirstChild("PassengerSeat") :: Seat?
	if e.seat.Occupant or pass and pass.Occupant then
		return nil, "Someone is riding this vehicle"
	end
	local trunk = World.inside(model)
	if trunk and next(trunk) ~= nil then
		return nil, "Empty the vehicle trunk before packing it up"
	end
	local kind = e.kind
	local hpFrac = math.clamp(e.hp / e.spec.maxHp, 0.05, 1)
	active[model] = nil
	model:Destroy()
	publishMap()
	return kind, nil, e.fuel, e.uid, e.skin, hpFrac
end

function Vehicles.start(roadkillCb: (pos: Vector3, radius: number, dmg: number, driver: Player?) -> number)
	onRoadkill = roadkillCb
	publishMap()

	local mapSync = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		local anyMoved = false
		local ignore: { Instance } = { folder, workspace:FindFirstChild("Zombies") :: Instance, workspace:FindFirstChild("Bandits") :: Instance }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ignore, p.Character)
			end
		end
		for model, e in table.clone(active) do
			if not model.Parent or not e.chassis.Parent then
				active[model] = nil
				continue
			end
			-- The server works the springs, so it must run the physics too. Sitting down hands them to the player, and then the ride bounces.
			if not e.chassis:IsGrounded() and (e.chassis:GetNetworkOwnershipAuto() or e.chassis:GetNetworkOwner()) then
				e.chassis:SetNetworkOwner(nil)
			end
			local occ = e.seat.Occupant
			local driver: Player? = if occ then Players:GetPlayerFromCharacter(occ.Parent) else nil
			local throttle = if occ then e.seat.ThrottleFloat else 0
			local steer = if occ then e.seat.SteerFloat else 0

			-- Fuel, Hull HP, or Bicycle Stamina check
			local canPower = e.hp > 0
			local activeThrust = math.abs(throttle) > 0.05 or (e.spec.flying == true and occ ~= nil and math.abs(e.climbInput) > 0.05)
			if canPower and activeThrust then
				if e.spec.fuelMax > 0 then
					if e.fuel <= 0 then
						canPower = false
					else
						local burnFactor = math.max(math.abs(throttle), if e.spec.flying then 0.55 else 0)
						e.fuel = math.max(0, e.fuel - e.spec.fuelBurn * burnFactor * dt)
						e.model:SetAttribute("Fuel", math.round(e.fuel))
					end
				elseif driver then
					local stam = (driver:GetAttribute("Stamina") or 0) :: number
					if stam > 2 then
						driver:SetAttribute("Stamina", math.max(0, stam - 3.8 * math.abs(throttle) * dt))
					else
						throttle *= 0.45 -- slow pedal when tired
					end
				end
			end
			if not occ then
				e.climbInput = 0
			end

			local targetSpeed = 0
			if canPower and throttle > 0.05 then
				targetSpeed = e.spec.maxSpeed * throttle
			elseif canPower and throttle < -0.05 then
				targetSpeed = e.spec.reverseSpeed * throttle
			end

			local rate = if math.abs(targetSpeed) > math.abs(e.speed) then e.spec.accel else e.spec.accel * 1.65
			if targetSpeed > e.speed then
				e.speed = math.min(targetSpeed, e.speed + rate * dt)
			else
				e.speed = math.max(targetSpeed, e.speed - rate * dt)
			end
			if math.abs(e.speed) < 0.25 and math.abs(throttle) < 0.05 then
				e.speed = 0
			end

			-- Smooth yaw steering (stronger while moving; Gyrocopter can also yaw in hover)
			if math.abs(steer) > 0.05 and (math.abs(e.speed) > 1.2 or (e.spec.flying and occ ~= nil and canPower)) then
				local revSign = if e.speed >= -0.5 then 1 else -1
				local speedFactor = if e.spec.flying then 0.85 else math.clamp(math.abs(e.speed) / 14, 0.35, 1.0)
				e.yaw -= steer * e.spec.turnRate * speedFactor * revSign * dt
			end

			local pos = e.chassis.Position
			local flatFwd = Vector3.new(-math.sin(e.yaw), 0, -math.cos(e.yaw))
			local params = RaycastParams.new()
			params.RespectCanCollide = true
			params.FilterDescendantsInstances = ignore

			if e.spec.flying then
				-- Gyrocopter flight dynamics: smooth climb/descend, hover, gentle auto-glide, spinning rotors
				local rotorSpeed = if occ and canPower then (12 + math.abs(e.speed) * 0.25 + math.abs(e.climbInput) * 6) else 0
				e.rotorAngle = (e.rotorAngle + rotorSpeed * dt) % (math.pi * 2)
				if e.rotorMotor then
					e.rotorMotor.C0 = CFrame.new(0, 6.1, 1.0) * CFrame.Angles(0, e.rotorAngle, 0)
				end
				if e.pusherMotor then
					e.pusherMotor.C0 = CFrame.new(0, 1.6, 3.8) * CFrame.Angles(0, 0, e.rotorAngle * 1.6)
				end
				local groundHit = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -(e.spec.rideHeight + 6), 0), params)
				local vy = 0
				if occ and canPower then
					if e.climbInput > 0.1 and pos.Y < 680 then
						vy = 32
					elseif e.climbInput < -0.1 then
						vy = -26
					elseif groundHit and (groundHit.Position.Y + e.spec.rideHeight - pos.Y) > -0.5 then
						vy = math.clamp((groundHit.Position.Y + e.spec.rideHeight - pos.Y) * 10, -14, 18)
					else
						-- Gentle hover/glide while airborne
						vy = if math.abs(e.speed) > 18 then 0 else -1.8
					end
				elseif groundHit then
					local gap = groundHit.Position.Y + e.spec.rideHeight - pos.Y
					if gap > -0.6 then
						vy = math.clamp(gap * 12, -24, 24)
					else
						vy = -18
					end
				else
					vy = -20
				end
				local pitch = math.clamp(-throttle * 0.16 + e.climbInput * 0.14, -0.24, 0.24)
				local bank = math.clamp(-steer * 0.22 * math.clamp(math.abs(e.speed) / 40, 0, 1), -0.26, 0.26)
				e.alignOri.CFrame = CFrame.Angles(0, e.yaw, 0) * CFrame.Angles(pitch, 0, bank)
				e.linVel.MaxAxesForce = Vector3.new(DRIVE_FORCE, LIFT_FORCE, DRIVE_FORCE)
				e.linVel.VectorVelocity = flatFwd * e.speed + Vector3.new(0, vy, 0)
				e.model:SetAttribute("Speed", math.round(math.abs(e.speed) * 1.6))
				e.model:SetAttribute("Altitude", math.max(0, math.round(pos.Y)))
				if math.abs(e.speed) > 1 or math.abs(vy) > 1 then
					anyMoved = true
				end
				continue
			end

			-- Feel for the ground under the front and back wheels: that sets the height and the lean
			local half = flatFwd * e.chassis.Size.Z * 0.45
			local down = Vector3.new(0, -(e.spec.rideHeight + 5), 0)
			local front = workspace:Raycast(pos + half + Vector3.new(0, 2, 0), down, params)
			local back = workspace:Raycast(pos - half + Vector3.new(0, 2, 0), down, params)
			local lift: number? = nil
			local upVec, fwd = Vector3.yAxis, flatFwd
			if front or back then
				local a, b = front or back, back or front
				local gap = (a.Position.Y + b.Position.Y) / 2 + e.spec.rideHeight - pos.Y
				if gap > -0.8 then -- higher than that it is in the air, and falls
					lift = math.clamp(gap * 12, -30, 30)
				end
				upVec = a.Normal + b.Normal
				if front and back then
					fwd = (front.Position - back.Position).Unit
				end
			end
			local right = fwd:Cross(upVec).Unit
			e.alignOri.CFrame = CFrame.fromMatrix(Vector3.zero, right, right:Cross(fwd), -fwd)

			-- Against a wall it loses its speed instead of saving it up
			local real = e.chassis.AssemblyLinearVelocity:Dot(flatFwd)
			if math.abs(e.speed) > 8 and math.abs(real) < math.abs(e.speed) * 0.35 then
				e.speed = real
			end
			e.linVel.MaxAxesForce = Vector3.new(DRIVE_FORCE, if lift then LIFT_FORCE else 0, DRIVE_FORCE)
			e.linVel.VectorVelocity = flatFwd * e.speed + Vector3.new(0, lift or 0, 0)
			e.model:SetAttribute("Speed", math.round(math.abs(e.speed) * 1.6)) -- approx km/h display

			-- Roadkill impact against zombies/bandits at high speed (also dents vehicle hull HP!)
			if math.abs(e.speed) > 22 and now >= e.nextRoadkill and onRoadkill then
				e.nextRoadkill = now + 0.35
				local hitCount = onRoadkill(pos + flatFwd * (e.spec.size.Z * 0.45), e.spec.size.X * 0.75 + 2.5, math.round(math.abs(e.speed) * 1.9), driver)
				if hitCount and hitCount > 0 then
					local wearPerHit = if e.kind == "truck" then 14 elseif e.kind == "motorcycle" then 22 else 26
					Vehicles.damage(e.model, hitCount * wearPerHit)
				end
			end

			if math.abs(e.speed) > 1 then
				anyMoved = true
			end
		end
		mapSync += dt
		if anyMoved and mapSync >= 1.5 then
			mapSync = 0
			publishMap()
		end
	end)
end

return Vehicles
