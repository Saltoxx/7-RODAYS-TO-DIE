--!strict
-- What everyone holds: a zero-lag camera viewmodel with exact 2-bone arm IK for this player,
-- and character-welded props for everyone else.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Items = require(script.Parent.Items)
local Building = require(script.Parent.Building)
local Sounds = require(script.Parent.Sounds)

local props = ReplicatedStorage:WaitForChild("Props")
local Painter = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Painter"))
local me = Players.LocalPlayer
local r = Random.new()
local rad = math.rad

local Hands = {}

local function turn(x: number, y: number, z: number, pitch: number, yaw: number, roll: number): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(rad(pitch), rad(yaw), rad(roll))
end
-- time (share of the swing), offset from the resting hold
local SWING_LIGHT = {
	{ 0, CFrame.identity },
	{ 0.25, turn(0.18, 0.26, 0.18, 28, -14, -22) },
	{ 0.44, turn(-0.32, -0.08, -0.36, -52, 22, 28) },
	{ 0.60, turn(-0.46, -0.28, -0.22, -66, 28, 36) },
	{ 1, CFrame.identity },
}
local SWING_HEAVY = {
	{ 0, CFrame.identity },
	{ 0.30, turn(0.28, 0.38, 0.28, 38, -22, -32) },
	{ 0.46, turn(-0.38, -0.10, -0.44, -60, 26, 34) },
	{ 0.64, turn(-0.58, -0.36, -0.26, -78, 32, 42) },
	{ 1, CFrame.identity },
}
local THRUST = {
	{ 0, CFrame.identity },
	{ 0.28, turn(0.08, -0.04, 0.42, 6, -4, 0) },
	{ 0.46, turn(-0.24, 0.10, -0.82, -10, 6, -4) },
	{ 0.64, turn(-0.20, 0.08, -0.62, -8, 4, -2) },
	{ 1, CFrame.identity },
}
local DRILL = {
	{ 0, CFrame.identity },
	{ 0.42, turn(0.01, 0.015, -0.09, 0.8, 0.6, 1.5) },
	{ 0.75, turn(-0.01, -0.01, 0.02, -0.5, -0.4, -1) },
	{ 1, CFrame.identity },
}
local function movesOf(item: Items.Item): { { any } }
	return if item.tank then DRILL elseif item.thrust then THRUST elseif item.left then SWING_HEAVY else SWING_LIGHT
end
local SPRINT_TOOL = turn(-0.14, -0.18, 0.06, -14, 18, 16)
local SPRINT_GUN = turn(-0.10, -0.14, 0.04, -12, 28, 10)
local CONTACT = 0.42 -- share of a swing at which it lands
local AWAY = turn(0, -1.25, 0.28, -28, 0, 0)
-- True-to-tool human first-person arm proportions (keeps blocky Roblox hands from swallowing realistic Blender tools
-- while giving natural forearm length so elbows stay comfortably tucked instead of stretching forward).
local ARM_SCALE = Vector3.new(0.58, 1.18, 0.58)
local HAND_SCALE = Vector3.new(0.55, 0.62, 0.6)
-- Seats the tool handle deeper inside the palm rather than on the outer rim of the grip attachment.
local GRIP_SEAT = CFrame.new(0, 0, -0.08)

local function along(keys: { { any } }, t: number): CFrame
	for i = 2, #keys do
		if t <= keys[i][1] then
			local share = (t - keys[i - 1][1]) / (keys[i][1] - keys[i - 1][1])
			return keys[i - 1][2]:Lerp(keys[i][2], share * share * (3 - 2 * share))
		end
	end
	return CFrame.identity
end

-- A short burst of chips or dust where something was hit.
local PUFFS: { [string]: { any } } = {
	wood = { Color3.fromRGB(150, 116, 78), 14 },
	stone = { Color3.fromRGB(150, 146, 138), 16 },
	metal = { Color3.fromRGB(255, 190, 96), 12 },
	body = { Color3.fromRGB(138, 130, 112), 14 },
	dirt = { Color3.fromRGB(104, 86, 64), 12 },
}
local function puff(at: Vector3, away: Vector3, kind: string)
	local spec = PUFFS[kind]
	local spot = Instance.new("Attachment")
	spot.CFrame = CFrame.lookAlong(at, if away.Magnitude > 0.1 then away else Vector3.yAxis)
	spot.Parent = workspace.Terrain
	local chips = Instance.new("ParticleEmitter")
	chips.Enabled = false
	chips.EmissionDirection = Enum.NormalId.Front
	chips.Color = ColorSequence.new(spec[1])
	chips.LightEmission = if kind == "metal" then 1 else 0
	chips.LightInfluence = if kind == "metal" then 0 else 1
	chips.Size = NumberSequence.new(if kind == "metal" then 0.07 else 0.13, 0.03)
	chips.Lifetime = NumberRange.new(0.25, 0.6)
	chips.Speed = NumberRange.new(5, 14)
	chips.SpreadAngle = Vector2.new(48, 48)
	chips.Acceleration = Vector3.new(0, -34, 0)
	chips.RotSpeed = NumberRange.new(-400, 400)
	chips.Texture = "rbxasset://textures/particles/smoke_main.dds"
	chips.Parent = spot
	chips:Emit(spec[2])
	Sounds.play(kind, spot)
	Debris:AddItem(spot, 2)
