--!strict
-- The picture of the world, for the big map and the small one in the corner: put it over any place at any size, and pin things on it.
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Data = require(script.Parent.MapData) :: any
local new, text, rgb = Kit.new, Kit.text, Color3.fromRGB

local MapView = {}
local HALF = 5120
MapView.HALF = HALF

-- The imported pictures (tools/bake_map.py paints them). While WHOLE is empty the map is drawn from MapData instead.
local WHOLE = ""
local TILES: { [string]: string } = {} -- Map00 is the north west corner, Map30 the north east
local PICTURE = { ImageRectOffset = Vector2.new(2, 2), ImageRectSize = Vector2.new(1020, 1020) } -- without the rim that hides the seams
local CLOSE = 0.13 -- screen pixels for each stud from which the whole-world picture is no longer sharp

local inks: { [number]: Color3 } = {}
for i = 1, #Data.LETTERS do
	inks[Data.LETTERS:byte(i)] = Color3.fromHex(Data.PALETTE:sub(i * 6 - 5, i * 6))
end

-- The colour at a place in ROWS, mixed from the four around it.
local function ink(u: number, v: number): Color3
	local u0, v0 = u // 1, v // 1
	local up, down = Data.ROWS[math.clamp(v0, 0, 199) + 1], Data.ROWS[math.clamp(v0 + 1, 0, 199) + 1]
	local a, b = math.clamp(u0, 0, 199) + 1, math.clamp(u0 + 1, 0, 199) + 1
	return inks[up:byte(a)]:Lerp(inks[up:byte(b)], u - u0):Lerp(inks[down:byte(a)]:Lerp(inks[down:byte(b)], u - u0), v - v0)
end

-- Pieces to a side, and strips in each. Every strip is a gradient, and past some 2000 of them Roblox leaves the rest plain:
-- the coarse drawing is made once and stays, and the finer one lies over it only close up and only for pieces in sight.
local COARSE, FINE = { 5, 34 }, { 10, 40 }

