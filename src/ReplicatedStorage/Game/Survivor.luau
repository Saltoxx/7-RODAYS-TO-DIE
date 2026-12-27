--!strict
-- The one body everybody in this world has: blocks on a standard R15 skeleton, so animations, held items, seats and IK work as
-- they do on any avatar. `body` makes it, `dress` puts skin, hair, clothes and armour on it. Used by players, traders and the menu.
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Items = require(script.Parent.Items)
local Rules = require(script.Parent.Rules)

local Survivor = {}

local rgb, v = Color3.fromRGB, Vector3.new
local M = Enum.Material
local FABRIC, LEATHER, METAL, SKIN = M.Fabric, M.Leather, M.Metal, M.SmoothPlastic

export type Look = { skin: number, face: number, hair: number, tint: number, outfit: number, dye: number, hat: number }

local SKINS = { rgb(238, 200, 172), rgb(222, 176, 142), rgb(200, 150, 114), rgb(172, 122, 88), rgb(138, 94, 66), rgb(106, 72, 52), rgb(78, 54, 42) }
local TINTS = { rgb(38, 32, 30), rgb(78, 54, 38), rgb(122, 82, 48), rgb(176, 138, 84), rgb(138, 78, 54), rgb(150, 146, 140) }
local DYES = { rgb(112, 114, 82), rgb(144, 106, 78), rgb(98, 110, 122), rgb(144, 90, 80), rgb(124, 121, 118), rgb(170, 148, 104), rgb(66, 60, 56) } -- the seventh is for bandits only
local ACCENTS = { rgb(186, 148, 84), rgb(92, 126, 120), rgb(176, 108, 76), rgb(108, 122, 140), rgb(158, 84, 72), rgb(104, 122, 92), rgb(168, 46, 36) } -- the scarf and trim that go with each

local function numbers(n: number): { any }
	local list = {}
	for i = 1, n do
		list[i] = i
	end
	return list
end
-- Same shape as the menu's other lists: the menu draws it and the server checks against it.
Survivor.LIST = {
	{ key = "outfit", name = "Clothes", values = numbers(5), words = { "Field jacket", "Overalls", "Padded vest", "Long coat", "Hoodie" }, start = 1, help = "What you had on when it all went wrong." },
	{ key = "dye", name = "Colour", values = numbers(6), words = { "Moss", "Rust", "Slate", "Brick", "Ash", "Straw" }, start = 1, help = "The main colour of your clothes. The sun has been at all of them." },
	{ key = "hat", name = "Headwear", values = numbers(6), words = { "None", "Beanie", "Cap", "Brimmed hat", "Bandana", "Headphones" }, start = 1, help = "A helmet or hood you find is worn over this." },
	{ key = "hair", name = "Hair", values = numbers(6), words = { "Cropped", "Swept", "Long", "Tied back", "Curls", "Shaved" }, start = 2, help = "Nobody has seen a barber in a while." },
	{ key = "tint", name = "Hair colour", values = numbers(6), words = { "Black", "Dark brown", "Brown", "Fair", "Red", "Grey" }, start = 2, help = "Brows and beards match it." },
	{ key = "face", name = "Face", values = numbers(6), words = { "Steady", "Tired", "Hard", "Stubble", "Full beard", "Freckles" }, start = 1, help = "How the last few months have treated you." },
	{ key = "skin", name = "Skin", values = numbers(7), words = { "1", "2", "3", "4", "5", "6", "7" }, start = 3, help = "Seven tones, light to dark." },
} :: { Rules.Choice }

function Survivor.clean(sent: any): Look
	return Rules.pick(Survivor.LIST, sent) :: any
end

-- SHAPES: every piece is a block with its edges cut off, narrower at one end where a body is. Roblox cuts them itself (nothing to import):
-- the server makes one of each the first time it starts, everybody clones those.
export type Form = { r: number?, e: number?, t: Vector2?, b: Vector2?, s: number? } -- r: cut of the edges, e: of the upright ones, t and b: width at top and bottom, s: how much lower the front of the top is
-- Alike pieces share one shape, made at a rounded size and stretched to fit, and small ones stay plain blocks: every other shape
-- is one more thing to draw for each body, while blocks are drawn all at once. Nothing where a block will do.
local function rounded(size: Vector3): Vector3
	local function near(x: number): number
		return 1.45 ^ math.round(math.log(x, 1.45))
	end
	return v(near(size.X), near(size.Y), near(size.Z))
end
local function worthIt(size: Vector3): boolean
	local small = math.min(size.X, size.Y, size.Z)
	local middle = size.X + size.Y + size.Z - small - math.max(size.X, size.Y, size.Z)
	return middle >= 0.4 and small >= 0.16
end
local function keyOf(exact: Vector3, form: Form): string
	local size = rounded(exact)
	local t, b = form.t or Vector2.one, form.b or Vector2.one
	return ("%.2f %.2f %.2f r%.2f e%.2f t%.2f,%.2f b%.2f,%.2f s%.2f"):format(size.X, size.Y, size.Z, form.r or 0.06, form.e or form.r or 0.06, t.X, t.Y, b.X, b.Y, form.s or 0)
