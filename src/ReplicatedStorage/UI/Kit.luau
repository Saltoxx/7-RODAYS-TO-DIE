--!strict
-- The look: worn grey metal, black headers, square joined slots, condensed lettering, stencil glyphs.
local AssetService = game:GetService("AssetService")

local IconShapes = require(script.Parent.IconShapes)
local ItemModels = require(script.Parent.ItemModels)
local Progression = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Progression"))
local rgb = Color3.fromRGB

local Kit = {}

Kit.INK = rgb(9, 9, 9)
Kit.WHITE = rgb(236, 233, 225)
Kit.DIM = rgb(182, 178, 169)
Kit.RED = rgb(205, 42, 34)
Kit.GREEN = rgb(122, 190, 62)
Kit.AMBER = rgb(232, 150, 38)
Kit.ACTION = rgb(146, 92, 28)

-- The bar under a tool shows how worn it is.
function Kit.wear(left: number): Color3
	return if left > 0.6 then rgb(82, 160, 58) elseif left > 0.3 then rgb(206, 160, 40) else rgb(196, 52, 36)
end

local HEAD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
local BODY = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)

function Kit.new(class: string, props: { [string]: any }, parent: Instance?): any
	local object: any = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
		object.BackgroundColor3 = Kit.INK
	end
	if object:IsA("GuiButton") then
		object.AutoButtonColor = false
	end
	for name, value in props do
		object[name] = value
	end
	object.Parent = parent
	return object
end
local new = Kit.new

function Kit.at(x: number, y: number, w: number, h: number): { [string]: any }
	return { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
end

-- outline: black edge that keeps text readable over the world
function Kit.text(parent: Instance, words: string, size: number, props: { [string]: any }, outline: boolean?): TextLabel
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = if props.Body then BODY else HEAD,
		Text = words,
		TextSize = size,
		TextColor3 = Kit.WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
	})
	props.Body = nil
	for name, value in props do
		label[name] = value
	end
	if outline then
		new("UIStroke", { Color = Color3.new(), Thickness = 1.4, Transparency = 0.15 }, label)
	end
	label.Parent = parent
	return label
end

-- A flat sheet of real material seen straight on, so panels carry actual wear instead of a flat colour.
function Kit.grime(parent: GuiObject, material: Enum.Material, color: Color3, clear: number, z: number?)
	local view = new("ViewportFrame", {
		Name = "Grime",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = clear,
		Ambient = rgb(120, 120, 120),
		LightColor = rgb(190, 186, 176),
		LightDirection = Vector3.new(-1, -1.2, -0.7),
		ZIndex = z or 0,
	}, parent)
	new("Part", { Anchored = true, Size = Vector3.new(1600, 60, 1), Material = material, Color = color }, view)
	local camera = new("Camera", { FieldOfView = 10, CFrame = CFrame.lookAt(Vector3.new(3, 2, 120), Vector3.new(3, 2, 0)) }, view)
	view.CurrentCamera = camera
end

