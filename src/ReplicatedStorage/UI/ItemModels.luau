--!strict
-- Item pictures are small 3D models shown in ViewportFrames, built from parts with real materials.
-- shortcut: stand-ins made of parts, swap in the finished models once the model increment is done.
local M = Enum.Material
local rgb = Color3.fromRGB
local v = Vector3.new

local OAK, DARK_OAK, PALE = rgb(168, 124, 80), rgb(104, 72, 46), rgb(214, 178, 128)
local STEEL, BRIGHT, IRON, RUST = rgb(168, 168, 166), rgb(226, 226, 222), rgb(98, 98, 98), rgb(170, 112, 78)
local LINEN, BLOOD, BLACK = rgb(222, 212, 188), rgb(136, 26, 22), rgb(26, 25, 24)

type Piece = { any }
-- turn is in degrees
local function cf(at: Vector3, turn: Vector3?): CFrame
	local r = turn or Vector3.zero
	return CFrame.new(at) * CFrame.fromOrientation(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
end
-- A frame at the middle of a-b whose up axis runs from a to b.
local function along(a: Vector3, b: Vector3): CFrame
	local up = (b - a).Unit
	local side = if math.abs(up.Z) > 0.9 then Vector3.xAxis else Vector3.zAxis
	local right = up:Cross(side).Unit
	return CFrame.fromMatrix((a + b) / 2, right, up)
end
local LAY = CFrame.Angles(0, 0, math.pi / 2)

local function block(size: Vector3, where: CFrame, material: Enum.Material, color: Color3, clear: number?): Piece
	return { "Block", size, where, material, color, clear }
end
local function wedge(size: Vector3, where: CFrame, material: Enum.Material, color: Color3): Piece
	return { "Wedge", size, where, material, color }
end
local function ball(width: number, at: Vector3, material: Enum.Material, color: Color3): Piece
	return { "Ball", v(width, width, width), CFrame.new(at), material, color }
end
local function stick(a: Vector3, b: Vector3, width: number, material: Enum.Material, color: Color3, clear: number?): Piece
	return { "Cylinder", v((b - a).Magnitude, width, width), along(a, b) * LAY, material, color, clear }
end
-- Upright disc or tube from height low to high
local function tube(low: number, high: number, width: number, material: Enum.Material, color: Color3, clear: number?): Piece
	return stick(v(0, low, 0), v(0, high, 0), width, material, color, clear)
end
-- Two wedges back to back: a sharpened point standing on where
local function point(list: { Piece }, where: CFrame, width: number, height: number, depth: number, material: Enum.Material, color: Color3)
	for _, side in { -1, 1 } do
		table.insert(list, wedge(v(depth, height, width / 2), where * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0), material, color))
	end
end

-- A ragged worn spot: three thin turned scraps lying on where (its Z faces out)
local function chips(list: { Piece }, where: CFrame, size: number, material: Enum.Material, color: Color3)
	for i, s in { { 0, 0, 1, 0.6, 20 }, { 0.35, 0.3, 0.6, 0.5, 65 }, { -0.4, -0.25, 0.55, 0.35, -30 } } do
		table.insert(list, block(v(s[3] * size, s[4] * size, 0.05 + i * 0.006), where * CFrame.new(s[1] * size, s[2] * size, 0) * CFrame.Angles(0, 0, math.rad(s[5] + where.Position.Magnitude * 140)), material, color))
	end
end

local function wood(): { Piece }
	local list = {}
	for _, p in {
		{ v(0, 0, -0.75), 3, rgb(176, 132, 86), 4.4 }, { v(0.25, 0, 0.62), -2, rgb(198, 154, 102), 4.1 },
		{ v(-0.1, 0.36, -0.1), 14, rgb(190, 146, 96), 4.3 }, { v(0.05, 0.72, 0.05), -9, rgb(216, 176, 122), 4.2 },
	} do
		local where = cf(p[1], v(0, p[2], 0))
		local long = p[4]
		table.insert(list, block(v(long, 0.3, 1.25), where, M.Wood, p[3]))
		table.insert(list, block(v(0.05, 0.27, 1.2), where * CFrame.new(-long / 2, 0, 0), M.WoodPlanks, rgb(236, 206, 156)))
		-- dirty underside and nail holes
		table.insert(list, block(v(long - 0.04, 0.08, 1.27), where * CFrame.new(0, -0.13, 0), M.Wood, rgb(92, 66, 44)))
		for _, x in { -1.75, 1.7 } do
			table.insert(list, { "Cylinder", v(0.32, 0.17, 0.17), where * CFrame.new(x, 0, 0.3) * LAY, M.SmoothPlastic, rgb(44, 30, 22) })
		end
	end
	local top = cf(v(0.05, 0.88, 0.05), v(0, -9, 0))
	table.insert(list, { "Cylinder", v(0.02, 0.42, 0.42), top * CFrame.new(0.35, 0, -0.2) * LAY, M.Wood, rgb(120, 78, 48) })
	table.insert(list, block(v(1.7, 0.02, 0.05), top * CFrame.new(-1.2, 0, -0.35), M.Wood, rgb(96, 66, 42)))
	table.insert(list, stick(v(1.7, 0.8, -0.65), v(1.78, 1.25, -0.72), 0.13, M.CorrodedMetal, RUST))
	return list
end

