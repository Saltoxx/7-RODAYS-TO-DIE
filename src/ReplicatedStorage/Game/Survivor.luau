--!strict
-- The one body everybody in this world has: blocks on a standard R15 skeleton, so animations, held items, seats and IK work as
-- they do on any avatar. `body` makes it, `dress` puts skin, hair, clothes and armour on it. Used by players, traders and the menu.
local Items = require(script.Parent.Items)
local Rules = require(script.Parent.Rules)

local Survivor = {}

local rgb, v = Color3.fromRGB, Vector3.new
local M = Enum.Material
local FABRIC, LEATHER, METAL, SKIN = M.Fabric, M.Leather, M.Metal, M.SmoothPlastic

export type Look = { skin: number, face: number, hair: number, tint: number, outfit: number, dye: number, hat: number }

local SKINS = { rgb(238, 200, 172), rgb(222, 176, 142), rgb(200, 150, 114), rgb(172, 122, 88), rgb(138, 94, 66), rgb(106, 72, 52), rgb(78, 54, 42) }
local TINTS = { rgb(38, 32, 30), rgb(78, 54, 38), rgb(122, 82, 48), rgb(176, 138, 84), rgb(138, 78, 54), rgb(150, 146, 140) }
local DYES = { rgb(112, 114, 82), rgb(144, 106, 78), rgb(98, 110, 122), rgb(144, 90, 80), rgb(124, 121, 118), rgb(170, 148, 104) }
local ACCENTS = { rgb(186, 148, 84), rgb(92, 126, 120), rgb(176, 108, 76), rgb(108, 122, 140), rgb(158, 84, 72), rgb(104, 122, 92) } -- the scarf and trim that go with each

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

-- BODY: every number is studs from the ground, standing at rest --------------------------------------------------------------------------
Survivor.HIP = 2.55
local ROOT = Survivor.HIP + 1 -- the middle of the root part
-- Everything on these limbs is written at full block size and narrowed here, so the body and what it wears stay in step.
local SLIM = { UpperArm = v(0.86, 1, 0.88), LowerArm = v(0.82, 1, 0.84), Hand = v(0.84, 1, 0.84), UpperLeg = v(0.9, 1, 0.94), LowerLeg = v(0.87, 1, 0.9), Foot = v(0.92, 1, 0.96) }
local function slim(limb: string): Vector3
	return SLIM[limb:gsub("^Right", ""):gsub("^Left", "")] or Vector3.one
