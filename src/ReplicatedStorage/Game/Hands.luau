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
local Moves = require(script.Parent.Moves)

local props = ReplicatedStorage:WaitForChild("Props")
local Painter = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Painter"))
local me = Players.LocalPlayer
local r = Random.new()
local rad = math.rad

local Hands = {}

-- True-to-tool human first-person arm proportions (keeps blocky Roblox hands from swallowing realistic Blender tools
-- while giving natural forearm length so elbows stay comfortably tucked instead of stretching forward).
local ARM_SCALE = Vector3.new(0.44, 1.18, 0.44)

-- FIRST-PERSON HANDS. Drawn as a right hand round the thing it holds: +Y up the handle, +Z back to the wrist. A left hand is the mirror of it.
-- w and d: half the width and half the depth of the handle.
type Piece = { any } -- size, place, turn, how much darker than the skin
local FINGER = 0.066
local function fist(w: number, d: number, trigger: boolean, over: boolean): { Piece } -- over: closed round the other hand, so only its near side shows
	local list: { Piece } = {
		{ Vector3.new(0.075, 0.28, 2 * d + 0.07), Vector3.new(w + 0.038, -0.01, 0), nil, 0.03 }, -- palm
		{ Vector3.new(0.062, 0.066, 0.17), Vector3.new(-w - 0.03, 0.125, -d * 0.45), CFrame.Angles(rad(4), 0, 0) }, -- thumb
	}
	if over then
		list[2] = { Vector3.new(0.066, 0.07, 0.24), Vector3.new(w + 0.03, 0.155, -0.05), CFrame.Angles(rad(5), 0, 0), -0.03 }
	else
		table.insert(list, { Vector3.new(2 * w + 0.1, 0.24, 0.075), Vector3.new(0.022, -0.03, d + 0.035) }) -- back of the hand
		table.insert(list, { Vector3.new(2 * w + 0.07, 0.07, 0.12), Vector3.new(0, 0.115, d + 0.03), CFrame.Angles(rad(18), 0, 0), 0.02 }) -- the web between thumb and finger
	end
	for i = 0, 3 do
		local y, shade = 0.1 - i * 0.073, (i % 2) * 0.06
		if i == 0 and trigger then
			table.insert(list, { Vector3.new(0.055, 0.06, 0.22), Vector3.new(w + 0.036, y + 0.03, -d - 0.08), CFrame.Angles(0, rad(8), 0) })
		else
			table.insert(list, { Vector3.new(2 * w + 0.14, FINGER, 0.068), Vector3.new(0.005, y, -d - 0.034), nil, shade })
			table.insert(list, { Vector3.new(0.056, FINGER, 0.11), Vector3.new(-w - 0.034, y, -d + 0.03), nil, shade + 0.03 })
		end
	end
	return list
end
local function openPalm(w: number): { Piece } -- under a barrel, a magazine or a loose thing
	local list: { Piece } = {
		{ Vector3.new(2 * w + 0.08, 0.28, 0.07), Vector3.new(0, 0, 0.042) },
		{ Vector3.new(0.06, 0.16, 0.13), Vector3.new(-w - 0.035, -0.02, -0.01), CFrame.Angles(rad(-12), 0, 0), 0.03 },
	}
	for i = 0, 3 do
		table.insert(list, { Vector3.new(0.06, FINGER, 0.15), Vector3.new(w + 0.035, 0.1 - i * 0.073, -0.02), nil, (i % 2) * 0.06 })
	end
	return list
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