end
Hands.puff = puff

local function flashOn(model: Model, item: Items.Item, size: number?)
	local part = model.PrimaryPart
	if not part or not item.muzzle then
		return
	end
	local grip = part.CFrame:ToObjectSpace(model:GetPivot())
	local spot = Instance.new("Attachment")
	spot.CFrame = grip * CFrame.new(item.muzzle * (size or 1))
	spot.Parent = part
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 196, 120), 5, 20
	light.Parent = spot
	for _, spec in {
		{ "rbxasset://textures/particles/fire_main.dds", Color3.fromRGB(255, 214, 150), 1, 0.06, 4 },
		{ "rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(150, 150, 150), 0, 0.7, 3 },
	} do
		local glow = Instance.new("ParticleEmitter")
		glow.Enabled = false
		glow.Texture, glow.Color, glow.LightEmission = spec[1] :: string, ColorSequence.new(spec[2] :: Color3), spec[3] :: number
		glow.LightInfluence = 1 - spec[3] :: number
		glow.Lifetime = NumberRange.new(spec[4] :: number)
		glow.EmissionDirection = Enum.NormalId.Front
		glow.Speed = NumberRange.new(3, 7)
		glow.Rotation = NumberRange.new(0, 360)
		glow.Size = NumberSequence.new(0.35, 0.9)
		glow.Transparency = NumberSequence.new(if spec[3] == 1 then 0.1 else 0.72, 1)
		glow.Parent = spot
		glow:Emit(spec[5] :: number)
	end
	task.delay(0.05, light.Destroy, light)
	Debris:AddItem(spot, 1.2)
	Sounds.play(item.sound :: string, part)
	if item.sound == "shotgun" then
		-- Tactile 12-gauge pump-action rack right after the blast
		task.delay(0.28, function()
			if part.Parent then
				Sounds.play("pumpBack", part)
			end
		end)
		task.delay(0.46, function()
			if part.Parent then
				Sounds.play("pumpFwd", part)
			end
		end)
	end
end

local function addLightFX(model: Model, id: string, item: Items.Item)
	local part = model.PrimaryPart
	if not part or not item.light then
		return
	end
	local grip = part.CFrame:ToObjectSpace(model:GetPivot())
	local spot = Instance.new("Attachment")
	spot.Name = "LightSpot"
	spot.CFrame = grip * CFrame.new(0, if id == "torch" then 1.48 elseif id == "lantern" then -0.68 else 0.5, 0)
	spot.Parent = part
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range, lamp.Shadows = item.light, 2.4, 28, true
	lamp.Parent = spot
	if id == "torch" then
		-- the flame sits above the wrapped head and leaves it black on the side the player sees
		local glow = Instance.new("Attachment")
		glow.CFrame = grip * CFrame.new(0, 1.7, 1.1)
		glow.Parent = part
		local near = Instance.new("PointLight")
		near.Color, near.Brightness, near.Range = item.light, 1.2, 3
		near.Parent = glow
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
			NumberSequenceKeypoint.new(0, 0.32),
			NumberSequenceKeypoint.new(0.5, 0.22),
			NumberSequenceKeypoint.new(1, 0.04),
		})
		fire.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.7, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		fire.Lifetime = NumberRange.new(0.24, 0.44)
		fire.Rate = 36
		fire.Speed = NumberRange.new(1.3, 2.6)
		fire.SpreadAngle = Vector2.new(15, 15)
		fire.Acceleration = Vector3.new(0, 4.5, 0)
		fire.RotSpeed = NumberRange.new(-120, 120)
		fire.Rotation = NumberRange.new(0, 360)
		fire.LockedToPart = true
		fire.Parent = spot
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(48, 44, 40))
		smoke.Size = NumberSequence.new(0.16, 0.48)
		smoke.Transparency = NumberSequence.new(0.76, 1)
		smoke.Lifetime = NumberRange.new(0.45, 0.9)
		smoke.Rate = 8
		smoke.Speed = NumberRange.new(1.4, 2.5)
		smoke.SpreadAngle = Vector2.new(14, 14)
		smoke.Acceleration = Vector3.new(0, 3, 0)
		smoke.Parent = spot
	end
end

-- VIEWMODEL: clones the local player's own R15 arm meshes into CurrentCamera and poses them with exact 2-bone IK.
type ArmRig = {
	upper: BasePart,
	lower: BasePart,
	hand: BasePart,
	uInv: CFrame,
	lInv: CFrame,
	hWr: Vector3,
	hGrInv: CFrame,
	L1: number,
	L2: number,
	worn: { { part: BasePart, limb: BasePart, at: CFrame } }, -- sleeves, cuffs and bracers
}