-- A broken cinder block: the holes and the snapped end say concrete at any size.
local function stone(): { Piece }
	local pale, mid, deep = rgb(242, 236, 222), rgb(206, 199, 186), rgb(140, 134, 124)
	local where = cf(v(-0.1, 0.25, -0.2), v(0, 24, -9))
	local list = {
		block(v(3, 1.35, 0.34), where * CFrame.new(-0.1, 0, 0.62), M.Concrete, pale),
		block(v(2.5, 1.35, 0.34), where * CFrame.new(-0.35, 0, -0.62), M.Concrete, mid),
		block(v(0.36, 1.35, 1.1), where * CFrame.new(-1.42, 0, 0), M.Concrete, pale),
		block(v(0.36, 1.33, 1.1), where * CFrame.new(-0.1, 0, 0), M.Concrete, pale),
		block(v(2.5, 0.1, 1), where * CFrame.new(-0.4, -0.35, 0), M.Slate, rgb(38, 36, 33)),
		-- snapped end
		block(v(0.5, 0.75, 0.36), where * CFrame.new(1.4, -0.28, 0.61) * CFrame.Angles(0, 0, 0.5), M.Slate, mid),
		block(v(0.55, 0.6, 0.38), where * CFrame.new(0.95, 0.2, -0.6) * CFrame.Angles(0, 0, 0.7), M.Slate, mid),
		block(v(0.4, 0.45, 0.4), where * CFrame.new(1.25, 0.42, 0.6) * CFrame.Angles(0.3, 0, 0.8), M.Slate, deep),
		-- loose lumps
		block(v(1.15, 0.85, 0.9), cf(v(1.15, -0.45, 1.25), v(14, 35, 18)), M.Concrete, pale),
		block(v(0.95, 0.8, 0.95), cf(v(1.25, -0.5, 1.2), v(40, 70, 10)), M.Slate, mid),
		block(v(0.8, 0.55, 0.65), cf(v(-0.55, -0.62, 1.5), v(20, 50, 24)), M.Concrete, pale),
		block(v(0.62, 0.6, 0.72), cf(v(-0.5, -0.66, 1.5), v(48, 15, 10)), M.Slate, mid),
		block(v(0.4, 0.3, 0.35), cf(v(0.3, -0.72, 1.75), v(10, 20, 30)), M.Slate, pale),
		block(v(0.45, 0.3, 0.35), cf(v(-1.5, -0.7, 1.2), v(0, 60, 12)), M.Slate, deep),
		block(v(0.85, 0.95, 0.8), cf(v(1.1, -0.4, 1.2), v(-24, 12, 48)), M.Slate, pale:Lerp(mid, 0.5)),
		-- bent bar
		stick(v(0.5, -0.1, -0.2), v(1.75, 0.55, -0.35), 0.15, M.CorrodedMetal, rgb(190, 104, 62)),
		stick(v(1.72, 0.52, -0.35), v(2.05, 1.25, -0.4), 0.15, M.CorrodedMetal, rgb(190, 104, 62)),
	}
	chips(list, where * CFrame.new(-0.9, 0.42, 0.79), 0.5, M.Slate, deep)
	chips(list, where * CFrame.new(0.55, -0.4, 0.79), 0.45, M.Slate, mid)
	return list
end

local function scrap(): { Piece }
	local orange, light = rgb(214, 122, 72), rgb(204, 202, 196)
	-- angle iron lying across the back
	local iron = cf(v(0.1, 0.35, -0.5), v(0, 12, 33))
	local list = {
		block(v(4.1, 0.62, 0.14), iron, M.CorrodedMetal, light),
		block(v(4.1, 0.14, 0.62), iron * CFrame.new(0, -0.3, 0.26), M.CorrodedMetal, IRON),
		-- elbow pipe
		stick(v(-1.75, 1.15, 0), v(0.9, -0.55, 0.25), 0.6, M.CorrodedMetal, orange),
		{ "Ball", v(0.66, 0.66, 0.66), cf(v(0.9, -0.55, 0.25)), M.CorrodedMetal, orange },
		stick(v(0.9, -0.55, 0.25), v(1.95, -0.35, 0.5), 0.6, M.CorrodedMetal, orange),
		stick(v(-1.88, 1.23, -0.01), v(-1.5, 0.99, 0.03), 0.86, M.CorrodedMetal, light),
		stick(v(1.7, -0.4, 0.44), v(2.02, -0.34, 0.52), 0.86, M.CorrodedMetal, light),
		stick(v(1.98, -0.345, 0.507), v(2.06, -0.33, 0.52), 0.5, M.SmoothPlastic, BLACK),
	}
	for _, x in { -1.6, 1.55 } do
		table.insert(list, { "Cylinder", v(0.18, 0.24, 0.24), iron * CFrame.new(x, 0.04, 0) * CFrame.Angles(0, math.pi / 2, 0), M.SmoothPlastic, BLACK })
	end
	local gear = cf(v(-0.6, -0.62, 0.85), v(76, 12, 0))
	table.insert(list, { "Cylinder", v(0.36, 1.45, 1.45), gear * LAY, M.CorrodedMetal, light })
	table.insert(list, { "Cylinder", v(0.4, 1, 1), gear * LAY, M.CorrodedMetal, rgb(150, 88, 56) })
	table.insert(list, { "Cylinder", v(0.48, 0.58, 0.58), gear * LAY, M.Metal, BRIGHT })
	table.insert(list, { "Cylinder", v(0.52, 0.34, 0.34), gear * LAY, M.SmoothPlastic, BLACK })
	for i = 0, 8 do
		table.insert(list, block(v(0.36, 0.34, 0.3), gear * CFrame.Angles(0, i * math.pi / 4.5, 0) * CFrame.new(0.82, 0, 0), M.CorrodedMetal, light))
	end
	return list
