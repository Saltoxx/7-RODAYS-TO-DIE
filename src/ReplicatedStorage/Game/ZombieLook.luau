--!strict
-- The blocky dead: the survivor's own body, gone grey, with no blood on it. Used unless ServerStorage's BlockyZombies attribute is false.
local Survivor = require(script.Parent:WaitForChild("Survivor"))
local ZData = require(script.Parent:WaitForChild("Zombies"))
local ZombieLook = {}

local v, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local CLOTH, HIDE, SKIN, METAL = M.Fabric, M.Leather, M.SmoothPlastic, M.Metal
local SOIL, LEATHER, TOOTH, PIT, STRAW = rgb(74, 62, 48), rgb(82, 66, 52), rgb(196, 186, 158), rgb(34, 32, 30), rgb(150, 126, 82)
local BLACK = Color3.new(0.06, 0.05, 0.04)

local function dark(c: Color3, by: number): Color3
	return c:Lerp(BLACK, by)
end
local function tilt(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

type Dress = (on: Survivor.On, skin: Color3, shirt: Color3, pants: Color3) -> ()
local function both(on: Survivor.On, limb: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?)
	on("Right" .. limb, size, at, color, material, turn)
	on("Left" .. limb, size, at * v(-1, 1, 1), color, material, if turn then turn:Inverse() else nil)
end

-- Sunken sockets, clouded eyes that do not match, and a jaw that hangs. `gape` is how far it hangs.
local function face(on: Survivor.On, skin: Color3, gape: number)
	for _, s in { -1, 1 } do
		on("Head", v(0.4, 0.34, 0.04), v(0.28 * s, 0.06, -0.6), dark(skin, 0.62), SKIN)
		on("Head", v(0.2, if s == 1 then 0.18 else 0.12, 0.05), v(0.27 * s, 0.05, -0.615), rgb(190, 180, 124), M.Neon) -- seen in the dark before the rest of them
		on("Head", v(0.06, 0.08, 0.05), v(0.25 * s, 0.04, -0.63), rgb(120, 116, 92), SKIN)
		on("Head", v(0.42, 0.11, 0.1), v(0.28 * s, 0.27, -0.61), dark(skin, 0.22), SKIN, tilt(0, 0, 12 * s))
		on("Head", v(0.05, 0.3, 0.3), v(0.61 * s, -0.24, -0.38), dark(skin, 0.36), SKIN) -- hollow cheeks
		on("Head", v(0.1, 0.28, 0.24), v(0.65 * s, 0, 0.04), dark(skin, 0.14), SKIN)
	end
	on("Head", v(0.17, 0.2, 0.08), v(0, -0.1, -0.62), dark(skin, 0.3), SKIN)
	on("Head", v(0.66, 0.16 + gape, 0.05), v(0, -0.36 - gape / 2, -0.6), PIT, SKIN)
	on("Head", v(0.78, 0.18, 0.5), v(0.03, -0.52 - gape, -0.42), dark(skin, 0.12), SKIN, tilt(0, 0, 4))
	for i, x in { -0.2, 0.02, 0.21 } do
		on("Head", v(0.1, 0.09, 0.05), v(x, -0.32, -0.625), TOOTH, SKIN)
		if i ~= 2 then
			on("Head", v(0.1, 0.08, 0.05), v(x, -0.42 - gape, -0.68), TOOTH, SKIN)
		end
	end
end

-- What months outdoors do to anybody: a sleeve gone, hems in strips, mud to the knee and one bare foot.
local function ruin(on: Survivor.On, skin: Color3, shirt: Color3, pants: Color3)
	on("RightUpperArm", v(0.88, 0.62, 0.92), v(0, 0.28, 0), shirt, CLOTH)
	on("RightUpperArm", v(0.3, 0.42, 0.06), v(0.12, -0.12, -0.45), dark(shirt, 0.2), CLOTH, tilt(8, 0, 10))
	on("RightLowerArm", v(0.78, 0.2, 0.82), v(0, 0.1, 0), dark(skin, 0.24), SKIN)
	on("LeftUpperArm", v(0.88, 1.16, 0.92), v(0, 0.02, 0), shirt, CLOTH)
	on("LeftLowerArm", v(0.84, 0.5, 0.88), v(0, 0.3, 0), dark(shirt, 0.14), CLOTH)
	on("LeftLowerArm", v(0.34, 0.4, 0.06), v(-0.1, -0.08, -0.42), dark(shirt, 0.24), CLOTH, tilt(6, 0, -12))
	both(on, "UpperLeg", v(0.88, 0.3, 0.94), v(0, 0.46, 0), dark(pants, 0.16), CLOTH)
	on("RightLowerLeg", v(0.86, 0.5, 0.92), v(0, 0.34, 0), pants, CLOTH)
	on("RightLowerLeg", v(0.36, 0.34, 0.06), v(0.14, 0.02, -0.46), dark(pants, 0.2), CLOTH, tilt(6, 0, 9))
	on("LeftLowerLeg", v(0.86, 0.94, 0.92), v(0, 0.12, 0), pants:Lerp(SOIL, 0.45), CLOTH)
	on("LeftUpperLeg", v(0.46, 0.34, 0.05), v(-0.04, -0.3, -0.45), dark(skin, 0.1), SKIN, tilt(0, 0, 8)) -- through at the knee
	on("LeftFoot", v(0.94, 0.46, 1.3), v(0, 0.02, 0), LEATHER, HIDE)
	on("LeftFoot", v(0.96, 0.12, 1.34), v(0, -0.16, 0), PIT, M.Rubber)
	for _, x in { -0.26, 0, 0.26 } do
		on("RightFoot", v(0.2, 0.2, 0.18), v(x, -0.08, -0.66), skin:Lerp(SOIL, 0.6), SKIN)
	end
	for _, side in { "Right", "Left" } do
		for i = -1, 1 do -- fingers held like hooks
			on(side .. "Hand", v(0.18, 0.4, 0.2), v(0.24 * i, -0.3, -0.24), dark(skin, 0.16 + 0.05 * i), SKIN, tilt(-24, 0, 0))
		end
	end
end

local function thinHair(on: Survivor.On, c: Color3, long: number)
	on("Head", v(1.3, 0.2, 1.26), v(0, 0.62, 0.03), c, CLOTH)
	on("Head", v(1.3, 0.6 + long, 0.2), v(0, 0.3 - long / 2, 0.58), dark(c, 0.14), CLOTH)
	on("Head", v(0.14, 0.4 + long, 0.6), v(-0.64, 0.32 - long / 2, 0.18), c, CLOTH)
	on("Head", v(0.42, 0.44, 0.1), v(-0.34, 0.42, -0.62), dark(c, 0.1), CLOTH, tilt(0, 0, 12))
end

local DRESS: { [string]: Dress } = {
	drifter = function(on, skin, shirt, pants)
		face(on, skin, 0.06)
		thinHair(on, rgb(70, 60, 50), 0.4)
		on("UpperTorso", v(1.94, 0.5, 1.14), v(0, -0.56, 0), dark(shirt, 0.16), CLOTH)
		on("UpperTorso", v(0.5, 1.3, 0.12), v(0.62, 0.06, -0.53), dark(shirt, 0.2), CLOTH)
		on("UpperTorso", v(0.5, 1.5, 0.12), v(-0.62, -0.06, -0.53), dark(shirt, 0.2), CLOTH)
		on("UpperTorso", v(1.3, 0.3, 1.2), v(0, 0.8, 0), rgb(124, 84, 58), CLOTH)
		on("UpperTorso", v(0.34, 0.9, 0.1), v(-0.2, 0.3, -0.62), rgb(112, 74, 52), CLOTH, tilt(0, 0, -6))
		on("UpperTorso", v(1.7, 0.46, 0.46), v(0, 0.5, 0.76), STRAW, CLOTH, tilt(0, 0, 10)) -- the bedroll he set out with
		on("LowerTorso", v(0.6, 0.6, 0.08), v(0.4, -0.34, -0.5), dark(shirt, 0.26), CLOTH, tilt(4, 0, 6))
	end,
	farmer = function(on, skin, shirt, pants)
		face(on, skin, 0.08)
		on("Head", v(2.3, 0.1, 2.2), v(0.04, 0.42, 0), STRAW, CLOTH, tilt(-5, 0, 7))
		on("Head", v(1.34, 0.44, 1.3), v(0, 0.66, 0.02), dark(STRAW, 0.08), CLOTH, tilt(0, 0, 4))
		on("Head", v(1.38, 0.14, 1.34), v(0, 0.52, 0.02), rgb(108, 58, 44), CLOTH, tilt(0, 0, 4))
		on("UpperTorso", v(1.3, 0.96, 0.14), v(0, -0.24, -0.54), pants, CLOTH)
		on("UpperTorso", v(0.56, 0.36, 0.08), v(0.1, -0.1, -0.64), dark(pants, 0.2), CLOTH)
		on("UpperTorso", v(1.94, 0.5, 1.12), v(0, -0.58, 0.02), pants, CLOTH)
		on("UpperTorso", v(0.26, 1.64, 1.14), v(0.5, 0.02, 0), dark(pants, 0.14), CLOTH)
		on("UpperTorso", v(0.24, 0.9, 0.08), v(-0.62, -0.42, -0.66), dark(pants, 0.14), CLOTH, tilt(0, 0, -22)) -- the strap that gave out
		for _, y in { 0.5, 0.2 } do
			on("UpperTorso", v(1.83, 0.09, 1.03), v(0, y, 0), dark(shirt, 0.4), CLOTH)
		end
		on("LeftUpperArm", v(0.91, 0.1, 0.95), v(0, 0.1, 0), dark(shirt, 0.4), CLOTH)
	end,
	neighbor = function(on, skin, shirt, pants)
		face(on, skin, 0.1)
		thinHair(on, rgb(96, 74, 50), 0)
		on("Head", v(1.33, 0.18, 1.29), v(0, 0.42, 0), rgb(150, 82, 58), CLOTH)
		on("UpperTorso", v(0.08, 1.5, 0.06), v(0, 0, -0.52), rgb(170, 166, 150), METAL)
		on("UpperTorso", v(1.86, 0.2, 1.06), v(0, 0.22, 0), rgb(150, 82, 58), CLOTH)
		on("UpperTorso", v(1.2, 0.24, 1.14), v(0, 0.8, 0), dark(shirt, 0.16), CLOTH)
		on("UpperTorso", v(1.88, 0.24, 1.08), v(0, -0.68, 0), dark(shirt, 0.24), CLOTH)
		on("LeftUpperArm", v(0.05, 1.1, 0.24), v(-0.46, 0, 0), rgb(186, 180, 160), CLOTH)
		both(on, "UpperLeg", v(0.05, 1.1, 0.22), v(0.45, 0, 0), rgb(186, 180, 160), CLOTH)
	end,
	bloater = function(on, skin, shirt, pants)
		face(on, skin, 0.05)
		on("Head", v(1.36, 0.4, 1.1), v(0, -0.62, -0.14), dark(skin, 0.08), SKIN)
		on("UpperTorso", v(2.3, 1.2, 1.7), v(0, -0.34, -0.2), skin, SKIN)
		on("UpperTorso", v(1.9, 0.8, 0.4), v(0, -0.42, -1.12), dark(skin, 0.06), SKIN)
		on("UpperTorso", v(0.16, 0.16, 0.06), v(0, -0.5, -1.32), dark(skin, 0.44), SKIN)
		on("UpperTorso", v(2.06, 0.74, 1.3), v(0, 0.5, 0), shirt, CLOTH) -- the shirt stopped meeting in the middle
		on("UpperTorso", v(0.5, 0.94, 1.78), v(0.94, -0.2, -0.18), dark(shirt, 0.1), CLOTH)
		on("UpperTorso", v(0.5, 0.94, 1.78), v(-0.94, -0.2, -0.18), dark(shirt, 0.1), CLOTH)
		for _, s in { -1, 1 } do
			on("UpperTorso", v(0.18, 1.1, 0.08), v(0.52 * s, -0.12, -1.1), rgb(116, 66, 48), HIDE)
		end
		on("LowerTorso", v(2.1, 0.5, 1.6), v(0, 0, -0.12), pants, CLOTH)
		both(on, "UpperLeg", v(1.12, 1.1, 1.24), v(0.05, 0.08, 0), pants, CLOTH)
		both(on, "UpperArm", v(1.1, 0.9, 1.14), v(0.06, 0.1, 0), dark(skin, 0.05), SKIN)
	end,
	cop = function(on, skin, shirt, pants)
		face(on, skin, 0.07)
		on("Head", v(1.5, 0.3, 1.46), v(0.03, 0.72, 0), shirt, CLOTH, tilt(0, 0, 5))
		on("Head", v(1.32, 0.2, 1.28), v(0, 0.5, 0), dark(shirt, 0.4), CLOTH, tilt(0, 0, 5))
		on("Head", v(1.1, 0.07, 0.46), v(0, 0.4, -0.8), PIT, HIDE, tilt(10, 0, 5))
		on("Head", v(0.24, 0.24, 0.06), v(0, 0.7, -0.75), rgb(168, 148, 92), METAL)
		on("UpperTorso", v(2, 0.7, 1.2), v(0, 0.46, 0), shirt, CLOTH)
		on("UpperTorso", v(0.22, 0.24, 0.05), v(-0.5, 0.46, -0.63), rgb(168, 148, 92), METAL)
		on("UpperTorso", v(0.2, 0.7, 0.05), v(0.06, 0.4, -0.63), PIT, CLOTH, tilt(0, 0, 8))
		on("LowerTorso", v(1.9, 0.26, 1.14), v(0, 0.1, 0), PIT, HIDE)
		on("LowerTorso", v(0.3, 0.44, 0.4), v(0.94, -0.06, 0), LEATHER, HIDE)
		on("LowerTorso", v(0.24, 0.3, 0.22), v(-0.5, 0.08, -0.6), dark(LEATHER, 0.3), HIDE)
		on("UpperTorso", v(0.24, 0.5, 0.2), v(0.62, 0.5, -0.66), PIT, METAL)
	end,
	spider = function(on, skin, shirt, pants)
		face(on, skin, 0.14)
		on("Head", v(1.0, 0.16, 0.5), v(0, 0.64, 0.34), dark(skin, 0.3), CLOTH)
		for i = 0, 4 do -- a back that has bent the wrong way for too long
			on("UpperTorso", v(0.26, 0.18, 0.26), v(0, 0.66 - 0.32 * i, 0.58), dark(skin, 0.18), SKIN, tilt(-18, 0, 0))
		end
		for _, y in { 0.1, -0.16, -0.42 } do
			on("UpperTorso", v(1.5, 0.1, 0.06), v(0, y, -0.51), dark(skin, 0.28), SKIN)
		end
		on("UpperTorso", v(0.62, 1.66, 1.1), v(-0.62, 0, 0), shirt, CLOTH)
		on("UpperTorso", v(0.5, 0.6, 0.08), v(-0.2, 0.44, -0.55), dark(shirt, 0.16), CLOTH, tilt(0, 0, 24))
		both(on, "LowerArm", v(0.86, 0.42, 0.9), v(0, -0.26, 0), STRAW, CLOTH)
		both(on, "Hand", v(0.14, 0.62, 0.16), v(0.2, -0.46, -0.3), dark(skin, 0.4), SKIN, tilt(-30, 0, 0))
		on("LowerTorso", v(0.7, 0.7, 0.08), v(-0.3, -0.4, -0.5), dark(shirt, 0.24), CLOTH, tilt(5, 0, -5))
	end,
	screamer = function(on, skin, shirt, pants)
		face(on, skin, 0.3)
		local hair = rgb(58, 56, 56)
		on("Head", v(1.34, 0.24, 1.3), v(0, 0.64, 0.02), hair, CLOTH)
		on("Head", v(1.34, 1.9, 0.24), v(0, -0.26, 0.6), dark(hair, 0.16), CLOTH)
		for _, s in { -1, 1 } do
			on("Head", v(0.16, 1.8, 0.86), v(0.68 * s, -0.24, 0.12), hair, CLOTH)
			on("Head", v(0.26, 1.1, 0.1), v(0.55 * s, 0, -0.64), dark(hair, 0.1), CLOTH, tilt(0, 0, 3 * s))
		end
		on("UpperTorso", v(1.88, 1.64, 1.08), v(0, 0, 0), shirt, CLOTH)
		on("UpperTorso", v(1.92, 0.14, 1.12), v(0, -0.4, 0), dark(shirt, 0.24), CLOTH)
		on("LowerTorso", v(2, 0.7, 1.3), v(0, -0.1, 0), dark(shirt, 0.06), CLOTH)
		for i, x in { -0.72, -0.24, 0.26, 0.74 } do -- the hem, in ribbons
			on("LowerTorso", v(0.46, 0.8 + 0.12 * (i % 3), 0.08), v(x, -0.78, -0.6), dark(shirt, 0.1 + 0.06 * (i % 2)), CLOTH, tilt(5, 0, 3 * (i - 2)))
			on("LowerTorso", v(0.46, 0.9 - 0.1 * (i % 3), 0.08), v(x, -0.78, 0.6), dark(shirt, 0.16), CLOTH, tilt(-5, 0, 0))
		end
	end,
	demolisher = function(on, skin, shirt, pants)
		face(on, skin, 0.04)
		on("Head", v(1.5, 0.66, 1.5), v(0, 0.52, 0.03), shirt, METAL)
		on("Head", v(1.54, 0.12, 1.54), v(0, 0.24, 0.03), rgb(168, 134, 62), METAL)
		on("Head", v(1.36, 0.36, 0.1), v(0.02, 0.5, -0.76), rgb(96, 108, 104), M.Glass, tilt(-14, 0, 3))
		on("UpperTorso", v(2.3, 1.5, 1.4), v(0, 0.06, 0), dark(shirt, 0.1), CLOTH)
		on("UpperTorso", v(1.7, 1, 0.2), v(0, 0.12, -0.72), rgb(118, 112, 96), METAL)
		on("UpperTorso", v(1.74, 0.18, 0.22), v(0, -0.2, -0.72), rgb(168, 134, 62), METAL)
		on("UpperTorso", v(2.34, 0.14, 1.44), v(0, -0.6, 0), LEATHER, HIDE)
		on("UpperTorso", v(1.3, 0.5, 1.3), v(0, 0.86, 0), dark(shirt, 0.24), CLOTH)
		both(on, "UpperArm", v(1.3, 0.6, 1.3), v(0.12, 0.42, 0), rgb(118, 112, 96), METAL, tilt(0, 0, -8))
		both(on, "UpperArm", v(1.1, 0.7, 1.1), v(0.06, -0.1, 0), dark(shirt, 0.2), CLOTH)
		both(on, "LowerArm", v(1.04, 0.72, 1.06), v(0, 0.04, 0), dark(shirt, 0.08), METAL)
		both(on, "UpperLeg", v(1.04, 1, 1.12), v(0, 0.04, 0), dark(pants, 0.06), CLOTH)
		both(on, "LowerLeg", v(0.98, 0.7, 0.3), v(0, 0.1, -0.48), rgb(118, 112, 96), METAL)
		on("LowerTorso", v(2, 0.4, 1.3), v(0, 0.04, 0), LEATHER, HIDE)
		on("LowerTorso", v(0.9, 0.8, 0.12), v(0, -0.4, -0.66), dark(shirt, 0.14), CLOTH)
	end,
}

function ZombieLook.build(spec: ZData.Spec): Model
	local model = Survivor.body(true)
	model.Name = spec.model
	-- The profiles are tuned for smooth bodies; flat blocks need warmer skin and cloth the sun has been at.
	local skin = spec.profile.skin:Lerp(rgb(132, 126, 88), 0.5)
	local shirt, pants = spec.profile.shirt:Lerp(rgb(150, 140, 118), 0.24), spec.profile.pants:Lerp(rgb(132, 122, 102), 0.24)
	local bare = spec.id == "bloater" or spec.id == "spider"
	for _, limb in model:GetChildren() do
		if limb:IsA("BasePart") then
			local name = limb.Name
			local torso, leg = name:find("Torso"), name:find("Leg")
			limb.Color = if name == "LowerTorso" or name:find("UpperLeg") then pants elseif torso and not bare then shirt elseif name:find("Foot") or name:find("LowerLeg") then skin:Lerp(SOIL, 0.4) else skin
			limb.Material = if (torso and not bare) or leg then CLOTH else SKIN
		end
	end
	local on = Survivor.wearer(model, true)
	if spec.id ~= "bloater" and spec.id ~= "demolisher" then
		ruin(on, skin, shirt, pants)
	else
		both(on, "Foot", v(0.98, 0.48, 1.34), v(0, 0.02, 0), LEATHER, HIDE)
		both(on, "Foot", v(1, 0.12, 1.38), v(0, -0.16, 0), PIT, M.Rubber)
		both(on, "LowerLeg", v(0.96, 0.4, 1.02), v(0, -0.34, 0), dark(LEATHER, 0.14), HIDE)
	end
	DRESS[spec.id](on, skin, shirt, pants)
	local mould = skin:Lerp(rgb(84, 98, 62), 0.6)
	on("Head", v(0.44, 0.34, 0.03), v(0.44, 0.44, -0.6), mould, SKIN, tilt(0, 0, 14))
	on("Head", v(0.03, 0.5, 0.44), v(0.62, -0.12, 0.3), mould, SKIN, tilt(16, 0, 0))
	on("RightUpperArm", v(0.84, 0.24, 0.88), v(0, -0.4, 0), skin:Lerp(mould, 0.6), SKIN)
	on("LeftLowerArm", v(0.42, 0.3, 0.03), v(0.1, -0.3, -0.4), mould, SKIN, tilt(0, 0, 20))
	model:ScaleTo(spec.scale)
	return model
end

-- No two alike: everybody's clothes have faded or soaked up something different, and so has their skin.
local STAINS = { rgb(150, 118, 78), rgb(92, 104, 78), rgb(104, 112, 124), rgb(136, 92, 74), rgb(168, 156, 128), rgb(62, 58, 56) }
function ZombieLook.vary(model: Model, r: Random)
	local stain, much = STAINS[r:NextInteger(1, #STAINS)], r:NextNumber(0.1, 0.45)
	local pallor, sick = if r:NextNumber() < 0.5 then rgb(176, 166, 136) else rgb(96, 112, 88), r:NextNumber(0, 0.35)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Material == CLOTH then
				d.Color = d.Color:Lerp(stain, much)
			elseif d.Material == SKIN and d.Color.G > 0.3 and d.Color.G < 0.75 then -- not the eyes, the teeth or the dark of the mouth
				d.Color = d.Color:Lerp(pallor, sick)
			end
		end
	end
end

return ZombieLook
