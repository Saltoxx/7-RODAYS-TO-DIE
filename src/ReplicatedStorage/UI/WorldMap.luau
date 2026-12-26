--!strict
-- The big map (M): drag it, zoom it, pick a town, pin a waypoint. MapView draws the picture and knows what to pin.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local MapView = require(script.Parent.MapView)
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen")) :: any
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town")) :: any

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local HALF = MapView.HALF

local WorldMap = {}

-- Where the map was left, kept while the screens are rebuilt
local zoom, midX, midZ = 3, 0, 0
local fresh = true

local function root(): BasePart?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function away(x: number, z: number): string
	local me = root()
	return if me then `{math.round(math.sqrt((x - me.Position.X) ^ 2 + (z - me.Position.Z) ^ 2))} m away` else ""
end

function WorldMap.new(screenRoot: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = if compact then view.w - 16 else math.min(view.w - 40, 1180)
	local H = if compact then view.h - 12 else math.min(view.h - 60, 760)
	local X, Y = math.floor((view.w - W) / 2), math.floor((view.h - H) / 2)
	local HEAD = if compact then 36 else 40

	local screen = new("Frame", { Name = "WorldMap", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, screenRoot)
	local panel = Kit.panel(screen, X, Y, W, H, "WORLD MAP", "look", HEAD)
	panel.title.TextSize = if compact then 18 else 21
	panel.title.TextColor3 = Kit.AMBER
	local coordText = text(panel.head, "", if compact then 14 else 17, { Body = true, Position = UDim2.fromOffset(150, 0), Size = UDim2.new(1, -150 - HEAD - 12, 1, 0), TextXAlignment = RIGHT, TextColor3 = rgb(196, 192, 182) })
	local closeBtn = Kit.button(panel.head, W - HEAD, 0, HEAD, HEAD, function()
		act.close()
	end)
	closeBtn:SetAttribute("Rest", Kit.INK)
	closeBtn.BackgroundColor3 = Kit.INK
	Kit.edge(closeBtn)
	Kit.glyph(closeBtn, "close", (HEAD - 18) / 2, (HEAD - 18) / 2, 18)

	local gap = if compact then 5 else 8
	local bodyH = H - HEAD - 2
	local sideW = if compact then 156 else 224
	local mapW, mapH = W - sideW - gap * 3, bodyH - gap * 2
	local port = new("TextButton", { -- a button, so that it takes the finger and the wheel away from the game
		Name = "Port", Text = "", Position = UDim2.fromOffset(gap, gap), Size = UDim2.fromOffset(mapW, mapH),
		BackgroundColor3 = rgb(12, 13, 12), ClipsDescendants = true, Selectable = false,
	}, panel.body)
	Kit.edge(port, rgb(120, 116, 108), 1)
	local world = MapView.new(port)
	local over = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, port)
	local wayLine = new("Path2D", { Color3 = rgb(84, 232, 255), Thickness = 2, ZIndex = 6, Visible = false }, over)
	local arrow = MapView.arrow(over, if compact then 17 else 22)

	-- the smallest zoom shows the whole world
	local fit = math.min(mapW, mapH) / (HALF * 2)
	local MOST = 1 / fit
	local shown = zoom
	local hold: { number }? = nil -- the place in the world that has to stay under the pointer while zooming, and where the pointer is

	local side = new("Frame", { Position = UDim2.fromOffset(mapW + gap * 2, gap), Size = UDim2.fromOffset(sideW, mapH), BackgroundColor3 = rgb(28, 28, 26), BackgroundTransparency = 0.25 }, panel.body)
	Kit.edge(side)

	local function zoomBy(by: number, px: number?, py: number?)
		local s = fit * shown
		hold = { world.x + (px or 0) / s, world.z + (py or 0) / s, px or 0, py or 0 }
		zoom = math.clamp(zoom * by, 1, MOST)
	end
	local function centre()
		local me = root()
		if me then
			midX, midZ, hold = me.Position.X, me.Position.Z, nil
			zoom = math.max(zoom, 4)
		end
	end

	local BTN = if compact then 40 else 34
	local sy = gap
	local function sideBtn(at: number, of: number, words: string, col: Color3, press: () -> ()): TextButton
		local w = (sideW - gap * (of + 1)) / of
		local b = Kit.button(side, gap + (at - 1) * (w + gap), sy, w, BTN, press)
		b:SetAttribute("Rest", col)
		b.BackgroundColor3 = col
		Kit.edge(b)
		text(b, words, if #words == 1 then 26 elseif compact then 13 else 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
		return b
	end
	local GREY = rgb(46, 45, 42)
	sideBtn(1, 3, "-", GREY, function() zoomBy(1 / 1.7) end)
	sideBtn(2, 3, "+", GREY, function() zoomBy(1.7) end)
	sideBtn(3, 3, "ALL", GREY, function() zoom, hold = 1, nil end)
	sy += BTN + gap
	sideBtn(1, 2, "FIND ME", Kit.ACTION, centre)
	sideBtn(2, 2, "CLEAR PIN", rgb(82, 34, 30), function() act.setWaypoint(nil) end)
	sy += BTN + gap

	local pinAt: (x: number, z: number) -> ()
	if view.pad then -- a controller has no pointer: it pins what is under the cross in the middle
		sideBtn(1, 1, "PIN THE MIDDLE", GREY, function() pinAt(world.x, world.z) end)
		sy += BTN + gap
		for _, s in { { 18, 2 }, { 2, 18 } } do
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s[1], s[2]), BackgroundColor3 = rgb(84, 232, 255), ZIndex = 24 }, over)
		end
	end

	local TITLE = if view.touch then "TAP THE MAP TO PIN" elseif view.pad then "RIGHT STICK MOVES IT" else "CLICK THE MAP TO PIN"
	local selTitle = text(side, TITLE, if compact then 14 else 17, { Position = UDim2.fromOffset(gap, sy), Size = UDim2.fromOffset(sideW - gap * 2, 20), TextTruncate = Enum.TextTruncate.AtEnd })
	sy += 21
	local selSub = text(side, if view.touch then "Drag to move it, two fingers to zoom." elseif view.pad then "Triggers zoom. Pick a town with the left stick." else "Drag to move it, wheel to zoom.", if compact then 13 else 15, {
		Body = true, Position = UDim2.fromOffset(gap, sy), Size = UDim2.fromOffset(sideW - gap * 2, 54), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = rgb(186, 182, 172),
	})
	sy += 56
	local chosen: string? = nil
	local tp = sideBtn(1, 1, "DEV: GO THERE", rgb(58, 98, 42), function()
		if chosen and state.isAdmin then
			act.teleport(chosen)
			act.close()
		end
	end)
	tp.Visible = false
	local afterTp = sy + BTN + gap

	-- What the pins mean, as far as there is room
	local legend = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(gap, afterTp), Size = UDim2.new(1, -gap * 2, 1, -afterTp - gap), ClipsDescendants = true }, side)
	local rows = math.floor((mapH - afterTp - gap) / 24)
	for i, l in {
		{ "pin", "Waypoint", rgb(84, 232, 255) }, { "bag", "Trader", rgb(246, 206, 66) }, { "check", "Your job", rgb(255, 226, 72) }, { "house", "Bedroll", rgb(122, 214, 128) }, { "hammer", "Base", rgb(122, 214, 128) },
		{ "bag", "Bag you died with", rgb(255, 112, 96) }, { "wheel", "Vehicle", rgb(140, 200, 240) }, { "crate", "Airdrop", rgb(255, 146, 52) }, { "dot", "Survivor", rgb(236, 233, 225) },
	} :: { { any } } do
		if i <= rows then
			MapView.pin(legend, { x = 0, z = 0, glyph = l[1], color = l[3], tag = "" }, 18).Position = UDim2.fromOffset(10, (i - 1) * 24 + 11)
			text(legend, l[2], if compact then 13 else 15, { Body = true, Position = UDim2.fromOffset(28, (i - 1) * 24), Size = UDim2.new(1, -28, 0, 22), TextColor3 = rgb(206, 202, 194) })
		end
	end

	-- Everything that stands at a place: what to move, where it belongs, its words and how wide they are
	type Mark = { at: GuiObject, x: number, z: number, label: TextLabel, wide: number, tall: number, low: number }
	local towns: { Mark }, pins: { Mark } = {}, {}
	local function name(words: string, size: number, color: Color3): TextLabel
		return text(over, words, size, { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(150, size + 2), TextXAlignment = CENTER, TextColor3 = color, ZIndex = 14, RichText = false }, true)
	end
	local function mark(at: GuiObject, x: number, z: number, label: TextLabel, low: number): Mark
		return { at = at, x = x, z = z, label = label, wide = label.TextBounds.X + 6, tall = label.TextSize + 2, low = low }
	end

	function pinAt(x: number, z: number)
		x, z = math.clamp(x, -HALF, HALF), math.clamp(z, -HALF, HALF)
		chosen, tp.Visible = nil, false
		local place, skulls, temp = Town.infoAt(x, z)
		selTitle.Text = string.upper(place)
		selSub.Text = `Danger {skulls} of 5 · {temp}°C\n{away(x, z)}`
		act.setWaypoint(Vector3.new(x, Gen.height(x, z), z))
	end

	local function choose(city: any)
		chosen = city.id
		selTitle.Text = string.upper(city.displayName)
		selSub.Text = `{city.subtitle}\nDanger {city.skulls} of 5 · {city.tempC}°C · {away(city.x, city.z)}`
		tp.Visible = state.isAdmin == true
		act.setWaypoint(Vector3.new(city.x, city.y, city.z))
	end
	for _, city in Town.CITIES do
		local major = city.blocks == 1
		local color = if city.skulls >= 4 then rgb(236, 92, 74) elseif city.skulls == 3 then rgb(240, 176, 74) else Kit.WHITE
		local spot = new(if view.pad then "TextButton" else "Frame", { Name = "City_" .. city.id, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = 11 }, over)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if major then 11 else 8, if major then 11 else 8), BackgroundColor3 = color, Rotation = 45 }, spot)
		Kit.edge(dot, Color3.new(), 1.5)
		table.insert(towns, mark(spot, city.x, city.z, name(city.displayName, if major then (if compact then 16 else 20) else (if compact then 14 else 16), color), 8))
		if view.pad then
			spot.Text = ""
			spot.Activated:Connect(function()
				choose(city)
			end)
		end
	end
	table.sort(towns, function(a, b) return a.label.TextSize > b.label.TextSize end)

	-- Puts every pin and name where it belongs now. A name that would cover another one waits until there is room.
	local function layout()
		local taken: { { number } } = {}
		for _, m in pins do
			local px, py = world.at(m.x, m.z)
			table.insert(taken, { px + mapW / 2 - m.low, py + mapH / 2 - m.low, px + mapW / 2 + m.low, py + mapH / 2 + m.low })
		end
		local dots = shown > MOST * 0.45 -- close up, the streets show where a town is
		for _, group in { pins, towns } do
			for _, m in group do
				local px, py = world.at(m.x, m.z)
				px, py = px + mapW / 2, py + mapH / 2
				local inside = px > -20 and px < mapW + 20 and py > -20 and py < mapH + 20
				m.at.Visible = inside
				m.at.Position = UDim2.fromOffset(px, py)
				if group == towns then
					(m.at:FindFirstChildOfClass("Frame") :: Frame).Visible = not dots
				end
				local free = false
				local x0, y0 = px - m.wide / 2, py + m.low
				for _, y in if inside then { y0, py - m.low - m.tall } else {} do -- under it, or else above it
					free, y0 = true, y
					for _, t in taken do
						if x0 < t[3] and x0 + m.wide > t[1] and y < t[4] and y + m.tall > t[2] then
							free = false
							break
						end
					end
					if free then
						break
					end
				end
				m.label.Visible = free
				if free then
					m.label.Position = UDim2.fromOffset(px, y0)
					table.insert(taken, { x0, y0, x0 + m.wide, y0 + m.tall })
				end
			end
		end
	end

	local function clampView()
		local s = fit * shown
		local halfW, halfH = mapW / 2 / s, mapH / 2 / s
		midX = if halfW >= HALF then 0 else math.clamp(midX, halfW - HALF, HALF - halfW)
		midZ = if halfH >= HALF then 0 else math.clamp(midZ, halfH - HALF, HALF - halfH)
	end

	-- DRAGGING, TAPPING, ZOOMING -------------------------------------------------------------------
	local ratio = function(): number -- real pixels to the ones used here
		return port.AbsoluteSize.X / mapW
	end
	local drag: { any }? = nil
	local pinch = 0
	port.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if drag then -- a second finger: this is a pinch, not a drag
				drag = nil
				return
			end
			drag = { input, input.Position, midX, midZ, false }
			hold = nil
		end
	end)
	port.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local at = (Vector2.new(input.Position.X, input.Position.Y) - port.AbsolutePosition) / ratio()
			zoomBy(if input.Position.Z > 0 then 1.35 else 1 / 1.35, at.X - mapW / 2, at.Y - mapH / 2)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if drag and (input == drag[1] or drag[1].UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			local by = (input.Position - drag[2]) / ratio()
			if drag[5] or by.Magnitude > 7 then
				drag[5] = true
				midX, midZ = drag[3] - by.X / (fit * shown), drag[4] - by.Y / (fit * shown)
				clampView()
			end
		end
	end)
	local lifted = UserInputService.InputEnded:Connect(function(input)
		if drag and input == drag[1] then
			local was = drag
			drag = nil
			if not was[5] and os.clock() > pinch then
				local at = (Vector2.new(input.Position.X, input.Position.Y) - port.AbsolutePosition) / ratio()
				local x, z = world.x + (at.X - mapW / 2) / world.scale, world.z + (at.Y - mapH / 2) / world.scale
				for _, city in Town.CITIES do
					if Vector2.new(city.x - x, city.z - z).Magnitude * world.scale < 20 then
						return choose(city)
					end
				end
				pinAt(x, z)
			end
		end
	end)
	local before = 1
	port.TouchPinch:Connect(function(touches: { Vector2 }, by: number, _speed: number, phase: Enum.UserInputState)
		drag = nil
		pinch = os.clock() + 0.3
		if phase == Enum.UserInputState.Begin then
			before = shown
		end
		local mid = Vector2.zero
		for _, t in touches do
			mid += t / #touches
		end
		local at = (mid - port.AbsolutePosition) / ratio()
		zoomBy(1, at.X - mapW / 2, at.Y - mapH / 2)
		zoom = math.clamp(before * by, 1, MOST)
	end)

	local stick, squeeze = Vector3.zero, 0
	local function pad(_: string, phase: Enum.UserInputState, input: InputObject)
		local on = phase ~= Enum.UserInputState.End and phase ~= Enum.UserInputState.Cancel
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			stick = if on and input.Position.Magnitude > 0.15 then input.Position else Vector3.zero
		else
			squeeze = if on then (if input.KeyCode == Enum.KeyCode.ButtonR2 then 1 else -1) else 0
		end
		return Enum.ContextActionResult.Sink
	end

	local self = {}
	local isOpen = false
	local stepping: RBXScriptConnection? = nil

	local function step(dt: number)
		if squeeze ~= 0 then
			zoomBy(1 + squeeze * dt * 1.8)
		end
		if stick.Magnitude > 0 then
			hold = nil
			midX += stick.X * dt * mapW * 0.9 / (fit * shown)
			midZ -= stick.Y * dt * mapW * 0.9 / (fit * shown)
		end
		local ease = 1 - math.exp(-dt * 14)
		shown = if math.abs(zoom - shown) < 0.004 * zoom then zoom else shown + (zoom - shown) * ease
		local x, z = world.x, world.z
		if hold then
			midX, midZ = hold[1] - hold[3] / (fit * shown), hold[2] - hold[4] / (fit * shown)
			clampView()
			x, z = midX, midZ
			if shown == zoom then
				hold = nil
			end
		else
			clampView()
			local quick = if drag then 1 else ease
			x += (midX - x) * quick
			z += (midZ - z) * quick
			if math.abs(midX - x) + math.abs(midZ - z) < 0.5 / (fit * shown) then
				x, z = midX, midZ
			end
		end
		local scale = fit * shown
		if x ~= world.x or z ~= world.z or scale ~= world.scale then
			world.set(x, z, scale)
			layout()
		end
		local me = root()
		wayLine.Visible = me ~= nil and state.waypoint ~= nil
		if me then
			local px, py = world.at(me.Position.X, me.Position.Z)
			local look = workspace.CurrentCamera.CFrame.LookVector
			arrow(px + mapW / 2, py + mapH / 2, math.deg(math.atan2(look.X, -look.Z)))
			if state.waypoint then
				local wx, wy = world.at(state.waypoint.X, state.waypoint.Z)
				wayLine:SetControlPoints({ Path2DControlPoint.new(UDim2.fromScale(px / mapW + 0.5, py / mapH + 0.5)), Path2DControlPoint.new(UDim2.fromScale(wx / mapW + 0.5, wy / mapH + 0.5)) })
			end
		end
	end

	function self.refresh()
		if not isOpen then
			return
		end
		local me = root()
		coordText.Text = if not me then "" elseif state.waypoint then `{state.place}   |   Waypoint {away(state.waypoint.X, state.waypoint.Z)}` else `{state.place}   |   {me.Position.X // 1}, {me.Position.Z // 1}`
		for _, m in pins do
			m.at:Destroy()
			m.label:Destroy()
		end
		table.clear(pins)
		for _, pin in MapView.pins(state) do
			local at = MapView.pin(over, pin, if compact then 18 else 21)
			table.insert(pins, mark(at, pin.x, pin.z, name(pin.tag, if compact then 12 else 14, pin.color), if compact then 9 else 11))
		end
		layout()
	end

	function self.setOpen(open: boolean)
		if open == isOpen then
			return
		end
		isOpen = open
		screen.Visible = open
		if stepping then
			stepping:Disconnect()
			stepping = nil
			ContextActionService:UnbindAction("MapPad")
		end
		if open then
			if fresh then
				fresh = false
				zoom = math.min(4, MOST)
			end
			local me = root()
			if me then
				midX, midZ = me.Position.X, me.Position.Z
			end
			shown, hold, drag, stick, squeeze = zoom, nil, nil, Vector3.zero, 0
			clampView()
			world.set(midX, midZ, fit * shown)
			ContextActionService:BindActionAtPriority("MapPad", pad, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Thumbstick2, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2)
			stepping = RunService.RenderStepped:Connect(step)
			self.refresh()
		end
	end
	screen.Destroying:Once(function()
		moved:Disconnect()
		lifted:Disconnect()
		if stepping then
			stepping:Disconnect()
			ContextActionService:UnbindAction("MapPad")
		end
	end)

	return self
end

return WorldMap