end

-- Folded rags: every layer ends in a round fold at the front, with one torn strip hanging over.
local function cloth(): { Piece }
	local list = {}
	for i, r in {
		{ 3, 3, 2.3, rgb(112, 118, 92) }, { 1, 2.95, 2.2, rgb(132, 138, 108) },
		{ -7, 2.75, 2.2, rgb(214, 200, 168) }, { -4, 2.8, 2.1, rgb(226, 214, 184) },
		{ 8, 2.6, 2, rgb(152, 72, 56) }, { 12, 2.5, 1.95, rgb(172, 86, 66) },
	} do
		local w, deep, color = r[2], r[3], r[4]
		local where = cf(v((i % 3 - 1) * 0.06, i * 0.29, 0), v(0, r[1], (i % 2) * 2 - 1))
		table.insert(list, block(v(w, 0.2, deep), where, M.Fabric, color))
		table.insert(list, { "Cylinder", v(w - 0.03, 0.33, 0.33), where * CFrame.new(0, 0, deep / 2), M.Fabric, color })
		-- the open side shows the edge of each layer
		table.insert(list, block(v(0.05, 0.07, deep), where * CFrame.new(w / 2, 0.02, 0), M.Fabric, color:Lerp(BLACK, 0.45)))
	end
	-- hanging strip with a ragged end
	local strip, shade = rgb(232, 222, 196), rgb(196, 184, 156)
	local path = { v(-0.75, 1.93, -0.6), v(-0.68, 1.97, 0.3), v(-0.6, 1.88, 1.12), v(-0.52, 1.4, 1.42), v(-0.42, 0.75, 1.5), v(-0.36, 0.3, 1.62) }
	for k = 1, #path - 1 do
		local seg = along(path[k], path[k + 1])
		table.insert(list, block(v(0.82, (path[k + 1] - path[k]).Magnitude + 0.06, 0.09), CFrame.fromMatrix(seg.Position, Vector3.xAxis, seg.UpVector), M.Fabric, if k % 2 == 0 then shade else strip))
	end
	for k, x in { -0.66, -0.36, -0.06 } do
		point(list, cf(v(x, 0.34, 1.62), v(0, 0, 180)), 0.28, if k == 2 then 0.5 else 0.26, 0.09, M.Fabric, strip)
	end
	-- dried stain
	for _, spot in { { 0.55, 0.1, 0.75 }, { 0.8, 0.4, 0.4 }, { 0.3, 0.42, 0.36 } } do
		table.insert(list, stick(v(spot[1], 1.8, spot[2]), v(spot[1], 1.875, spot[2]), spot[3], M.Fabric, rgb(92, 36, 28)))
	end
	return list
end

local function bandage(): { Piece }
	local list = {}
	local gauze, shade = rgb(228, 220, 198), rgb(176, 166, 142)
	local a, b = v(-0.45, 0, -0.75), v(0.35, 0, 0.75)
	local dir = (b - a).Unit
	table.insert(list, stick(a, b, 2.5, M.Fabric, gauze))
	table.insert(list, stick(a + dir * 0.55, b - dir * 0.5, 2.55, M.Fabric, rgb(214, 204, 180)))
	for i, w in { 2.2, 1.85, 1.5, 1.15, 0.8 } do
		table.insert(list, stick(a, b + dir * 0.02 * i, w, M.Fabric, if i % 2 == 1 then shade else gauze))
	end
	table.insert(list, stick(a, b + dir * 0.13, 0.42, M.SmoothPlastic, rgb(54, 46, 38)))
	local yaw = math.deg(math.atan2(dir.X, dir.Z))
	-- loose end with a frayed edge
	table.insert(list, block(v(1.9, 0.1, 1.68), cf(v(0.95, -1.18, -0.5), v(0, yaw, 3)), M.Fabric, gauze))
	for i = 0, 3 do
		table.insert(list, block(v(0.35 + i % 2 * 0.2, 0.07, 0.24), cf(v(1.95, -1.13, -0.95) + dir * (i * 0.42 - 0.35), v(0, yaw + i * 5 - 6, 4)), M.Fabric, shade))
	end
	-- dried blood soaked through the roll: along the roll, around it, width
	for i, s in { { 0, 0, 0.9 }, { 0.38, 0.16, 0.6 }, { -0.36, 0.2, 0.5 }, { 0.1, -0.4, 0.5 } } do
		local out = v(-0.1 + s[2], 1, 0)
		out = (out - dir * out:Dot(dir)).Unit
		local spot = dir * s[1]
		table.insert(list, stick(spot + out * 0.9, spot + out * (1.27 + i * 0.008), s[3], M.Fabric, if i == 1 then rgb(116, 30, 22) else rgb(142, 50, 34)))
	end
	-- safety pin holding the end
	local pin = v(0.95, 0.86, 0.35)
	table.insert(list, stick(pin - dir * 0.45, pin + dir * 0.45, 0.09, M.Metal, BRIGHT))
	table.insert(list, stick(pin - dir * 0.45 + v(0.13, -0.16, 0), pin + dir * 0.45 + v(0.13, -0.16, 0), 0.09, M.Metal, BRIGHT))
	table.insert(list, ball(0.26, pin + dir * 0.45 + v(0.07, -0.08, 0), M.Metal, STEEL))
	return list
end