-- MapData as one small smooth picture. Nil where the game may not make pictures, and then it is drawn from strips.
local tried, sheet = false, nil :: EditableImage?
local function smooth(): EditableImage?
	if not tried then
		tried = true
		local ok, err = pcall(function()
			local size = Vector2.new(#Data.ROWS[1], #Data.ROWS)
			local image = AssetService:CreateEditableImage({ Size = size })
			local pixels = buffer.create(size.X * size.Y * 4)
			for z, row in Data.ROWS do
				for x = 1, size.X do
					local c, at = inks[row:byte(x)], ((z - 1) * size.X + x - 1) * 4
					buffer.writeu8(pixels, at, math.round(c.R * 255))
					buffer.writeu8(pixels, at + 1, math.round(c.G * 255))
					buffer.writeu8(pixels, at + 2, math.round(c.B * 255))
					buffer.writeu8(pixels, at + 3, 255)
				end
			end
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			sheet = image
		end)
		if not ok then
			print(`The map is drawn from strips: {err}`)
		end
	end
	return sheet
end

function MapView.new(port: Frame)
	local canvas = new("Frame", { Name = "World", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0) }, port)
	local pieces: { [string]: Instance } = {}
	local soft = if WHOLE == "" then smooth() else nil
	if soft then
		new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageContent = Content.fromObject(soft), ZIndex = 1 }, canvas)
	end
	local roads: { { any } } = {}

	local function draw(cx: number, cz: number, count: number, strips: number): Instance
		local place = { Position = UDim2.fromScale(cx / count, cz / count), Size = UDim2.new(1 / count, 1, 1 / count, 1), BackgroundTransparency = 1, ZIndex = if count == COARSE[1] then 1 else 2 }
		if WHOLE ~= "" then
			local picture = new("ImageLabel", place, canvas)
			picture.Image, picture.ImageRectOffset, picture.ImageRectSize = TILES[`Map{cx}{cz}`] or "", PICTURE.ImageRectOffset, PICTURE.ImageRectSize
			return picture
		end
		local piece = new("Frame", place, nil)
		local cells = 200 / count
		for s = 0, strips - 1 do
			local colors, r, g, b = {}, 0.01, 0.01, 0.01
			for i = 0, 19 do
				local c = ink((cx + i / 19) * cells - 0.5, (cz + (s + 0.5) / strips) * cells - 0.5)
				colors[i + 1], r, g, b = c, math.max(r, c.R), math.max(g, c.G), math.max(b, c.B)
			end
			local keys = {}
			for i, c in colors do -- as shares of the strip's own colour, which is what shows where a gradient is missing
				keys[i] = ColorSequenceKeypoint.new((i - 1) / 19, Color3.new(c.R / r, c.G / g, c.B / b))
			end
			local strip = new("Frame", { Position = UDim2.fromScale(0, s / strips), Size = UDim2.new(1, 0, 1 / strips, 1), BackgroundColor3 = Color3.new(r, g, b) }, piece)
			new("UIGradient", { Color = ColorSequence.new(keys) }, strip)
		end
		piece.Parent = canvas
		return piece
	end

	if WHOLE ~= "" then
		local whole = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = WHOLE, ZIndex = 1 }, canvas)
		whole.ImageRectOffset, whole.ImageRectSize = PICTURE.ImageRectOffset, PICTURE.ImageRectSize
	else
		for _, road in Data.ROADS do
			local bends = {}
			for i = 2, #road, 2 do
				table.insert(bends, Path2DControlPoint.new(UDim2.fromScale((road[i] + HALF) / (HALF * 2), (road[i + 1] + HALF) / (HALF * 2))))
			end
			for layer, color in { rgb(30, 28, 25), if road[1] > 6 then rgb(146, 141, 130) else rgb(150, 122, 84) } do
				local path = new("Path2D", { Color3 = color, ZIndex = 2 + layer }, canvas)
				path:SetControlPoints(bends)
				table.insert(roads, { path, road[1] * 2, layer })
			end
		end
	end

	local view = { canvas = canvas, x = 0, z = 0, scale = 0 }
	-- Puts (x, z) in the middle, `scale` pixels to the stud.
	function view.set(x: number, z: number, scale: number)
		local wide, tall = port.Size.X.Offset, port.Size.Y.Offset
		if scale ~= view.scale then
			canvas.Size = UDim2.fromOffset(HALF * 2 * scale, HALF * 2 * scale)
			for _, road in roads do
				road[1].Thickness = math.max(road[2] * scale, if road[2] > 12 then 2 else 1) + (if road[3] == 1 then math.clamp(10 * scale, 1.5, 6) else 0)
			end
		end
		view.x, view.z, view.scale = x, z, scale
		canvas.Position = UDim2.fromOffset(wide / 2 - (x + HALF) * scale, tall / 2 - (z + HALF) * scale)
		local sharp = WHOLE ~= "" and scale * port.AbsoluteSize.X / math.max(1, wide) < CLOSE
		local function span(count: number): (number, number, number, number)
			local size = HALF * 2 / count
			return math.max(0, (x - wide / 2 / scale + HALF) // size), math.min(count - 1, (x + wide / 2 / scale + HALF) // size),
				math.max(0, (z - tall / 2 / scale + HALF) // size), math.min(count - 1, (z + tall / 2 / scale + HALF) // size)
		end
		local wanted: { [string]: boolean } = {}
		local function show(level: { number }, x0: number, x1: number, z0: number, z1: number)
			for cx = x0, x1 do
				for cz = z0, z1 do
					local name = `{cx},{cz},{level[1]}`
					wanted[name] = true
					pieces[name] = pieces[name] or draw(cx, cz, level[1], level[2])
				end
			end
		end
		if soft then
			return
		elseif WHOLE == "" then
			local x0, x1, z0, z1 = span(FINE[1])
			local close = (x1 - x0 + 1) * (z1 - z0 + 1) <= 12
			if not close or pieces[`0,0,{COARSE[1]}`] then
				show(COARSE, 0, COARSE[1] - 1, 0, COARSE[1] - 1)
			end
			if close then
				show(FINE, x0, x1, z0, z1)
			end
		elseif not sharp then
			show({ 4, 1 }, span(4))
		end
		for name, piece in pieces do
			if not wanted[name] then
				piece:Destroy()
				pieces[name] = nil
			end
		end
	end
	-- Pixels from the middle of the window to a place in the world.
	function view.at(x: number, z: number): (number, number)
		return (x - view.x) * view.scale, (z - view.z) * view.scale
	end
	return view
end

-- The dart that shows where the player stands and looks, built from thin slices. `turn` is in degrees from north.
function MapView.arrow(parent: Instance, size: number): (x: number, y: number, turn: number) -> ()
	local dart = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 20 }, parent)
	local SLICES = 12
	for layer, color in { Color3.new(), Kit.WHITE } do
		local rim = if layer == 1 then size * 0.13 else 0
		for i = 0, SLICES - 1 do
			local low = (i + 1) / SLICES
			local wide = 0.8 * low
			local notch = math.max(0, low - 0.72) * 1.5 -- the tail is cut in
			for _, side in { -1, 1 } do
				new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5 + side * (wide + notch) / 4, 0, i / SLICES, -rim),
					Size = UDim2.new((wide - notch) / 2, rim * 2 + 1, 1 / SLICES, rim * 2 + 0.5), BackgroundColor3 = color, ZIndex = layer,
				}, dart)
			end
		end
	end
	return function(x, y, turn)
		dart.Position, dart.Rotation = UDim2.fromOffset(x, y), turn
	end
end