local FLAME: { [string]: number } = { rounds = 1.15, ammo44 = 1.4, shells = 1.7, rockets = 2.2 }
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
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 196, 120), 8, 24
	light.Parent = spot
	local big = (FLAME[item.ammo :: string] or 1) * r:NextNumber(0.8, 1.2) * (size or 1)
	local turn = r:NextNumber(0, 180)
	for i = 1, 4 do -- a tongue of fire and three rays across it
		local fire = Instance.new("Part")
		fire.Size = (if i == 1 then Vector3.new(0.11, 0.11, 0.5) else Vector3.new(0.035, 0.42, 0.08)) * big
		fire.Color, fire.Material = if i == 1 then Color3.fromRGB(255, 226, 160) else Color3.fromRGB(255, 146, 58), Enum.Material.Neon
		fire.Massless, fire.CanCollide, fire.CanTouch, fire.CanQuery, fire.CastShadow = true, false, false, false, false
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = fire
		local hold = Instance.new("Weld") -- so that it goes up with the kick
		hold.Part0, hold.Part1 = part, fire
		hold.C0 = spot.CFrame * (if i == 1 then CFrame.new(0, 0, -0.2 * big) else CFrame.Angles(0, 0, rad(turn + i * 60)))
		hold.Parent = fire
		fire.Parent = workspace
		Debris:AddItem(fire, 0.045)
	end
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

-- An empty case out of the side of the gun. It bounces and is gone in a few seconds.
local CASES: { [string]: { any } } = {
	bullets = { Vector3.new(0.1, 0.045, 0.045), 0.03 },
	rounds = { Vector3.new(0.17, 0.05, 0.05), 0.03 },
	ammo44 = { Vector3.new(0.13, 0.05, 0.05), 0 },
	shells = { Vector3.new(0.17, 0.09, 0.09), 0.3, Color3.fromRGB(156, 40, 32) },
}
local function throwCase(model: Model, item: Items.Item, from: Vector3, way: Vector3)
	local spec, part = CASES[item.ammo :: string], model.PrimaryPart
	if not spec or not part then
		return
	end
	local at = model:GetPivot()
	local case = Instance.new("Part")
	case.Shape, case.Size, case.Color = Enum.PartType.Cylinder, spec[1], spec[3] or Color3.fromRGB(196, 152, 70)
	case.Material = if spec[3] then Enum.Material.SmoothPlastic else Enum.Material.Metal
	case.CanTouch, case.CanQuery, case.CastShadow = false, false, false
	case.CFrame = at * CFrame.new(from) * CFrame.Angles(0, rad(90), 0)
	case.AssemblyLinearVelocity = at:VectorToWorldSpace(way + r:NextUnitVector()) + ((me.Character and me.Character.PrimaryPart) and me.Character.PrimaryPart.AssemblyLinearVelocity or Vector3.zero)
	case.AssemblyAngularVelocity = r:NextUnitVector() * 30
	case.Parent = workspace
	Debris:AddItem(case, 4)
end
local function eject(model: Model, item: Items.Item)
	local spec, from = CASES[item.ammo :: string], (item :: any).eject
	if spec and from then
		task.delay(if (item :: any).load == "bolt" then 0.5 else spec[2], function() -- one that is worked by hand comes out when the bolt is back
			if model.Parent then
				throwCase(model, item, from * (item.size or 1), Vector3.new(6, 5, 1.5))
			end
		end)
	end
end

-- A bow string: two straight halves that meet in the hand or on the nut.
local function newString(parent: Instance): { Part }
	local halves = {}
	for i = 1, 2 do
		local half = Instance.new("Part")
		half.Name, half.Shape, half.Color, half.Material = "String", Enum.PartType.Cylinder, Color3.fromRGB(196, 180, 140), Enum.Material.Fabric
		half.Anchored, half.CanCollide, half.CanTouch, half.CanQuery, half.CastShadow = true, false, false, false, false
		half.Parent = parent
		halves[i] = half
	end
	return halves
end
local function drawString(halves: { Part }, base: CFrame, ends: { Vector3 }, middle: Vector3, size: number)
	local mid = base * (middle * size)
	for i, half in halves do
		local tip = base * (ends[i] * size)
		local along = mid - tip
		half.Size = Vector3.new(along.Magnitude, 0.022 * size, 0.022 * size)
		half.CFrame = CFrame.lookAlong(tip + along / 2, along) * CFrame.Angles(0, rad(90), 0)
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
	wrists: { [string]: Vector3 },
	side: number, -- 1 for the right, -1 for the left
	fingers: { { part: BasePart, at: CFrame, shape: string } },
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
	if clone.Material == Enum.Material.Fabric or clone.Material == Enum.Material.Leather then
		clone.Material = Enum.Material.SmoothPlastic -- a weave that fits a body is a coarse smear this close to the eye
	end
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
	local hand = Instance.new("Part") -- only a place for the fingers, and their colour
	hand.Name, hand.Color, hand.Size, hand.Transparency = hSrc.Name, hSrc.Color, Vector3.one * 0.05, 1
	hand.Anchored, hand.CanCollide, hand.CanTouch, hand.CanQuery, hand.CastShadow = true, false, false, false, false
	hand.Parent = parent
	local worn = {}
	for _, pair in { { uSrc, upper, ARM_SCALE }, { lSrc, lower, ARM_SCALE } } :: { { any } } do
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
		wrists = {},
		side = if side == "Left" then -1 else 1,
		fingers = {},
		L1 = uVec.Magnitude,
		L2 = lVec.Magnitude,
		worn = worn,
	}