end
local function cutShape(exact: Vector3, form: Form): BasePart
	local size = rounded(exact)
	local h, t, b, s = size / 2, form.t or Vector2.one, form.b or Vector2.one, form.s or 0
	local function plane(n: Vector3, through: Vector3): { any }
		return { n.Unit, n.Unit:Dot(through) }
	end
	local top, bottom = plane(v(0, size.Z, -s), v(0, h.Y, h.Z)), plane(v(0, -1, 0), v(0, -h.Y, 0))
	local sides, ends = {}, {}
	for _, way in { -1, 1 } do
		table.insert(sides, plane(v(way * size.Y, -h.X * (t.X - b.X), 0), v(way * h.X * b.X, -h.Y, 0)))
		table.insert(ends, plane(v(0, -h.Z * (t.Y - b.Y), way * size.Y), v(0, -h.Y, way * h.Z * b.Y)))
	end
	local cuts: { BasePart } = {}
	local function cut(p: { any })
		local c = Instance.new("Part")
		c.Size = v(8, 8, 8)
		c.CFrame = CFrame.lookAlong(p[1] * (p[2] + 4), p[1], if math.abs(p[1].Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
		table.insert(cuts, c)
	end
	local function edge(p: { any }, q: { any }, r: number)
		local steps = if r >= 0.18 then 2 else 1
		for k = 1, steps do
			local turn = k / (steps + 1) * math.pi / 2
			local n = p[1] * math.cos(turn) + q[1] * math.sin(turn)
			cut({ n.Unit, (math.cos(turn) * (p[2] - r) + math.sin(turn) * (q[2] - r)) / n.Magnitude + r })
		end
	end
	local r = math.min(form.r or 0.06, math.min(size.X, size.Y, size.Z) * 0.45)
	local e = math.min(form.e or form.r or 0.06, math.min(size.X, size.Z) * 0.48)
	for _, p in { sides[1], sides[2], ends[1], ends[2] } do
		if t ~= b then
			cut(p)
		end
		edge(p, top, r)
		edge(p, bottom, r)
	end
	for _, p in sides do
		for _, q in ends do
			edge(p, q, e)
		end
	end
	if s ~= 0 then
		cut(top)
	end
	local block = Instance.new("Part")
	block.Size = size
	local shape = GeometryService:SubtractAsync(block, cuts, { CollisionFidelity = Enum.CollisionFidelity.Box, SplitApart = false })[1] :: PartOperation
	shape.UsePartColor = true
	return shape
end
local shapes: Instance? = nil -- filled at the bottom of this file
local function piece(size: Vector3, form: Form?): BasePart
	local made = form and shapes and worthIt(size) and shapes:FindFirstChild(keyOf(size, form))
	if made then
		local p = (made :: BasePart):Clone()
		p.Size = size
		return p
	end
	local p = Instance.new("Part")
	p.Size = size
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
local function F(r: number, e: number?, t: Vector2?, b: Vector2?, s: number?): Form
	return { r = r, e = e, t = t, b = b, s = s }
end
local V2 = Vector2.new

-- BODY: every number is studs from the ground, standing at rest --------------------------------------------------------------------------
Survivor.HIP = 2.55
local ROOT = Survivor.HIP + 1 -- the middle of the root part
local LIMBS: { { any } } = { -- name, size, form, middle
	{ "LowerTorso", v(1.56, 0.56, 0.9), F(0.1, 0.18), v(0, 2.74, 0) },
	{ "UpperTorso", v(1.84, 1.6, 0.94), F(0.14, 0.2, nil, V2(0.84, 0.98)), v(0, 3.75, 0) },
	{ "Head", v(1.16, 1.14, 1.12), F(0.16, 0.2, nil, V2(0.84, 1)), v(0, 5.22, 0) },
	{ "RightUpperArm", v(0.66, 1.2, 0.7), F(0.2, 0.2, nil, V2(0.9, 0.9)), v(1.25, 3.92, 0) },
	{ "RightLowerArm", v(0.6, 1, 0.64), F(0.06, 0.14, nil, V2(0.84, 0.84)), v(1.25, 3.02, 0) },
	{ "RightHand", v(0.5, 0.44, 0.56), F(0.1, 0.12), v(1.25, 2.32, 0) },
	{ "RightUpperLeg", v(0.78, 1.24, 0.86), F(0.06, 0.18, nil, V2(0.86, 0.86)), v(0.44, 1.98, 0) },
	{ "RightLowerLeg", v(0.66, 1.1, 0.74), F(0.05, 0.16, nil, V2(0.92, 0.92)), v(0.44, 0.88, 0) },
	{ "RightFoot", v(0.74, 0.42, 1.14), F(0.1, 0.2, nil, nil, 0.14), v(0.44, 0.21, -0.14) },
}
-- The dead keep the plain blocks they were made for, with everything on their limbs narrowed by the same amounts.
local SLIM = { UpperArm = v(0.86, 1, 0.88), LowerArm = v(0.82, 1, 0.84), Hand = v(0.84, 1, 0.84), UpperLeg = v(0.9, 1, 0.94), LowerLeg = v(0.87, 1, 0.9), Foot = v(0.92, 1, 0.96) }
local PLAIN: { [string]: Vector3 } = {
	LowerTorso = v(1.7, 0.5, 0.94), UpperTorso = v(1.8, 1.6, 1), Head = v(1.24, 1.24, 1.2), UpperArm = v(0.8, 1.2, 0.84), LowerArm = v(0.74, 1, 0.78),
	Hand = v(0.7, 0.46, 0.8), UpperLeg = v(0.84, 1.24, 0.9), LowerLeg = v(0.8, 1.1, 0.86), Foot = v(0.88, 0.42, 1.24),
}
local function short(limb: string): string
	return (limb:gsub("^Right", ""):gsub("^Left", ""))
end
local function slim(limb: string): Vector3
	return SLIM[short(limb)] or Vector3.one
end
local JOINTS: { { any } } = { -- name, from, to, where
	{ "Root", "HumanoidRootPart", "LowerTorso", v(0, 2.55, 0) },
	{ "Waist", "LowerTorso", "UpperTorso", v(0, 2.95, 0) },
	{ "Neck", "UpperTorso", "Head", v(0, 4.55, 0) },
	{ "RightShoulder", "UpperTorso", "RightUpperArm", v(0.92, 4.22, 0) },
	{ "RightElbow", "RightUpperArm", "RightLowerArm", v(1.25, 3.4, 0) },
	{ "RightWrist", "RightLowerArm", "RightHand", v(1.25, 2.56, 0) },
	{ "RightHip", "LowerTorso", "RightUpperLeg", v(0.44, 2.55, 0) },
	{ "RightKnee", "RightUpperLeg", "RightLowerLeg", v(0.44, 1.42, 0) },
	{ "RightAnkle", "RightLowerLeg", "RightFoot", v(0.44, 0.34, 0) },
}
local function mirrored(list: { { any } })
	for _, row in table.clone(list) do
		if string.find(row[1], "^Right") then
			local twin = table.clone(row)
			for i, value in twin do
				twin[i] = if type(value) == "string" then (value:gsub("Right", "Left")) else value
			end
			twin[#row] = row[#row] * v(-1, 1, 1)
			table.insert(list, twin)
		end
	end
end
mirrored(LIMBS)
mirrored(JOINTS)

local function spot(part: BasePart, name: string, at: Vector3, turn: CFrame?)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = CFrame.new(at - part.Position) * (turn or CFrame.identity)
	a.Parent = part
end

-- A bare body standing on the world's zero. The caller moves it, dresses it and gives it its scripts. `plain` is for the dead.
function Survivor.body(plain: boolean?): Model
	Survivor.ready()
	local model = Instance.new("Model")
	local parts: { [string]: BasePart } = {}
	local function part(name: string, p: BasePart, at: Vector3): BasePart
		p.Name, p.Position = name, at
		p.Parent = model
		parts[name] = p
		return p
	end
	local root = part("HumanoidRootPart", piece(v(2, 2, 1)), v(0, ROOT, 0))
	root.Transparency = 1
	for _, limb in LIMBS do
		if plain then
			part(limb[1], piece(PLAIN[short(limb[1])] * slim(limb[1])), if limb[1] == "Head" then v(0, 5.17, 0) else limb[4])
		else
			part(limb[1], piece(limb[2], limb[3]), limb[4])
		end
	end
	for _, j in JOINTS do
		local a, b = parts[j[2]], parts[j[3]]
		spot(a, j[1] .. "RigAttachment", j[4])
		spot(b, j[1] .. "RigAttachment", j[4])
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = j[1], a, b
		motor.C0, motor.C1 = CFrame.new(j[4] - a.Position), CFrame.new(j[4] - b.Position)
		motor.Parent = b
	end
	spot(root, "RootAttachment", root.Position)
	for _, side in { "Right", "Left" } do
		local hand, foot = parts[side .. "Hand"], parts[side .. "Foot"]
		spot(hand, side .. "GripAttachment", hand.Position - v(0, 0.06, 0), CFrame.Angles(-math.pi / 2, 0, 0))
		spot(foot, side .. "FootAttachment", foot.Position - v(0, 0.21, 0))
	end
	model.PrimaryPart = root
	local human = Instance.new("Humanoid")
	human.RigType = Enum.HumanoidRigType.R15
	human.AutomaticScalingEnabled = false
	human.HipHeight = Survivor.HIP
	human.BreakJointsOnDeath = false
	local animator = Instance.new("Animator")
	animator.Parent = human
	human.Parent = model
	return model
end

-- CLOTHES: `on` puts a piece on a limb; the numbers are its size and where it sits, from the middle of that limb. Front is -Z.
-- Two faces that look the same way are never closer than 0.02, or they flicker from far off: docs/survivor-check.luau measures it. ----------
export type On = (limb: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?, form: Form?) -> ()
local function dark(c: Color3, by: number): Color3
	return c:Lerp(Color3.new(0.06, 0.05, 0.04), by)
end
local function pale(c: Color3, by: number): Color3
	return c:Lerp(rgb(214, 202, 178), by)
end
local function tilt(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local HIDE, CANVAS, STEEL, DENIM, BONE = rgb(98, 72, 52), rgb(126, 114, 90), rgb(128, 124, 116), rgb(74, 86, 104), rgb(196, 186, 162)
local WAIST = V2(0.86, 1) -- how a coat narrows with the body under it
local BAND, THIN = F(0.05, 0.2), F(0.03)

local function both(on: On, limb: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?, form: Form?)
	on("Right" .. limb, size, at, color, material, turn, form)
	local x, y, z = (turn or CFrame.identity):ToEulerAnglesXYZ()
	on("Left" .. limb, size, at * v(-1, 1, 1), color, material, turn and CFrame.fromEulerAnglesXYZ(x, -y, -z), form)
end
-- Cloth that bunches: two soft rolls, the lower one askew
local function folds(on: On, limb: string, size: Vector3, y: number, c: Color3)
	both(on, limb, size, v(0, y, 0), c, FABRIC, tilt(4, 0, 5), F(0.09, 0.18))
	both(on, limb, size * v(0.96, 0.8, 0.96), v(0, y - size.Y * 0.72, 0), dark(c, 0.09), FABRIC, tilt(-5, 0, -4), F(0.07, 0.18))
end

-- `bare`: no chest plate over it, so there is room for what sticks out in front
local function pack(on: On, c: Color3, bare: boolean, bedroll: boolean?)
	on("UpperTorso", v(1.2, 1.24, 0.52), v(0, -0.02, 0.84), c, FABRIC, nil, F(0.14, 0.18, V2(0.92, 1)))
	on("UpperTorso", v(1.26, 0.34, 0.62), v(0, 0.52, 0.85), dark(c, 0.2), FABRIC, nil, F(0.12, 0.2))
	on("UpperTorso", v(0.78, 0.52, 0.22), v(0, -0.28, 1.16), dark(c, 0.1), FABRIC, nil, F(0.08))
	on("UpperTorso", v(0.82, 0.14, 0.26), v(0, -0.02, 1.17), dark(c, 0.28), FABRIC, nil, F(0.05))
	for _, s in { -1, 1 } do
		on("UpperTorso", v(0.24, 0.6, 0.4), v(0.68 * s, -0.3, 0.86), dark(c, 0.15), FABRIC, nil, F(0.08))
		on("UpperTorso", v(0.1, 0.9, 0.06), v(0.4 * s, 0.3, 1.16), HIDE, LEATHER, nil, THIN)
		if bare then
			on("UpperTorso", v(0.19, 1.44, 0.08), v(0.5 * s, 0.04, -0.61), HIDE, LEATHER, tilt(0, 0, -3 * s), THIN)
			on("UpperTorso", v(0.23, 0.13, 0.07), v(0.505 * s, 0.2, -0.655), STEEL, METAL)
		end
		on("UpperTorso", v(0.19, 0.1, 1.3), v(0.5 * s, 0.82, 0.02), HIDE, LEATHER, nil, THIN)
	end
	if bedroll then
		on("UpperTorso", v(1.6, 0.42, 0.42), v(0, 0.94, 0.86), rgb(108, 92, 74), FABRIC, nil, F(0.14))
		for _, s in { -1, 1 } do
			on("UpperTorso", v(0.1, 0.48, 0.48), v(0.46 * s, 0.94, 0.86), HIDE, LEATHER, nil, F(0.16))
		end
	end
end
local function belt(on: On)
	on("LowerTorso", v(1.66, 0.2, 1), v(0, 0.13, 0), HIDE, LEATHER, nil, BAND)
	on("LowerTorso", v(0.3, 0.25, 0.08), v(0, 0.13, -0.54), rgb(150, 126, 82), METAL, nil, THIN)
	on("LowerTorso", v(0.34, 0.42, 0.22), v(-0.56, 0, -0.56), dark(CANVAS, 0.15), FABRIC, nil, F(0.07))
	on("LowerTorso", v(0.4, 0.15, 0.28), v(-0.56, 0.15, -0.56), dark(CANVAS, 0.32), FABRIC, nil, F(0.05))
end

type Outfit = { shirt: (Color3) -> Color3, sleeve: (Color3) -> Color3, fore: ((Color3) -> Color3)?, legs: Color3, wear: (on: On, c: Color3, bare: boolean) -> (), trim: (on: On, accent: Color3, bare: boolean) -> () }
local function scarf(on: On, c: Color3, bare: boolean)
	on("UpperTorso", v(1.12, 0.3, 1.06), v(0, 0.86, -0.02), c, FABRIC, tilt(5, 0, 2), F(0.12, 0.3))
	on("UpperTorso", v(1.22, 0.2, 1.18), v(0, 0.72, -0.03), dark(c, 0.14), FABRIC, tilt(6, 0, -4), F(0.08, 0.34))
	if bare then
		on("UpperTorso", v(0.3, 0.72, 0.1), v(0.24, 0.32, -0.69), c, FABRIC, tilt(0, 0, 8), F(0.04))
		on("UpperTorso", v(0.24, 0.5, 0.1), v(0.03, 0.42, -0.73), dark(c, 0.14), FABRIC, tilt(0, 0, -10), F(0.04))
	end
end
local function shoulder(on: On) -- a pad cut from an old tyre
	on("RightUpperArm", v(0.8, 0.3, 0.86), v(0.05, 0.48, 0), rgb(58, 56, 54), M.SmoothPlastic, tilt(0, 0, -8), F(0.13, 0.2))
	on("RightUpperArm", v(0.78, 0.22, 0.82), v(0.05, 0.24, 0), rgb(68, 66, 63), M.SmoothPlastic, tilt(0, 0, -6), F(0.08, 0.2))
	on("RightUpperArm", v(0.74, 0.1, 0.78), v(0, 0.06, 0), HIDE, LEATHER, nil, F(0.04, 0.18))
end
local function sheath(on: On)
	on("LowerTorso", v(0.16, 0.7, 0.28), v(0.86, -0.18, -0.16), dark(HIDE, 0.25), LEATHER, tilt(-8, 0, 0), F(0.05))
	on("LowerTorso", v(0.12, 0.3, 0.14), v(0.86, 0.28, -0.22), rgb(134, 104, 66), M.Wood, tilt(-8, 0, 0), F(0.04))
end
local function pouch(on: On, limb: string, at: Vector3, c: Color3, turn: CFrame?)
	on(limb, v(0.34, 0.36, 0.2), at, c, FABRIC, turn, F(0.06))
	on(limb, v(0.42, 0.14, 0.24), CFrame.new(at) * (turn or CFrame.identity) * v(0, 0.135, -0.04), dark(c, 0.22), FABRIC, turn, F(0.05))
end
local OUTFITS: { Outfit } = {
	{ -- field jacket, open over a pale shirt
		shirt = function() return BONE end, sleeve = function(c) return c end, fore = function(c) return c end, legs = rgb(82, 78, 70),
		wear = function(on, c, bare)
			on("UpperTorso", v(1.9, 1.56, 1.06), v(0, -0.04, 0), c, FABRIC, nil, F(0.14, 0.22, nil, WAIST))
			on("LowerTorso", v(1.72, 0.4, 1.12), v(0, 0.02, 0), dark(c, 0.07), FABRIC, nil, F(0.08, 0.22, nil, V2(1.06, 1.05)))
			on("UpperTorso", v(1.06, 0.3, 0.98), v(0, 0.84, 0.04), dark(c, 0.18), FABRIC, tilt(-6, 0, 0), F(0.08, 0.28))
			if bare then
				on("UpperTorso", v(0.5, 1.36, 0.06), v(0, 0.02, -0.53), BONE, FABRIC, nil, F(0.02, 0.02, V2(1, 1), V2(0.5, 1)))
				for i = 0, 2 do
					on("UpperTorso", v(0.05, 0.05, 0.03), v(0, 0.3 - i * 0.26, -0.565), dark(BONE, 0.45), SKIN)
				end
				for _, s in { -1, 1 } do
					on("UpperTorso", v(0.24, 0.78, 0.1), v(0.32 * s, 0.36, -0.545), dark(c, 0.16), FABRIC, tilt(0, 0, -11 * s), F(0.04))
					on("UpperTorso", v(0.4, 0.38, 0.1), v(0.5 * s, -0.42, -0.54), dark(c, 0.1), FABRIC, nil, F(0.04))
					on("UpperTorso", v(0.44, 0.13, 0.14), v(0.5 * s, -0.24, -0.54), dark(c, 0.24), FABRIC, nil, F(0.04))
				end
			end
			folds(on, "LowerArm", v(0.7, 0.24, 0.74), 0.36, c)
			both(on, "LowerArm", v(0.64, 0.24, 0.68), v(0, -0.38, 0), dark(c, 0.2), FABRIC, nil, F(0.06, 0.16))
			on("LeftUpperArm", v(0.05, 0.34, 0.34), v(-0.34, 0.16, 0), BONE, FABRIC, nil, F(0.02)) -- a sewn-on patch
			on("LeftUpperArm", v(0.05, 0.17, 0.17), v(-0.365, 0.16, 0), dark(c, 0.35), FABRIC)
			pack(on, CANVAS, bare, true)
		end,
		trim = function(on, accent, bare)
			scarf(on, accent, bare)
			if bare then
				shoulder(on)
			end
			sheath(on)
		end,
	},
	{ -- overalls over a striped work shirt
		shirt = function() return rgb(178, 166, 142) end, sleeve = function() return rgb(178, 166, 142) end, legs = DENIM,
		wear = function(on, c, bare)
			local cloth = c:Lerp(DENIM, 0.35)
			on("UpperTorso", v(1.74, 0.62, 1.04), v(0, -0.54, 0), cloth, FABRIC, nil, F(0.08, 0.22, nil, V2(0.96, 1)))
			on("UpperTorso", v(1.04, 0.3, 0.92), v(0, 0.84, 0.02), rgb(160, 148, 124), FABRIC, nil, F(0.08, 0.28)) -- collar
			for _, s in { -1, 1 } do
				on("UpperTorso", v(0.22, 0.09, 1.14), v(0.42 * s, 0.78, 0), dark(cloth, 0.16), FABRIC, nil, THIN)
				if bare then
					on("UpperTorso", v(0.22, 0.72, 0.08), v(0.42 * s, 0.44, -0.5), dark(cloth, 0.16), FABRIC, nil, THIN)
					on("UpperTorso", v(0.17, 0.17, 0.05), v(0.42 * s, 0.24, -0.6), rgb(170, 144, 90), METAL, nil, F(0.02, 0.06))
				end
			end
			if bare then
				on("UpperTorso", v(1.16, 0.92, 0.1), v(0, -0.12, -0.515), cloth, FABRIC, nil, F(0.04, 0.04, V2(0.86, 1)))
				on("UpperTorso", v(0.56, 0.4, 0.07), v(0, -0.1, -0.57), dark(cloth, 0.16), FABRIC, nil, F(0.03))
			end
			for i = 0, 1 do
				both(on, "UpperArm", v(0.71, 0.13, 0.75), v(0, 0.26 - i * 0.3, 0), rgb(122, 92, 74), FABRIC, nil, F(0.04, 0.17))
			end
			both(on, "UpperArm", v(0.74, 0.24, 0.78), v(0, -0.46, 0), rgb(158, 146, 122), FABRIC, tilt(0, 0, 3), F(0.09, 0.18)) -- rolled sleeves
			on("LowerTorso", v(0.26, 0.5, 0.24), v(0.84, -0.12, 0.1), HIDE, LEATHER, nil, F(0.06)) -- a tool loop with a spanner in it
			on("LowerTorso", v(0.1, 0.72, 0.1), v(0.86, 0.12, 0.1), STEEL, METAL, nil, F(0.03))
			pack(on, dark(CANVAS, 0.25), false)
		end,
		trim = function(on, accent, bare)
			if bare then -- a rag over one shoulder
				on("UpperTorso", v(0.44, 0.12, 1.4), v(-0.65, 0.86, 0), accent, FABRIC, nil, F(0.04))
				on("UpperTorso", v(0.44, 0.62, 0.1), v(-0.64, 0.52, -0.6), accent, FABRIC, tilt(0, 0, 3), F(0.04))
			end
			on("LeftUpperLeg", v(0.28, 0.5, 0.1), v(0, 0.22, 0.45), accent, FABRIC, tilt(0, 0, -6), F(0.04))
		end,
	},
	{ -- padded vest over a dark jumper
		shirt = function() return rgb(62, 62, 64) end, sleeve = function() return rgb(62, 62, 64) end, fore = function() return rgb(62, 62, 64) end, legs = rgb(86, 80, 66),
		wear = function(on, c, bare)
			for i = 0, 2 do -- quilting
				local w = 1.98 - i * 0.09
				on("UpperTorso", v(w, 0.52, if bare then 1.2 else 1.1), v(0, 0.5 - i * 0.5, 0), dark(c, i * 0.05), FABRIC, nil, F(0.17, 0.24, nil, V2(0.95, 1)))
			end
			if bare then
				on("UpperTorso", v(0.12, 1.5, 0.08), v(0, -0.02, -0.59), rgb(52, 50, 48), FABRIC, nil, THIN)
				on("UpperTorso", v(0.05, 1.46, 0.04), v(0, -0.02, -0.63), STEEL, METAL)
			end
			on("UpperTorso", v(1.12, 0.36, 1.06), v(0, 0.88, 0), dark(c, 0.2), FABRIC, nil, F(0.13, 0.3))
			folds(on, "LowerArm", v(0.68, 0.22, 0.72), 0.36, rgb(62, 62, 64))
			both(on, "LowerArm", v(0.64, 0.18, 0.68), v(0, -0.41, 0), rgb(92, 88, 82), FABRIC, nil, F(0.05, 0.16))
			pack(on, rgb(88, 78, 58), false, true)
		end,
		trim = function(on, accent, bare)
			if bare then
				on("UpperTorso", v(1.99, 0.13, 1.33), v(0, 0.25, 0), accent, FABRIC, nil, F(0.04, 0.24)) -- a bright band, so the others can see you
				on("UpperTorso", v(0.24, 0.42, 0.18), v(-0.56, 0.56, -0.68), rgb(52, 53, 54), M.SmoothPlastic, nil, F(0.05)) -- radio
				on("UpperTorso", v(0.05, 0.4, 0.05), v(-0.64, 0.92, -0.68), rgb(52, 53, 54), M.SmoothPlastic)
				on("UpperTorso", v(0.14, 0.1, 0.03), v(-0.56, 0.62, -0.775), rgb(170, 190, 130), M.SmoothPlastic)
			end
			both(on, "UpperArm", v(0.71, 0.14, 0.75), v(0, -0.1, 0), accent, FABRIC, nil, F(0.04, 0.17))
			sheath(on)
		end,
	},
	{ -- long coat with a shoulder cape and a satchel
		shirt = function() return rgb(120, 106, 88) end, sleeve = function(c) return dark(c, 0.1) end, fore = function(c) return dark(c, 0.1) end, legs = rgb(66, 64, 64),
		wear = function(on, c, bare)
			local coat = dark(c, 0.1)
			on("UpperTorso", v(1.9, 1.56, 1.06), v(0, -0.04, 0), coat, FABRIC, nil, F(0.14, 0.22, nil, WAIST))
			on("LowerTorso", v(1.7, 0.62, 1.12), v(0, 0, 0), coat, FABRIC, nil, F(0.06, 0.24, nil, V2(1.08, 1.05)))
			on("UpperTorso", v(1.1, 0.44, 0.94), v(0, 0.92, 0.1), dark(coat, 0.22), FABRIC, tilt(-8, 0, 0), F(0.1, 0.28, V2(1.08, 1.08)))
			if bare then
				on("UpperTorso", v(2.02, 0.5, 1.22), v(0, 0.58, 0), dark(coat, 0.12), FABRIC, nil, F(0.12, 0.28, V2(0.94, 0.92)))
				on("UpperTorso", v(0.4, 0.94, 0.06), v(0, -0.3, -0.53), rgb(120, 106, 88), FABRIC, nil, F(0.02))
				for _, s in { -1, 1 } do
					on("UpperTorso", v(0.2, 1.02, 0.1), v(0.27 * s, -0.26, -0.55), dark(coat, 0.2), FABRIC, tilt(0, 0, 3 * s), F(0.04))
					for i = 0, 2 do
						on("UpperTorso", v(0.09, 0.09, 0.05), v(0.46 * s, 0 - i * 0.26, -0.54), rgb(150, 126, 82), METAL)
					end
				end
				on("UpperTorso", v(0.18, 2.1, 0.07), v(0, -0.02, -0.66), HIDE, LEATHER, tilt(0, 0, 42), THIN)
			end
			for _, side in { 1, -1 } do -- the skirt swings with the legs
				local leg = if side == 1 then "RightUpperLeg" else "LeftUpperLeg"
				on(leg, v(0.92, 1.3, 1.02), v(0.05 * side, -0.06, 0.03), coat, FABRIC, nil, F(0.05, 0.2, V2(0.94, 0.96), V2(1.04, 1.06)))
				on(leg, v(1, 0.14, 1.12), v(0.05 * side, -0.68, 0.03), dark(coat, 0.32), FABRIC, nil, F(0.05, 0.22)) -- a muddy hem
			end
			folds(on, "LowerArm", v(0.7, 0.24, 0.74), 0.36, coat)
			both(on, "LowerArm", v(0.7, 0.3, 0.74), v(0, -0.32, 0), dark(coat, 0.2), FABRIC, nil, F(0.07, 0.18, V2(0.92, 0.92)))
			on("LowerTorso", v(0.36, 0.66, 0.9), v(-1, -0.14, 0.08), rgb(102, 74, 50), LEATHER, nil, F(0.1))
			on("LowerTorso", v(0.42, 0.36, 0.96), v(-1, 0.06, 0.08), rgb(82, 58, 40), LEATHER, nil, F(0.09))
			on("LowerTorso", v(0.06, 0.14, 0.14), v(-1.22, -0.06, 0.08), rgb(150, 126, 82), METAL)
		end,
		trim = function(on, accent, bare)
			scarf(on, accent, false)
			if bare then
				on("UpperTorso", v(0.3, 0.6, 0.1), v(0.26, 0.38, -0.7), accent, FABRIC, tilt(0, 0, 9), F(0.04))
			end
			both(on, "UpperArm", v(0.71, 0.13, 0.75), v(0, 0.02, 0), accent, FABRIC, nil, F(0.04, 0.17))
			sheath(on)
		end,
	},
	{ -- hoodie with a sling of pouches
		shirt = function(c) return c end, sleeve = function(c) return c end, fore = function(c) return c end, legs = rgb(64, 68, 74),
		wear = function(on, c, bare)
			on("UpperTorso", v(1.9, 1.5, 1.06), v(0, -0.06, 0), c, FABRIC, nil, F(0.16, 0.24, nil, V2(0.9, 1)))
			on("LowerTorso", v(1.72, 0.26, 1.08), v(0, 0.14, 0), dark(c, 0.24), FABRIC, nil, F(0.07, 0.24))
			on("UpperTorso", v(1.3, 0.52, 0.66), v(0, 0.86, 0.36), dark(c, 0.1), FABRIC, tilt(-14, 0, 0), F(0.18, 0.26)) -- the hood, down
			on("UpperTorso", v(1.12, 0.26, 1), v(0, 0.8, -0.06), dark(c, 0.18), FABRIC, tilt(10, 0, 0), F(0.1, 0.3))
			if bare then
				on("UpperTorso", v(1.08, 0.46, 0.12), v(0, -0.46, -0.53), dark(c, 0.12), FABRIC, nil, F(0.05, 0.05, V2(0.74, 1)))
				for _, s in { -1, 1 } do
					on("UpperTorso", v(0.05, 0.46, 0.05), v(0.15 * s, 0.42, -0.57), BONE, FABRIC)
				end
				on("UpperTorso", v(0.2, 2, 0.08), v(0, -0.05, -0.63), CANVAS, FABRIC, tilt(0, 0, -42), THIN)
				for i = -1, 1 do
					pouch(on, "UpperTorso", v(0.42 * i, -0.05 - i * 0.44, -0.72), dark(CANVAS, 0.2), tilt(0, 0, -42))
				end
			end
			folds(on, "LowerArm", v(0.7, 0.24, 0.74), 0.36, c)
			both(on, "LowerArm", v(0.64, 0.2, 0.68), v(0, -0.4, 0), dark(c, 0.24), FABRIC, nil, F(0.06, 0.16))
			pack(on, rgb(74, 70, 66), false)
		end,
		trim = function(on, accent, bare)
			both(on, "UpperArm", v(0.71, 0.3, 0.75), v(0, -0.06, 0), accent, FABRIC, nil, F(0.04, 0.17)) -- a stripe round the sleeves
			both(on, "UpperArm", v(0.76, 0.1, 0.8), v(0, -0.06, 0), BONE, FABRIC, nil, F(0.03, 0.19))
			if bare then
				for _, s in { -1, 1 } do -- goggles pushed down round the neck
					on("UpperTorso", v(0.44, 0.3, 0.13), v(0.25 * s, 0.7, -0.725), rgb(50, 48, 46), M.SmoothPlastic, nil, F(0.07))
					on("UpperTorso", v(0.3, 0.18, 0.05), v(0.25 * s, 0.7, -0.795), accent, M.Glass)
				end
				shoulder(on)
			end
		end,
	},
}

local GLINT = rgb(226, 220, 208)
local IRIS = { rgb(86, 62, 40), rgb(84, 104, 112), rgb(78, 92, 66), rgb(98, 70, 44), rgb(74, 96, 116), rgb(82, 104, 72) }
-- The front of the head is at -0.56. Each thing on it stands at least 0.02 further out than what is behind it.
local function face(on: On, look: Look, skin: Color3, hair: Color3)
	local kind = look.face
	local tired, hard = kind == 2, kind == 3
	for _, s in { -1, 1 } do
		local tall, y = if tired then 0.11 elseif hard then 0.13 else 0.17, if tired then 0.02 else 0.04
		on("Head", v(0.23, tall, 0.04), v(0.24 * s, y, -0.56), GLINT, SKIN)
		on("Head", v(0.13, tall - 0.05, 0.04), v(0.23 * s, y, -0.585), dark(IRIS[kind], 0.35), SKIN)
		if not (tired or hard) then
			on("Head", v(0.04, 0.045, 0.03), v(0.23 * s - 0.015, y + 0.02, -0.615), rgb(240, 236, 226), SKIN)
		end
		on("Head", v(0.27, 0.06, 0.1), v(0.24 * s, y + tall / 2 + 0.02, -0.6), dark(skin, 0.22), SKIN, tilt(0, 0, if tired then -5 * s else 0)) -- eyelid
		on("Head", v(0.3, 0.075, 0.09), v(0.25 * s, if tired then 0.2 else 0.23, -0.575), dark(hair, 0.12), SKIN, tilt(0, 0, if hard then 15 * s elseif tired then -9 * s else 4 * s), F(0.03))
		on("Head", v(0.12, 0.26, 0.2), v(0.58 * s, 0, 0.02), dark(skin, 0.06), SKIN, tilt(0, 10 * s, 0), F(0.05))
		if tired then
			on("Head", v(0.23, 0.05, 0.03), v(0.24 * s, -0.09, -0.565), dark(skin, 0.2), SKIN)
		elseif kind == 6 then
			for i = 0, 2 do
				on("Head", v(0.045, 0.045, 0.03), v((0.2 + 0.09 * i) * s, -0.13 - (i % 2) * 0.07, -0.565), dark(skin, 0.24), SKIN)
			end
		end
	end
	on("Head", v(0.17, 0.27, 0.2), v(0, -0.06, -0.58), dark(skin, 0.07), SKIN, nil, F(0.05, 0.05, V2(0.62, 0.55)))
	if kind == 5 then
		on("Head", v(1.17, 0.5, 0.72), v(0, -0.4, -0.25), hair, FABRIC, nil, F(0.12, 0.18, nil, V2(0.92, 0.96)))
		on("Head", v(0.54, 0.12, 0.12), v(0, -0.215, -0.6), dark(hair, 0.1), FABRIC, nil, F(0.04, 0.04, V2(0.7, 1)))
		on("Head", v(0.24, 0.05, 0.04), v(0, -0.32, -0.61), dark(skin, 0.45), SKIN)
		return
	end
	if kind == 4 then
		on("Head", v(1.14, 0.4, 0.66), v(0, -0.4, -0.26), skin:Lerp(hair, 0.4), SKIN, nil, F(0.1, 0.18, nil, V2(0.92, 1)))
	end
	on("Head", v(if hard then 0.24 else 0.3, 0.05, 0.05), v(if hard then 0.03 else 0, -0.31, -0.59), dark(skin, 0.48), SKIN)
	on("Head", v(0.2, 0.05, 0.05), v(0, -0.375, -0.585), skin:Lerp(rgb(170, 84, 72), 0.25), SKIN)
	if hard then -- an old scar through one brow
		on("Head", v(0.045, 0.4, 0.06), v(0.34, 0.12, -0.645), pale(skin, 0.4), SKIN, tilt(0, 0, 12))
	end
end

-- `under`: only what shows below a hat
local function hairdo(on: On, kind: number, c: Color3, under: boolean)
	local lock, sun = dark(c, 0.16), pale(c, 0.1)
	if kind == 6 then
		if not under then
			on("Head", v(1.21, 0.4, 1.17), v(0, 0.41, 0.01), c:Lerp(rgb(150, 120, 96), 0.45), SKIN, nil, F(0.17, 0.22))
		end
		return
	end
	local long = kind == 3
	on("Head", v(1.22, if long then 1.24 else 0.66, 0.26), v(0, if long then -0.14 else 0.15, 0.52), c, FABRIC, nil, F(0.1, 0.12, nil, if long then V2(0.9, 1.2) else V2(0.86, 0.8)))
	for _, s in { -1, 1 } do
		on("Head", v(0.12, 0.44, 0.62), v(0.58 * s, 0.24, 0.22), lock, FABRIC, nil, F(0.05))
		if long then
			on("Head", v(0.2, 1.16, 0.4), v(0.6 * s, -0.12, 0.16), lock, FABRIC, tilt(0, 0, 3 * s), F(0.08))
		end
	end
	if kind == 4 then
		on("Head", v(0.34, 0.28, 0.24), v(0, 0.24, 0.74), lock, FABRIC, nil, F(0.08))
		on("Head", v(0.3, 0.78, 0.26), v(0, -0.18, 0.86), c, FABRIC, tilt(12, 0, 0), F(0.1, 0.1, nil, V2(0.55, 0.6)))
	end
	if under then
		return
	end
	on("Head", v(1.27, 0.36, 1.24), v(0, 0.5, 0.02), c, FABRIC, nil, F(0.15, 0.24, V2(0.92, 0.92)))
	for _, s in { -1, 1 } do
		on("Head", v(0.08, 0.3, 0.17), v(0.57 * s, 0.02, -0.2), lock, FABRIC, nil, F(0.03)) -- sideburns
	end
	if kind == 1 then
		on("Head", v(1.02, 0.14, 0.3), v(0, 0.45, -0.52), lock, FABRIC, nil, F(0.06))
	elseif kind == 2 then
		on("Head", v(1.12, 0.36, 0.5), v(-0.06, 0.6, -0.42), c, FABRIC, tilt(-12, 0, 7), F(0.14, 0.16, V2(0.86, 0.8)))
		on("Head", v(0.46, 0.34, 0.24), v(-0.36, 0.42, -0.54), lock, FABRIC, tilt(-6, 0, 22), F(0.09))
		on("Head", v(0.84, 0.24, 0.86), v(0.02, 0.7, 0.04), sun, FABRIC, tilt(-4, 0, 6), F(0.11, 0.2))
	elseif kind == 3 then
		for _, s in { -1, 1 } do
			on("Head", v(0.6, 0.3, 0.2), v(0.33 * s, 0.42, -0.6), if s < 0 then lock else c, FABRIC, tilt(0, 0, -18 * s), F(0.08))
		end
		on("Head", v(1.02, 0.2, 0.96), v(0, 0.66, 0.02), sun, FABRIC, nil, F(0.09, 0.24))
	elseif kind == 4 then
		on("Head", v(1.1, 0.2, 0.84), v(0, 0.62, -0.14), sun, FABRIC, tilt(-7, 0, 0), F(0.09, 0.2))
	elseif kind == 5 then
		for i, at in { v(-0.38, 0.62, -0.42), v(0.04, 0.68, -0.46), v(0.42, 0.6, -0.4), v(-0.42, 0.7, 0.04), v(0, 0.78, 0), v(0.42, 0.7, 0.06), v(-0.34, 0.64, 0.44), v(0.36, 0.64, 0.42), v(-0.6, 0.36, 0.12), v(0.6, 0.36, 0.14) } do
			on("Head", v(0.46, 0.42, 0.46), at, if i % 3 == 0 then sun elseif i % 2 == 0 then c else lock, FABRIC, tilt(i * 23, i * 41, i * 17), F(0.14))
		end
	end
end

local function headwear(on: On, kind: number, c: Color3)
	local red = ACCENTS[7]
	if kind == 2 then
		on("Head", v(1.3, 0.6, 1.28), v(0, 0.52, 0.01), dark(c, 0.08), FABRIC, nil, F(0.22, 0.28, V2(0.86, 0.86)))
		on("Head", v(1.36, 0.26, 1.34), v(0, 0.32, 0.01), dark(c, 0.26), FABRIC, tilt(-3, 0, 0), F(0.09, 0.28))
	elseif kind == 3 then
		on("Head", v(1.34, 0.52, 1.32), v(0, 0.49, 0.01), dark(c, 0.12), FABRIC, nil, F(0.16, 0.24, V2(0.92, 0.92)))
		on("Head", v(1.02, 0.09, 0.66), v(0, 0.29, -0.84), dark(c, 0.32), FABRIC, tilt(7, 0, 0), F(0.03, 0.24))
		on("Head", v(0.42, 0.24, 0.06), v(0, 0.46, -0.65), BONE, FABRIC, tilt(6, 0, 0), F(0.02))
		on("Head", v(0.14, 0.07, 0.14), v(0, 0.75, 0.02), dark(c, 0.3), FABRIC)
	elseif kind == 4 then
		on("Head", v(1.98, 0.1, 1.98), v(0, 0.3, 0), rgb(104, 86, 66), LEATHER, tilt(-3, 0, 2), F(0.04, 0.6))
		on("Head", v(1.32, 0.56, 1.28), v(0, 0.56, 0.02), rgb(116, 96, 74), LEATHER, nil, F(0.14, 0.3, V2(0.84, 0.88)))
		on("Head", v(1.37, 0.13, 1.33), v(0, 0.4, 0.02), dark(HIDE, 0.2), LEATHER, tilt(-3, 0, 2), F(0.04, 0.3))
	elseif kind == 5 then
		on("Head", v(1.36, 0.42, 1.34), v(0, 0.43, 0.01), dark(c, 0.05), FABRIC, tilt(-4, 0, 0), F(0.12, 0.24, V2(0.93, 0.93)))
		on("Head", v(0.28, 0.22, 0.2), v(0.1, 0.3, 0.72), dark(c, 0.18), FABRIC, nil, F(0.07))
		on("Head", v(0.2, 0.56, 0.09), v(0.18, 0, 0.76), dark(c, 0.1), FABRIC, tilt(-8, 0, 12), F(0.03))
		on("Head", v(0.18, 0.46, 0.09), v(0.02, 0.03, 0.79), dark(c, 0.2), FABRIC, tilt(-10, 0, -8), F(0.03))
	elseif kind == 6 then
		on("Head", v(1.52, 0.12, 0.24), v(0, 0.86, 0.02), rgb(44, 44, 46), M.SmoothPlastic, nil, F(0.05))
		for _, s in { -1, 1 } do
			on("Head", v(0.1, 0.82, 0.18), v(0.73 * s, 0.46, 0.02), rgb(44, 44, 46), M.SmoothPlastic, nil, F(0.04))
			on("Head", v(0.2, 0.5, 0.48), v(0.7 * s, 0, 0.02), rgb(134, 62, 44), LEATHER, nil, F(0.07, 0.07))
			on("Head", v(0.07, 0.3, 0.28), v(0.81 * s, 0, 0.02), rgb(52, 52, 54), M.SmoothPlastic, nil, F(0.03))
		end
	elseif kind == 7 then -- bandits, never offered to players: a red scarf over nose and mouth, and a beanie
		on("Head", v(1.4, 0.66, 1.48), v(0, -0.3, -0.01), red, FABRIC, nil, F(0.1, 0.24, nil, V2(0.9, 1)))
		on("Head", v(0.3, 0.24, 0.2), v(0.1, -0.16, 0.78), dark(red, 0.2), FABRIC, nil, F(0.07))
		on("Head", v(0.22, 0.5, 0.09), v(0.16, -0.44, 0.8), dark(red, 0.1), FABRIC, tilt(-8, 0, 10), F(0.03))
		on("Head", v(1.36, 0.5, 1.34), v(0, 0.5, 0.01), dark(c, 0.1), FABRIC, nil, F(0.16, 0.26, V2(0.86, 0.86)))
	elseif kind == 8 then -- a sack with eye holes
		on("Head", v(1.5, 1.44, 1.5), v(0, 0.04, 0), rgb(150, 126, 88), FABRIC, nil, F(0.2, 0.28, V2(0.84, 1)))
		on("Head", v(1.56, 0.14, 1.56), v(0, -0.5, 0), red, FABRIC, tilt(2, 0, 2), F(0.05, 0.3))
		for _, s in { -1, 1 } do
			on("Head", v(0.28, 0.2, 0.05), v(0.26 * s, 0.08, -0.76), rgb(26, 24, 22), FABRIC, tilt(0, 0, -8 * s))
		end
		on("Head", v(0.05, 0.62, 0.05), v(0, 0.02, -0.755), rgb(88, 70, 48), FABRIC)
	elseif kind == 9 then -- a mask cut from a car door, under a hood
		on("Head", v(1.38, 0.86, 1.3), v(0, 0.32, 0.08), dark(c, 0.15), FABRIC, nil, F(0.18, 0.26, V2(0.84, 0.88)))
		on("Head", v(1.34, 0.6, 1), v(0, -0.32, 0.16), dark(c, 0.24), FABRIC, nil, F(0.1, 0.22, nil, V2(0.9, 1)))
		on("Head", v(1.14, 1.08, 0.18), v(0, -0.02, -0.74), rgb(112, 106, 98), METAL, nil, F(0.07, 0.07, nil, V2(0.72, 1)))
		on("Head", v(0.84, 0.13, 0.05), v(0, 0.12, -0.83), rgb(24, 22, 22), METAL)
		on("Head", v(0.18, 0.44, 0.05), v(-0.2, -0.24, -0.83), red, M.SmoothPlastic, tilt(0, 0, 12))
	end
end

-- ARMOUR: one set of shapes for each set in Items, in that set's own colour ----------------------------------------------------------------
local ARMOR: { [string]: (on: On, set: string, c: Color3) -> () } = {
	head = function(on, set, c)
		if set == "rogue" then -- a hood and a mask
			on("Head", v(1.42, 0.52, 1.4), v(0, 0.5, 0.06), c, FABRIC, nil, F(0.2, 0.26, V2(0.8, 0.86)))
			on("Head", v(1.4, 1.16, 0.4), v(0, -0.1, 0.56), dark(c, 0.1), FABRIC, nil, F(0.16, 0.18))
			on("Head", v(1.2, 0.5, 0.3), v(0, -0.38, -0.55), dark(c, 0.32), FABRIC, nil, F(0.08, 0.12, nil, V2(0.86, 1)))
			for _, s in { -1, 1 } do
				on("Head", v(0.2, 1.16, 1.02), v(0.63 * s, -0.1, -0.04), dark(c, 0.05), FABRIC, tilt(0, 0, 2 * s), F(0.08))
			end
		elseif set == "scav" then -- a respirator, goggles and a leather cap
			on("Head", v(1.02, 0.46, 0.36), v(0, -0.32, -0.54), dark(c, 0.1), LEATHER, nil, F(0.1, 0.14, nil, V2(0.8, 0.9)))
			on("Head", v(0.36, 0.34, 0.24), v(0, -0.34, -0.8), STEEL, METAL, nil, F(0.05, 0.12))
			on("Head", v(1.32, 0.1, 1.28), v(0, 0.05, 0), HIDE, LEATHER, nil, F(0.04, 0.22))
			for _, s in { -1, 1 } do
				on("Head", v(0.26, 0.26, 0.2), v(0.4 * s, -0.4, -0.66), dark(STEEL, 0.4), METAL, tilt(0, -24 * s, 0), F(0.07))
				on("Head", v(0.46, 0.36, 0.2), v(0.255 * s, 0.07, -0.62), dark(c, 0.45), METAL, nil, F(0.09))
				on("Head", v(0.3, 0.2, 0.05), v(0.255 * s, 0.07, -0.725), rgb(206, 152, 74), M.Glass)
			end
			on("Head", v(1.32, 0.46, 1.3), v(0, 0.46, 0.02), dark(c, 0.18), LEATHER, nil, F(0.18, 0.28, V2(0.86, 0.86)))
		else
			local shell = M.SmoothPlastic
			on("Head", v(1.42, 0.6, 1.42), v(0, 0.52, 0.02), c, shell, nil, F(0.22, 0.32, V2(0.84, 0.84)))
			for _, s in { -1, 1 } do
				on("Head", v(0.06, 0.8, 0.13), v(0.64 * s, -0.12, -0.1), HIDE, LEATHER, nil, F(0.02))
			end
			if set == "miner" then
				on("Head", v(1.58, 0.1, 1.72), v(0, 0.27, -0.06), dark(c, 0.14), shell, nil, F(0.04, 0.42))
				on("Head", v(0.22, 0.16, 1.3), v(0, 0.78, 0.02), dark(c, 0.1), shell, nil, F(0.06))
				on("Head", v(0.38, 0.34, 0.26), v(0, 0.52, -0.74), rgb(52, 50, 48), M.SmoothPlastic, nil, F(0.08))
				on("Head", v(0.24, 0.2, 0.05), v(0, 0.52, -0.875), rgb(255, 236, 190), M.Neon)
			else
				on("Head", v(1.5, 0.42, 1.12), v(0, 0.14, 0.24), dark(c, 0.12), shell, nil, F(0.12, 0.26))
				on("Head", v(1.48, 0.15, 1.48), v(0, 0.42, 0.02), dark(c, 0.4), FABRIC, nil, F(0.04, 0.34))
				on("Head", v(0.42, 0.26, 0.18), v(0, 0.6, -0.72), rgb(46, 47, 48), M.SmoothPlastic, tilt(8, 0, 0), F(0.06))
			end
		end
	end,
	chest = function(on, set, c)
		local hard = set == "miner" or set == "cmd"
		local stuff = if hard then M.SmoothPlastic elseif set == "scav" then METAL else LEATHER
		on("UpperTorso", v(2, 1.2, 1.3), v(0, 0.02, 0), dark(c, 0.3), if hard then FABRIC else LEATHER, nil, F(0.1, 0.26, V2(0.96, 1), V2(0.9, 1)))
		on("UpperTorso", v(1.48, 1, 0.2), v(0, 0.08, -0.68), c, stuff, nil, F(0.08, 0.08, V2(0.84, 1), V2(0.92, 1)))
		on("UpperTorso", v(1.04, 0.3, 0.12), v(0, 0.28, -0.78), dark(c, 0.14), stuff, nil, F(0.05))
		on("UpperTorso", v(1.92, 0.2, 1.4), v(0, -0.52, 0), HIDE, LEATHER, nil, F(0.05, 0.28))
		for _, s in { -1, 1 } do
			on("UpperTorso", v(0.34, 0.24, 1.42), v(0.56 * s, 0.78, 0), dark(c, 0.2), if hard then FABRIC else LEATHER, nil, F(0.07))
			pouch(on, "UpperTorso", v(0.44 * s, -0.3, -0.84), dark(c, 0.34))
			if set == "miner" then
				on("UpperTorso", v(0.14, 1.02, 0.05), v(0.62 * s, 0.06, -0.78), rgb(232, 226, 200), M.SmoothPlastic)
			end
		end
		if set ~= "rogue" then
			both(on, "UpperArm", v(0.88, 0.44, 0.94), v(0.05, 0.4, 0), c, stuff, tilt(0, 0, -8), F(0.16, 0.24))
			both(on, "UpperArm", v(0.8, 0.24, 0.86), v(0.04, 0.1, 0), dark(c, 0.18), stuff, tilt(0, 0, -5), F(0.08, 0.22))
		end
	end,
	gloves = function(on, set, c)
		local stuff = if set == "rogue" then LEATHER elseif set == "scav" then METAL else M.SmoothPlastic
		both(on, "LowerArm", v(0.8, 0.6, 0.84), v(0, -0.18, 0), c, stuff, nil, F(0.08, 0.2, nil, V2(0.88, 0.88)))
		both(on, "LowerArm", v(0.85, 0.1, 0.89), v(0, 0.02, 0), HIDE, LEATHER, nil, F(0.04, 0.2))
		both(on, "LowerArm", v(0.81, 0.1, 0.85), v(0, -0.3, 0), HIDE, LEATHER, nil, F(0.04, 0.2))
		both(on, "Hand", v(0.42, 0.24, 0.42), v(0.09, 0.1, 0), dark(c, 0.2), stuff, nil, F(0.07))
	end,
	boots = function(on, set, c)
		local stuff = if set == "rogue" then LEATHER elseif set == "scav" then METAL else M.SmoothPlastic
		both(on, "LowerLeg", v(0.66, 0.74, 0.2), v(0, -0.06, -0.45), c, stuff, nil, F(0.07, 0.07, nil, V2(0.84, 1)))
		both(on, "LowerLeg", v(0.6, 0.32, 0.24), v(0, 0.42, -0.42), dark(c, 0.14), stuff, tilt(-6, 0, 0), F(0.09))
		both(on, "Foot", v(0.86, 0.24, 0.5), v(0, 0, -0.42), c, stuff, nil, F(0.08, 0.22, nil, nil, 0.08))
	end,
}

-- Gives back the `on` for one body.
function Survivor.wearer(model: Model, plain: boolean?): On
	return function(limbName: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?, form: Form?)
		local limb = model:FindFirstChild(limbName) :: BasePart?
		if not limb then
			return
		end
		local by = if plain then slim(limbName) else Vector3.one
		local p, weld = piece(size * by, form), Instance.new("Weld")
		p.Name, p.Color, p.Material = "Wear", color, material or FABRIC
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CastShadow = size.Magnitude > 1 -- a buckle's shadow costs as much as a coat's
		p.Anchored = limb.Anchored
		weld.C0 = CFrame.new(at * by) * (turn or CFrame.identity)
		p.CFrame = limb.CFrame * weld.C0
		weld.Part0, weld.Part1 = limb, p
		weld.Parent = p
		p.Parent = limb
	end
end

local function dressWith(on: On, look: Look, worn: { [string]: Items.Stack })
	local skin, hair, dye, outfit = SKINS[look.skin], TINTS[look.tint], DYES[look.dye], OUTFITS[look.outfit]
	local accent, legs, bare = ACCENTS[look.dye], outfit.legs, worn.chest == nil
	on("UpperTorso", v(0.56, 0.3, 0.56), v(0, 0.88, 0), dark(skin, 0.14), SKIN, nil, F(0.04, 0.16)) -- neck
	-- trousers, with a patch on one knee and a pad on the other
	folds(on, "LowerLeg", v(0.76, 0.26, 0.84), 0.42, pale(legs, 0.06))
	both(on, "UpperLeg", v(0.14, 0.5, 0.52), v(0.38, -0.08, 0), dark(legs, 0.1), FABRIC, nil, F(0.05)) -- pockets
	both(on, "UpperLeg", v(0.19, 0.15, 0.6), v(0.38, 0.13, 0), dark(legs, 0.26), FABRIC, nil, F(0.05))
	if not worn.boots then
		on("LeftLowerLeg", v(0.44, 0.36, 0.08), v(0, 0.38, -0.42), accent:Lerp(legs, 0.35), FABRIC, nil, F(0.03))
		on("RightLowerLeg", v(0.58, 0.46, 0.18), v(0, 0.36, -0.42), HIDE, LEATHER, nil, F(0.08))
		on("RightLowerLeg", v(0.36, 0.22, 0.08), v(0, 0.36, -0.51), pale(HIDE, 0.14), LEATHER, nil, F(0.03))
		on("RightLowerLeg", v(0.8, 0.09, 0.9), v(0, 0.28, 0), dark(HIDE, 0.3), LEATHER, nil, F(0.03, 0.2))
	end
	-- boots: shaft, turned-down top, laces, sole with a heel, toe cap
	both(on, "LowerLeg", v(0.76, 0.52, 0.84), v(0, -0.28, 0), HIDE, LEATHER, nil, F(0.06, 0.2, nil, V2(0.96, 0.94)))
	both(on, "LowerLeg", v(0.82, 0.15, 0.9), v(0, -0.06, 0), dark(HIDE, 0.22), LEATHER, nil, F(0.06, 0.22))
	if not worn.boots then
		for i = 0, 2 do
			both(on, "LowerLeg", v(0.32, 0.05, 0.06), v(0, -0.2 - i * 0.11, -0.42), rgb(168, 152, 122), FABRIC)
		end
	end
	both(on, "Foot", v(0.82, 0.13, 1.22), v(0, -0.17, 0), rgb(44, 41, 38), M.SmoothPlastic, nil, F(0.03, 0.24))
	both(on, "Foot", v(0.78, 0.2, 0.36), v(0, -0.02, -0.41), dark(HIDE, 0.24), LEATHER, nil, F(0.07, 0.2))
	-- hands: fingers closed round whatever is held, which runs front to back through the fist
	local palm, glove = if worn.gloves then HIDE else skin, if worn.gloves then LEATHER else SKIN
	for i = 0, 3 do
		both(on, "Hand", v(0.58, 0.25, 0.125), v(0.01, -0.135, -0.2325 + i * 0.155), if i % 2 == 0 then palm else dark(palm, 0.05), glove, nil, F(0.045))
	end
	both(on, "Hand", v(0.16, 0.2, 0.36), v(-0.24, 0.08, -0.17), dark(palm, 0.03), glove, tilt(-14, 0, 0), F(0.06))
	if not worn.gloves then -- a watch on one wrist, a wrap on the other
		on("LeftHand", v(0.56, 0.1, 0.6), v(0, 0.17, 0), HIDE, LEATHER, nil, F(0.03, 0.14))
		on("LeftHand", v(0.09, 0.2, 0.22), v(-0.28, 0.17, 0), STEEL, METAL, nil, F(0.03))
		on("RightHand", v(0.57, 0.18, 0.62), v(0, 0.14, 0), accent, FABRIC, tilt(0, 0, 3), F(0.05, 0.14))
	end
	belt(on)
	outfit.wear(on, dye, bare)
	outfit.trim(on, accent, bare)
	face(on, look, skin, hair)
	hairdo(on, look.hair, hair, worn.head ~= nil or look.hat >= 2 and look.hat ~= 6)
	if not worn.head then
		headwear(on, look.hat, dye)
	end
	if look.hat >= 7 then -- so that a pack is known from far off
		both(on, "UpperArm", v(0.9, 0.24, 0.94), v(0, -0.02, 0), accent, FABRIC, tilt(0, 0, 4), F(0.06, 0.22))
	end
	for slot, shape in ARMOR do
		local stack = worn[slot]
		local item = stack and Items.ALL[stack.id]
		if item and item.armorSet then
			shape(on, item.armorSet, (item.tint or STEEL):Lerp(rgb(112, 104, 92), 0.42)) -- faded like everything else
		end
	end
end

-- Puts a look, and the armour worn over it, on a body. Safe to call again on somebody already dressed.
function Survivor.dress(model: Model, look: Look, armor: { [string]: Items.Stack }?)
	for _, d in model:GetDescendants() do
		if d.Name == "Wear" then
			d:Destroy()
		end
	end
	local worn = armor or {}
	local skin, dye, outfit = SKINS[look.skin], DYES[look.dye], OUTFITS[look.outfit]
	local function paint(name: string, color: Color3, material: Enum.Material)
		local limb = model:FindFirstChild(name) :: BasePart?
		if limb then
			limb.Color, limb.Material = color, material
		end
	end
	paint("Head", skin, SKIN)
	paint("UpperTorso", outfit.shirt(dye), FABRIC)
	paint("LowerTorso", outfit.legs, FABRIC)
	for _, side in { "Right", "Left" } do
		paint(side .. "UpperArm", outfit.sleeve(dye), FABRIC)
		paint(side .. "LowerArm", if outfit.fore then outfit.fore(dye) else skin, if outfit.fore then FABRIC else SKIN)
		paint(side .. "Hand", if worn.gloves then HIDE else skin, if worn.gloves then LEATHER else SKIN)
		paint(side .. "UpperLeg", outfit.legs, FABRIC)
		paint(side .. "LowerLeg", outfit.legs:Lerp(rgb(98, 82, 62), 0.3), FABRIC) -- mud
		paint(side .. "Foot", HIDE, LEATHER)
	end
	dressWith(Survivor.wearer(model), look, worn)
	model:SetAttribute("Dressed", (model:GetAttribute("Dressed") or 0) + 1) -- the first-person arms copy the sleeves again
end

-- Rough dark clothes, red on both arms and a covered face
function Survivor.dressBandit(model: Model, r: Random)
	local outfits = { 1, 3, 4, 5 }
	Survivor.dress(model, {
		skin = r:NextInteger(1, #SKINS), face = r:NextInteger(1, 3), hair = 6, tint = 1, outfit = outfits[r:NextInteger(1, 4)], dye = 7, hat = r:NextInteger(7, 9),
	})
end

-- Every shape there is, found by dressing nobody in everything
local function everyShape(): { [string]: { any } }
	local all: { [string]: { any } } = {}
	for _, limb in LIMBS do
		all[keyOf(limb[2], limb[3])] = { limb[2], limb[3] }
	end
	local function note(_: string, size: Vector3, _: Vector3, _: Color3, _: Enum.Material?, _: CFrame?, form: Form?)
		if form and worthIt(size) then
			all[keyOf(size, form)] = { size, form }
		end
	end
	local sets = { {} :: { [string]: any } }
	for id, item in Items.ALL do
		if item.armorSlot and item.armorSet then
			table.insert(sets, { [item.armorSlot] = { id = id } })
		end
	end
	for _, worn in sets do
		for outfit = 1, #OUTFITS do
			dressWith(note, Survivor.clean({ outfit = outfit, face = outfit, hair = outfit, hat = outfit }), worn)
		end
		dressWith(note, Survivor.clean({ face = 6, hair = 6, hat = 6 }), worn)
	end
	for hair = 1, 6 do
		dressWith(note, Survivor.clean({ hair = hair, hat = 1 }), {})
	end
	for hat = 7, 9 do
		dressWith(note, { skin = 1, face = 1, hair = 6, tint = 1, outfit = 1, dye = 7, hat = hat }, {})
	end
	return all
end

-- Waits until the shapes are there. Only the server makes them.
function Survivor.ready()
	if RunService:IsServer() then
		while not shapes do
			task.wait()
		end
	elseif not shapes then
		local folder = ReplicatedStorage:WaitForChild("SurvivorShapes", 20)
		local late = os.clock() + 20
		while folder and #folder:GetChildren() < (folder:GetAttribute("Count") or 0) and os.clock() < late do
			task.wait()
		end
		shapes = folder
	end
end
if RunService:IsServer() then
	task.spawn(function()
		local folder = Instance.new("Folder")
		folder.Name = "SurvivorShapes"
		local count, left = 0, 0
		for key, row in everyShape() do
			count += 1
			left += 1
			task.spawn(function()
				local ok, made = pcall(cutShape, row[1], row[2])
				if ok and made then
					made.Name = key
					made.Parent = folder
				else
					count -= 1
					warn(`[Survivor] {key} stays a plain block: {made}`)
				end
				left -= 1
			end)
		end
		while left > 0 do
			task.wait()
		end
		folder:SetAttribute("Count", count)
		local old = ReplicatedStorage:FindFirstChild(folder.Name) -- left over from a look at them in Studio
		if old then
			old:Destroy()
		end
		folder.Parent = ReplicatedStorage
		shapes = folder
	end)
end

return Survivor
