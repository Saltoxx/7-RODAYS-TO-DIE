--!strict
-- Client-only main menu diorama: a couple of lone zombies occasionally shamble past the camera
-- through the misty pines above Harlow, exiting cleanly off-screen between quiet intervals.
-- Automatically uses ReplicatedStorage.ZombieModels (upgrading to Blender GLBs once imported).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local ZData = require(GameFolder:WaitForChild("Zombies"))

local LobbyZombies = {}

local rad, sin, cos = math.rad, math.sin, math.cos
local r = Random.new()

-- Lobby camera sits at (500, 125.5, -150) looking West toward (400, 127, -152).
-- Endpoints sit well off-screen left (+Z) and right (-Z) so zombies emerge from & vanish into the pines naturally.
type Pass = {
	a: Vector2, -- off-screen start (x, z)
	b: Vector2, -- off-screen end (x, z)
	speed: number,
}

local PASSES: { Pass } = {
	-- Open foreground clearing passes (~21-26 studs from camera so walkers pass clearly across view)
	{ a = Vector2.new(480, -176), b = Vector2.new(474, -124), speed = 2.7 },
	{ a = Vector2.new(473, -126), b = Vector2.new(478, -178), speed = 2.5 },
	-- Mid-ground misty pine clearing passes (~45-52 studs out)
	{ a = Vector2.new(456, -188), b = Vector2.new(452, -118), speed = 2.4 },
	{ a = Vector2.new(448, -120), b = Vector2.new(452, -190), speed = 2.2 },
}

type Slot = {
	model: Model?,
	root: BasePart?,
	hipOffset: number,
	spec: ZData.Spec?,
	from2: Vector2,
	to2: Vector2,
	pos2: Vector2,
	speed: number,
	yaw: number,
	waitLeft: number, -- quiet pause off-screen before the next zombie emerges
	phase: number,
	seed: number,
	joints: { [string]: Motor6D | AnimationConstraint },
	bones: { [string]: Bone },
}

local folder: Folder? = nil
local sharedModels: Instance? = nil
local slots: { Slot } = {}
local conn: RBXScriptConnection? = nil
local enabled = false
local spawnGen = 0

local function groundY(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(x, 220, z), Vector3.new(0, -180, 0), params)
	return if hit then hit.Position.Y else 115
end

local function collectRig(model: Model): ({ [string]: Motor6D | AnimationConstraint }, { [string]: Bone })
	local joints: { [string]: Motor6D | AnimationConstraint } = {}
	local bones: { [string]: Bone } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			joints[d.Name] = d
		elseif d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	return joints, bones
end

local function setJoint(s: Slot, motorName: string, boneName: string, cf: CFrame)
	local m = s.joints[motorName]
	if m and m.Enabled then
		(m :: any).Transform = cf
		return
	end
	local b = s.bones[boneName]
	if b then
		b.Transform = cf
	end
end

local function clearSlotModel(s: Slot)
	if s.model then
		s.model:Destroy()
	end
	s.model = nil
	s.root = nil
	s.spec = nil
	table.clear(s.joints)
	table.clear(s.bones)
end