end

-- Closes a hand round this item's handle. thick, in Holds: half the width and depth of what the right hand holds, then of what the left one does.
local function fitHand(arm: ArmRig, item: any)
	for _, piece in arm.fingers do
		piece.part:Destroy()
	end
	table.clear(arm.fingers)
	local thick = item.thick or {}
	local w, d = thick[1] or 0.06, thick[2] or 0.075
	local over = arm.side < 0 and thick[3] ~= nil
	if over then
		w, d = thick[3], thick[4]
	end
	local under = thick[5] or 0.09
	arm.wrists = { fist = Vector3.new((if over then w else 0.02) * arm.side, -0.05, d + 0.08), open = Vector3.new(0, -0.17, 0.07) }
	for shape, list in { fist = fist(w, d, arm.side > 0 and item.muzzle ~= nil, over), open = openPalm(under) } do
		for _, spec in list do
			local at, turn = spec[2] :: Vector3, (spec[3] or CFrame.identity) :: CFrame
			local rx, ry, rz = turn:ToOrientation()
			local p = Instance.new("Part")
			p.Size, p.Color = spec[1], arm.hand.Color:Lerp(Color3.new(), spec[4] or 0)
			p.Material, p.TopSurface, p.BottomSurface = Enum.Material.SmoothPlastic, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Parent = arm.hand
			table.insert(arm.fingers, { part = p, shape = shape, at = CFrame.new(at.X * arm.side, at.Y, at.Z) * CFrame.fromOrientation(rx, ry * arm.side, rz * arm.side) })
		end
	end
end

local function setArmVisible(arm: ArmRig, visible: boolean)
	local t = if visible then 0 else 1
	arm.upper.LocalTransparencyModifier = t
	arm.lower.LocalTransparencyModifier = t
	for _, piece in arm.fingers do
		piece.part.LocalTransparencyModifier = t
	end
	for _, piece in arm.worn do
		piece.part.LocalTransparencyModifier = t
	end
end

local function poseArm(arm: ArmRig, shoulder: Vector3, pole: Vector3, gripTarget: CFrame, shape: string)
	arm.hand.CFrame = gripTarget
	for _, piece in arm.fingers do
		piece.part.CFrame = gripTarget * piece.at
		if piece.shape ~= shape then
			piece.part.LocalTransparencyModifier = 1
		end
	end
	local wrist = gripTarget:PointToWorldSpace(arm.wrists[shape])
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