-- Stencil glyphs: x, y, width, height on a 100 grid, turn, roundness 0-1, true for a cut-out
-- Names that IconShapes also has use that artwork; their stencil here is only the fallback.
local GLYPHS: { [string]: { { any } } } = {
	health = { { 50, 50, 28, 84 }, { 50, 50, 84, 28 } },
	stamina = { { 28, 38, 34, 50 }, { 34, 56, 46, 30 }, { 66, 63, 56, 24, 0, 0.8 }, { 50, 83, 92, 11 }, { 58, 50, 20, 5, 35, 0, true } },
	food = { { 30, 28, 7, 40 }, { 42, 28, 7, 40 }, { 54, 28, 7, 40 }, { 42, 48, 31, 12 }, { 42, 72, 12, 48 }, { 74, 36, 17, 56, 0, 0.5 }, { 74, 74, 11, 44 } },
	water = { { 50, 64, 60, 60, 0, 1 }, { 50, 14, 12, 12, 0, 1 }, { 59.7, 33.7, 14, 43.8, -28.7 }, { 40.3, 33.7, 14, 43.8, 28.7 }, { 50, 46, 20, 40 } },
	weight = { { 72, 17, 23, 23, 0, 1 }, { 57, 46, 21, 48, 28 }, { 32, 34, 36, 44, 28, 0.25 }, { 40, 80, 13, 38, 12 }, { 60, 80, 13, 38, -18 }, { 76, 50, 9, 30, -30 } },
	cold = { { 50, 50, 10, 90 }, { 50, 50, 10, 90, 60 }, { 50, 50, 10, 90, -60 }, { 50, 50, 28, 28, 45 } },
	skull = { { 50, 40, 74, 68, 0, 0.8 }, { 50, 76, 42, 30, 0, 0.15 }, { 34, 44, 20, 20, 0, 1, true }, { 66, 44, 20, 20, 0, 1, true }, { 50, 62, 9, 12, 0, 0, true }, { 43, 84, 5, 16, 0, 0, true }, { 57, 84, 5, 16, 0, 0, true } },
	hammer = { { 40, 62, 15, 76, 45 }, { 64, 34, 64, 27, 45, 0.1 } },
	bag = { { 50, 60, 66, 70, 0, 0.3 }, { 50, 20, 34, 24, 0, 0.5 }, { 50, 21, 18, 12, 0, 0.5, true }, { 50, 68, 46, 7, 0, 0, true }, { 50, 44, 46, 5, 0, 0, true } },
	crate = { { 50, 54, 84, 68 }, { 50, 38, 84, 6, 0, 0, true }, { 50, 50, 20, 24 }, { 50, 52, 8, 10, 0, 0, true } },
	look = { { 40, 40, 62, 62, 0, 1 }, { 40, 40, 40, 40, 0, 1, true }, { 76, 76, 48, 15, 45 } },
	sort = { { 30, 22, 40, 12 }, { 37, 42, 54, 12 }, { 44, 62, 68, 12 }, { 51, 82, 82, 12 } },
	take = { { 50, 28, 20, 44 }, { 50, 50, 36, 36, 45 }, { 50, 32, 60, 24, 0, 0 , true }, { 50, 28, 20, 48 }, { 50, 86, 84, 13 }, { 14, 76, 12, 32 }, { 86, 76, 12, 32 } },
	close = { { 50, 50, 17, 100, 45, 0.3 }, { 50, 50, 17, 100, -45, 0.3 } },
	house = { { 74, 28, 12, 26 }, { 50, 66, 60, 48, 0, 0.1 }, { 50, 44, 58, 58, 45, 0.1 }, { 50, 77, 17, 32, 0, 0, true } },
	weapon = { { 58, 42, 17, 82, 45 }, { 32, 68, 13, 44, -45 }, { 20, 80, 17, 26, 45 } },
	fist = { { 50, 58, 62, 48, 0, 0.35 }, { 27, 34, 13, 30, 0, 0.8 }, { 42, 28, 13, 36, 0, 0.8 }, { 57, 28, 13, 36, 0, 0.8 }, { 72, 34, 13, 30, 0, 0.8 }, { 50, 86, 40, 20 } },
	reload = { { 22, 58, 20, 46 }, { 22, 34, 20, 34, 0, 1 }, { 22, 88, 24, 9 }, { 50, 58, 20, 46 }, { 50, 34, 20, 34, 0, 1 }, { 50, 88, 24, 9 }, { 78, 58, 20, 46 }, { 78, 34, 20, 34, 0, 1 }, { 78, 88, 24, 9 } },
	lock = { { 50, 66, 70, 52, 0, 0.1 }, { 50, 32, 48, 52, 0, 0.8 }, { 50, 36, 26, 38, 0, 0.8, true }, { 50, 62, 10, 30, 0, 0, true } },
	check = { { 27, 67, 45, 17, 45, 0.2 }, { 61, 53, 84, 17, -45, 0.2 } },
	pin = { { 50, 59.3, 33, 33, 45 }, { 50, 36, 66, 66, 0, 1 }, { 50, 36, 26, 26, 0, 1, true } },
	wheel = { { 50, 50, 96, 96, 0, 1 }, { 50, 50, 52, 52, 0, 1, true }, { 50, 50, 24, 24, 0, 1 } },
	dot = { { 50, 50, 70, 70, 0, 1 } },
	play = { { 28, 50, 24, 80, 0, 1 }, { 53, 36, 81.3, 24, 29.2, 1 }, { 53, 64, 81.3, 24, -29.2, 1 }, { 43, 50, 30, 30, 0, 1 } },
	globe = { { 50, 50, 92, 92, 0, 1 }, { 50, 50, 56, 74, 0, 1, true }, { 50, 50, 38, 74, 0, 1 }, { 50, 50, 8, 74, 0, 0, true }, { 50, 50, 74, 8, 0, 0, true } },
	person = { { 50, 28, 40, 40, 0, 1 }, { 50, 73, 80, 40, 0, 1 }, { 50, 82, 80, 22, 0, 0.3 } },
	people = { { 71, 30, 30, 30, 0, 1 }, { 72, 70, 50, 36, 0, 1 }, { 72, 79, 50, 20, 0, 0.3 }, { 36, 31, 46, 46, 0, 1, true }, { 36, 76, 78, 54, 0, 0.9, true }, { 36, 31, 34, 34, 0, 1 }, { 36, 73, 64, 38, 0, 1 }, { 36, 82, 64, 20, 0, 0.3 } },
	notes = { { 50, 50, 74, 90, 0, 0.2 }, { 28, 50, 6, 90, 0, 0, true }, { 59, 28, 36, 8, 0, 0, true }, { 59, 46, 36, 8, 0, 0, true }, { 53, 64, 24, 8, 0, 0, true } },
	gear = { { 50, 50, 22, 94, 0, 0.3 }, { 50, 50, 22, 94, 45, 0.3 }, { 50, 50, 22, 94, 90, 0.3 }, { 50, 50, 22, 94, 135, 0.3 }, { 50, 50, 70, 70, 0, 1 }, { 50, 50, 30, 30, 0, 1, true } },
	chat = { { 50, 43, 92, 66, 0, 0.5 }, { 32, 72, 26, 26, 45, 0.1 }, { 28, 43, 12, 12, 0, 1, true }, { 50, 43, 12, 12, 0, 1, true }, { 72, 43, 12, 12, 0, 1, true } },
	arrow = { { 52, 32, 67, 17, 45, 0.2 }, { 52, 68, 67, 17, -45, 0.2 } },
}