local function can(): { Piece }
	local list = {
		tube(-1.35, 1.2, 1.9, M.Metal, STEEL),
		tube(-0.95, 0.85, 1.95, M.Fabric, rgb(166, 54, 38)),
		tube(-0.35, 0.35, 1.98, M.Fabric, rgb(226, 204, 152)),
		tube(-0.98, -0.88, 1.99, M.CorrodedMetal, RUST),
		tube(1.12, 1.25, 2.08, M.Metal, BRIGHT),
		tube(-1.4, -1.25, 2.08, M.CorrodedMetal, STEEL),
		tube(1.2, 1.28, 1.8, M.Slate, rgb(110, 58, 30)),
		ball(0.42, v(-0.3, 1.2, 0.3), M.Slate, rgb(178, 98, 44)), ball(0.36, v(0.35, 1.22, 0.1), M.Slate, rgb(150, 116, 62)), ball(0.34, v(0.05, 1.22, 0.52), M.Slate, rgb(134, 66, 34)),
		-- opened lid
		{ "Cylinder", v(0.07, 1.75, 1.75), cf(v(-0.1, 1.72, -1.05), v(50, 12, 0)) * LAY, M.Metal, STEEL },
		{ "Cylinder", v(0.09, 1.2, 1.2), cf(v(-0.1, 1.72, -1.05), v(50, 12, 0)) * LAY, M.Metal, BRIGHT },
	}
	-- torn label and dents on the front
	for _, d in { { 24, -0.7, 0.5, 0.5, STEEL }, { -28, 0.62, 0.4, 0.36, STEEL }, { 58, 0.2, 0.3, 0.7, rgb(96, 48, 32) } } do
		table.insert(list, block(v(d[3], d[4], 0.1), CFrame.Angles(0, math.rad(d[1]), 0) * cf(v(0, d[2], 0.93), v(0, 0, 20)), M.CorrodedMetal, d[5]))
	end
	return list
end

local function water(): { Piece }
	local blue = rgb(70, 142, 176)
	return {
		tube(-1.4, -1.25, 1.75, M.SmoothPlastic, rgb(150, 190, 200)),
		tube(-1.25, 0.45, 1.72, M.SmoothPlastic, blue),
		tube(0.43, 0.5, 1.66, M.SmoothPlastic, rgb(150, 206, 224)),
		tube(-1.42, 0.85, 1.92, M.SmoothPlastic, rgb(206, 230, 234), 0.72),
		tube(0.85, 1.05, 1.76, M.SmoothPlastic, rgb(206, 230, 234), 0.55),
		tube(1.05, 1.2, 1.55, M.SmoothPlastic, rgb(206, 230, 234), 0.45),
		tube(1.15, 1.6, 1.66, M.CorrodedMetal, rgb(196, 186, 168)),
		tube(1.15, 1.24, 1.76, M.Metal, STEEL),
		tube(1.58, 1.63, 1.3, M.Metal, BRIGHT),
		-- glints down the glass
		block(v(0.15, 1.7, 0.05), CFrame.Angles(0, math.rad(-22), 0) * cf(v(0, -0.25, 0.96)), M.SmoothPlastic, rgb(240, 250, 252), 0.15),
		block(v(0.07, 1.1, 0.05), CFrame.Angles(0, math.rad(-8), 0) * cf(v(0, 0, 0.96)), M.SmoothPlastic, rgb(240, 250, 252), 0.4),
		block(v(0.1, 1.9, 0.05), CFrame.Angles(0, math.rad(62), 0) * cf(v(0, -0.25, 0.96)), M.SmoothPlastic, rgb(34, 78, 102), 0.4),
	}
end