local function makeLimbClone(src: BasePart, parent: Instance, scaleVec: Vector3): BasePart
	local clone = src:Clone()
	for _, child in clone:GetChildren() do
		if not child:IsA("Attachment") and not child:IsA("SpecialMesh") and not child:IsA("SurfaceAppearance") and not child:IsA("WrapTarget") then
			child:Destroy()
		end
	end
	clone.Size = src.Size * scaleVec
	for _, child in clone:GetChildren() do
		if child:IsA("Attachment") then
			local p = child.CFrame.Position * scaleVec
			child.CFrame = CFrame.new(p) * child.CFrame.Rotation
		end
	end
	clone.Anchored = true
	clone.CanCollide = false
	clone.CanTouch = false
	clone.CanQuery = false
	clone.CastShadow = false
	clone.Massless = true
	clone.Transparency = 0
	clone.LocalTransparencyModifier = 0
	clone.Parent = parent
	return clone
end

local function buildArmRig(character: Model, parent: Instance, side: string): ArmRig?
	local uSrc = character:FindFirstChild(side .. "UpperArm") :: BasePart?
	local lSrc = character:FindFirstChild(side .. "LowerArm") :: BasePart?
	local hSrc = character:FindFirstChild(side .. "Hand") :: BasePart?
	if not uSrc or not lSrc or not hSrc then
		return nil
	end
	local upper = makeLimbClone(uSrc, parent, ARM_SCALE)
	local lower = makeLimbClone(lSrc, parent, ARM_SCALE)
	local hand = makeLimbClone(hSrc, parent, HAND_SCALE)
	local worn = {}
	for _, pair in { { uSrc, upper, ARM_SCALE }, { lSrc, lower, ARM_SCALE }, { hSrc, hand, HAND_SCALE } } :: { { any } } do
		for _, piece in pair[1]:GetChildren() do
			local weld = piece.Name == "Wear" and piece:FindFirstChildOfClass("Weld")
			if weld then
				table.insert(worn, { part = makeLimbClone(piece, parent, pair[3]), limb = pair[2], at = CFrame.new(weld.C0.Position * pair[3]) * weld.C0.Rotation })
			end
		end
	end
	local uSh = (upper:FindFirstChild(side .. "ShoulderRigAttachment") :: Attachment).CFrame.Position
	local uEl = (upper:FindFirstChild(side .. "ElbowRigAttachment") :: Attachment).CFrame.Position
	local lEl = (lower:FindFirstChild(side .. "ElbowRigAttachment") :: Attachment).CFrame.Position
	local lWr = (lower:FindFirstChild(side .. "WristRigAttachment") :: Attachment).CFrame.Position
	local hWr = (hand:FindFirstChild(side .. "WristRigAttachment") :: Attachment).CFrame.Position
	local hGr = (hand:FindFirstChild(side .. "GripAttachment") :: Attachment).CFrame * GRIP_SEAT
	local uVec = uEl - uSh
	local lVec = lWr - lEl
	local uFrame = CFrame.lookAlong(uSh, uVec.Unit, Vector3.zAxis)
	local lFrame = CFrame.lookAlong(lEl, lVec.Unit, Vector3.zAxis)
	return {
		upper = upper,
		lower = lower,
		hand = hand,
		uInv = uFrame:Inverse(),
		lInv = lFrame:Inverse(),
		hWr = hWr,
		hGrInv = hGr:Inverse(),
		L1 = uVec.Magnitude,
		L2 = lVec.Magnitude,
		worn = worn,
	}
end

local function setArmVisible(arm: ArmRig, visible: boolean)
	local t = if visible then 0 else 1
	arm.upper.LocalTransparencyModifier = t
	arm.lower.LocalTransparencyModifier = t
	arm.hand.LocalTransparencyModifier = t
	for _, piece in arm.worn do
		piece.part.LocalTransparencyModifier = t
	end
end

local function poseArm(arm: ArmRig, shoulder: Vector3, pole: Vector3, gripTarget: CFrame)
	local handCF = gripTarget * arm.hGrInv
	arm.hand.CFrame = handCF
	local wrist = handCF:PointToWorldSpace(arm.hWr)
	local toW = wrist - shoulder
	local dist = toW.Magnitude
	if dist < 0.001 then
		return
	end
	local dir = toW / dist
	local maxReach = arm.L1 + arm.L2 - 0.02
	local minReach = math.abs(arm.L1 - arm.L2) + 0.02
	local s = shoulder
	if dist > maxReach then
		-- Gently lean the shoulder forward so the arm never detaches from the wrist on long reaches/swings.
		s = wrist - dir * maxReach
		dist = maxReach
	elseif dist < minReach then
		dist = minReach
	end
	local cosA = math.clamp((arm.L1 * arm.L1 + dist * dist - arm.L2 * arm.L2) / (2 * arm.L1 * dist), -1, 1)
	local alongDist = arm.L1 * cosA
	local outDist = arm.L1 * math.sqrt(math.max(0, 1 - cosA * cosA))
	local rawPole = pole - s
	local perp = rawPole - dir * rawPole:Dot(dir)
	local bendDir = if perp.Magnitude > 0.001 then perp.Unit else -Vector3.yAxis
	local elbow = s + dir * alongDist + bendDir * outDist
	arm.upper.CFrame = CFrame.lookAlong(s, (elbow - s).Unit, bendDir) * arm.uInv
	arm.lower.CFrame = CFrame.lookAlong(elbow, (wrist - elbow).Unit, bendDir) * arm.lInv
	for _, piece in arm.worn do
		piece.part.CFrame = piece.limb.CFrame * piece.at
	end