-- A glyph drawn at exactly the size it is shown, so edges stay smooth and cut-outs show what is behind them.
local drawn: { [string]: EditableImage | false } = {}
local function picture(name: string, size: number): EditableImage | false
	local id = `{name} {size}`
	if drawn[id] == nil then
		drawn[id] = false
		local ok, err = pcall(function()
			local traced = IconShapes.has(name)
			local ink = if traced then IconShapes.ink(name, size) else table.create(size * size, 0)
			for _, p in if traced then {} else GLYPHS[name] do
				local unit = size / 100
				local cx, cy, hw, hh = p[1] * unit, p[2] * unit, p[3] * unit / 2, p[4] * unit / 2
				local cos, sin = math.cos(math.rad(p[5] or 0)), math.sin(math.rad(p[5] or 0))
				local round = (p[6] or 0) * math.min(hw, hh)
				for i = 0, size * size - 1 do
					local dx, dy = i % size + 0.5 - cx, i // size + 0.5 - cy
					local ax, ay = math.abs(dx * cos + dy * sin) - hw + round, math.abs(dy * cos - dx * sin) - hh + round
					local far = math.sqrt(math.max(ax, 0) ^ 2 + math.max(ay, 0) ^ 2) + math.min(math.max(ax, ay), 0) - round
					local cover = math.clamp(0.5 - far, 0, 1)
					ink[i + 1] = if p[7] then math.min(ink[i + 1], 1 - cover) else math.max(ink[i + 1], cover)
				end
			end
			local pixels = buffer.create(size * size * 4)
			for i, much in ink do
				buffer.writeu32(pixels, (i - 1) * 4, 0xFFFFFF + math.round(much * 255) * 0x1000000)
			end
			local image = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
			image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
			drawn[id] = image
		end)
		if not ok then
			print(`The {name} icon is drawn from frames: {err}`)
		end
	end
	return drawn[id]