local function club(): { Piece }
	local list = {}
	local function piece(from: number, to: number, width: number, material: Enum.Material, color: Color3)
		table.insert(list, stick(v(from, 0, 0), v(to, 0, 0), width, material, color))
	end
	piece(-2.75, -2.55, 0.74, M.Wood, DARK_OAK)
	piece(-2.55, -1.1, 0.44, M.Fabric, rgb(70, 62, 54))
	for i = 0, 3 do
		piece(-2.4 + i * 0.36, -2.24 + i * 0.36, 0.5, M.Fabric, rgb(150, 40, 32))
	end
	for i = 0, 6 do
		piece(-1.1 + i * 0.24, -0.86 + i * 0.24, 0.47 + i * 0.06, M.Wood, OAK)
	end
	piece(0.55, 2.4, 0.9, M.Wood, OAK)
	piece(2.4, 2.55, 0.74, M.Wood, PALE)
	piece(0.62, 0.86, 0.94, M.CorrodedMetal, STEEL)
	piece(1.75, 2.41, 0.93, M.Wood, rgb(108, 40, 28))
	for i, degrees in { 8, 175, -25, 205, 20, 160, 80 } do
		local angle = math.rad(degrees)
		local out = v(0.12, math.cos(angle), math.sin(angle))
		local base = v(0.95 + (i // 2) * 0.42, 0, 0)
		table.insert(list, stick(base, base + out * 0.86, 0.11, M.Metal, STEEL))
		table.insert(list, stick(base + out * 0.84, base + out * 0.92, 0.28, M.Metal, BRIGHT))
	end
	return list
end

local function hammer(): { Piece }
	local list = {
		stick(v(-2.3, 0, 0), v(1.6, 0, 0), 0.54, M.Wood, OAK),
		stick(v(-2.4, 0, 0), v(-0.9, 0, 0), 0.7, M.Fabric, rgb(48, 46, 44)),
		stick(v(-2.1, 0, 0), v(-1.95, 0, 0), 0.74, M.Fabric, rgb(150, 40, 32)),
		stick(v(-1.3, 0, 0), v(-1.15, 0, 0), 0.74, M.Fabric, rgb(150, 40, 32)),
		block(v(0.95, 0.95, 0.72), cf(v(1.5, 0, 0)), M.Metal, STEEL),
		stick(v(1.5, 0.4, 0), v(1.5, 1, 0), 0.62, M.CorrodedMetal, RUST),
		stick(v(1.5, 0.95, 0), v(1.5, 1.35, 0), 0.95, M.Metal, STEEL),
		stick(v(1.5, 1.33, 0), v(1.5, 1.4, 0), 0.86, M.Metal, BRIGHT),
		block(v(0.2, 0.4, 0.5), cf(v(2.05, 0, 0)), M.Wood, PALE),
	}
	-- the split claw bends back in three steps
	for _, z in { -0.2, 0.2 } do
		table.insert(list, block(v(0.7, 0.7, 0.28), cf(v(1.45, -0.7, z), v(0, 0, -12)), M.Metal, STEEL))
		table.insert(list, block(v(0.5, 0.65, 0.26), cf(v(1.22, -1.2, z * 1.2), v(0, 0, -34)), M.Metal, STEEL))
		table.insert(list, wedge(v(0.24, 0.7, 0.42), cf(v(0.84, -1.62, z * 1.4)) * CFrame.Angles(0, 0, math.rad(-56)) * CFrame.Angles(math.pi, math.pi / 2, 0), M.Metal, BRIGHT))
	end
	return list
end

local function axe(): { Piece }
	local red = rgb(170, 44, 34)
	local list = {
		stick(v(-2.7, -0.14, 0), v(-1.5, 0.05, 0), 0.56, M.Wood, OAK),
		stick(v(-1.55, 0.04, 0), v(2.1, 0, 0), 0.5, M.Wood, OAK),
		stick(v(-2.8, -0.17, 0), v(-2.5, -0.11, 0), 0.62, M.Wood, DARK_OAK),
		stick(v(-1.9, -0.01, 0), v(-1.1, 0.05, 0), 0.64, M.Fabric, rgb(60, 56, 50)),
		block(v(0.95, 0.9, 0.62), cf(v(1.5, 0.05, 0)), M.Metal, red),
		block(v(0.95, 0.75, 0.42), cf(v(1.5, 0.8, 0)), M.Metal, red),
		-- blade flares toward the edge
		block(v(0.8, 0.8, 0.36), cf(v(1.5, 1.45, 0)), M.Metal, red),
		wedge(v(0.36, 1.25, 0.5), cf(v(0.88, 1.24, 0)) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.pi, 0, 0), M.Metal, red),
		wedge(v(0.36, 1.25, 0.5), cf(v(2.12, 1.24, 0)) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi, 0, 0), M.Metal, red),
		block(v(1.8, 0.3, 0.28), cf(v(1.5, 1.98, 0)), M.Metal, STEEL),
		block(v(1.5, 0.2, 0.14), cf(v(1.5, 2.2, 0)), M.Metal, BRIGHT),
		block(v(0.16, 0.34, 0.34), cf(v(2.12, 0, 0)), M.Wood, PALE),
	}
	chips(list, cf(v(1.35, 1.6, 0.27)), 0.42, M.CorrodedMetal, STEEL)
	chips(list, cf(v(1.75, 0.95, 0.27)), 0.34, M.CorrodedMetal, RUST)
	chips(list, cf(v(1.3, 0.1, 0.33)), 0.34, M.CorrodedMetal, STEEL)
	-- pick on the back
	point(list, cf(v(1.5, -0.38, 0), v(0, 0, 180)), 0.7, 1.15, 0.4, M.Metal, STEEL)
	return list
end

local function pistol(): { Piece }
	local steel, frame, worn, mid = rgb(74, 76, 80), rgb(50, 51, 54), rgb(196, 194, 188), rgb(120, 122, 126)
	local tilt = v(0, 0, -20)
	local list = {
		block(v(3.6, 0.5, 0.5), cf(v(0.05, 0.6, 0)), M.Metal, steel),
		block(v(3.5, 0.12, 0.3), cf(v(0.05, 0.88, 0)), M.Metal, mid),
		block(v(3.56, 0.035, 0.52), cf(v(0.05, 0.84, 0)), M.Metal, worn),
		block(v(0.05, 0.46, 0.52), cf(v(1.84, 0.6, 0)), M.Metal, worn),
		block(v(0.72, 0.2, 0.53), cf(v(0.35, 0.74, 0)), M.Metal, rgb(170, 146, 98)),
		stick(v(1.8, 0.62, 0), v(1.98, 0.62, 0), 0.32, M.Metal, worn),
		stick(v(1.9, 0.62, 0), v(1.99, 0.62, 0), 0.2, M.SmoothPlastic, BLACK),
		-- frame
		block(v(2.9, 0.26, 0.46), cf(v(-0.15, 0.24, 0)), M.Metal, frame),
		block(v(0.9, 0.2, 0.42), cf(v(1, 0.12, 0)), M.Metal, frame),
		block(v(2.86, 0.03, 0.48), cf(v(-0.15, 0.34, 0)), M.SmoothPlastic, BLACK),
		block(v(0.12, 0.17, 0.12), cf(v(1.62, 1, 0)), M.Metal, frame),
		block(v(0.24, 0.18, 0.36), cf(v(-1.52, 1, 0)), M.Metal, frame),
		block(v(0.2, 0.44, 0.16), cf(v(-1.86, 0.66, 0), v(0, 0, 38)), M.Metal, mid),
		wedge(v(0.36, 0.3, 0.55), cf(v(-1.86, 0.2, 0), v(0, 90, 0)), M.Metal, frame),
		-- grip
		block(v(0.86, 1.75, 0.42), cf(v(-1.27, -0.68, 0), tilt), M.Metal, frame),
		block(v(0.62, 1.35, 0.56), cf(v(-1.28, -0.66, 0), tilt), M.Wood, rgb(134, 78, 46)),
		block(v(0.94, 0.12, 0.48), cf(v(-1.58, -1.53, 0), tilt), M.Metal, mid),
		-- guard and trigger
		stick(v(-0.6, -0.5, 0), v(0.2, -0.52, 0), 0.13, M.Metal, steel),
		stick(v(0.2, -0.52, 0), v(0.44, -0.3, 0), 0.13, M.Metal, steel),
		stick(v(0.44, -0.3, 0), v(0.44, 0.12, 0), 0.13, M.Metal, steel),
		stick(v(-0.12, 0.12, 0), v(-0.24, -0.28, 0), 0.12, M.Metal, worn),
	}
	for i = 0, 4 do
		table.insert(list, block(v(0.05, 0.42, 0.53), cf(v(-1.6 + i * 0.12, 0.6, 0), v(0, 0, -10)), M.SmoothPlastic, BLACK))
	end
	chips(list, cf(v(1.15, 0.55, 0.255)), 0.24, M.CorrodedMetal, rgb(166, 120, 90))
	chips(list, cf(v(-1.35, -1, 0.285), tilt), 0.2, M.Wood, rgb(178, 124, 82))
	return list
