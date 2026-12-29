--!strict
-- Client-side zombie animation & spatial audio: drives R15 Motor6D or skinned Bone joints at 60 FPS
-- with zero server replication cost, plus distance-culled groans, snarls, flinches, and attack lunges.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local ZData = require(GameFolder:WaitForChild("Zombies"))
local Sounds = require(GameFolder:WaitForChild("Sounds"))
local ZombieClips = require(GameFolder:WaitForChild("ZombieClips"))

local ZombieFX = {}

local rad = math.rad
local sin, cos = math.sin, math.cos

type JointMap = { [string]: Motor6D | AnimationConstraint }
type BoneMap = { [string]: Bone }

type Entry = {
	model: Model,
	root: BasePart,
	head: BasePart,
	spec: ZData.Spec,
	joints: JointMap,
	bones: BoneMap,
	rig: ZombieClips.Rig?, -- a model with clips of its own; the rest are posed joint by joint below
	lastSpecial: number,
	seed: number,
	phase: number,
	nextGroan: number,
	lastAlert: number,
	lastAttack: number,
	lastHit: number,
	nextHurtSfx: number,
	voice: Sound?,
	deadPlayed: boolean,
}

local active: { [Model]: Entry } = {}

local function collectRig(model: Model): (JointMap, BoneMap)
	local joints: JointMap = {}
	local bones: BoneMap = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			joints[d.Name] = d
		elseif d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	return joints, bones
end

local function setJoint(entry: Entry, motorName: string, boneName: string, cf: CFrame)
	local m = entry.joints[motorName]
	if m and m.Enabled then
		(m :: any).Transform = cf
		return
	end
	local b = entry.bones[boneName]
	if b then
		b.Transform = cf
	end
end

local function track(model: Instance)
	if not model:IsA("Model") or active[model] then
		return
	end
	local root = (model:FindFirstChild("HumanoidRootPart") or model:WaitForChild("HumanoidRootPart", 3)) :: BasePart?
	if not root or not model.Parent then
		return
	end
	local id = (model:GetAttribute("Zombie") or "drifter") :: string
	local spec = ZData.ALL[id] or ZData.ALL.drifter
	local head = (model:FindFirstChild("Head") or model:FindFirstChild("Head_Geo") or model:FindFirstChild("HeadBox") or root) :: BasePart
	local rig = ZombieClips.rig(model, id)
	local joints, bones = collectRig(model)
	local seed = (model:GetAttribute("Seed") or math.random() * 100) :: number
	local now = os.clock()

	active[model] = {
		model = model,
		root = root,
		head = head,
		spec = spec,
		joints = joints,
		bones = bones,
		rig = rig,
		lastSpecial = (model:GetAttribute("SpecialAt") or 0) :: number,
		seed = seed,
		phase = seed,
		nextGroan = now + 4 + (seed % 10),
		lastAlert = (model:GetAttribute("AlertAt") or 0) :: number,
		lastAttack = (model:GetAttribute("AttackAt") or 0) :: number,
		lastHit = (model:GetAttribute("HitAt") or 0) :: number,
		nextHurtSfx = 0,
		voice = nil,
		deadPlayed = model:GetAttribute("State") == "dead",
	}
end

local function speak(entry: Entry, soundName: string, pitch: number?)
	if entry.voice and entry.voice.Parent then
		entry.voice:Stop()
		entry.voice:Destroy()
	end
	entry.voice = Sounds.play(soundName, entry.head, pitch or entry.spec.pitch)
end

local function untrack(model: Instance)
	if model:IsA("Model") then
		active[model] = nil
	end
end