local function beginPass(s: Slot, passIndex: number?, startFraction: number?, forceFlip: boolean?)
	clearSlotModel(s)
	if not folder or not sharedModels then
		return
	end
	local kind = ZData.pick(r, false)
	local tpl = sharedModels:FindFirstChild(kind) or sharedModels:FindFirstChildOfClass("Model")
	if not tpl or not tpl:IsA("Model") then
		return
	end

	local model = tpl:Clone()
	model.Name = `Lobby_{kind}`
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) :: BasePart?
	if not root then
		model:Destroy()
		return
	end
	if hum then
		hum.EvaluateStateMachine = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Anchored = (d == root)
		end
	end

	local pass = PASSES[passIndex or r:NextInteger(1, #PASSES)]
	local flip = if forceFlip ~= nil then forceFlip else (r:NextNumber() < 0.5)
	local from2 = if flip then pass.b else pass.a
	local to2 = if flip then pass.a else pass.b
	local t0 = startFraction or 0
	local pos2 = from2:Lerp(to2, t0)
	local d2 = to2 - pos2
	local yaw = math.atan2(-d2.X, -d2.Y)

	local spec = ZData.ALL[kind] or ZData.ALL.drifter
	local hipOffset = (if hum then hum.HipHeight else 2.0) + root.Size.Y * 0.5
	local y = groundY(pos2.X, pos2.Y) + hipOffset
	root.CFrame = CFrame.new(pos2.X, y, pos2.Y) * CFrame.Angles(0, yaw, 0)
	model.Parent = folder

	s.model = model
	s.root = root
	s.hipOffset = hipOffset
	s.spec = spec
	s.from2 = from2
	s.to2 = to2
	s.pos2 = pos2
	s.speed = pass.speed * r:NextNumber(0.88, 1.15)
	s.yaw = yaw
	s.waitLeft = 0
	s.phase = r:NextNumber(0, 10)
	s.seed = r:NextNumber(0, 20)
	s.joints, s.bones = collectRig(model)
end

local function clear()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	for _, s in slots do
		clearSlotModel(s)
	end
	table.clear(slots)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

local function startWalkers(gen: number)
	local shared = ReplicatedStorage:WaitForChild("ZombieModels", 12)
	if not shared or not enabled or gen ~= spawnGen then
		return
	end
	local deadline = os.clock() + 6
	while #shared:GetChildren() < #ZData.ORDER and os.clock() < deadline do
		task.wait(0.1)
	end
	if not enabled or gen ~= spawnGen then
		return
	end

	sharedModels = shared
	local f = Instance.new("Folder")
	f.Name = "_LobbyZombies"
	f.Parent = workspace
	folder = f

	-- Just 2 staggered ambient walkers:
	-- Slot 1 starts mid-clearing right away so one lone silhouette is walking across the pines on load;
	-- Slot 2 waits quietly off-screen (6-11s) before drifting through the background treeline.
	local s1: Slot = {
		model = nil, root = nil, hipOffset = 2.5, spec = nil,
		from2 = Vector2.zero, to2 = Vector2.zero, pos2 = Vector2.zero,
		speed = 2.8, yaw = 0, waitLeft = 0, phase = 0, seed = 1.3, joints = {}, bones = {},
	}
	local s2: Slot = {
		model = nil, root = nil, hipOffset = 2.5, spec = nil,
		from2 = Vector2.zero, to2 = Vector2.zero, pos2 = Vector2.zero,
		speed = 2.4, yaw = 0, waitLeft = r:NextNumber(6, 11), phase = 0, seed = 4.7, joints = {}, bones = {},
	}
	table.insert(slots, s1)
	table.insert(slots, s2)
	-- Start Slot 1 already emerging right-of-center so a lone zombie crosses the camera right away
	beginPass(s1, 1, 0.36, false)

	conn = RunService.Stepped:Connect(function(_, dt)
		if not enabled then
			return
		end
		local now = os.clock()
		for i, s in slots do
			if not s.model or not s.root or not s.spec then
				s.waitLeft -= dt
				if s.waitLeft <= 0 then
					-- Slot 1 uses closer passes (1-2), Slot 2 uses deeper ridge passes (3-4)
					local pickPass = if i == 1 then r:NextInteger(1, 2) else r:NextInteger(3, 4)
					beginPass(s, pickPass, 0)
				end
				continue
			end

			local diff = s.to2 - s.pos2
			local dist = diff.Magnitude
			if dist < 1.5 then
				-- Finished crossing out of view: despawn cleanly and wait a quiet eerie beat
				clearSlotModel(s)
				s.waitLeft = r:NextNumber(8, 16)
				continue
			end

			local stepDir = diff / dist
			s.pos2 += stepDir * (s.speed * dt)
			local wantYaw = math.atan2(-stepDir.X, -stepDir.Y)
			local delta = ((wantYaw - s.yaw + math.pi) % (math.pi * 2)) - math.pi
			s.yaw += delta * math.clamp(dt * 4, 0, 1)

			local y = groundY(s.pos2.X, s.pos2.Y) + s.hipOffset
			s.root.CFrame = CFrame.new(s.pos2.X, y, s.pos2.Y) * CFrame.Angles(0, s.yaw, 0)

			-- Slow eerie shambler gait
			local spec = s.spec
			s.phase += dt * (1.1 + s.speed * 0.72 * spec.stride)
			local p = s.phase
			local idleT = now * 1.3 + s.seed

			local hunch = rad(spec.hunch + 6)
			local swayRoll = rad(sin(p) * 6 + sin(idleT * 0.7) * 2)
			local swayYaw = rad(cos(p) * 7)
			local bobY = math.abs(sin(p)) * 0.13

			setJoint(s, "Root", "LowerTorso", CFrame.new(0, bobY - 0.05, 0) * CFrame.Angles(-hunch * 0.35, swayYaw * 0.4, swayRoll * 0.45))
			setJoint(s, "Waist", "UpperTorso", CFrame.Angles(-hunch * 0.75, swayYaw * 0.6, swayRoll * 0.65))
			setJoint(s, "Neck", "Head", CFrame.Angles(rad(hunch * 0.5), rad(cos(idleT * 0.8) * 14), rad(14 * sin(s.seed) + sin(idleT * 1.1) * 5)))

			local armWave = sin(p) * 12
			setJoint(s, "LeftShoulder", "LeftUpperArm", CFrame.Angles(rad(54 + armWave), rad(-10), rad(-10)))
			setJoint(s, "RightShoulder", "RightUpperArm", CFrame.Angles(rad(46 - armWave), rad(10), rad(10)))
			setJoint(s, "LeftElbow", "LeftLowerArm", CFrame.Angles(rad(18), 0, 0))
			setJoint(s, "RightElbow", "RightLowerArm", CFrame.Angles(rad(22), 0, 0))

			local lLeg = sin(p) * 24
			local rLeg = -sin(p + 0.35) * 22
			setJoint(s, "LeftHip", "LeftUpperLeg", CFrame.Angles(rad(lLeg), 0, rad(-2)))
			setJoint(s, "RightHip", "RightUpperLeg", CFrame.Angles(rad(rLeg), 0, rad(2)))
			setJoint(s, "LeftKnee", "LeftLowerLeg", CFrame.Angles(rad(-math.max(0, -lLeg * 0.95) - 5), 0, 0))
			setJoint(s, "RightKnee", "RightLowerLeg", CFrame.Angles(rad(-math.max(0, -rLeg * 0.85) - 8), 0, 0))
		end
	end)
end

function LobbyZombies.setActive(on: boolean)
	if enabled == on then
		return
	end
	enabled = on
	spawnGen += 1
	clear()
	if on then
		local gen = spawnGen
		task.spawn(startWalkers, gen)
	end
end

return LobbyZombies