end

-- A swing can carry the item too far for a real body. It comes in until both hands get to it.
local ARM = 1.95
local function withinReach(at: CFrame, item: Items.Item): CFrame
	local chest, size = CFrame.Angles(0, -rad(item.twist or 0), 0), item.size or 1
	for _, side in { 1, -1 } do
		local hand = if side == 1 then item.hand else item.leftBody or item.left
		if hand then
			local gap = chest * Vector3.new(0.92 * side, 0.67, 0) - at * (hand.Position * size)
			at += gap.Unit * math.max(0, gap.Magnitude - ARM)
		end
	end
	return at
end

-- Where the grip sits from the root part of a body somebody else is looking at.
-- rise: 0 to 1 while it is being taken out. t: share of the swing in progress, 1 or more at rest. aim, run, load: 0 to 1.
local EYE = CFrame.new(0, 1.15, -0.2)
local RELOAD = turn(0, 0, 0, 16, 10, 18)
-- How far into the dip of a reload, 0 to 1, from the share of it done.
local function dipAt(t: number): number
	return if t >= 0 and t < 1 then math.sin(math.pi * t) ^ 0.5 else 0
end
function Hands.onBody(item: Items.Item, rise: number, t: number, aim: number, run: number, load: number): CFrame
	local rest = item.body :: CFrame
	rest = CFrame.new(0, -0.15 * run, 0.1 * run) * rest:Lerp(item.bodyAim or rest, aim)
	rest *= CFrame.identity:Lerp(CFrame.Angles(rad(if item.ammo then -14 else 10), 0, 0), run):Lerp(RELOAD, load)
	rest *= CFrame.new(-(item.hand :: CFrame).Position * (item.size or 1))
	local moves = movesOf(item)
	return withinReach(EYE * AWAY:Lerp(CFrame.identity, rise) * EYE:Inverse() * rest * (if t < 1 then along(moves, t) else CFrame.identity), item)
end