end

local function bullets(): { Piece }
	local list = {}
	local function round(a: Vector3, dir: Vector3)
		local function part(from: number, to: number, w: number, color: Color3)
			table.insert(list, stick(a + dir * from, a + dir * to, w, M.Metal, color))
		end
		local brass = rgb(214, 168, 78)
		part(0, 0.12, 0.8, brass)
		part(0.12, 0.2, 0.66, rgb(110, 82, 38))
		part(0.2, 1.45, 0.78, brass)
		part(1.45, 1.75, 0.7, rgb(190, 112, 74))
		part(1.75, 1.92, 0.63, rgb(190, 112, 74))
		table.insert(list, ball(0.58, a + dir * 1.93, M.Metal, rgb(206, 130, 90)))
	end
	round(v(-0.75, -0.4, -0.3), Vector3.yAxis)
	round(v(0.15, -0.4, -0.55), Vector3.yAxis)
	round(v(1.02, -0.4, -0.2), Vector3.yAxis)
	round(v(-1.15, -0.02, 0.95), v(1, 0, 0.1).Unit)
	return list
end

local function nails(): { Piece }
	local list = {}
	for i, n in {
		{ v(-1.5, -0.5, 0.2), v(1.3, 1.1, -0.2), STEEL }, { v(1.5, -0.6, 0), v(-1, 1.3, -0.1), RUST },
		{ v(0.35, -1.2, 0.5), v(0.1, 1.55, 0.4), BRIGHT }, { v(-1.6, 0.35, 0.8), v(1.5, -0.1, 0.7), rgb(196, 176, 158) },
	} do
		local a, b = n[1], n[2]
		local dir = (b - a).Unit
		local color = n[3]
		table.insert(list, stick(a, b, 0.3, M.CorrodedMetal, color))
		table.insert(list, stick(b, b + dir * 0.14, 0.82, M.Metal, color:Lerp(BRIGHT, 0.4)))
		table.insert(list, stick(b - dir * 0.1, b, 0.4, M.CorrodedMetal, color))
		local tip = along(a, a - dir)
		point(list, tip - tip.Position + a, 0.3, 0.55, 0.26, M.Metal, color)
	end
	return list
end

local function gas(): { Piece }
	local red, dark = rgb(176, 44, 34), rgb(120, 30, 24)
	local list = {
		block(v(2.5, 2.7, 1.1), cf(v(0, 0, 0)), M.Metal, red),
		block(v(2.2, 3, 1.04), cf(v(0, 0, 0)), M.Metal, red),
		block(v(2.52, 0.4, 1.13), cf(v(0, -1.12, 0)), M.CorrodedMetal, rgb(150, 70, 48)),
		block(v(2.52, 0.09, 1.14), cf(v(0, 0.98, 0)), M.Metal, dark),
		-- carry handles and cap
		block(v(1.7, 0.2, 0.22), cf(v(0.3, 2.05, 0.32)), M.Metal, red),
		block(v(1.7, 0.2, 0.22), cf(v(0.3, 2.05, -0.32)), M.Metal, dark),
		block(v(0.2, 0.62, 0.86), cf(v(1.05, 1.75, 0)), M.Metal, red),
		block(v(0.2, 0.62, 0.86), cf(v(-0.4, 1.75, 0)), M.Metal, red),
		stick(v(-0.75, 1.35, 0), v(-1.2, 1.95, 0), 0.6, M.Metal, dark),
		stick(v(-1.13, 1.86, 0), v(-1.32, 2.11, 0), 0.76, M.Metal, STEEL),
	}
	chips(list, cf(v(0.8, 0.75, 0.56)), 0.5, M.CorrodedMetal, rgb(178, 118, 88))
	chips(list, cf(v(-0.95, -0.55, 0.57)), 0.42, M.CorrodedMetal, rgb(150, 84, 58))
	chips(list, cf(v(1.26, 0.1, 0.1), v(0, 90, 0)), 0.5, M.CorrodedMetal, rgb(150, 84, 58))
	for _, turn in { 43, -43 } do
		table.insert(list, block(v(2.45, 0.2, 0.12), cf(v(0, -0.05, 0.56), v(0, 0, turn)), M.Metal, dark))
		table.insert(list, block(v(2.4, 0.09, 0.12), cf(v(0, 0.02, 0.58), v(0, 0, turn)), M.Metal, rgb(214, 84, 68)))
	end
	return list