-- Returns compass bearing (0..360, North = 0, East = 90) to the nearest live zombie from `fromPos`.
function ZombieFX.nearestBearing(fromPos: Vector3): number?
	local bestDist = math.huge
	local bestPos: Vector3? = nil
	for model, entry in active do
		if model.Parent and model:GetAttribute("State") ~= "dead" and entry.root.Parent then
			local d = (entry.root.Position - fromPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestPos = entry.root.Position
			end
		end
	end
	if not bestPos then
		return nil
	end
	local delta = bestPos - fromPos
	return math.deg(math.atan2(delta.X, -delta.Z)) % 360
end

function ZombieFX.start()
	local folder = workspace:WaitForChild("Zombies")
	for _, child in folder:GetChildren() do
		task.spawn(track, child)
	end
	folder.ChildAdded:Connect(function(child)
		task.spawn(track, child)
	end)
	folder.ChildRemoved:Connect(untrack)

	RunService.Stepped:Connect(function(_, dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local camPos = camera.CFrame.Position
		local now = os.clock()
		local serverNow = workspace:GetServerTimeNow()

		for model, entry in active do
			if not model.Parent or not entry.root.Parent then
				active[model] = nil
				continue
			end

			local state = (model:GetAttribute("State") or "wander") :: string
			local dist = (entry.root.Position - camPos).Magnitude

			-- Death sound once; let ragdoll physics own joints once dead
			local rig = entry.rig
			if state == "dead" then
				if rig then
					rig:fall()
				end
				if not entry.deadPlayed then
					entry.deadPlayed = true
					if dist < 130 then
						speak(entry, if entry.spec.id == "bloater" then "zDeathHeavy" else "zDeath")
					end
				end
				continue
			end

			-- Trigger spatial vocals from server event timestamps (one voice per zombie, rate-limited)
			local alertAt = (model:GetAttribute("AlertAt") or 0) :: number
			if alertAt > entry.lastAlert then
				entry.lastAlert = alertAt
				if dist < 115 then
					speak(entry, "zAlert")
					entry.nextGroan = now + 8 + math.random() * 8
				end
			end

			local specialAt = (model:GetAttribute("SpecialAt") or 0) :: number
			local special = specialAt > entry.lastSpecial
			if special then
				entry.lastSpecial = specialAt
				if rig then
					rig:special()
				end
			end

			local attackAt = (model:GetAttribute("AttackAt") or 0) :: number
			if attackAt > entry.lastAttack then
				entry.lastAttack = attackAt
				if rig and not special then
					rig:swing(entry.spec.windup)
				end
				if dist < 85 then
					speak(entry, "zAttack")
				end
			end

			local hitAt = (model:GetAttribute("HitAt") or 0) :: number
			if hitAt > entry.lastHit then
				entry.lastHit = hitAt
				if rig then
					rig:flinch()
				end
				if dist < 85 and now >= entry.nextHurtSfx then
					entry.nextHurtSfx = now + 0.95
					speak(entry, "zHurt")
				end
			end

			-- Periodic eerie groans when nearby (never interrupts an active vocal)
			if now >= entry.nextGroan then
				entry.nextGroan = now + 9 + math.random() * 11
				if dist < 78 and state ~= "idle" and (not entry.voice or not entry.voice.IsPlaying) then
					speak(entry, if entry.spec.id == "neighbor" then "zIdleF" else "zIdle")
				end
			end

			-- Distance cull procedural joint math beyond 175 studs
			if dist > 175 then
				continue
			end

			local vel = entry.root.AssemblyLinearVelocity
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			if rig then
				rig:move(speed)
				rig:step()
				continue
			end
			local moveBlend = math.clamp(speed / 5, 0, 1)
			local runBlend = math.clamp((speed - 8) / 8, 0, 1)
			local chase = state == "chase" or state == "attack" or runBlend > 0.25

			entry.phase += dt * (1.8 + speed * 0.52 * entry.spec.stride)
			local p = entry.phase
			local idleT = now * 1.6 + entry.seed

			-- Attack lunge arc (0 -> 1 over 0.65s)
			local atkAge = serverNow - attackAt
			local atkBlend = 0
			local atkSwing = 0
			if atkAge >= 0 and atkAge < 0.65 then
				if atkAge < 0.26 then
					-- Windup raise
					local u = atkAge / 0.26
					atkBlend = u
					atkSwing = -u * 0.65
				else
					-- Forward claw swipe
					local u = (atkAge - 0.26) / 0.39
					atkBlend = 1 - u * 0.85
					atkSwing = math.sin(u * math.pi) * 1.45
				end
			end

			-- Hit flinch snap (0 -> 0.28s)
			local hitAge = serverNow - hitAt
			local flinch = if hitAge >= 0 and hitAge < 0.28 then math.sin((1 - hitAge / 0.28) * math.pi * 0.5) else 0
			local headFlinch = if model:GetAttribute("HeadHit") then flinch * 1.7 else flinch

			-- Gritty uneven zombie limp & hunch
			local hunch = rad(entry.spec.hunch + (if chase then 10 else 0) + atkSwing * 14 - flinch * 18)
			local swayRoll = rad(sin(p) * (6 * moveBlend + 2) + sin(idleT * 0.7) * 2.5)
			local swayYaw = rad(cos(p) * (7 * moveBlend) + atkSwing * 10)
			local bobY = math.abs(sin(p)) * 0.16 * moveBlend

			setJoint(entry, "Root", "LowerTorso", CFrame.new(0, bobY - 0.08 * moveBlend, 0) * CFrame.Angles(-hunch * 0.35, swayYaw * 0.4, swayRoll * 0.45))
			setJoint(entry, "Waist", "UpperTorso", CFrame.Angles(-hunch * 0.75, swayYaw * 0.6, swayRoll * 0.65))

			-- Crooked twitching zombie head
			local headTilt = rad(14 * sin(entry.seed) + sin(idleT * 1.3) * 5)
			local headPitch = rad(hunch * 0.55 + headFlinch * 26 - atkSwing * 8)
			setJoint(entry, "Neck", "Head", CFrame.Angles(headPitch, rad(cos(idleT * 0.9) * 8), headTilt))

			-- Outstretched asymmetric clawing arms (reaches forward menacingly without crossing chest)
			local reachBase = if chase then 82 else 52
			local armWave = sin(p) * (12 * moveBlend + 3)
			local lArmPitch = rad(reachBase + 8 + armWave - atkSwing * 52 + atkBlend * 32 - flinch * 22)
			local rArmPitch = rad(reachBase - 6 - armWave - atkSwing * 68 + atkBlend * 38 - flinch * 18)
			setJoint(entry, "LeftShoulder", "LeftUpperArm", CFrame.Angles(lArmPitch, rad(-10), rad(-10 - 4 * runBlend)))
			setJoint(entry, "RightShoulder", "RightUpperArm", CFrame.Angles(rArmPitch, rad(10), rad(10 + 4 * runBlend)))
			setJoint(entry, "LeftElbow", "LeftLowerArm", CFrame.Angles(rad(14 + (if chase then 8 else 6) - atkSwing * 20), 0, 0))
			setJoint(entry, "RightElbow", "RightLowerArm", CFrame.Angles(rad(18 + (if chase then 8 else 4) - atkSwing * 24), 0, 0))

			-- Limping stride (left leg slightly dragged like a wounded drifter)
			local strideAmp = (24 + 26 * runBlend) * moveBlend
			local lLeg = sin(p) * strideAmp
			local rLeg = -sin(p + 0.35) * strideAmp * 0.92
			setJoint(entry, "LeftHip", "LeftUpperLeg", CFrame.Angles(rad(lLeg), 0, rad(-2)))
			setJoint(entry, "RightHip", "RightUpperLeg", CFrame.Angles(rad(rLeg), 0, rad(2)))
			setJoint(entry, "LeftKnee", "LeftLowerLeg", CFrame.Angles(rad(-math.max(0, -lLeg * 0.95) - 6 * moveBlend), 0, 0))
			setJoint(entry, "RightKnee", "RightLowerLeg", CFrame.Angles(rad(-math.max(0, -rLeg * 0.85) - 10 * moveBlend), 0, 0))
		end
	end)
end

return ZombieFX