-- state: the shared client state. act.send talks to the server, act.say writes on screen, act.changed redraws the HUD.
function Hands.new(state: any, act: any)
	local camera = workspace.CurrentCamera :: Camera
	local self = {}
	local motor: Sound? = nil -- of a drill that is running
	local swingAt, landed, busy = -9, true, 0 -- the swing in progress, and when the next one may start
	local swingPower, swingDur = false, 0.8
	local kick, sway, aim, step, sprintBlend = 0, Vector2.zero, 0, 0, 0
	local reloadFrom, reloadFor = -9, 1
	local down, aiming, sentAim = false, false, false
	local eased: { [Model]: { aim: number, run: number } } = setmetatable({}, { __mode = "k" }) :: any -- other players' poses
	local last = camera.CFrame
	local lastHeld: Model? = nil

	-- First-person viewmodel state
	local vmModel: Model? = nil
	local vmChar: Model? = nil
	local vmDressed: number? = nil
	local vmRight: ArmRig? = nil
	local vmLeft: ArmRig? = nil
	local vmProp: Model? = nil
	local vmLamp: PointLight? = nil
	local vmItemId: string? = nil
	local vmSkin: string? = nil
	local vmBurn: boolean = false

	local function destroyViewmodel()
		if vmModel then
			vmModel:Destroy()
		end
		vmModel, vmChar, vmRight, vmLeft, vmProp, vmLamp, vmItemId, vmSkin = nil, nil, nil, nil, nil, nil, nil, nil
	end

	local function ensureViewmodel(character: Model): boolean
		local dressed = character:GetAttribute("Dressed")
		if vmChar == character and vmDressed == dressed and vmModel and vmModel.Parent and vmRight and vmLeft then
			return true
		end
		if not character:FindFirstChild("RightHand") or not character:FindFirstChild("LeftHand") then
			return false
		end
		destroyViewmodel()
		local vm = Instance.new("Model")
		vm.Name = "_Viewmodel"
		local hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		hum.EvaluateStateMachine = false
		hum.RequiresNeck = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.Parent = vm
		for _, appearance in character:GetChildren() do
			if appearance:IsA("Shirt") or appearance:IsA("BodyColors") or appearance:IsA("ShirtGraphic") then
				appearance:Clone().Parent = vm
			end
		end
		local rArm = buildArmRig(character, vm, "Right")
		local lArm = buildArmRig(character, vm, "Left")
		if not rArm or not lArm then
			vm:Destroy()
			return false
		end
		-- Parent to workspace (local-only) so ParticleEmitters, PBR reflections, and PointLights render natively.
		vm.Parent = workspace
		vmModel, vmChar, vmRight, vmLeft = vm, character, rArm, lArm
		vmDressed = dressed
		return true
	end

	local function setViewProp(id: string?, skin: string?, burning: boolean?)
		local wantBurn = burning == true
		if vmItemId == id and vmBurn == wantBurn then
			if vmSkin ~= skin and vmProp and id then
				vmSkin = skin
				Painter.paint(vmProp, id, skin)
			end
			return
		end
		vmItemId, vmSkin, vmBurn = id, skin, wantBurn
		if vmProp then
			vmProp:Destroy()
			vmProp = nil
			vmLamp = nil
		end
		if not id or not vmModel then
			return
		end
		local item = Items.ALL[id]
		local clone = (props:WaitForChild(id) :: Model):Clone()
		clone.Name = "ViewProp"
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.CastShadow = false
				d.Massless = true
			end
		end
		addLightFX(clone, id, item)
		if wantBurn and clone.PrimaryPart and not clone:FindFirstChildOfClass("PointLight", true) then
			local att = Instance.new("Attachment")
			att.Name = "BurnSpot"
			att.Position = Vector3.new(0, 1.1, 0)
			att.Parent = clone.PrimaryPart
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 146, 56)
			pl.Brightness = 2.0
			pl.Range = 22
			pl.Parent = att
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 224, 128), Color3.fromRGB(220, 62, 16))
			fire.LightEmission = 1
			fire.Size = NumberSequence.new(0.28, 0.04)
			fire.Lifetime = NumberRange.new(0.2, 0.42)
			fire.Rate = 28
			fire.Speed = NumberRange.new(1, 2.4)
			fire.LockedToPart = true
			fire.Parent = att
		end
		if skin then
			Painter.paint(clone, id, skin)
		end
		clone.Parent = vmModel
		vmProp = clone
		vmLamp = clone:FindFirstChildOfClass("PointLight", true)
	end

	local function hideServerHeldLocally(held: Model)
		for _, d in held:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
			elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
				d.Enabled = false
			end
		end
	end

	local function holding(): (Items.Stack?, Items.Item?, Model?)
		local stack = state.belt[state.held]
		local held = me.Character and me.Character:FindFirstChild("Held") :: Model?
		if stack and held and not state.driving and held:GetAttribute("Item") == stack.id then
			return stack, Items.ALL[stack.id], held
		end
		return nil, nil, nil
	end

	local function look(reach: number, wander: number, fat: boolean?): RaycastResult?
		local params = RaycastParams.new()
		local ignore: { Instance } = { me.Character :: Instance, camera }
		if vmModel then
			table.insert(ignore, vmModel)
		end
		local bp = workspace:FindFirstChild("_BuildPreview")
		if bp then
			table.insert(ignore, bp)
		end
		local zombies = workspace:FindFirstChild("Zombies")
		for _, z in if zombies then zombies:GetChildren() else {} do -- the block they walk with is solid, so CanQuery cannot keep it from hiding the head
			local root = z:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(ignore, root)
			end
		end
		params.FilterDescendantsInstances = ignore
		local way = camera.CFrame * CFrame.Angles(0, 0, r:NextNumber(0, 2 * math.pi)) * CFrame.Angles(rad(wander * math.sqrt(r:NextNumber())), 0, 0)
		local hit = workspace:Raycast(camera.CFrame.Position, way.LookVector * reach, params)
		if not hit and fat then -- a swing covers more than a point
			hit = workspace:Spherecast(camera.CFrame.Position, 0.7, way.LookVector * reach, params)
		end
		return hit
	end

	local function kindOf(part: BasePart): string
		local body = part:FindFirstAncestorOfClass("Model")
		if body and body:FindFirstChildOfClass("Humanoid") then
			return "body"
		end
		if body and body:GetAttribute("BaseBlock") then
			local pid = body:GetAttribute("Piece") :: string?
			local piece = if pid then Building.PIECES[pid] else nil
			if piece then
				return piece.made
			end
		end
		local _, def = Items.thing(part)
		if def and def.made then
			return def.made
		end
		return if part:IsA("Terrain") then (if act.digs.hard() then "stone" else "dirt")
			elseif part.Name:find("^Shop") or part.Name:find("^Concrete") or part.Name:find("^HouseFoundation") or part.Name:find("^Chimney") or part.Name:find("^RoadBarrier") then "stone"
			elseif part.Name:find("^Steel") or part.Name:find("^FuelPump") or part.Name:find("^Generator") or part.Name:find("^ChainLink") then "metal"
			else "wood"
	end

	local function shoot(stack: Items.Stack, item: Items.Item, held: Model)
		if not state.infAmmo and (stack.clip or 0) < 1 then
			Sounds.play("dry", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart)
			busy = os.clock() + 0.35
			down = false
			return self.reload()
		end
		busy = os.clock() + item.seconds :: number
		if not state.infAmmo then
			stack.clip = (stack.clip :: number) - 1 -- shown at once; the server's count follows
		end
		kick = math.min(1.4, kick + (if item.silent then 0.35 else 1))
		if item.silent then
			Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 1.45)
		else
			flashOn(vmProp or held, item)
		end
		local hits = {}
		for _ = 1, item.pellets :: number do
			local spreadScale = if (item.pellets :: number) > 1 then (1 - 0.25 * aim) else (1 - 0.85 * aim)
			local hit = look(item.reach :: number, (item.spread :: number) * spreadScale)
			table.insert(hits, if hit then { hit.Instance, hit.Position } else false :: any)
			if hit then
				local kind = kindOf(hit.Instance)
				puff(hit.Position, hit.Normal, kind)
				if kind == "body" and hit.Instance.Name:find("^Head") then
					Sounds.play("headshot", camera)
				end
				act.struck(hit.Instance)
			end
		end
		act.send("shoot", hits)
		act.changed()
	end

	local function start()
		local stack, item, held = holding()
		local now = os.clock()
		if not stack or not item or not held or now < busy or now < reloadFrom + reloadFor then
			return
		end
		if stack.wear == 0 then
			down = false
			return act.say(`{item.name} is broken`, "red")
		end
		if item.ammo then
			shoot(stack, item, held)
		elseif item.vehicle then
			busy = now + 0.8
			act.send("deployVehicle")
		elseif item.throwable then
			busy = now + 0.85
			local eye = camera.CFrame
			act.send("throw", eye.Position + eye.LookVector * 2.2, eye.LookVector)
			Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 1.35)
		elseif item.effort then
			if item.tank and (stack.fuel or 0) < 1 and not state.infAmmo then
				down = false
				Sounds.play("dry", held.PrimaryPart :: BasePart)
				return act.say(`{item.name} is out of gas. Reload with a Gas Can`, "red")
			end
			if state.stamina < item.effort then
				busy = now + 0.5
				return act.say("Out of stamina", "red")
			end
			swingPower = false
			swingDur = item.seconds :: number
			swingAt, landed = now, false
			busy = now + swingDur
			act.send("swing")
			if item.tank then
				if not motor or not motor.Parent then
					motor = Sounds.loop("engine", held.PrimaryPart :: BasePart, 1.5)
				end
			else
				Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 1.25 - 0.3 * (item.seconds :: number))
			end
		elseif item.said or item.mag then
			busy = now + 1
			act.send("use", "belt", state.held)
		end
	end

	function self.press(on: boolean)
		down = on
		if on then
			start()
		end
	end
	function self.powerSwing()
		local stack, item, held = holding()
		local now = os.clock()
		if not stack or not item or not held or not item.effort or item.ammo or item.tank or now < busy or now < reloadFrom + reloadFor then
			return
		end
		if stack.wear == 0 then
			return act.say(`{item.name} is broken`, "red")
		end
		local needStam = (item.effort :: number) * 1.85
		if state.stamina < needStam then
			busy = now + 0.45
			return act.say("Not enough stamina for Power Attack", "red")
		end
		swingPower = true
		swingDur = (item.seconds :: number) * 1.32
		swingAt, landed = now, false
		busy = now + swingDur
		act.send("powerSwing")
		Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 0.72)
	end
	function self.aim(on: boolean)
		aiming = on
	end
	function self.isAiming(): boolean
		return aiming
	end
	function self.reload()
		local stack, item = holding()
		if stack and item and item.tank then
			act.send("reload")
		elseif stack and item and item.ammo and os.clock() > reloadFrom + reloadFor then
			local ext = stack.mods and table.find(stack.mods, "mod_extmag") ~= nil
			local maxC = if ext then math.ceil((item.clip or 0) * 1.5) else (item.clip or 0)
			if stack.clip ~= maxC then
				act.send("reload")
			end
		end
	end
	function self.reloading(seconds: number)
		local _, _, held = holding()
		reloadFrom, reloadFor = os.clock(), seconds
		if held then
			Sounds.play("reload", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart)
		end
		act.say("Reloading")
	end
	function self.shot(character: Model, id: string)
		local held = character and character:FindFirstChild("Held") :: Model?
		if held then
			flashOn(held, Items.ALL[id], Items.ALL[id].size)
		end
	end

	-- Runs after Roblox's camera so the viewmodel tracks the eye with zero lag.
	RunService:BindToRenderStep("Hands", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local now, server = os.clock(), workspace:GetServerTimeNow()
		local myChar = me.Character
		local myHeld = myChar and myChar:FindFirstChild("Held") :: Model?
		if myChar then -- Roblox hides your own limbs in first person, but not clothes put on afterwards
			for _, limb in myChar:GetChildren() do
				if limb:IsA("BasePart") then
					for _, piece in limb:GetChildren() do
						if piece.Name == "Wear" then
							(piece :: BasePart).LocalTransparencyModifier = limb.LocalTransparencyModifier
						end
					end
				end
			end
		end
		if motor and now - swingAt > 0.4 then
			motor:Destroy()
			motor = nil
		end
		if myHeld ~= lastHeld then
			lastHeld = myHeld
			reloadFrom, swingAt, landed, kick = -9, -9, true, 0
			busy = math.max(busy, now + 0.18)
		end

		-- Hide viewmodel when in lobby, at the wheel or empty-handed
		if state.lobby or state.driving or not myChar or not myHeld then
			setViewProp(nil)
			if vmRight and vmLeft then
				setArmVisible(vmRight, false)
				setArmVisible(vmLeft, false)
			end
			if sentAim then
				sentAim = false
				act.send("aim", false)
			end
			aim += (0 - aim) * (1 - math.exp(-12 * dt))
			if not state.lobby then
				camera.FieldOfView = state.settings.fov * (1 - 0.22 * aim)
				UserInputService.MouseDeltaSensitivity = state.settings.mouse
				if act.aimed then
					act.aimed(0, nil)
				end
			end
		end

		local armed: { Model } = {}
		for _, player in Players:GetPlayers() do
			table.insert(armed, player.Character)
		end
		local bandits = workspace:FindFirstChild("Bandits")
		for _, bandit in if bandits then bandits:GetChildren() else {} do
			table.insert(armed, bandit :: Model)
		end
		for _, character in armed do
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local held = character and character:FindFirstChild("Held") :: Model?
			local part = held and held.PrimaryPart
			local weld = part and part:FindFirstChild("Hold") :: Weld?
			if not character or not root or not held or not part or not weld then
				continue
			end
			local id = held:GetAttribute("Item") :: string
			local item = Items.ALL[id]
			local mine = character == myChar
			local rest = item.hold :: CFrame
			local moves = movesOf(item)
			local rise = math.clamp((server - (held:GetAttribute("Since") :: number)) / 0.28, 0, 1)
			if not mine then
				local t = if item.effort then (server - (held:GetAttribute("Swing") or 0)) / (item.seconds :: number) else 2
				local load = dipAt((server - (held:GetAttribute("Reload") or 0)) / (held:GetAttribute("ReloadFor") or 1))
				local ease = eased[held] or { aim = 0, run = 0 }
				eased[held] = ease
				local pace = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				local settle = 1 - math.exp(-12 * dt)
				ease.aim += ((if held:GetAttribute("Aim") and load == 0 then 1 else 0) - ease.aim) * settle
				ease.run += ((if pace > 15 and t >= 1 and load == 0 then 1 else 0) - ease.run) * settle
				weld.C0 = Hands.onBody(item, rise, t, ease.aim, ease.run, load)
				local left = part:FindFirstChild("Left") :: Attachment?
				if left and item.left and item.mag then
					local at = (item.leftBody or item.left):Lerp(item.mag, load)
					left.CFrame = weld.C1 * (CFrame.new(at.Position * (item.size or 1)) * at.Rotation)
				end
				continue
			end

			-- Local player: keep server's Held hidden locally, drive the crisp camera-space viewmodel instead.
			hideServerHeldLocally(held)
			if state.lobby then
				continue
			end

			local moved = last.Rotation:ToObjectSpace(camera.CFrame.Rotation)
			last = camera.CFrame
			local dx, dy = moved:ToOrientation()
			local settle = 1 - math.exp(-12 * dt)
			sway = sway:Lerp(Vector2.new(math.clamp(dy * 1.4, -0.1, 0.1), math.clamp(dx * 1.4, -0.1, 0.1)), settle)
			kick *= math.exp(-11 * dt)
			local uiOpen = state.menuOpen or state.adminOpen or state.mapOpen
			local want = aiming and not uiOpen and item.aim ~= nil and now > reloadFrom + reloadFor
			if want ~= sentAim then
				sentAim = want
				act.send("aim", want)
			end
			local aimRate = if item.optic == "scope" then 10 else 14
			aim += ((if want then 1 else 0) - aim) * (1 - math.exp(-aimRate * dt))
			local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			step += dt * math.min(speed, 22) * 0.62
			local bob = math.min(speed / 16, 1.3) * (1 - 0.88 * aim)
			local swinging = item.effort ~= nil and (now - swingAt) < (item.seconds :: number)
			local reloadingNow = now < reloadFrom + reloadFor
			local wantSprint = speed > 15 and aim < 0.05 and not swinging and not reloadingNow
			sprintBlend += ((if wantSprint then 1 else 0) - sprintBlend) * settle
			local sprintCF = CFrame.identity:Lerp(if item.ammo then SPRINT_GUN else SPRINT_TOOL, sprintBlend)
			local pose = rest:Lerp(item.aim or rest, aim) * sprintCF
			local swayScale = 1 - 0.92 * aim
			local offset = CFrame.new(
				-sway.X * swayScale + math.cos(step) * 0.03 * bob,
				sway.Y * swayScale - math.abs(math.sin(step)) * 0.045 * bob + math.sin(now * 1.6) * 0.007 * swayScale,
				0
			) * CFrame.Angles(sway.Y * 0.8 * swayScale, -sway.X * 0.8 * swayScale, 0)
			local act2, loading = CFrame.identity, 0
			if item.effort then
				local t = (now - swingAt) / math.max(0.15, swingDur)
				act2 = if t < 1 then along(moves, t) else CFrame.identity
				if not landed and t >= CONTACT then
					landed = true
					local reachBonus = if swingPower then 1.25 else 0
					local hit = look((item.reach :: number) + reachBonus, 0, true)
					if hit then
						local kind = kindOf(hit.Instance)
						puff(hit.Position, hit.Normal, kind)
						if kind == "body" and hit.Instance.Name:find("^Head") then
							Sounds.play("headshot", camera)
						end
						act.send("hit", hit.Instance, hit.Position, act.digs.cell(), swingPower)
						act.struck(hit.Instance)
					end
				end
			elseif item.ammo then
				local adsKick = 1 - 0.5 * aim
				act2 = CFrame.new(0, 0.018 * kick * adsKick, 0.13 * kick * adsKick) * CFrame.Angles(rad(6 * kick * adsKick), 0, 0)
				local t = (now - reloadFrom) / reloadFor
				loading = dipAt(t)
				act2 *= CFrame.identity:Lerp(turn(-0.12, -0.28, 0.12, 24, 14, 26), loading)
			end

			local scopedIn = item.optic == "scope" and aim > 0.78
			local gripWorld = camera.CFrame * offset * AWAY:Lerp(CFrame.identity, rise) * pose * act2
			local curStack = state.belt[state.held]
			local hasBurnMod = curStack and curStack.mods and table.find(curStack.mods, "mod_burningshaft") ~= nil
			if ensureViewmodel(character) then
				setViewProp(id, held:GetAttribute("Skin") :: string?, hasBurnMod)
				if vmProp then
					vmProp:PivotTo(gripWorld)
					for _, d in vmProp:GetDescendants() do
						if d:IsA("BasePart") then
							d.LocalTransparencyModifier = if scopedIn then 1 else 0
						end
					end
				end
				if vmLamp then
					-- Subtle organic flame flicker for torches and oil lanterns.
					vmLamp.Brightness = 2.4 + math.sin(now * 13.7) * 0.16 + math.sin(now * 23.3) * 0.11
				end
				if vmRight and vmLeft then
					if scopedIn then
						setArmVisible(vmRight, false)
						setArmVisible(vmLeft, false)
					else
						local rShoulder = camera.CFrame:PointToWorldSpace(Vector3.new(0.72, -0.94, 0.18))
						local rPole = camera.CFrame:PointToWorldSpace(Vector3.new(1.65, -1.55, 0.35))
						local rightGrip = gripWorld * (item.hand :: CFrame)
						setArmVisible(vmRight, true)
						poseArm(vmRight, rShoulder, rPole, rightGrip)
						if item.left then
							local lShoulder = camera.CFrame:PointToWorldSpace(Vector3.new(-0.68, -0.94, 0.12))
							local lPole = camera.CFrame:PointToWorldSpace(Vector3.new(-1.65, -1.55, 0.35))
							setArmVisible(vmLeft, true)
							poseArm(vmLeft, lShoulder, lPole, gripWorld * item.left:Lerp(item.mag or item.left, loading))
						else
							setArmVisible(vmLeft, false)
						end
					end
				end
			end

			local fovFactor = 1 - aim * (1 - (item.aimFov or 0.78))
			camera.FieldOfView = state.settings.fov * fovFactor
			UserInputService.MouseDeltaSensitivity = if uiOpen then state.settings.mouse else state.settings.mouse * fovFactor
			if act.aimed then
				act.aimed(aim, item.optic)
			end
			if down and item.auto or down and item.effort then
				if uiOpen then
					down = false
				else
					start()
				end
			end
		end
	end)
	return self
end

-- A tree goes over away from whoever cut it.
function Hands.broke(thing: Model?, falls: boolean, away: Vector3, at: Vector3)
	if not thing or not thing.Parent then
		return
	end
	Sounds.at(if falls then "fall" else "crash", at)
	if not falls then
		return
	end
	local from = thing:GetPivot()
	local way = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
	local axis = Vector3.yAxis:Cross(way)
	axis = if axis.Magnitude > 0.01 then axis.Unit else Vector3.xAxis
	local t = 0
	while t < 2.4 and thing.Parent do
		t += RunService.PreRender:Wait()
		local angle = math.min(rad(86), rad(86) * (t / 1.9) ^ 2.6)
		thing:PivotTo(CFrame.new(from.Position) * CFrame.fromAxisAngle(axis, angle) * from.Rotation)
	end
end

return Hands