end

local function spikes(): { Piece }
	local list = {
		stick(v(-2, -0.95, 0.35), v(2, -0.95, 0.35), 0.55, M.Wood, DARK_OAK),
		stick(v(-1.9, -0.95, -0.75), v(1.9, -0.95, -0.75), 0.55, M.Wood, DARK_OAK),
		stick(v(2, -0.95, 0.35), v(2.04, -0.95, 0.35), 0.45, M.Wood, PALE),
	}
	for i, s in {
		{ v(-1.35, -1.1, 0.5), v(-1.75, 0.55, 0.7) }, { v(-0.45, -1.1, 0.5), v(-0.6, 0.75, 0.75) }, { v(0.5, -1.1, 0.5), v(0.55, 0.6, 0.7) }, { v(1.35, -1.1, 0.5), v(1.75, 0.7, 0.7) },
		{ v(-0.9, -1.1, -0.7), v(-1.1, 1.1, -0.9) }, { v(0.05, -1.1, -0.7), v(0, 1.3, -0.9) }, { v(0.95, -1.1, -0.7), v(1.15, 1.1, -0.9) },
	} do
		local where = along(s[1], s[2])
		table.insert(list, stick(s[1], s[2], 0.5, M.Wood, if i > 4 then DARK_OAK else OAK))
		point(list, where - where.Position + s[2], 0.5, 0.95, 0.4, M.Wood, if i % 3 == 0 then rgb(122, 58, 42) else PALE)
	end
	return list
end

local function lantern(): { Piece }
	local paint = rgb(72, 104, 96)
	return {
		tube(-1.75, -1.2, 1.9, M.CorrodedMetal, paint),
		tube(-1.8, -1.68, 2.05, M.CorrodedMetal, RUST),
		tube(-1.2, -1, 1.4, M.CorrodedMetal, paint),
		tube(-1, -0.8, 1.05, M.Metal, STEEL),
		tube(-0.8, 0.55, 1.15, M.SmoothPlastic, rgb(255, 176, 74)),
		ball(1.5, v(0, -0.2, 0), M.SmoothPlastic, rgb(255, 190, 92)),
		ball(0.8, v(0.06, -0.3, 0.4), M.SmoothPlastic, rgb(255, 246, 206)),
		tube(0.55, 0.75, 1.2, M.Metal, STEEL),
		tube(0.75, 1.05, 1.5, M.CorrodedMetal, paint),
		tube(1.05, 1.35, 1, M.CorrodedMetal, paint),
		tube(1.35, 1.5, 1.2, M.CorrodedMetal, RUST),
		stick(v(1.08, -1.3, 0), v(1.08, 0.9, 0), 0.2, M.CorrodedMetal, paint),
		stick(v(-1.08, -1.3, 0), v(-1.08, 0.9, 0), 0.2, M.CorrodedMetal, paint),
		stick(v(1.08, 0.9, 0), v(0.6, 1.05, 0), 0.2, M.CorrodedMetal, paint),
		stick(v(-1.08, 0.9, 0), v(-0.6, 1.05, 0), 0.2, M.CorrodedMetal, paint),
		stick(v(-0.9, -0.2, 0.4), v(0.9, -0.2, 0.4), 0.07, M.Metal, IRON),
		stick(v(1.08, 0.7, 0), v(0.75, 2, 0), 0.1, M.Metal, STEEL),
		stick(v(-1.08, 0.7, 0), v(-0.75, 2, 0), 0.1, M.Metal, STEEL),
		stick(v(-0.75, 2, 0), v(0.75, 2, 0), 0.16, M.Wood, DARK_OAK),
	}
end

local function tape(): { Piece }
	local grey = rgb(156, 158, 158)
	return {
		tube(-0.55, 0.5, 2.7, M.Fabric, grey),
		tube(-0.56, -0.4, 2.72, M.Fabric, rgb(104, 106, 106)),
		tube(0.5, 0.52, 2.45, M.Fabric, rgb(186, 188, 188)),
		tube(0.5, 0.54, 2.1, M.Fabric, grey),
		tube(0.5, 0.57, 1.6, M.Cardboard, rgb(190, 150, 102)),
		tube(0.5, 0.6, 1.3, M.SmoothPlastic, rgb(34, 31, 28)),
		-- loose end peeling off the roll
		block(v(1.25, 1.03, 0.07), cf(v(0.55, -0.02, 1.4), v(0, -6, 0)), M.Fabric, rgb(190, 192, 192)),
		block(v(0.7, 1.03, 0.07), cf(v(1.45, -0.02, 1.55), v(0, -16, 4)), M.Fabric, rgb(172, 174, 174)),
	}
end