-- What a hand fetches during a reload. Small and quick, so a few plain parts are enough.
local function part(size: Vector3, color: Color3, at: CFrame, metal: boolean?, round: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.CFrame = size, color, at
	p.Material = if metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
	if round then
		p.Shape = Enum.PartType.Cylinder
	end
	return p
end
local BRASS, STEEL, WOOD = Color3.fromRGB(176, 134, 62), Color3.fromRGB(46, 47, 50), Color3.fromRGB(132, 98, 62)
local LENGTHWISE = CFrame.Angles(0, rad(90), 0) -- a cylinder along the barrel
local CARRIED: { [string]: () -> { BasePart } } = {
	shell = function()
		return { part(Vector3.new(0.17, 0.1, 0.1), Color3.fromRGB(156, 40, 32), CFrame.new(0, 0.1, -0.1) * LENGTHWISE, false, true), part(Vector3.new(0.06, 0.105, 0.105), BRASS, CFrame.new(0, 0.1, 0.01) * LENGTHWISE, true, true) }
	end,
	round = function()
		return { part(Vector3.new(0.2, 0.06, 0.06), BRASS, CFrame.new(0, 0.02, -0.14) * LENGTHWISE, true, true) }
	end,
	speedloader = function()
		local list = { part(Vector3.new(0.06, 0.17, 0.17), STEEL, CFrame.new(0, 0.12, 0) * LENGTHWISE, true, true) }
		for i = 1, 6 do
			local a = i * math.pi / 3
			table.insert(list, part(Vector3.new(0.16, 0.05, 0.05), BRASS, CFrame.new(math.cos(a) * 0.055, 0.12 + math.sin(a) * 0.055, -0.1) * LENGTHWISE, true, true))
		end
		return list
	end,
	arrow = function()
		return {
			part(Vector3.new(1.9, 0.045, 0.045), WOOD, CFrame.new(0, 0, -0.95) * LENGTHWISE, false, true),
			part(Vector3.new(0.05, 0.09, 0.16), Color3.fromRGB(112, 112, 108), CFrame.new(0, 0, -1.96), true),
			part(Vector3.new(0.02, 0.16, 0.3), Color3.fromRGB(214, 206, 186), CFrame.new(0, 0, -0.2)),
			part(Vector3.new(0.16, 0.02, 0.3), Color3.fromRGB(150, 58, 44), CFrame.new(0, 0, -0.2)),
		}
	end,
	bolt = function()
		return {
			part(Vector3.new(0.95, 0.05, 0.05), Color3.fromRGB(70, 72, 76), CFrame.new(0, 0.12, -0.4) * LENGTHWISE, true, true),
			part(Vector3.new(0.14, 0.02, 0.18), Color3.fromRGB(150, 58, 44), CFrame.new(0, 0.12, 0)),
		}
	end,
}
function Hands.carried(kind: string): Model
	local model = Instance.new("Model")
	model.Name = kind
	local root = part(Vector3.one * 0.05, STEEL, CFrame.identity)
	root.Transparency, root.Name = 1, "Root"
	root.Parent = model
	for _, p in CARRIED[kind]() do
		p.Parent = model
	end
	for _, p in model:GetChildren() do
		local piece = p :: BasePart
		piece.Anchored, piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.CastShadow = true, false, false, false, false
	end
	model.PrimaryPart = root
	return model
end
-- Both arms and the item, seen from an eye, for one moment. Also what the holding sheet in tools draws with.
local function shapeOf(palm: CFrame): string -- a wrist below the thing means that it lies on the palm
	return if palm.ZVector.Y < -0.5 then "open" else "fist"
end
local function drawArms(eye: CFrame, look: Moves.Look, right: ArmRig, left: ArmRig)
	poseArm(right, eye * Vector3.new(0.72, -0.94, 0.18), eye * Vector3.new(1.65, -1.55, 0.35), eye * look.grip * look.right, shapeOf(look.right))
	if look.left then
		poseArm(left, eye * Vector3.new(-0.68, -0.94, 0.12), eye * Vector3.new(-1.65, -1.55, 0.35), eye * look.grip * look.left, shapeOf(look.left))
	end
end
Hands.buildArmRig, Hands.fitHand, Hands.drawArms = buildArmRig, fitHand, drawArms

-- state: the shared client state. act.send talks to the server, act.say writes on screen, act.changed redraws the HUD.
function Hands.new(state: any, act: any)
	local camera = workspace.CurrentCamera :: Camera
	local self = {}
	local motor: Sound? = nil -- of a drill that is running
	local swingAt, landed, busy = -9, true, 0 -- the swing in progress, and when the next one may start
	local swingPower, swingDur = false, 0.8
	local swings, firedAt = 0, -9
	local gesture: { name: string, from: number, seconds: number, at: number, run: (() -> ())? }? = nil
	local vmCarry: Model? = nil
	local fired: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- when somebody else's gun last went off
	local kick, sway, aim, step, sprintBlend = 0, Vector2.zero, 0, 0, 0
	local reloadFrom, reloadFor = -9, 1
	local down, aiming, sentAim = false, false, false
	local eased: { [Model]: { aim: number, run: number, gone: boolean?, string: { Part }? } } = setmetatable({}, { __mode = "k" }) :: any -- other players' poses
	local last = camera.CFrame
	local lastHeld: Model? = nil
	local lastPlace = 0

	-- First-person viewmodel state
	local vmModel: Model? = nil
	local vmChar: Model? = nil
	local vmDressed: number? = nil
	local vmRight: ArmRig? = nil
	local vmLeft: ArmRig? = nil
	local vmProp: Model? = nil
	local vmRest: { [BasePart]: CFrame } = {} -- where every piece of it is when nothing moves
	local vmString: { Part }? = nil
	local vmLamp: PointLight? = nil
	local vmItemId: string? = nil
	local vmSkin: string? = nil
	local vmBurn: boolean = false

	local function destroyViewmodel()
		if vmModel then
			vmModel:Destroy()
		end
		vmModel, vmChar, vmRight, vmLeft, vmProp, vmLamp, vmItemId, vmSkin, vmCarry = nil, nil, nil, nil, nil, nil, nil, nil, nil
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
		if vmString then
			vmString[1]:Destroy()
			vmString[2]:Destroy()
			vmString = nil
		end
		if not id or not vmModel then
			return
		end
		local item = Items.ALL[id]
		fitHand(vmRight :: ArmRig, item)
		fitHand(vmLeft :: ArmRig, item)
		local clone = (props:WaitForChild(id) :: Model):Clone()
		clone.Name = "ViewProp"
		table.clear(vmRest)
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				vmRest[d] = clone:GetPivot():ToObjectSpace(d.CFrame)
			end
		end
		vmString = if (item :: any).string then newString(vmModel) else nil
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

	local function showCarried(kind: string?, at: CFrame?)
		if vmCarry and vmCarry.Name ~= kind then
			vmCarry:Destroy()
			vmCarry = nil
		end
		if kind and at and vmModel then
			local model = vmCarry or Hands.carried(kind)
			vmCarry = model
			model:PivotTo(at)
			model.Parent = vmModel
		end
	end

	-- Plays one of Moves.GESTURES with what is in hand, for this player at once and for everyone else through the server.
	local function play(name: string, run: (() -> ())?)
		local g = Moves.GESTURES[name]
		gesture = { name = name, from = os.clock(), seconds = g.seconds, at = g.at, run = run }
		busy = math.max(busy, os.clock() + g.seconds)
		act.send("gesture", name)
	end
	self.play = play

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
		firedAt = os.clock()
		if item.silent then
			Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 1.45)
		else
			flashOn(vmProp or held, item)
		end
		if vmProp then
			eject(vmProp, item)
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
			play("place")
			busy = now + 0.8
			act.send("deployVehicle")
		elseif item.throwable then
			local prop = (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart
			play("throw", function()
				local eye = camera.CFrame
				act.send("throw", eye.Position + eye.LookVector * 2.2, eye.LookVector)
				Sounds.play("swing", prop, 1.35)
			end)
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
			if now - swingAt > swingDur + 1.2 then
				swings = -1 -- after a pause it starts from the right again
			end
			swingAt, landed, swings = now, false, swings + 1
			busy = now + swingDur
			act.send("swing", swings)
			if item.tank then
				if not motor or not motor.Parent then
					motor = Sounds.loop("engine", held.PrimaryPart :: BasePart, 1.5)
				end
			else
				Sounds.play("swing", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart, 1.25 - 0.3 * (item.seconds :: number))
			end
		elseif item.said or item.mag then
			local place = state.held
			play(Moves.using(item), function()
				act.send("use", "belt", place)
			end)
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
			if os.clock() >= busy then
				play("work")
				act.send("reload")
			end
		elseif stack and item and item.ammo and os.clock() > reloadFrom + reloadFor then
			local ext = stack.mods and table.find(stack.mods, "mod_extmag") ~= nil
			local maxC = if ext then math.ceil((item.clip or 0) * 1.5) else (item.clip or 0)
			if stack.clip ~= maxC then
				act.send("reload")
			end
		end
	end
	function self.reloading(seconds: number)
		local _, item, held = holding()
		reloadFrom, reloadFor = os.clock(), seconds
		if item and (item :: any).hinge then -- a revolver is tipped back and drops all six
			task.delay(seconds * 0.27, function()
				for _ = 1, 6 do
					if vmProp and vmItemId == "magnum" then
						throwCase(vmProp, item, Vector3.new(-0.12, 0.16, -0.06), Vector3.new(0, 0, 2.5))
					end
				end
			end)
		end
		if held then
			Sounds.play("reload", (vmProp and vmProp.PrimaryPart or held.PrimaryPart) :: BasePart)
		end
		act.say("Reloading")
	end
	function self.shot(character: Model, id: string)
		local held = character and character:FindFirstChild("Held") :: Model?
		if held then
			fired[held] = os.clock()
			flashOn(held, Items.ALL[id], Items.ALL[id].size)
			eject(held, Items.ALL[id])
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
		if myHeld ~= lastHeld or state.held ~= lastPlace then -- two of one kind share the model in the hand
			lastHeld, lastPlace = myHeld, state.held
			reloadFrom, swingAt, landed, kick, firedAt, gesture = -9, -9, true, 0, -9, nil
			busy = math.max(busy, now + 0.18)
		end

		-- Hide viewmodel when in lobby, at the wheel or empty-handed
		if state.lobby or state.driving or not myChar or not myHeld then
			setViewProp(nil)
			showCarried(nil)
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
			local rise = math.clamp((server - (held:GetAttribute("Since") :: number)) / 0.28, 0, 1)
			if not mine then
				local seconds = (item.seconds or 1) * (if held:GetAttribute("Power") then 1.32 else 1)
				local t = if item.effort then (server - (held:GetAttribute("Swing") or 0)) / seconds else 2
				local load = (server - (held:GetAttribute("Reload") or 0)) / (held:GetAttribute("ReloadFor") or 1)
				local name = held:GetAttribute("Move") :: string?
				local g = name and Moves.GESTURES[name]
				local ease = eased[held] or { aim = 0, run = 0 }
				eased[held] = ease
				local pace = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				local settle = 1 - math.exp(-12 * dt)
				ease.aim += ((if held:GetAttribute("Aim") and load >= 1 then 1 else 0) - ease.aim) * settle
				ease.run += ((if pace > 15 and t >= 1 and load >= 1 then 1 else 0) - ease.run) * settle
				local since = now - (fired[held] or -9)
				local look = Moves.body(item, {
					rise = rise, aim = ease.aim, run = ease.run, swing = t, n = held:GetAttribute("Swings") or 0, power = held:GetAttribute("Power"),
					load = load, since = since, kick = math.exp(-9 * since), gesture = if g then name else nil,
					at = if g then (server - (held:GetAttribute("MoveAt") or 0)) / g.seconds else nil, ready = load >= 1 and not held:GetAttribute("Empty"), empty = held:GetAttribute("Empty"),
				})
				weld.C0 = look.grip
				local size = item.size or 1
				for side, palm in { Right = look.right, Left = look.left } do
					local spot = part:FindFirstChild(side) :: Attachment?
					if spot then
						spot.CFrame = weld.C1 * (CFrame.new(palm.Position * size) * palm.Rotation)
					end
				end
				for name, at in look.parts do
					local piece = held:FindFirstChild(name) :: BasePart?
					local seat = piece and piece:FindFirstChild("Seat") :: Weld?
					if piece and seat then
						if at then
							seat.C0 = weld.C1 * (CFrame.new(at.Position * size) * at.Rotation) * weld.C1:Inverse() * (seat:GetAttribute("Rest") :: CFrame)
						end
						piece.LocalTransparencyModifier = if at and not look.gone then 0 else 1
					end
				end
				if look.string then
					ease.string = ease.string or newString(held)
					drawString(ease.string :: { Part }, part.CFrame * weld.C1, (item :: any).string, look.string, size)
				end
				if ease.gone ~= look.gone then
					ease.gone = look.gone
					for _, d in held:GetDescendants() do
						if d:IsA("BasePart") then
							d.LocalTransparencyModifier = if look.gone then 1 else 0
						end
					end
				end
				local twist = rad((item.twist or 0) + look.chest)
				for limb, joint in { UpperTorso = { "Waist", -twist }, Head = { "Neck", twist } } :: { [string]: { any } } do
					local on = character:FindFirstChild(limb)
					local motor6 = on and on:FindFirstChild(joint[1]) :: Motor6D?
					if motor6 then
						motor6.C0 = CFrame.new(motor6.C0.Position) * CFrame.Angles(0, joint[2], 0)
					end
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
			local swinging = item.effort ~= nil and (now - swingAt) < swingDur
			local reloadingNow = now < reloadFrom + reloadFor
			local wantSprint = speed > 15 and aim < 0.05 and not swinging and not reloadingNow and not gesture
			sprintBlend += ((if wantSprint then 1 else 0) - sprintBlend) * settle
			local swayScale = 1 - 0.92 * aim
			local offset = CFrame.new(
				-sway.X * swayScale + math.cos(step) * 0.03 * bob,
				sway.Y * swayScale - math.abs(math.sin(step)) * 0.045 * bob + math.sin(now * 1.6) * 0.007 * swayScale,
				0
			) * CFrame.Angles(sway.Y * 0.8 * swayScale, -sway.X * 0.8 * swayScale, 0)
			if item.effort then
				local t = (now - swingAt) / math.max(0.15, swingDur)
				if not landed and t >= Moves.CONTACT then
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
			end
			local doing = gesture
			if doing then
				local t = (now - doing.from) / doing.seconds
				if doing.run and t >= doing.at then
					local run = doing.run
					doing.run = nil
					run()
				end
				if t >= 1 then
					gesture = nil
				end
			end
			local moment = {
				rise = rise, aim = aim, run = sprintBlend, swing = if item.effort then (now - swingAt) / math.max(0.15, swingDur) else nil, n = swings, power = swingPower,
				load = (now - reloadFrom) / reloadFor, since = now - firedAt, kick = kick, gesture = doing and doing.name, at = doing and (now - doing.from) / doing.seconds,
				ready = not reloadingNow and (state.infAmmo or ((state.belt[state.held] or {}) :: any).clip ~= 0),
				empty = not state.infAmmo and ((state.belt[state.held] or {}) :: any).clip == 0,
			}
			local look = Moves.view(item, moment)

			local scopedIn = item.optic == "scope" and aim > 0.78
			local eye = camera.CFrame * offset
			local gripWorld = eye * look.grip
			local curStack = state.belt[state.held]
			local hasBurnMod = curStack and curStack.mods and table.find(curStack.mods, "mod_burningshaft") ~= nil
			if ensureViewmodel(character) then
				setViewProp(id, held:GetAttribute("Skin") :: string?, hasBurnMod)
				if vmProp then
					vmProp:PivotTo(gripWorld)
					for d, rest in vmRest do
						local at = look.parts[d.Name]
						if at then
							d.CFrame = gripWorld * at * rest
						end
						d.LocalTransparencyModifier = if scopedIn or look.gone or at == false then 1 else 0
					end
					if vmString and look.string then
						drawString(vmString, gripWorld, (item :: any).string, look.string, 1)
					end
				end
				if vmLamp then
					-- Subtle organic flame flicker for torches and oil lanterns.
					vmLamp.Brightness = 2.4 + math.sin(now * 13.7) * 0.16 + math.sin(now * 23.3) * 0.11
				end
				local carry = look.carry
				if not carry and item.load == "nock" and moment.ready then
					carry = { "right", "arrow" } -- one is on the string already
				end
				local palm = carry and (if carry[1] == "left" then look.left else look.right)
				showCarried(if palm and not scopedIn then carry[2] else nil, palm and gripWorld * CFrame.new(palm.Position))
				if vmRight and vmLeft then
					if scopedIn then
						setArmVisible(vmRight, false)
						setArmVisible(vmLeft, false)
					else
						setArmVisible(vmRight, true)
						setArmVisible(vmLeft, look.left ~= nil)
						drawArms(eye, look, vmRight, vmLeft)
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