export type Pin = { x: number, z: number, glyph: string, color: Color3, tag: string, far: boolean? } -- far: the small map keeps it on its edge

local function list(name: string): { any }
	local raw = ReplicatedStorage:GetAttribute(name)
	local ok, found = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(found) == "table" then found else {}
end

-- Everything worth a pin right now, the most important first.
function MapView.pins(state: any): { Pin }
	local me = Players.LocalPlayer
	local pins: { Pin } = {}
	local function add(at: any, glyph: string, color: Color3, tag: string, far: boolean?)
		if at and at.X then
			table.insert(pins, { x = at.X, z = at.Z, glyph = glyph, color = color, tag = tag, far = far })
		end
	end
	add(state.waypoint, "pin", rgb(84, 232, 255), "WAYPOINT", true)
	add(me:GetAttribute("QuestPos"), "check", rgb(255, 226, 72), "JOB", true)
	add(me:GetAttribute("BagPos"), "bag", rgb(255, 112, 96), "YOUR BAG", true)
	add(me:GetAttribute("BedrollPos"), "house", rgb(122, 214, 128), "BEDROLL", true)
	add(me:GetAttribute("ClaimPos"), "hammer", rgb(122, 214, 128), "BASE")
	for _, d in list("Airdrops") do
		add({ X = d.x, Z = d.z }, "crate", rgb(255, 146, 52), "AIRDROP", true)
	end
	for _, b in list("Bandits") do -- only camps somebody has found
		add({ X = b.x, Z = b.z }, "skull", rgb(214, 74, 58), "BANDITS")
	end
	for _, t in list("Traders") do
		add({ X = t.x, Z = t.z }, "bag", rgb(246, 206, 66), string.upper(t.name or "TRADER"))
	end
	for _, v in list("Vehicles") do
		add({ X = v.x, Z = v.z }, "wheel", rgb(140, 200, 240), string.upper(v.name or "VEHICLE"))
	end
	for _, other in Players:GetPlayers() do
		local root = other ~= me and other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			add(root.Position, "dot", rgb(236, 233, 225), other.DisplayName)
		end
	end
	return pins
end

function MapView.pin(parent: Instance, pin: Pin, size: number): Frame
	local back = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundColor3 = rgb(16, 16, 15), BackgroundTransparency = 0.12, ZIndex = 12 }, parent)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, back)
	Kit.edge(back, pin.color, 1.5).LineJoinMode = Enum.LineJoinMode.Round
	Kit.glyph(back, pin.glyph, size * 0.21, size * 0.21, size * 0.58, pin.color, rgb(16, 16, 15))
	return back
end

-- The map in the corner. North is up; the player stays in the middle and only the dart turns.
function MapView.mini(parent: Instance, x: number, y: number, size: number, state: any)
	local port = new("Frame", { Name = "MiniMap", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = rgb(24, 28, 26), BackgroundTransparency = 0.1, ClipsDescendants = true }, parent)
	Kit.edge(port, Color3.new(), 2)
	local view = MapView.new(port)
	local over = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, port)
	local arrow = MapView.arrow(over, math.clamp(size * 0.11, 13, 19))
	text(over, "N", if size < 120 then 13 else 16, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(20, 16), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 22 }, true)
	local far = text(over, "", if size < 120 then 13 else 16, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(84, 232, 255), ZIndex = 22 }, true)
	local pins: { { any } } = {}
	local wait, wide = 0, 460 -- wide: studs from one side to the other
	local seen: Vector3? = nil
	return {
		port = port,
		step = function(dt: number, at: Vector3?, turn: number)
			if not at then
				return
			end
			wide += ((if state.driving then 820 else 460) - wide) * math.min(1, dt * 3)
			local scale = math.round(size / wide * 1000) / 1000
			if not seen or (seen - at).Magnitude > 0.4 or scale ~= view.scale then
				seen = at
				view.set(at.X, at.Z, scale)
			end
			arrow(size / 2, size / 2, turn)
			wait -= dt
			if wait <= 0 then
				wait = 0.5
				for _, p in pins do
					p[2]:Destroy()
				end
				table.clear(pins)
				for _, pin in MapView.pins(state) do
					table.insert(pins, { pin, MapView.pin(over, pin, if size < 120 then 14 else 17) })
				end
				local way = state.waypoint
				far.Text = if way then `{math.round(math.sqrt((way.X - at.X) ^ 2 + (way.Z - at.Z) ^ 2))} m` else ""
			end
			local rim = size / 2 - 10
			for _, p in pins do
				local px, py = view.at(p[1].x, p[1].z)
				local out = math.max(math.abs(px), math.abs(py)) / rim
				p[2].Visible = out <= 1 or p[1].far == true
				if out > 1 then
					px, py = px / out, py / out
				end
				p[2].Position = UDim2.fromOffset(size / 2 + px, size / 2 + py)
			end
		end,
	}
end

return MapView