end

-- hole: what to paint cut-outs with where the picture cannot be made
function Kit.glyph(parent: Instance, name: string, x: number, y: number, size: number, color: Color3?, hole: Color3?): Frame
	local holder = new("Frame", { Name = "Glyph", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
	local label = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ImageColor3 = color or Kit.WHITE }, holder)
	local function frames()
		for order, p in GLYPHS[name] do
			local piece = new("Frame", {
				Name = if p[7] then "Hole" else "Ink",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(p[1] / 100, p[2] / 100),
				Size = UDim2.fromScale(p[3] / 100, p[4] / 100),
				Rotation = p[5] or 0,
				BackgroundColor3 = if p[7] then hole or Kit.INK else label.ImageColor3,
				ZIndex = order,
			}, holder)
			if p[6] and p[6] > 0 then
				new("UICorner", { CornerRadius = UDim.new(p[6] / 2, 0) }, piece)
			end
		end
	end
	local plain = false
	local function paint()
		local pixels = math.min(math.round(holder.AbsoluteSize.X), 256)
		if pixels < 1 or plain then
			return
		end
		local image = picture(name, pixels)
		if image then
			label.ImageContent = Content.fromObject(image)
		else
			plain, label.Visible = true, false
			frames()
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
	paint()
	return holder
end

function Kit.tint(glyph: Frame, color: Color3)
	for _, d in glyph:GetChildren() do
		if d:IsA("ImageLabel") then
			d.ImageColor3 = color
		elseif d.Name == "Ink" then
			(d :: Frame).BackgroundColor3 = color
		end
	end
end

function Kit.edge(parent: Instance, color: Color3?, thickness: number?): UIStroke
	return new("UIStroke", {
		Color = color or Color3.new(),
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
	}, parent)
end

export type Panel = { frame: Frame, head: Frame, body: Frame, title: TextLabel }

function Kit.panel(parent: Instance, x: number, y: number, w: number, h: number, title: string, glyph: string, head: number): Panel
	local frame = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, parent)
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, head), BackgroundTransparency = 0.04, Active = true }, frame)
	Kit.glyph(top, glyph, 9, (head - 20) / 2, 20)
	local label = Kit.text(top, title, 20, { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -40, 1, -1) })
	local body = new("Frame", {
		Position = UDim2.fromOffset(0, head + 2),
		Size = UDim2.new(1, 0, 1, -head - 2),
		BackgroundColor3 = rgb(78, 78, 77),
		BackgroundTransparency = 0.08,
		Active = true,
	}, frame)
	-- Rock reads as scuffed steel at this distance. Kept faint so it never looks like a pattern.
	Kit.grime(body, Enum.Material.Rock, rgb(132, 132, 131), 0.84)
	Kit.grime(top, Enum.Material.Rock, rgb(80, 80, 79), 0.86)
	new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.8 }, body)
	Kit.edge(body)
	Kit.edge(top)
	return { frame = frame, head = top, body = body, title = label }
end