-- build function, how the model is turned for its picture, where it is seen from
-- Drawn at twice the size so the material grain comes out finer.
local SCALE = 2
local HELD = { club = true, hammer = true, axe = true, pistol = true, nails = true }
local ITEMS: { [string]: { any } } = {
	wood = { wood, v(0, 0, 0), v(-0.6, 1.15, 1) },
	stone = { stone, v(0, 0, 0), v(0.1, 0.75, 1) },
	scrap = { scrap, v(0, 0, 0), v(0.15, 0.4, 1) },
	cloth = { cloth, v(0, 0, 0), v(0.45, 0.62, 1) },
	bandage = { bandage, v(0, 0, 0), v(0.6, 0.6, 1) },
	can = { can, v(0, 0, 0), v(0.3, 0.5, 1) },
	water = { water, v(0, 0, 0), v(0.2, 0.32, 1) },
	club = { club, v(0, 0, 45), v(0.1, 0.1, 1) },
	hammer = { hammer, v(0, 0, 45), v(-0.35, 0.3, 1) },
	axe = { axe, v(0, 0, 45), v(-0.3, 0.3, 1) },
	pistol = { pistol, v(0, 0, 7), v(0.25, 0.25, 1) },
	bullets = { bullets, v(0, 0, 0), v(0.2, 0.45, 1) },
	nails = { nails, v(0, 0, 0), v(0.2, 0.3, 1) },
	gas = { gas, v(0, 0, 0), v(0.45, 0.3, 1) },
	spikes = { spikes, v(0, 0, 0), v(0.25, 0.4, 1) },
	lantern = { lantern, v(0, 0, 0), v(0.2, 0.28, 1) },
	tape = { tape, v(0, 0, 0), v(0.1, 0.9, 1) },
}

local cache: { [string]: Model } = {}

local function build(id: string): Model
	local model = Instance.new("Model")
	local item = ITEMS[id]
	local turn = cf(Vector3.zero, item[2])
	for _, piece in item[1]() do
		local part: any
		if piece[1] == "Wedge" then
			part = Instance.new("WedgePart")
		else
			part = Instance.new("Part")
			part.Shape = Enum.PartType[piece[1]]
		end
		part.Anchored = true
		part.Size = piece[2] * SCALE
		local where = turn * piece[3]
		part.CFrame = where.Rotation + where.Position * SCALE
		part.Material = piece[4]
		part.Color = piece[5]:Lerp(Color3.new(1, 1, 1), 0.08)
		part.Transparency = piece[6] or 0
		part.Parent = model
	end
	return model
end

local ItemModels = {}

function ItemModels.show(view: ViewportFrame, id: string?)
	if view:GetAttribute("Item") == id then
		return
	end
	view:SetAttribute("Item", id)
	view:ClearAllChildren()
	if not id then
		return
	end
	cache[id] = cache[id] or build(id)
	local model = cache[id]:Clone()
	model.Parent = view

	-- Fit the camera to what is actually seen, so every item fills its slot.
	local look = ITEMS[id][3].Unit
	local center = model:GetBoundingBox().Position
	local frame = CFrame.lookAt(center + look, center)
	local low, high, ground = v(math.huge, math.huge), v(-math.huge, -math.huge), math.huge
	for _, part in model:GetChildren() do
		local half = (part :: BasePart).Size / 2
		local shape = if part:IsA("Part") then part.Shape else nil
		for step = 0, 15 do
			local angle = step // 2 * math.pi / 4 + math.pi / 4
			local reach = if shape == Enum.PartType.Cylinder then 1 else math.sqrt(2)
			local offset = v(if step % 2 == 0 then 1 else -1, math.clamp(math.cos(angle) * reach, -1, 1), math.clamp(math.sin(angle) * reach, -1, 1)) * half
			local corner = (part :: BasePart).CFrame:PointToWorldSpace(offset)
			ground = math.min(ground, corner.Y)
			local p = frame:PointToObjectSpace(corner)
			if shape == Enum.PartType.Ball then
				p = frame:PointToObjectSpace((part :: BasePart).Position) + v(math.cos(angle), math.sin(angle), 0) * half
			end
			low, high = low:Min(v(p.X, p.Y, 0)), high:Max(v(p.X, p.Y, 0))
		end
	end
	local middle = frame:PointToWorldSpace((low + high) / 2)
	local span = math.max(high.X - low.X, high.Y - low.Y)
	-- Soft dark patch: on the ground under standing things, behind held ones.
	local wide = high.X - low.X
	for ring = 1, 8 do
		local shade = Instance.new("Part")
		shade.Material = M.SmoothPlastic
		shade.Color = Color3.new()
		shade.Transparency = 0.88
		shade.Anchored = true
		local size = 0.4 + ring * 0.07
		if HELD[id] then
			local slim = id == "pistol" or id == "nails"
			shade.Size = v(span * size, span * size * (if slim then 0.6 else 0.26), 0.02)
			shade.CFrame = CFrame.new(middle - look * (span * 0.4 + ring * 0.05)) * frame.Rotation * CFrame.new(0.05 * span, -0.07 * span, 0) * CFrame.Angles(0, 0, if slim then 0.1 else math.pi / 4)
		else
			shade.Size = v(wide * size, 0.02, wide * size * 0.8)
			shade.CFrame = CFrame.lookAlong(v(middle.X, ground - ring * 0.03, center.Z), look * v(1, 0, 1))
		end
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = shade
		shade.Parent = view
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 15
	camera.CFrame = CFrame.lookAt(middle + look * (span / 2 / math.tan(math.rad(7.5)) * 0.97), middle)
	camera.Parent = view
	view.CurrentCamera = camera
end

function ItemModels.new(parent: Instance, position: UDim2, size: UDim2): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Item"
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = position
	view.Size = size
	view.BackgroundTransparency = 1
	view.Ambient = rgb(104, 104, 108)
	view.LightColor = rgb(255, 250, 236)
	view.LightDirection = v(0.75, -1, -0.75)
	view.Parent = parent
	return view
end

return ItemModels