end
local LIMBS: { { any } } = { -- name, size, middle
	{ "LowerTorso", v(1.7, 0.5, 0.94), v(0, 2.74, 0) },
	{ "UpperTorso", v(1.8, 1.6, 1), v(0, 3.75, 0) },
	{ "Head", v(1.24, 1.24, 1.2), v(0, 5.17, 0) },
	{ "RightUpperArm", v(0.8, 1.2, 0.84), v(1.25, 3.92, 0) },
	{ "RightLowerArm", v(0.74, 1, 0.78), v(1.25, 3.02, 0) },
	{ "RightHand", v(0.7, 0.46, 0.8), v(1.25, 2.32, 0) },
	{ "RightUpperLeg", v(0.84, 1.24, 0.9), v(0.44, 1.98, 0) },
	{ "RightLowerLeg", v(0.8, 1.1, 0.86), v(0.44, 0.88, 0) },
	{ "RightFoot", v(0.88, 0.42, 1.24), v(0.44, 0.21, -0.14) },
}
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
			twin[#twin] = row[#row] * v(-1, 1, 1)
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

-- A bare body standing on the world's zero. The caller moves it, dresses it and gives it its scripts.
function Survivor.body(): Model
	local model = Instance.new("Model")
	local parts: { [string]: BasePart } = {}
	local function part(name: string, size: Vector3, at: Vector3): BasePart
		local p = Instance.new("Part")
		p.Name, p.Size, p.Position = name, size, at
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = model
		parts[name] = p
		return p
	end
	local root = part("HumanoidRootPart", v(2, 2, 1), v(0, ROOT, 0))
	root.Transparency = 1
	for _, limb in LIMBS do
		part(limb[1], limb[2] * slim(limb[1]), limb[3])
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

-- CLOTHES: `on` puts a block on a limb; the numbers are its size and where it sits, from the middle of that limb. Front is -Z. ------------
export type On = (limb: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?) -> ()
local function dark(c: Color3, by: number): Color3
	return c:Lerp(Color3.new(0.06, 0.05, 0.04), by)
end
local function pale(c: Color3, by: number): Color3
	return c:Lerp(rgb(214, 202, 178), by)
end
local function tilt(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local HIDE, CANVAS, STEEL, DENIM, BONE = rgb(114, 93, 73), rgb(130, 118, 94), rgb(128, 124, 116), rgb(88, 94, 104), rgb(186, 174, 148)

local function pack(on: On, c: Color3, bedroll: boolean?)
	on("UpperTorso", v(1.24, 1.3, 0.5), v(0, 0.02, 0.8), c, FABRIC)
	on("UpperTorso", v(1.3, 0.42, 0.58), v(0, 0.52, 0.81), dark(c, 0.2), FABRIC)
	on("UpperTorso", v(0.8, 0.5, 0.2), v(0, -0.3, 1.13), dark(c, 0.1), FABRIC)
	on("UpperTorso", v(0.14, 0.16, 0.04), v(0, -0.08, 1.24), STEEL, METAL)
	on("UpperTorso", v(0.24, 0.26, 0.24), v(-0.5, -0.74, 0.92), STEEL, METAL) -- tin mug
	on("UpperTorso", v(0.22, 0.56, 0.22), v(0.76, 0.02, 0.8), rgb(86, 116, 122), SKIN) -- water bottle
	on("UpperTorso", v(0.14, 0.12, 0.14), v(0.76, 0.35, 0.8), BONE, SKIN)
	for _, s in { -1, 1 } do
		on("UpperTorso", v(0.26, 0.56, 0.38), v(0.72 * s, -0.36, 0.8), dark(c, 0.16), FABRIC)
		on("UpperTorso", v(0.12, 1.34, 0.04), v(0.36 * s, 0.02, 1.08), HIDE, LEATHER)
		on("UpperTorso", v(0.2, 1.64, 0.07), v(0.54 * s, 0, -0.55), HIDE, LEATHER)
		on("UpperTorso", v(0.2, 0.07, 1.16), v(0.54 * s, 0.82, 0.02), HIDE, LEATHER)
		on("UpperTorso", v(0.24, 0.14, 0.05), v(0.54 * s, 0.24, -0.59), STEEL, METAL)
	end
	if bedroll then
		on("UpperTorso", v(1.7, 0.44, 0.44), v(0, 0.98, 0.78), rgb(118, 96, 74), FABRIC)
		for _, s in { -1, 1 } do
			on("UpperTorso", v(0.12, 0.48, 0.48), v(0.5 * s, 0.98, 0.78), HIDE, LEATHER)
		end
	end
end
local function belt(on: On)
	on("LowerTorso", v(1.78, 0.22, 1.02), v(0, 0.12, 0), HIDE, LEATHER)
	on("LowerTorso", v(0.3, 0.26, 0.05), v(0, 0.12, -0.53), rgb(150, 122, 74), METAL)
	on("LowerTorso", v(0.34, 0.4, 0.2), v(-0.62, 0.02, -0.56), dark(CANVAS, 0.15), FABRIC)
end
local function both(on: On, limb: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?)
	on("Right" .. limb, size, at, color, material)
	on("Left" .. limb, size, at * v(-1, 1, 1), color, material)
end

type Outfit = { shirt: (Color3) -> Color3, sleeve: (Color3) -> Color3, fore: ((Color3) -> Color3)?, legs: Color3, wear: (on: On, c: Color3) -> (), trim: (on: On, accent: Color3) -> () }
local function scarf(on: On, c: Color3)
	on("UpperTorso", v(1.38, 0.24, 1.2), v(0, 0.79, 0), c, FABRIC)
	on("UpperTorso", v(1.24, 0.16, 1.26), v(0, 0.7, 0), dark(c, 0.16), FABRIC, tilt(4, 0, 3))
	on("UpperTorso", v(0.36, 0.28, 0.16), v(0.2, 0.66, -0.66), dark(c, 0.08), FABRIC, tilt(0, 0, 10))
	on("UpperTorso", v(0.24, 0.62, 0.08), v(0.3, 0.32, -0.7), c, FABRIC, tilt(0, 0, 9))
	on("UpperTorso", v(0.25, 0.08, 0.09), v(0.35, 0.06, -0.7), pale(c, 0.5), FABRIC, tilt(0, 0, 9))
end
local function shoulder(on: On) -- a pad cut from an old tyre
	on("RightUpperArm", v(0.92, 0.34, 0.96), v(0.05, 0.46, 0), rgb(78, 74, 70), M.Rubber)
	on("RightUpperArm", v(0.96, 0.12, 0.7), v(0.05, 0.36, 0), HIDE, LEATHER)
	for _, z in { -0.3, 0, 0.3 } do
		on("RightUpperArm", v(0.05, 0.1, 0.1), v(0.53, 0.5, z), STEEL, METAL)
	end
end
local function sheath(on: On)
	on("LowerTorso", v(0.16, 0.62, 0.3), v(0.94, -0.2, -0.16), dark(HIDE, 0.2), LEATHER, tilt(-8, 0, 0))
	on("LowerTorso", v(0.12, 0.3, 0.14), v(0.96, 0.24, -0.2), rgb(150, 122, 74), M.Wood, tilt(-8, 0, 0))
end
local OUTFITS: { Outfit } = {
	{ -- field jacket, open over a pale shirt
		shirt = function() return BONE end, sleeve = function(c) return c end, fore = function(c) return c end, legs = rgb(92, 85, 74),
		wear = function(on, c)
			for _, s in { -1, 1 } do
				on("UpperTorso", v(0.66, 1.68, 0.1), v(0.6 * s, -0.04, -0.51), c, FABRIC)
				on("UpperTorso", v(0.44, 0.38, 0.08), v(0.6 * s, -0.5, -0.59), dark(c, 0.14), FABRIC)
				on("UpperTorso", v(0.46, 0.12, 0.1), v(0.6 * s, -0.32, -0.6), dark(c, 0.26), FABRIC)
				on("UpperTorso", v(0.3, 0.62, 0.08), v(0.32 * s, 0.5, -0.58), dark(c, 0.2), FABRIC, tilt(0, 0, -14 * s))
				on("UpperTorso", v(0.08, 1.68, 1.04), v(0.9 * s, -0.04, 0), c, FABRIC)
			end
			on("UpperTorso", v(1.84, 1.68, 0.1), v(0, -0.04, 0.51), c, FABRIC)
			on("UpperTorso", v(1.2, 0.26, 0.86), v(0, 0.82, 0.12), dark(c, 0.2), FABRIC)
			on("LowerTorso", v(1.86, 0.34, 0.98), v(0, 0.08, 0.06), dark(c, 0.08), FABRIC)
			both(on, "LowerArm", v(0.84, 0.24, 0.88), v(0, -0.36, 0), dark(c, 0.22), FABRIC)
			on("LeftUpperArm", v(0.05, 0.4, 0.44), v(-0.41, 0.1, 0), BONE, FABRIC) -- a sewn-on patch
			on("LeftUpperArm", v(0.06, 0.2, 0.24), v(-0.42, 0.1, 0), dark(c, 0.3), FABRIC)
			pack(on, CANVAS, true)
		end,
		trim = function(on, accent)
			scarf(on, accent)
			shoulder(on)
			sheath(on)
		end,
	},
	{ -- overalls over a striped work shirt
		shirt = function() return rgb(172, 158, 132) end, sleeve = function() return rgb(172, 158, 132) end, legs = DENIM,
		wear = function(on, c)
			local cloth = c:Lerp(DENIM, 0.35)
			on("UpperTorso", v(1.24, 1, 0.1), v(0, -0.32, -0.52), cloth, FABRIC)
			on("UpperTorso", v(0.62, 0.42, 0.07), v(0, -0.2, -0.59), dark(cloth, 0.18), FABRIC)
			on("UpperTorso", v(1.84, 0.62, 1.06), v(0, -0.54, 0), cloth, FABRIC)
			for _, s in { -1, 1 } do
				on("UpperTorso", v(0.24, 0.86, 0.07), v(0.46 * s, 0.42, -0.54), dark(cloth, 0.16), FABRIC)
				on("UpperTorso", v(0.24, 0.07, 1.12), v(0.46 * s, 0.82, 0), dark(cloth, 0.16), FABRIC)
				on("UpperTorso", v(0.24, 1.1, 0.07), v(0.46 * s, 0.28, 0.54), dark(cloth, 0.16), FABRIC)
				on("UpperTorso", v(0.16, 0.16, 0.05), v(0.46 * s, 0.1, -0.6), rgb(168, 138, 80), METAL)
			end
			for i = 0, 1 do
				both(on, "UpperArm", v(0.83, 0.12, 0.87), v(0, 0.3 - i * 0.36, 0), rgb(120, 82, 62), FABRIC)
			end
			both(on, "UpperArm", v(0.88, 0.2, 0.92), v(0, -0.5, 0), rgb(150, 136, 112), FABRIC) -- rolled sleeves
			on("LowerTorso", v(0.3, 0.5, 0.24), v(0.86, -0.12, 0.1), HIDE, LEATHER) -- a tool loop with a spanner in it
			on("LowerTorso", v(0.12, 0.66, 0.08), v(0.96, 0.08, 0.1), STEEL, METAL)
			pack(on, dark(CANVAS, 0.25))
		end,
		trim = function(on, accent) -- a rag over one shoulder, another in the back pocket
			on("UpperTorso", v(0.42, 0.09, 1.2), v(-0.62, 0.87, 0), accent, FABRIC)
			on("UpperTorso", v(0.42, 0.7, 0.08), v(-0.62, 0.54, -0.61), accent, FABRIC)
			on("UpperTorso", v(0.43, 0.08, 0.09), v(-0.62, 0.3, -0.615), pale(accent, 0.5), FABRIC)
			on("UpperTorso", v(0.34, 0.12, 0.06), v(0, 0.02, -0.62), accent, FABRIC)
			on("LeftUpperLeg", v(0.3, 0.5, 0.08), v(0, 0.2, 0.48), accent, FABRIC, tilt(0, 0, -6))
		end,
	},
	{ -- padded vest over a dark jumper
		shirt = function() return rgb(66, 62, 58) end, sleeve = function() return rgb(66, 62, 58) end, fore = function() return rgb(58, 54, 51) end, legs = rgb(86, 80, 66),
		wear = function(on, c)
			for i = 0, 2 do -- quilting
				local shade = dark(c, 0.05 + i * 0.05)
				for _, s in { -1, 1 } do
					on("UpperTorso", v(0.88, 0.5, 0.18), v(0.47 * s, 0.5 - i * 0.53, -0.54), shade, FABRIC)
				end
				on("UpperTorso", v(1.96, 0.5, 1.02), v(0, 0.5 - i * 0.53, 0.09), shade, FABRIC)
			end
			on("UpperTorso", v(0.07, 1.58, 0.07), v(0, -0.02, -0.63), STEEL, METAL)
			on("UpperTorso", v(1.26, 0.34, 1.02), v(0, 0.86, 0.04), dark(c, 0.24), FABRIC)
			both(on, "LowerArm", v(0.8, 0.16, 0.84), v(0, -0.42, 0), rgb(92, 86, 78), FABRIC)
			pack(on, rgb(88, 78, 58), true)
		end,
		trim = function(on, accent)
			on("UpperTorso", v(1.98, 0.12, 1.14), v(0, 0.24, -0.03), accent, FABRIC) -- a bright band, so the others can see you
			both(on, "UpperArm", v(0.84, 0.14, 0.88), v(0, -0.1, 0), accent, FABRIC)
			on("UpperTorso", v(0.24, 0.42, 0.18), v(-0.56, 0.6, -0.68), rgb(58, 58, 56), M.SmoothPlastic) -- radio
			on("UpperTorso", v(0.05, 0.4, 0.05), v(-0.64, 0.92, -0.68), rgb(58, 58, 56), M.SmoothPlastic)
			on("UpperTorso", v(0.14, 0.1, 0.03), v(-0.56, 0.66, -0.78), rgb(170, 190, 130), M.SmoothPlastic)
			sheath(on)
		end,
	},
	{ -- long coat with a shoulder cape and a satchel
		shirt = function() return rgb(120, 106, 88) end, sleeve = function(c) return dark(c, 0.1) end, fore = function(c) return dark(c, 0.1) end, legs = rgb(74, 70, 67),
		wear = function(on, c)
			local coat = dark(c, 0.1)
			for _, s in { -1, 1 } do
				on("UpperTorso", v(0.8, 1.66, 0.12), v(0.53 * s, -0.03, -0.52), coat, FABRIC)
				on("UpperTorso", v(0.1, 1.66, 1.06), v(0.9 * s, -0.03, 0), coat, FABRIC)
				on("UpperTorso", v(0.36, 0.7, 0.08), v(0.3 * s, 0.42, -0.61), dark(coat, 0.22), FABRIC, tilt(0, 0, -16 * s))
				for i = 0, 1 do
					on("UpperTorso", v(0.1, 0.1, 0.05), v(0.2 * s, -0.25 - i * 0.32, -0.6), rgb(150, 122, 74), METAL)
				end
			end
			on("UpperTorso", v(1.88, 1.66, 0.12), v(0, -0.03, 0.52), coat, FABRIC)
			on("UpperTorso", v(2, 0.42, 1.2), v(0, 0.62, 0.06), dark(coat, 0.16), FABRIC)
			on("UpperTorso", v(1.24, 0.42, 0.78), v(0, 0.94, 0.22), dark(coat, 0.26), FABRIC)
			on("LowerTorso", v(1.88, 0.5, 1.06), v(0, 0, 0.02), coat, FABRIC)
			for _, s in { -1, 1 } do
				local leg = if s == 1 then "RightUpperLeg" else "LeftUpperLeg"
				on(leg, v(0.94, 1.16, 0.12), v(0, 0.06, 0.5), coat, FABRIC)
				on(leg, v(0.12, 1.16, 1.06), v(0.44 * s, 0.06, 0), coat, FABRIC)
				on(leg, v(0.42, 1.16, 0.1), v(0.26 * s, 0.06, -0.5), coat, FABRIC)
				on(leg, v(0.96, 0.14, 0.14), v(0, -0.5, 0.5), dark(coat, 0.35), FABRIC) -- a muddy hem
			end
			both(on, "LowerArm", v(0.86, 0.34, 0.9), v(0, -0.28, 0), dark(coat, 0.22), FABRIC)
			on("UpperTorso", v(0.2, 2.3, 0.07), v(0, -0.02, -0.66), HIDE, LEATHER, tilt(0, 0, 43))
			on("LowerTorso", v(0.34, 0.72, 0.96), v(-1.02, -0.12, 0.08), rgb(96, 70, 46), LEATHER)
			on("LowerTorso", v(0.38, 0.36, 1), v(-1.02, 0.1, 0.08), rgb(78, 56, 38), LEATHER)
		end,
		trim = function(on, accent)
			scarf(on, accent)
			both(on, "UpperArm", v(0.86, 0.12, 0.9), v(0, 0.34, 0), accent, FABRIC)
			sheath(on)
		end,
	},
	{ -- hoodie with a sling of pouches
		shirt = function(c) return c end, sleeve = function(c) return c end, fore = function(c) return c end, legs = rgb(70, 72, 70),
		wear = function(on, c)
			on("UpperTorso", v(1.88, 1.5, 1.08), v(0, -0.1, 0), c, FABRIC)
			on("UpperTorso", v(1.06, 0.46, 0.12), v(0, -0.5, -0.58), dark(c, 0.16), FABRIC)
			on("UpperTorso", v(1.34, 0.46, 0.74), v(0, 0.86, 0.36), dark(c, 0.12), FABRIC)
			on("UpperTorso", v(1.1, 0.24, 0.3), v(0, 0.8, -0.4), dark(c, 0.2), FABRIC)
			for _, s in { -1, 1 } do
				on("UpperTorso", v(0.06, 0.5, 0.05), v(0.16 * s, 0.42, -0.57), BONE, FABRIC)
			end
			on("LowerTorso", v(1.8, 0.2, 1), v(0, 0.16, 0), dark(c, 0.28), FABRIC)
			both(on, "LowerArm", v(0.79, 0.18, 0.83), v(0, -0.4, 0), dark(c, 0.28), FABRIC)
			on("UpperTorso", v(0.22, 2.2, 0.08), v(0, -0.05, -0.6), CANVAS, FABRIC, tilt(0, 0, -42))
			for i = -1, 1 do
				on("UpperTorso", v(0.36, 0.34, 0.2), v(0.42 * i, -0.02 - i * 0.44, -0.68), dark(CANVAS, 0.2), FABRIC, tilt(0, 0, -42))
			end
			pack(on, rgb(74, 70, 66))
		end,
		trim = function(on, accent)
			both(on, "UpperArm", v(0.82, 0.3, 0.86), v(0, 0, 0), accent, FABRIC) -- a stripe round the sleeves
			both(on, "UpperArm", v(0.83, 0.08, 0.87), v(0, 0, 0), BONE, FABRIC)
			for _, s in { -1, 1 } do -- goggles pushed down round the neck
				on("UpperTorso", v(0.44, 0.3, 0.16), v(0.25 * s, 0.7, -0.66), rgb(62, 56, 50), M.Rubber)
				on("UpperTorso", v(0.32, 0.18, 0.05), v(0.25 * s, 0.7, -0.75), accent, M.Glass)
			end
			shoulder(on)
		end,
	},
}

local EYE, GLINT = rgb(34, 28, 26), rgb(208, 200, 188)
local IRIS = { rgb(86, 62, 40), rgb(84, 104, 112), rgb(78, 92, 66), rgb(98, 70, 44), rgb(74, 96, 116), rgb(82, 104, 72) }
local function face(on: On, look: Look, skin: Color3, hair: Color3)
	local kind = look.face
	local tired, hard = kind == 2, kind == 3
	local lip = dark(skin, 0.45)
	for _, s in { -1, 1 } do
		local tall = if tired then 0.13 else 0.2
		on("Head", v(0.27, tall, 0.03), v(0.27 * s, 0.05, -0.6), GLINT, SKIN)
		on("Head", v(0.16, tall, 0.04), v(0.25 * s, 0.05, -0.605), IRIS[kind], SKIN)
		on("Head", v(0.08, tall * 0.6, 0.04), v(0.25 * s, 0.05, -0.61), EYE, SKIN)
		on("Head", v(0.04, 0.05, 0.02), v(0.25 * s - 0.045, if tired then 0.08 else 0.105, -0.63), rgb(236, 230, 218), SKIN)
		on("Head", v(0.24, 0.1, 0.03), v(0.42 * s, -0.17, -0.595), skin:Lerp(rgb(186, 84, 64), 0.22), SKIN) -- weathered cheeks
		on("Head", v(0.05, 0.16, 0.14), v(0.69 * s, 0, 0.04), dark(skin, 0.28), SKIN)
		on("Head", v(0.27, 0.06, 0.07), v(0.27 * s, if tired then 0.13 else 0.175, -0.61), dark(skin, 0.2), SKIN) -- eyelid
		on("Head", v(0.34, 0.09, 0.07), v(0.28 * s, if tired then 0.22 else 0.28, -0.61), dark(hair, 0.15), FABRIC, tilt(0, 0, if hard then 14 * s elseif tired then -8 * s else 4 * s))
		on("Head", v(0.1, 0.3, 0.26), v(0.65 * s, 0, 0.04), dark(skin, 0.08), SKIN)
		if tired then
			on("Head", v(0.27, 0.06, 0.03), v(0.27 * s, -0.06, -0.605), dark(skin, 0.24), SKIN)
		elseif kind == 6 then
			for i = 0, 2 do
				on("Head", v(0.055, 0.055, 0.03), v((0.24 + 0.1 * i) * s, -0.13 - (i % 2) * 0.08, -0.602), dark(skin, 0.3), SKIN)
			end
		end
	end
	on("Head", v(0.14, 0.26, 0.1), v(0, 0, -0.62), dark(skin, 0.06), SKIN)
	on("Head", v(0.23, 0.13, 0.19), v(0, -0.15, -0.65), dark(skin, 0.13), SKIN)
	on("Head", v(1.26, 0.14, 1.22), v(0, -0.555, 0), dark(skin, 0.13), SKIN) -- under the jaw
	if kind ~= 5 then
		on("Head", v(0.26, 0.05, 0.03), v(0, -0.43, -0.6), skin:Lerp(rgb(170, 78, 66), 0.3), SKIN)
		on("Head", v(0.2, 0.13, 0.02), v(-0.45, -0.31, -0.598), dark(skin, 0.24), SKIN, tilt(0, 0, 24)) -- dirt
	end
	if kind == 5 then
		on("Head", v(1.3, 0.46, 0.34), v(0, -0.44, -0.5), hair, FABRIC)
		on("Head", v(0.9, 0.22, 0.4), v(0, -0.7, -0.44), dark(hair, 0.12), FABRIC)
		on("Head", v(0.62, 0.11, 0.1), v(0, -0.25, -0.65), hair, FABRIC)
		for _, s in { -1, 1 } do
			on("Head", v(0.07, 0.5, 0.3), v(0.63 * s, -0.24, -0.34), hair, FABRIC)
		end
		on("Head", v(0.3, 0.06, 0.04), v(0, -0.36, -0.68), lip, SKIN)
	else
		if kind == 4 then
			on("Head", v(1.26, 0.36, 0.62), v(0, -0.45, -0.31), skin:Lerp(hair, 0.45), SKIN)
		end
		on("Head", v(if hard then 0.3 else 0.38, 0.065, 0.04), v(if hard then 0.04 else 0, -0.36, -0.615), lip, SKIN)
	end
	if hard then -- an old scar through one brow
		on("Head", v(0.05, 0.46, 0.03), v(0.36, 0.12, -0.65), pale(skin, 0.4), SKIN, tilt(0, 0, 12))
	end
end

-- `under`: only what shows below a hat
local function hairdo(on: On, kind: number, c: Color3, under: boolean)
	local lock = dark(c, 0.14)
	if kind == 6 then
		if not under then
			on("Head", v(1.25, 0.2, 1.21), v(0, 0.53, 0), c:Lerp(rgb(150, 120, 96), 0.45), SKIN)
		end
		return
	end
	on("Head", v(1.32, if kind == 3 then 1.3 else 0.72, 0.3), v(0, if kind == 3 then -0.12 else 0.2, 0.52), c, FABRIC)
	for _, s in { -1, 1 } do
		on("Head", v(0.1, 0.5, 0.62), v(0.64 * s, 0.24, 0.24), lock, FABRIC)
		if kind == 3 then
			on("Head", v(0.16, 1.24, 0.42), v(0.64 * s, -0.12, 0.2), lock, FABRIC)
		end
	end
	if kind == 4 then
		on("Head", v(0.34, 0.34, 0.3), v(0, 0.2, 0.8), lock, FABRIC)
		on("Head", v(0.26, 0.78, 0.22), v(0, -0.26, 0.9), c, FABRIC, tilt(10, 0, 0))
	end
	if under then
		return
	end
	on("Head", v(1.32, 0.26, 1.28), v(0, 0.66, 0.02), c, FABRIC)
	on("Head", v(1.28, 0.14, 0.1), v(0, 0.52, -0.6), lock, FABRIC)
	on("Head", v(0.36, 0.1, 1.1), v(0.3, 0.78, 0.04), pale(c, 0.14), FABRIC) -- where the sun has been at it
	for _, s in { -1, 1 } do
		on("Head", v(0.07, 0.36, 0.2), v(0.62 * s, 0, -0.28), lock, FABRIC) -- sideburns
	end
	if kind == 2 then
		on("Head", v(1.02, 0.3, 0.42), v(-0.12, 0.74, -0.5), lock, FABRIC, tilt(-14, 0, 8))
		on("Head", v(0.44, 0.34, 0.2), v(-0.42, 0.5, -0.6), c, FABRIC, tilt(0, 0, 18))
		on("Head", v(1.1, 0.2, 0.8), v(-0.06, 0.84, 0), pale(c, 0.06), FABRIC, tilt(0, 0, 5))
	elseif kind == 3 then
		on("Head", v(0.52, 0.26, 0.14), v(-0.36, 0.52, -0.61), lock, FABRIC, tilt(0, 0, 10))
		on("Head", v(0.52, 0.26, 0.14), v(0.36, 0.52, -0.61), lock, FABRIC, tilt(0, 0, -10))
	elseif kind == 5 then
		for i, at in { v(-0.44, 0.8, -0.4), v(0.02, 0.88, -0.44), v(0.46, 0.78, -0.36), v(-0.5, 0.84, 0.08), v(0, 0.96, 0.04), v(0.5, 0.84, 0.1), v(-0.4, 0.78, 0.5), v(0.4, 0.8, 0.5), v(-0.68, 0.42, 0.1), v(0.68, 0.42, 0.1) } do
			on("Head", v(0.46, 0.42, 0.46), at, if i % 2 == 0 then c else lock, FABRIC, tilt(i * 23, i * 41, i * 17))
		end
	end
end

local function headwear(on: On, kind: number, c: Color3)
	if kind == 2 then
		on("Head", v(1.36, 0.52, 1.32), v(0, 0.6, 0.01), dark(c, 0.1), FABRIC)
		on("Head", v(1.42, 0.26, 1.38), v(0, 0.4, 0.01), dark(c, 0.28), FABRIC)
		on("Head", v(0.9, 0.14, 0.9), v(0, 0.92, 0.03), dark(c, 0.1), FABRIC)
	elseif kind == 3 then
		on("Head", v(1.34, 0.44, 1.32), v(0, 0.58, 0.01), dark(c, 0.12), FABRIC)
		on("Head", v(1, 0.12, 0.98), v(0, 0.84, 0.02), dark(c, 0.18), FABRIC)
		on("Head", v(1.1, 0.09, 0.62), v(0, 0.42, -0.86), dark(c, 0.32), FABRIC, tilt(6, 0, 0))
		on("Head", v(0.46, 0.26, 0.04), v(0, 0.62, -0.66), BONE, FABRIC)
	elseif kind == 4 then
		on("Head", v(2.1, 0.1, 2.05), v(0, 0.42, 0), rgb(106, 90, 72), LEATHER, tilt(-3, 0, 2))
		on("Head", v(1.36, 0.5, 1.28), v(0, 0.66, 0.02), rgb(116, 98, 78), LEATHER)
		on("Head", v(1, 0.16, 0.92), v(0, 0.94, 0.02), rgb(106, 90, 72), LEATHER)
		on("Head", v(1.4, 0.14, 1.32), v(0, 0.52, 0.02), HIDE, LEATHER)
	elseif kind == 5 then
		on("Head", v(1.32, 0.3, 1.28), v(0, 0.44, 0), dark(c, 0.05), FABRIC)
		on("Head", v(1.28, 0.14, 1.24), v(0, 0.64, 0), dark(c, 0.16), FABRIC)
		on("Head", v(0.3, 0.24, 0.16), v(0.12, 0.42, 0.7), dark(c, 0.2), FABRIC)
		on("Head", v(0.2, 0.6, 0.08), v(0.2, 0.08, 0.74), dark(c, 0.1), FABRIC, tilt(-8, 0, 12))
	elseif kind == 6 then
		on("Head", v(1.5, 0.12, 0.26), v(0, 0.86, 0.02), rgb(52, 50, 48), M.Metal)
		for _, s in { -1, 1 } do
			on("Head", v(0.1, 0.72, 0.2), v(0.72 * s, 0.5, 0.02), rgb(52, 50, 48), M.Metal)
			on("Head", v(0.26, 0.52, 0.5), v(0.72 * s, 0, 0.02), rgb(120, 58, 42), LEATHER)
		end
	end
end

-- ARMOUR: one set of shapes for each set in Items, in that set's own colour ----------------------------------------------------------------
local ARMOR: { [string]: (on: On, set: string, c: Color3) -> () } = {
	head = function(on, set, c)
		if set == "rogue" then
			on("Head", v(1.46, 0.3, 1.44), v(0, 0.68, 0.06), c, FABRIC)
			on("Head", v(1.46, 1.3, 0.3), v(0, 0.12, 0.64), dark(c, 0.12), FABRIC)
			on("Head", v(1.28, 0.42, 0.14), v(0, -0.36, -0.64), dark(c, 0.3), FABRIC)
			for _, s in { -1, 1 } do
				on("Head", v(0.16, 1.34, 1.24), v(0.7 * s, 0.1, 0.06), dark(c, 0.06), FABRIC)
			end
		elseif set == "scav" then
			on("Head", v(1.34, 0.56, 0.3), v(0, -0.36, -0.56), c, LEATHER)
			on("Head", v(0.4, 0.36, 0.26), v(0, -0.36, -0.78), STEEL, METAL)
			on("Head", v(1.36, 0.14, 1.28), v(0, 0.08, 0), HIDE, LEATHER)
			for _, s in { -1, 1 } do
				on("Head", v(0.46, 0.36, 0.16), v(0.28 * s, 0.08, -0.66), dark(c, 0.4), METAL)
				on("Head", v(0.32, 0.22, 0.04), v(0.28 * s, 0.08, -0.75), rgb(196, 148, 74), M.Glass)
			end
			on("Head", v(1.36, 0.4, 1.32), v(0, 0.62, 0.02), dark(c, 0.15), LEATHER)
		else
			local shell = if set == "miner" then M.SmoothPlastic else M.Metal
			on("Head", v(1.44, 0.46, 1.42), v(0, 0.62, 0.02), c, shell)
			on("Head", v(1.06, 0.18, 1.06), v(0, 0.92, 0.02), dark(c, 0.06), shell)
			for _, s in { -1, 1 } do
				on("Head", v(0.06, 0.8, 0.14), v(0.66 * s, 0, -0.1), HIDE, LEATHER)
			end
			if set == "miner" then
				on("Head", v(1.62, 0.1, 1.72), v(0, 0.42, -0.04), dark(c, 0.12), shell)
				on("Head", v(0.4, 0.34, 0.2), v(0, 0.68, -0.76), rgb(60, 56, 52), M.Metal)
				on("Head", v(0.26, 0.22, 0.05), v(0, 0.68, -0.87), rgb(255, 236, 190), M.Neon)
			else
				on("Head", v(1.5, 0.3, 1.1), v(0, 0.32, 0.22), dark(c, 0.14), shell)
				on("Head", v(1.46, 0.16, 0.12), v(0, 0.56, -0.72), dark(c, 0.36), FABRIC)
				on("Head", v(0.44, 0.26, 0.16), v(0, 0.76, -0.74), rgb(50, 50, 46), M.Metal)
			end
		end
	end,
	chest = function(on, set, c)
		local hard = set == "miner" or set == "cmd"
		local stuff = if hard then M.Metal elseif set == "scav" then METAL else LEATHER
		on("UpperTorso", v(1.56, 1.14, 0.2), v(0, 0.04, -0.68), c, stuff)
		on("UpperTorso", v(1.16, 0.3, 0.16), v(0, 0.36, -0.8), dark(c, 0.14), stuff)
		on("UpperTorso", v(2, 0.24, 1.3), v(0, -0.5, -0.06), HIDE, LEATHER)
		for _, s in { -1, 1 } do
			on("UpperTorso", v(0.3, 0.12, 1.4), v(0.6 * s, 0.86, -0.02), dark(c, 0.2), if hard then FABRIC else LEATHER)
			on("UpperTorso", v(0.34, 0.4, 0.2), v(0.46 * s, -0.34, -0.86), dark(c, 0.3), FABRIC)
			if set == "miner" then
				on("UpperTorso", v(0.16, 1.16, 0.03), v(0.5 * s, 0.04, -0.89), rgb(232, 226, 200), M.SmoothPlastic)
			end
		end
		if set ~= "rogue" then
			both(on, "UpperArm", v(0.98, 0.42, 1.04), v(0.06, 0.4, 0), c, stuff)
			both(on, "UpperArm", v(0.92, 0.2, 0.98), v(0.05, 0.12, 0), dark(c, 0.18), stuff)
		end
	end,
	gloves = function(on, set, c)
		local stuff = if set == "rogue" then LEATHER elseif set == "scav" then METAL else M.Metal
		both(on, "LowerArm", v(0.9, 0.52, 0.94), v(0, -0.18, 0), c, stuff)
		both(on, "LowerArm", v(0.94, 0.1, 0.98), v(0, 0.06, 0), HIDE, LEATHER)
		both(on, "Hand", v(0.76, 0.2, 0.86), v(0, 0.12, 0), dark(c, 0.2), LEATHER)
	end,
	boots = function(on, set, c)
		local stuff = if set == "rogue" then LEATHER elseif set == "scav" then METAL else M.Metal
		both(on, "LowerLeg", v(0.76, 0.74, 0.16), v(0, 0.02, -0.5), c, stuff)
		both(on, "LowerLeg", v(0.62, 0.3, 0.2), v(0, 0.46, -0.52), dark(c, 0.14), stuff)
		both(on, "Foot", v(0.94, 0.26, 0.5), v(0, 0.06, -0.42), c, stuff)
	end,
}

-- Gives back the `on` for one body.
function Survivor.wearer(model: Model): On
	return function(limbName: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?)
		local limb = model:FindFirstChild(limbName) :: BasePart?
		if not limb then
			return
		end
		local p, weld = Instance.new("Part"), Instance.new("Weld")
		p.Name, p.Size, p.Color, p.Material = "Wear", size * slim(limbName), color, material or FABRIC
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		p.CastShadow = size.Magnitude > 1 -- a buckle's shadow costs as much as a coat's
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored = limb.Anchored
		weld.C0 = CFrame.new(at * slim(limbName)) * (turn or CFrame.identity)
		p.CFrame = limb.CFrame * weld.C0
		weld.Part0, weld.Part1 = limb, p
		weld.Parent = p
		p.Parent = limb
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
	local skin, hair, dye, outfit = SKINS[look.skin], TINTS[look.tint], DYES[look.dye], OUTFITS[look.outfit]
	local function paint(name: string, color: Color3, material: Enum.Material)
		local limb = model:FindFirstChild(name) :: BasePart?
		if limb then
			limb.Color, limb.Material = color, material
		end
	end
	local on = Survivor.wearer(model)
	paint("Head", skin, SKIN)
	paint("UpperTorso", outfit.shirt(dye), FABRIC)
	paint("LowerTorso", outfit.legs, FABRIC)
	for _, side in { "Right", "Left" } do
		paint(side .. "UpperArm", outfit.sleeve(dye), FABRIC)
		paint(side .. "LowerArm", if outfit.fore then outfit.fore(dye) else skin, if outfit.fore then FABRIC else SKIN)
		paint(side .. "Hand", if worn.gloves then HIDE else skin, if worn.gloves then LEATHER else SKIN)
		paint(side .. "UpperLeg", pale(outfit.legs, 0.14), FABRIC)
		paint(side .. "LowerLeg", outfit.legs:Lerp(rgb(98, 82, 62), 0.4), FABRIC) -- mud
		paint(side .. "Foot", HIDE, LEATHER)
	end
	local accent = ACCENTS[look.dye]
	on("LeftUpperLeg", v(0.52, 0.44, 0.06), v(0.02, -0.36, -0.45), accent:Lerp(outfit.legs, 0.35), FABRIC) -- a patched knee
	on("LeftUpperLeg", v(0.4, 0.04, 0.07), v(0.02, -0.2, -0.455), BONE, FABRIC)
	on("LeftUpperLeg", v(0.4, 0.04, 0.07), v(0.02, -0.52, -0.455), BONE, FABRIC)
	if not worn.boots then -- and a pad strapped over the other
		on("RightLowerLeg", v(0.66, 0.5, 0.16), v(0, 0.4, -0.47), HIDE, LEATHER)
		on("RightLowerLeg", v(0.46, 0.26, 0.08), v(0, 0.42, -0.56), pale(HIDE, 0.12), LEATHER)
		on("RightLowerLeg", v(0.86, 0.1, 0.92), v(0, 0.3, 0), dark(HIDE, 0.25), LEATHER)
	end
	both(on, "UpperLeg", v(0.1, 0.48, 0.54), v(0.44, -0.12, 0), dark(outfit.legs, 0.1), FABRIC) -- pockets
	both(on, "UpperLeg", v(0.13, 0.14, 0.58), v(0.44, 0.08, 0), dark(outfit.legs, 0.26), FABRIC)
	both(on, "LowerLeg", v(0.9, 0.18, 0.96), v(0, -0.02, 0), dark(outfit.legs, 0.22), FABRIC) -- tucked in
	both(on, "LowerLeg", v(0.87, 0.1, 0.93), v(0, -0.15, 0), BONE, FABRIC)
	both(on, "Foot", v(0.93, 0.26, 0.4), v(0, 0.01, -0.45), dark(HIDE, 0.2), LEATHER) -- toe caps
	both(on, "Foot", v(0.94, 0.12, 0.2), v(0, 0.12, 0.16), dark(HIDE, 0.3), LEATHER)
	both(on, "Foot", v(0.08, 0.16, 0.16), v(0.46, 0.12, 0.16), rgb(150, 122, 74), METAL)
	if not worn.gloves then -- a watch on one wrist, a wrap on the other
		on("LeftHand", v(0.75, 0.11, 0.85), v(0, 0.17, 0), HIDE, LEATHER)
		on("LeftHand", v(0.08, 0.22, 0.28), v(-0.38, 0.17, 0), STEEL, METAL)
		on("RightHand", v(0.75, 0.16, 0.85), v(0, 0.15, 0), accent, FABRIC)
	end
	both(on, "LowerLeg", v(0.9, 0.36, 0.96), v(0, -0.36, 0), dark(HIDE, 0.06), LEATHER) -- boot tops
	both(on, "Foot", v(0.96, 0.14, 1.34), v(0, -0.14, -0.01), rgb(58, 52, 46), M.Rubber)
	both(on, "Foot", v(0.44, 0.08, 0.5), v(0, 0.2, -0.16), rgb(146, 126, 96), FABRIC) -- laces
	local palm = if worn.gloves then HIDE else skin
	for i = 0, 3 do -- fingers closed round whatever is held, which runs front to back through the fist
		both(on, "Hand", v(0.76, 0.24, 0.17), v(0.01, -0.14, -0.3 + i * 0.2), if i % 2 == 0 then palm else dark(palm, 0.07), if worn.gloves then LEATHER else SKIN)
	end
	both(on, "Hand", v(0.18, 0.26, 0.42), v(-0.33, 0.1, -0.22), dark(palm, 0.05), if worn.gloves then LEATHER else SKIN) -- thumb
	belt(on)
	outfit.wear(on, dye)
	outfit.trim(on, accent)
	face(on, look, skin, hair)
	hairdo(on, look.hair, hair, worn.head ~= nil or look.hat >= 2 and look.hat <= 4)
	if not worn.head then
		headwear(on, look.hat, dye)
	end
	for slot, shape in ARMOR do
		local stack = worn[slot]
		local item = stack and Items.ALL[stack.id]
		if item and item.armorSet then
			shape(on, item.armorSet, (item.tint or STEEL):Lerp(rgb(112, 104, 92), 0.42)) -- faded like everything else
		end
	end
	model:SetAttribute("Dressed", (model:GetAttribute("Dressed") or 0) + 1) -- the first-person arms copy the sleeves again
end

return Survivor