-- Flat square key: lights up when pointed at, sinks when pressed.
function Kit.button(parent: Instance, x: number, y: number, w: number, h: number, press: () -> ()): TextButton
	local button = new("TextButton", { Text = "", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = rgb(38, 37, 35), BackgroundTransparency = 0.1 }, parent)
	local rest = button.BackgroundColor3
	local function lit(on: boolean, down: boolean?)
		local base = button:GetAttribute("Rest") or rest
		button.BackgroundColor3 = if down then base:Lerp(Color3.new(), 0.35) elseif on then base:Lerp(Color3.new(1, 1, 1), 0.2) else base
	end
	button.MouseButton1Down:Connect(function() lit(true, true) end)
	button.MouseButton1Up:Connect(function() lit(true) end)
	button.MouseEnter:Connect(function() lit(true) end)
	button.MouseLeave:Connect(function() lit(false) end)
	button.SelectionGained:Connect(function() lit(true) end)
	button.SelectionLost:Connect(function() lit(false) end)
	button.Activated:Connect(press)
	return button
end

export type Slot = { button: TextButton, show: (item: any) -> (), pick: (on: boolean) -> () }

function Kit.slot(parent: Instance, x: number, y: number, size: number, press: () -> (), shade: boolean?): Slot
	local button = Kit.button(parent, x, y, size, size, press)
	button:SetAttribute("Rest", if shade then rgb(38, 38, 36) else rgb(110, 108, 103))
	button.BackgroundColor3 = button:GetAttribute("Rest") :: Color3
	button.BackgroundTransparency = if shade then 0.16 else 0.25
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(186, 184, 178)) }, button)
	Kit.edge(button)
	local view = ItemModels.new(button, UDim2.fromScale(0.5, 0.48), UDim2.fromScale(0.92, 0.92))
	local grade = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 5), Visible = false, ZIndex = 3 }, button)
	local wear = new("Frame", { Size = UDim2.fromScale(1, 1), ZIndex = 3 }, grade)
	local qBadge = Kit.text(button, "", 12, { Body = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 1), Size = UDim2.fromOffset(22, 14), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, true)
	local count = Kit.text(button, "", 17, { Body = true, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -3), Size = UDim2.fromOffset(size, 18), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 }, true)
	local ring = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), Visible = false, ZIndex = 4 }, button)
	Kit.edge(ring, Kit.WHITE, 2)
	return {
		button = button,
		show = function(item)
			ItemModels.show(view, if item then item.id else nil, if item then item.skin else nil)
			count.Text = if item and item.n > 1 then tostring(item.n) else ""
			grade.Visible = item ~= nil and item.grade ~= nil
			if item and item.grade then
				wear.BackgroundColor3 = Kit.wear(item.wear or 1)
				wear.Size = UDim2.fromScale(item.wear or 1, 1)
				qBadge.Text = `Q{item.grade}`
				qBadge.TextColor3 = Progression.QUALITY_COLORS[item.grade] or Kit.WHITE
			else
				qBadge.Text = ""
			end
		end,
		pick = function(on)
			ring.Visible = on
			button.ZIndex = if on then 3 else 2 -- keeps the ring above its neighbours
		end,
	}
end

export type Bar = { set: (value: number, most: number) -> () }

function Kit.bar(parent: Instance, x: number, y: number, w: number, h: number, glyph: string, color: Color3, size: number): Bar
	local back = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = rgb(22, 21, 20), BackgroundTransparency = 0.2 }, parent)
	Kit.edge(back)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, back)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 150, 150)) }, fill)
	Kit.grime(fill, Enum.Material.CorrodedMetal, color, 0.72)
	local icon = h - 8
	Kit.glyph(back, glyph, 5, 4, icon, nil, color)
	local label = Kit.text(back, "", size, { Body = true, Position = UDim2.fromOffset(icon + 6, 0), Size = UDim2.new(1, -icon - 10, 1, 0), TextXAlignment = Enum.TextXAlignment.Center }, true)
	return {
		set = function(value, most)
			fill.Size = UDim2.fromScale(math.clamp(value / most, 0, 1), 1)
			label.Text = if w > 100 then `{value}/{most}` else tostring(value)
		end,
	}
end

return Kit
