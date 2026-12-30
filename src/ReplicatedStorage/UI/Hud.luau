--!strict
-- Everything on screen while playing. Hugs the edges so the middle stays clear.
local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local MapView = require(script.Parent.MapView)
local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Items"))
local Progression = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Progression"))
local new, text, rgb = Kit.new, Kit.text, Color3.fromRGB

local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local Hud = {}

-- The controller buttons for what prompts call by keyboard and mouse
local PAD = { E = "[X]", LMB = "[RT]", RMB = "[LT]", R = "[LB]", T = "[D-pad down]", P = "[Hold D-pad down]", F = "[D-pad down]", M = "[D-pad up]", L = "[Hold B]", F2 = "" }
export type View = { w: number, h: number, compact: boolean, touch: boolean, pad: boolean, topLeft: number, topRight: number }

local function timeLeft(hours: number): string
	local days, rest = hours // 24, hours % 24
	return if days > 0 then `{days}D {rest}H` else `{rest}H`
end

local function tint(words: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{words}</font>`
end

-- Under a first step that has to be made: what is still missing and where it comes from, or what to press.
local FROM: { [string]: string } = { wood = "hit trees", stone = "hit boulders", cloth = "hit sofas, beds and rugs" }
local function howTo(view: View, state: any, id: string): string
	if id == "trader" then
		return if view.touch then "Open MAP" elseif view.pad then "Map: D-pad up" else "Map: M"
	elseif id == "search" and state.town then
		return `Follow the road to {state.town.name}: {state.town.far} m`
	end
	for _, recipe in Data.RECIPES do
		if recipe.id == id then
			if Data.ALL[id].place and Data.count(state.bag, id) + Data.count(state.belt, id) > 0 then
				return "Hold it from the bar, then place it"
			end
			for _, need in recipe.needs do
				local short = need[2] - Data.count(state.bag, need[1]) - Data.count(state.belt, need[1])
				if short > 0 then
					return `{short} more {Data.ALL[need[1]].name:lower()}: {FROM[need[1]]}`
				end
			end
			return if view.touch then "Open your BAG" elseif view.pad then "Open your bag: Y" else "Open your bag: Tab"
		end
	end
	return ""
end

function Hud.new(root: Frame, view: View, state: any, act: any)
	local w, h, compact, touch = view.w, view.h, view.compact, view.touch
	local small = if compact then 14 else 17
	local big = if compact then 17 else 21
	local edge = if compact then 8 else 10

	-- Shown only while no menu is open
	local field = new("Frame", { Name = "Field", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, root)

	-- Red edges on horde night, drawn past the safe area so they reach the real screen edge
	local danger = new("Frame", { Name = "Danger", BackgroundTransparency = 1, Position = UDim2.fromOffset(-90, -90), Size = UDim2.new(1, 180, 1, 180), ZIndex = -5 }, root)
	local deep, tall = 90 + w * 0.13, 90 + h * 0.14
	for turn, size in { [0] = UDim2.new(0, deep, 1, 0), [180] = UDim2.new(0, deep, 1, 0), [90] = UDim2.new(1, 0, 0, tall), [270] = UDim2.new(1, 0, 0, tall) } do
		local far = if turn == 180 or turn == 270 then 1 else 0
		local side = new("Frame", { AnchorPoint = Vector2.new(far, far), Position = UDim2.fromScale(far, far), Size = size, BackgroundColor3 = rgb(78, 4, 2) }, danger)
		new("UIGradient", { Rotation = turn, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, side)
	end

	-- The edges darken when a zombie hits the player
	local hurtFlash = new("Frame", { Name = "HurtFlash", BackgroundTransparency = 1, Position = UDim2.fromOffset(-90, -90), Size = UDim2.new(1, 180, 1, 180), ZIndex = -4, Visible = false }, root)
	local hurtSides: { Frame } = {}
	local hurtDeep, hurtTall = 90 + w * 0.19, 90 + h * 0.21
	for turn, size in { [0] = UDim2.new(0, hurtDeep, 1, 0), [180] = UDim2.new(0, hurtDeep, 1, 0), [90] = UDim2.new(1, 0, 0, hurtTall), [270] = UDim2.new(1, 0, 0, hurtTall) } do
		local far = if turn == 180 or turn == 270 then 1 else 0
		local side = new("Frame", { AnchorPoint = Vector2.new(far, far), Position = UDim2.fromScale(far, far), Size = size, BackgroundColor3 = rgb(92, 62, 20), BackgroundTransparency = 1 }, hurtFlash)
		new("UIGradient", { Rotation = turn, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.55, 0.65), NumberSequenceKeypoint.new(1, 1) }) }, side)
		table.insert(hurtSides, side)
	end
	local hurtLeft = 0

	-- Compass -------------------------------------------------------------
	local compassW = if compact then math.min(230, view.topRight - view.topLeft - 190) else 300
	local PER_DEGREE = if compact then 2.1 else 2.5
	local middle = math.clamp(w / 2, view.topLeft + compassW / 2, view.topRight - compassW / 2)
	local strip = new("Frame", { Position = UDim2.fromOffset(middle - compassW / 2, 6), Size = UDim2.fromOffset(compassW, 27), BackgroundColor3 = rgb(40, 40, 38), BackgroundTransparency = 0.35, ClipsDescendants = true }, root)
	Kit.grime(strip, Enum.Material.Rock, rgb(130, 127, 120), 0.7)
	Kit.edge(strip)
	new("Frame", { Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.25 }, strip)
	local marks: { { any } } = {}
	local NAMES = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }
	for degrees = 0, 345, 15 do
		local name = NAMES[degrees]
		local mark
		if name then
			mark = text(strip, name, if #name == 1 then 23 else 17, { Size = UDim2.fromOffset(30, 22), AnchorPoint = Vector2.new(0.5, 0), TextXAlignment = CENTER, TextColor3 = if #name == 1 then Kit.WHITE else rgb(196, 193, 184) }, true)
		else
			mark = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(2, 6), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.2 }, strip)
		end
		table.insert(marks, { mark, degrees, if name then 1 else 22 })
	end
	local function marker(glyph: string, degrees: number, color: Color3): Frame
		local pin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 3 }, strip)
		Kit.glyph(pin, glyph, 1, 1, 17, color)
		table.insert(marks, { pin, degrees, 1 })
		return pin
	end
	local hordePin = marker("skull", 68, rgb(226, 52, 42))
	local hordePinEntry = marks[#marks]
	local wayPin = marker("look", 0, rgb(84, 232, 255))
	local wayPinEntry = marks[#marks]
	wayPin.Visible = false
	local dropPin = marker("crate", 0, rgb(255, 146, 52))
	local dropPinEntry = marks[#marks]
	dropPin.Visible = false
	local questPin = marker("check", 0, rgb(255, 224, 72))
	local questPinEntry = marks[#marks]
	questPin.Visible = false
	local townPin = marker("house", 0, Kit.WHITE) -- for a new survivor: the nearest town
	local townPinEntry = marks[#marks]
	townPin.Visible = false
	local bagPin = marker("bag", 0, rgb(255, 112, 96)) -- what they died with
	local bagPinEntry = marks[#marks]
	bagPin.Visible = false
	local squadPin = marker("people", 0, rgb(92, 236, 174)) -- shared Co-op Squad waypoint
	local squadPinEntry = marks[#marks]
	squadPin.Visible = false

	local clock = text(root, "", big, { Position = UDim2.fromOffset(middle - 200, 35), Size = UDim2.fromOffset(400, 24), TextXAlignment = CENTER }, true)
	local alarm = text(root, "HORDE NIGHT", if compact then 20 else 26, { Position = UDim2.fromOffset(middle - 200, if compact then 54 else 60), Size = UDim2.fromOffset(400, 28), TextXAlignment = CENTER, TextColor3 = rgb(232, 52, 40) }, true)
	local countdown = text(root, "", small, { Position = UDim2.fromOffset(middle - 200, if compact then 55 else 60), Size = UDim2.fromOffset(400, 20), TextXAlignment = CENTER }, true)
	local saveNote = text(root, "SAVING IS DOWN. IT KEEPS TRYING, SO STAY IN THE GAME IF YOU CAN", small, { Position = UDim2.fromOffset(middle - 260, if compact then 100 else 112), Size = UDim2.fromOffset(520, 20), TextXAlignment = CENTER, TextColor3 = Kit.AMBER, Visible = false }, true)

	-- Place and goal --------------------------------------------------------
	local rightEdge = math.min(view.topRight, w) - edge
	local placeW = if compact then 196 else 252
	local place = new("Frame", { Position = UDim2.fromOffset(rightEdge - placeW, 6), Size = UDim2.fromOffset(placeW, if compact then 24 else 27), BackgroundTransparency = 0.22 }, root)
	Kit.grime(place, Enum.Material.Rock, rgb(96, 94, 90), 0.75)
	Kit.edge(place)
	local placeText = text(place, "Harlow", if compact then 15 else 19, { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -96, 1, -1), TextTruncate = Enum.TextTruncate.AtEnd })
	local placeSkulls: { Frame } = {}
	for i = 1, 5 do
		local skull = Kit.glyph(place, "skull", placeW - 92 + i * 15, if compact then 5 else 6, 13, if i <= 2 then Kit.AMBER else rgb(70, 68, 64))
		table.insert(placeSkulls, skull)
	end
	local y = if compact then 32 else 38
	local goals = {}
	for i, line in {
		{ "", big, if compact then 21 else 25 },
		{ "", small + 1, if compact then 19 else 22 },
		{ "", small + 1, 19 },
	} do
		goals[i] = text(root, line[1] :: string, line[2] :: number, { Name = "Goal", Position = UDim2.fromOffset(rightEdge - 260, y), Size = UDim2.fromOffset(260, 20), TextXAlignment = RIGHT }, true)
		y += line[3] :: number
	end

	-- Vitals, ally and status effects ---------------------------------------
	local vitalsW, barH = if compact then 128 else 146, if compact then 20 else 22
	local half = (vitalsW - 2) / 2
	local top = if compact then 62 elseif touch then 66 else h - edge - barH * 3 - 4
	local stamina = Kit.bar(root, edge, top, vitalsW, barH, "stamina", rgb(168, 124, 34), small + 1)
	local health = Kit.bar(root, edge, top + barH + 2, vitalsW, barH, "health", rgb(152, 34, 28), small + 1)
	local food = Kit.bar(root, edge, top + barH * 2 + 4, half, barH, "food", rgb(92, 118, 46), small)
	local water = Kit.bar(root, edge + half + 2, top + barH * 2 + 4, half, barH, "water", rgb(54, 110, 142), small)

	-- Compact Status Effect & Stealth Pill Strip above Vitals
	local statusRow = new("Frame", {
		Name = "StatusEffects",
		Position = UDim2.fromOffset(edge, top - 28),
		Size = UDim2.fromOffset(320, 22),
		BackgroundTransparency = 1,
	}, root)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, statusRow)
	local function makePill(order: number, bg: Color3): (Frame, TextLabel)
		local f = new("Frame", { Size = UDim2.fromOffset(82, 22), BackgroundColor3 = bg, BackgroundTransparency = 0.12, LayoutOrder = order, Visible = false }, statusRow)
		Kit.edge(f)
		local lbl = text(f, "", 13, { Body = true, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.WHITE })
		return f, lbl
	end
	local sneakPill, sneakLbl = makePill(1, rgb(44, 86, 104))
	local bleedPill, bleedLbl = makePill(2, rgb(150, 92, 30))
	local infectPill, infectLbl = makePill(3, rgb(68, 122, 34))
	local legPill, legLbl = makePill(4, rgb(176, 98, 28))
	local bruisePill, bruiseLbl = makePill(4, rgb(112, 62, 104))
	local buffPill, buffLbl = makePill(5, rgb(46, 112, 146))
	local tempPill, tempLbl = makePill(6, rgb(56, 108, 168))
	local heatPill, heatLbl = makePill(7, rgb(186, 92, 28))

	-- The small map: above the bars, or on a touch screen beside them, clear of the walking thumb
	local mini: any = nil
	local function placeMap()
		if mini then
			mini.port:Destroy()
			mini = nil
		end
		local grow = state.settings.map
		if grow > 0 then
			local size = math.floor(if compact then 84 * math.min(grow, 1.1) elseif touch then 130 * math.min(grow, 1.15) else 172 * grow)
			mini = if touch then MapView.mini(field, edge + vitalsW + 8, top, size, state) else MapView.mini(field, edge, (if compact then h - edge else top - 34) - size, size, state)
		end
	end
	placeMap()

	-- Belt --------------------------------------------------------------------
	local places, cell = if compact then 5 else 10, if compact then 50 else 52
	local beltW = places * cell
	local beltX = w / 2 - beltW / 2 + (if compact then 29 elseif touch then 8 else 0)
	local beltY = h - cell - (if compact then 6 else 8)
	local tray = new("Frame", { Position = UDim2.fromOffset(beltX, beltY), Size = UDim2.fromOffset(beltW, cell), BackgroundColor3 = rgb(72, 70, 66), BackgroundTransparency = 0.22 }, root)
	Kit.grime(tray, Enum.Material.Rock, rgb(150, 147, 140), 0.68)
	local slots = {}
	for i = 1, places do
		local slot = Kit.slot(root, beltX + (i - 1) * cell, beltY, cell, function() act.hold(i) end)
		if not touch then
			text(slot.button, tostring(i % 10), 16, { Body = true, Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(16, 17), TextTransparency = 0.25, ZIndex = 3 }, true)
		end
		slots[i] = slot
	end
	local locked = new("Frame", { Active = true, Visible = false, ZIndex = 9, Position = tray.Position, Size = tray.Size, BackgroundColor3 = rgb(14, 14, 13), BackgroundTransparency = 0.3 }, root) -- over the belt while driving
	if touch then
		local bag = Kit.button(root, beltX - cell - 8, beltY, cell, cell, act.bag)
		Kit.edge(bag)
		Kit.glyph(bag, "bag", cell / 2 - 15, cell / 2 - 15, 30, nil, rgb(38, 37, 35))
	end

	local heldName = text(field, "", small + 1, { Position = UDim2.fromOffset(beltX, beltY - 24), Size = UDim2.fromOffset(beltW, 20), TextXAlignment = CENTER, TextColor3 = rgb(224, 218, 204), TextTransparency = 1 }, true)
	local heldEdge = heldName:FindFirstChildOfClass("UIStroke") :: UIStroke
	heldEdge.Transparency = 1
	local heldLeft = 0
	local lastHeldId: string? = nil

	local status = text(root, "", big, { Position = UDim2.fromOffset(w / 2 - 250, beltY - (if touch then 60 else 46)), Size = UDim2.fromOffset(500, 24), TextXAlignment = CENTER, TextTransparency = 1 }, true)
	local statusEdge = status:FindFirstChildOfClass("UIStroke") :: UIStroke
	statusEdge.Transparency = 1
	local statusLeft = 0

	-- Vehicle Speedometer, Fuel & Hull HP Bar (visible while driving a vehicle)
	local vehBar = new("Frame", {
		Name = "VehicleHUD",
		Position = UDim2.fromOffset(w / 2 - 165, beltY - 78),
		Size = UDim2.fromOffset(330, 56),
		BackgroundColor3 = rgb(24, 24, 22),
		BackgroundTransparency = 0.2,
		Visible = false,
	}, field)
	Kit.edge(vehBar, Kit.AMBER, 1)
	local vehTitle = text(vehBar, "MOTORCYCLE", 16, { Position = UDim2.fromOffset(10, 3), Size = UDim2.fromOffset(165, 20), TextColor3 = Kit.AMBER })
	local vehSpeed = text(vehBar, "0 km/h", 19, { Position = UDim2.new(1, -130, 0, 2), Size = UDim2.fromOffset(120, 22), TextXAlignment = RIGHT, TextColor3 = Kit.WHITE })
	local vehFuelTrack = new("Frame", { Position = UDim2.fromOffset(10, 26), Size = UDim2.fromOffset(148, 9), BackgroundColor3 = rgb(14, 14, 13) }, vehBar)
	Kit.edge(vehFuelTrack)
	local vehFuelFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(214, 146, 44) }, vehFuelTrack)
	local vehHpTrack = new("Frame", { Position = UDim2.fromOffset(166, 26), Size = UDim2.fromOffset(154, 9), BackgroundColor3 = rgb(14, 14, 13) }, vehBar)
	Kit.edge(vehHpTrack)
	local vehHpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(78, 178, 92) }, vehHpTrack)
	local vehFuelLbl = text(vehBar, "[F] Lights · [Space] Exit", 12, { Body = true, Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 15), TextXAlignment = CENTER, TextColor3 = rgb(186, 182, 172) })

	-- Blood Moon Dawn Summary Card (pops at 04:00 dawn / horde clear)
	local recapCard = new("Frame", {
		Name = "BloodMoonRecap",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromOffset(if compact then 320 else 410, 236),
		BackgroundColor3 = rgb(20, 18, 18),
		BackgroundTransparency = 0.08,
		Visible = false,
		ZIndex = 30,
	}, root)
	Kit.edge(recapCard, rgb(216, 62, 48), 2)
	local recapTitle = text(recapCard, "BLOOD MOON SURVIVED", 24, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 28), TextXAlignment = CENTER, TextColor3 = Kit.AMBER, ZIndex = 31 })
	local recapSub = text(recapCard, "THE WASTELAND FALLS QUIET", 13, { Body = true, Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 18), TextXAlignment = CENTER, TextColor3 = rgb(186, 182, 174), ZIndex = 31 })
	local recapBody = text(recapCard, "", 17, { Body = true, Position = UDim2.fromOffset(22, 66), Size = UDim2.new(1, -44, 0, 118), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Kit.WHITE, ZIndex = 31 })
	local recapClose = Kit.button(recapCard, if compact then 95 else 135, 192, 140, 34, function()
		recapCard.Visible = false
	end)
	recapClose.ZIndex = 31
	recapClose.BackgroundColor3 = rgb(58, 98, 42)
	Kit.edge(recapClose, Kit.WHITE, 1)
	text(recapClose, "CONTINUE", 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, ZIndex = 32 })
	local recapLeft = 0

	-- Ammo and pickups ----------------------------------------------------------
	local ammoRight = if compact then beltX + beltW elseif touch then beltX + beltW - 24 else rightEdge
	local ammoY = if touch then beltY - 38 else h - 42
	local ammo = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(ammoRight - 160, ammoY), Size = UDim2.fromOffset(160, 32) }, field)
	local ammoText = text(ammo, "", if compact then 19 else 25, { Size = UDim2.new(1, -32, 1, 0), TextXAlignment = RIGHT }, true)
	local ammoView = ItemModels.new(ammo, UDim2.new(1, -13, 0.5, 0), UDim2.fromOffset(28, 28))

	local feedMost = if compact then 2 else 4
	local feedBottom = if compact then 206 elseif touch then h - 300 else h - 52
	local feed: { { any } } = {}
	local function placeFeed()
		for i, row in feed do
			row[1].Position = UDim2.fromOffset(rightEdge - 240, feedBottom - (#feed - i + 1) * 28)
		end
	end

	-- Middle ----------------------------------------------------------------------
	local cx, cy = w / 2, h / 2
	local crossLines: { { any } } = {}
	for _, l in { { -24, -1, 13, 2 }, { 11, -1, 13, 2 }, { -1, -24, 2, 13 }, { -1, 11, 2, 13 } } do
		local line = new("Frame", { Position = UDim2.fromOffset(cx + l[1], cy + l[2]), Size = UDim2.fromOffset(l[3], l[4]), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.1 }, field)
		local edge2 = Kit.edge(line)
		edge2.Transparency = 0.55
		table.insert(crossLines, { line, edge2 })
	end
	local hitTicks: { Frame } = {}
	for _, t in { { -9, -9, 45 }, { 9, -9, -45 }, { -9, 9, -45 }, { 9, 9, 45 } } do
		local tick = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + t[1], cy + t[2]), Size = UDim2.fromOffset(10, 2), Rotation = t[3], BackgroundColor3 = Kit.AMBER, BackgroundTransparency = 1, ZIndex = 6 }, field)
		table.insert(hitTicks, tick)
	end
	local hitLeft = 0

	-- Holographic red-dot reticle for the Assault Rifle optic window
	local holo = new("Frame", { Name = "Holo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, field)
	local holoRing = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1 }, holo)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, holoRing)
	local holoStroke = new("UIStroke", { Color = rgb(245, 44, 34), Thickness = 1.4, Transparency = 0.4 }, holoRing)
	local holoDot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = rgb(255, 52, 38) }, holo)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, holoDot)
	local holoDotEdge = new("UIStroke", { Color = Color3.new(), Thickness = 0.8, Transparency = 0.55 }, holoDot)
	local holoTicks: { Frame } = {}
	for _, t in { { 0, -11, 1.5, 4 }, { 0, 11, 1.5, 4 }, { -11, 0, 4, 1.5 }, { 11, 0, 4, 1.5 } } do
		table.insert(holoTicks, new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, t[1], 0.5, t[2]), Size = UDim2.fromOffset(t[3], t[4]), BackgroundColor3 = rgb(245, 44, 34) }, holo))
	end

	-- Gritty mil-dot sniper scope overlay for the Hunting Rifle (replaces opaque scope lens at full ADS)
	local scope = new("Frame", { Name = "Scope", BackgroundTransparency = 1, Position = UDim2.fromOffset(-160, -160), Size = UDim2.new(1, 320, 1, 320), Visible = false, ZIndex = -2 }, field)
	local lens = math.floor(math.min(w, h) * 0.84)
	local scx, scy = cx + 160, cy + 160
	local halfL = math.floor(lens / 2)
	local scopeParts: { { any } } = {}
	local function addMask(px: number, py: number, sw: number, sh: number)
		local f = new("Frame", { Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(sw, sh), BackgroundColor3 = Color3.new() }, scope)
		table.insert(scopeParts, { f, 0 })
	end
	-- Solid black outer mask around the square bounding the circular lens
	local totalW, totalH = w + 320, h + 320
	addMask(0, 0, totalW, math.max(0, scy - halfL + 1))
	addMask(0, scy + halfL - 1, totalW, math.max(0, totalH - (scy + halfL) + 2))
	addMask(0, scy - halfL, math.max(0, scx - halfL + 1), lens + 2)
	addMask(scx + halfL - 1, scy - halfL, math.max(0, totalW - (scx + halfL) + 2), lens + 2)
	-- Circular aperture with thick black border filling the 4 corners inside the bounding square
	local circle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(scx, scy), Size = UDim2.fromOffset(lens, lens), BackgroundTransparency = 1, ClipsDescendants = true }, scope)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, circle)
	local circleMask = new("UIStroke", { Color = Color3.new(), Thickness = math.ceil(lens * 0.28), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, circle)
	-- Inner scope glass bezel ring
	local bezel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1 }, circle)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bezel)
	local bezelStroke = new("UIStroke", { Color = rgb(24, 24, 22), Thickness = 5, Transparency = 0.2 }, bezel)
	-- Crisp 2px crosshairs + heavy outer duplex posts + mil-dot rangefinder ticks
	local function scopeLine(ax: number, ay: number, lw: number, lh: number, alpha: number)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, ax, 0.5, ay), Size = UDim2.fromOffset(lw, lh), BackgroundColor3 = rgb(10, 10, 10) }, circle)
		table.insert(scopeParts, { f, alpha })
	end
	scopeLine(0, 0, lens, 2, 0.12)
	scopeLine(0, 0, 2, lens, 0.12)
	local post = math.floor(halfL * 0.46)
	local postOff = halfL - math.floor(post / 2)
	scopeLine(-postOff, 0, post, 5, 0.02)
	scopeLine(postOff, 0, post, 5, 0.02)
	scopeLine(0, postOff, 5, post, 0.02)
	local stepPx = math.max(20, math.floor(halfL * 0.12))
	for i = 1, 4 do
		local d = i * stepPx
		scopeLine(d, 0, 2, if i % 2 == 0 then 12 else 7, 0.12)
		scopeLine(-d, 0, 2, if i % 2 == 0 then 12 else 7, 0.12)
		scopeLine(0, d, if i % 2 == 0 then 14 else 8, 2, 0.12)
		scopeLine(0, -d, 7, 2, 0.2)
	end

	local prompt = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(cx - 200, cy + (if compact then 27 else 34)), Size = UDim2.fromOffset(400, 46) }, field)
	local promptText = text(prompt, "", if compact then 18 else 23, { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = CENTER }, true)
	local promptNote = text(prompt, "", small, { Position = UDim2.fromOffset(0, if compact then 20 else 25), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = CENTER, TextColor3 = rgb(176, 200, 130) }, true)

	local block = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(cx - 105, cy + 34), Size = UDim2.fromOffset(210, 48) }, field)
	local blockGlyph = Kit.glyph(block, "hammer", 14, 1, 20)
	local blockSkull = Kit.glyph(block, "skull", 14, 1, 20, rgb(232, 62, 50))
	blockSkull.Visible = false
	local blockName = text(block, "", small, { Position = UDim2.fromOffset(40, 0), Size = UDim2.fromOffset(122, 20) }, true)
	local blockCount = text(block, "", small, { Body = true, Position = UDim2.fromOffset(102, 0), Size = UDim2.fromOffset(94, 20), TextXAlignment = RIGHT }, true)
	local blockBar = new("Frame", { Position = UDim2.fromOffset(14, 26), Size = UDim2.fromOffset(182, 5), BackgroundTransparency = 0.25 }, block)
	Kit.edge(blockBar)
	local blockFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(214, 208, 192) }, blockBar)
	block.Visible, prompt.Visible = false, false
	local blockLeft = 0

	-- Prompts name the keys of a keyboard: a phone needs none of them, a controller has its own
	local function named(words: string): string
		return if touch then (words:gsub("%[%w+%] ?", "")) elseif view.pad then (words:gsub("%[(%w+)%]", PAD)) else words
	end

	-- Touch buttons ----------------------------------------------------------------
	local keys: { [string]: TextButton } = {}
	if touch then
		for name, spec in { hit = { 60, "fist", function() end }, reload = { 52, "reload", act.reload }, use = { 52, "look", function() end }, aim = { 52, "weapon", act.aim } } :: { [string]: { any } } do
			local size = spec[1]
			local key = Kit.button(field, 0, 0, size, size, spec[3])
			key.BackgroundTransparency = 0.35
			Kit.edge(key, rgb(150, 146, 136))
			Kit.glyph(key, spec[2], size / 2 - 15, size / 2 - 15, 30, nil, rgb(38, 37, 35))
			keys[name] = key
		end
		Kit.glyph(keys.aim, "hammer", 11, 11, 30, nil, rgb(38, 37, 35)).Name = "Repair"
		for key, run in { [keys.hit] = act.hit, [keys.use] = act.use } do
			key.InputBegan:Connect(function(input) -- held down like a mouse button, so automatic guns and tools keep going
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					run(true)
					local lifted: RBXScriptConnection
					lifted = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
						if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
							lifted:Disconnect()
							run(false)
						end
					end)
				end
			end)
		end
	end
	local function placeTouch(jump: Rect?)
		if not touch then
			return
		end
		local low = if jump then jump.Min else Vector2.new(w - 95, h - 90)
		local high = if jump then jump.Max else Vector2.new(w - 25, h - 20)
		keys.hit.Position = UDim2.fromOffset(low.X - 68, high.Y - 60)
		keys.use.Position = UDim2.fromOffset(low.X - 60, high.Y - 120)
		keys.reload.Position = UDim2.fromOffset(math.max((low.X + high.X) / 2 - 26, low.X), low.Y - 60)
		keys.aim.Position = UDim2.fromOffset(low.X - 118, high.Y - 120)
	end
	placeTouch(nil)

	-- What a keyboard has keys for and a phone does not
	local vehicleKeys = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(cx - 133, cy + (if compact then 52 else 60)), Size = UDim2.fromOffset(266, 44), Visible = false }, field)
	local function wordKey(parent: Instance, x: number, yy: number, words: string, run: () -> ()): TextButton
		local key = Kit.button(parent, x, yy, 86, 44, run)
		key.BackgroundTransparency = 0.25
		Kit.edge(key, rgb(140, 146, 138), 1)
		text(key, words, small, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.WHITE })
		return key
	end
	local gait: { [string]: UIStroke } = {}
	local gaitX, gaitY = edge, top + barH * 3 + 8
	if touch then
		for i, verb in { "trunk", "refuel", "pack" } do
			wordKey(vehicleKeys, (i - 1) * 90, 0, ({ "TRUNK", "REFUEL", "PACK UP" })[i], function() act.vehicle(verb) end)
		end
		gait.run = wordKey(field, gaitX, gaitY, "RUN", act.run):FindFirstChildOfClass("UIStroke") :: UIStroke
		gait.sneak = wordKey(field, gaitX, gaitY + 48, "SNEAK", act.crouch):FindFirstChildOfClass("UIStroke") :: UIStroke
		new("TextButton", { Name = "Lights", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, vehBar).Activated:Connect(act.lights)
	end

	-- Map [M] and Dev [F2] shortcuts
	local devH = if touch then 44 else 28
	-- side by side on a phone, where a column would run into the fire buttons
	local function corner(i: number): (number, number, number)
		if touch then
			return rightEdge - 78 * i + 4, y + 6, 74
		end
		return rightEdge - 118, y + 6 + (devH + 4) * (i - 1), 118
	end
	local bx, by, bw = corner(1)
	local mapBtn = Kit.button(field, bx, by, bw, devH, function()
		if act.toggleMap then
			act.toggleMap()
		end
	end)
	mapBtn.BackgroundColor3 = rgb(36, 36, 34)
	mapBtn:SetAttribute("Rest", rgb(36, 36, 34))
	mapBtn.BackgroundTransparency = 0.25
	Kit.edge(mapBtn, rgb(140, 146, 138), 1)
	text(mapBtn, named("MAP  [M]"), small, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.WHITE })

	bx, by = corner(2)
	local menuBtn = Kit.button(field, bx, by, bw, devH, act.toMenu)
	menuBtn.BackgroundColor3 = rgb(36, 36, 34)
	menuBtn:SetAttribute("Rest", rgb(36, 36, 34))
	menuBtn.BackgroundTransparency = 0.25
	Kit.edge(menuBtn, rgb(140, 146, 138), 1)
	text(menuBtn, named("MENU  [L]"), small, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.WHITE })

	bx, by = corner(3)
	local devBtn = Kit.button(field, bx, by, bw, devH, function()
		if act.toggleAdmin then
			act.toggleAdmin()
		end
	end)
	devBtn.BackgroundColor3 = rgb(36, 34, 30)
	devBtn:SetAttribute("Rest", rgb(36, 34, 30))
	devBtn.BackgroundTransparency = 0.25
	Kit.edge(devBtn, Kit.AMBER, 1)
	local devText = text(devBtn, named("DEV  [F2]"), small, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.AMBER })
	devBtn.Visible = state.isAdmin == true
	-- a controller moving around an open page must not wander onto these behind it
	mapBtn.Selectable, menuBtn.Selectable, devBtn.Selectable = false, false, false

	local self = {}

	function self.refresh()
		local horde = state.horde
		for i, slot in slots do
			slot.show(state.belt[i])
			slot.pick(i == state.held)
		end
		stamina.set(math.floor(state.stamina), 100)
		health.set(math.ceil(state.health), state.maxHealth or 100)
		food.set(math.ceil(state.food), 100)
		water.set(math.ceil(state.water), 100)

		sneakPill.Visible = state.crouching == true
		sneakLbl.Text = "STEALTH 2.5x"
		sneakPill.Size = UDim2.fromOffset(92, 22)

		local bleed = state.bleed or 0
		bleedPill.Visible = bleed > 0
		bleedLbl.Text = `HURT {bleed}s`
		bleedPill.Size = UDim2.fromOffset(78, 22)

		local inf = state.infection or 0
		infectPill.Visible = inf > 0
		infectLbl.Text = `INFECT {string.format("%.1f", inf)}%`
		infectPill.Size = UDim2.fromOffset(92, 22)

		local leg = state.brokenLeg or 0
		legPill.Visible = leg > 0
		legLbl.Text = `LEG {leg}s`
		legPill.Size = UDim2.fromOffset(68, 22)

		local bruise = state.bruise or 0
		bruisePill.Visible = bruise > 0
		bruiseLbl.Text = `BRUISED -{bruise}`
		bruisePill.Size = UDim2.fromOffset(92, 22)

		local buffs = {}
		if (state.buffCoffee or 0) > 0 then table.insert(buffs, `COF {state.buffCoffee}s`) end
		if (state.buffMask or 0) > 0 then table.insert(buffs, `MASK {state.buffMask}s`) end
		if (state.buffSnack or 0) > 0 then table.insert(buffs, `RUN {state.buffSnack}s`) end
		if (state.buffWarm or 0) > 0 then table.insert(buffs, `WARM {state.buffWarm}s`) end
		if (state.buffCool or 0) > 0 then table.insert(buffs, `COOL {state.buffCool}s`) end
		buffPill.Visible = #buffs > 0
		buffLbl.Text = table.concat(buffs, " · ")
		buffPill.Size = UDim2.fromOffset(math.max(76, #buffLbl.Text * 8 + 14), 22)

		local weather = state.weatherHere or "clear"
		if state.coldRisk then
			tempPill.Visible = true
			tempPill.BackgroundColor3 = rgb(52, 114, 178)
			tempLbl.Text = if weather == "blizzard" then "BLIZZARD · COLD" else "FREEZING"
			tempPill.Size = UDim2.fromOffset(if weather == "blizzard" then 118 else 82, 22)
		elseif state.heatRisk then
			tempPill.Visible = true
			tempPill.BackgroundColor3 = rgb(196, 86, 36)
			tempLbl.Text = if weather == "heatwave" then "HEATWAVE" else "SCORCHING"
			tempPill.Size = UDim2.fromOffset(92, 22)
		elseif weather == "ashstorm" then
			tempPill.Visible = true
			tempPill.BackgroundColor3 = rgb(118, 86, 62)
			tempLbl.Text = "ASH STORM"
			tempPill.Size = UDim2.fromOffset(88, 22)
		else
			tempPill.Visible = false
		end

		local cHeat = state.chunkHeat or 0
		if cHeat >= 45 then
			heatPill.Visible = true
			heatPill.BackgroundColor3 = if cHeat >= 75 then rgb(188, 38, 32) else rgb(172, 108, 28)
			heatLbl.Text = if cHeat >= 75 then `HEAT {cHeat}% · HOWLER!` else `HEAT {cHeat}%`
			heatPill.Size = UDim2.fromOffset(if cHeat >= 75 then 128 else 80, 22)
		else
			heatPill.Visible = false
		end
		local tempC = state.tempC or 9
		clock.Text = `DAY {if horde then tint(tostring(state.day), rgb(232, 48, 38)) else state.day}    {state.time}    {tempC}°C`
		placeText.Text = state.place or "Harlow"
		local skulls = math.clamp(state.skulls or 2, 1, 5)
		local skullLit = if skulls >= 4 then rgb(228, 64, 52) else Kit.AMBER
		local skullDim = rgb(70, 68, 64)
		for i, skull in placeSkulls do
			Kit.tint(skull, if i <= skulls then skullLit else skullDim)
		end
		local waveNum = math.max(1, state.hordeWave or 1)
		local waveTotal = math.max(1, state.hordeWaves or 5)
		local hordeLeft = state.hordeLeft or 0
		countdown.Text = if horde then `WAVE {waveNum}/{waveTotal}    {hordeLeft} LEFT` else tint(`HORDE IN {timeLeft(state.hoursToHorde)}`, rgb(206, 200, 186))
		saveNote.Visible = state.saveTrouble == true
		hordePin.Visible = horde
		alarm.Visible = horde and not state.menuOpen
		countdown.Position = UDim2.fromOffset(middle - 200, (if compact then 55 else 60) + (if horde then (if compact then 24 else 29) else 0))
		danger.Visible = horde
		local qText, how = state.questText or "", ""
		if qText == "" then -- a trader's job comes before the first steps
			local words, id = Progression.nextStep(state.prog)
			qText, how = words or "", if id then howTo(view, state, id) else ""
		end
		goals[1].Text = if horde then "SURVIVE THE HORDE" elseif qText ~= "" then tint(qText, rgb(246, 206, 66)) elseif (state.kills or 0) > 0 then `Kills: {tint(tostring(state.kills), Kit.AMBER)}` else ""
		goals[2].Text = if horde then `Infected alive: {tint(tostring(state.zombieCount or 0), rgb(232, 68, 56))}` elseif how ~= "" then how elseif (state.zombieCount or 0) > 0 then `Infected alive: {tint(tostring(state.zombieCount), Kit.DIM)}` else ""
		goals[3].Text = if horde then `Base: {tint(tostring(state.baseBlocks or 0), Kit.AMBER)}  ·  Spikes: {tint(tostring(state.baseSpikes or 0), Kit.AMBER)}` elseif (state.baseBlocks or 0) > 0 then `Base: {tint(tostring(state.baseBlocks), Kit.DIM)} blocks` else ""
		devBtn.Visible = state.isAdmin == true
		devText.Text = named("DEV  [F2]")
		local held = state.belt[state.held]
		local heldId = if held then held.id else nil
		if heldId ~= lastHeldId then
			lastHeldId = heldId
			if heldId then
				heldName.Text = string.upper(Data.ALL[heldId].name)
				heldName.TextTransparency = 0
				heldEdge.Transparency = 0.15
				heldLeft = 2.2
			else
				heldLeft = 0
				heldName.TextTransparency = 1
				heldEdge.Transparency = 1
			end
		end
		local tank = if held then Data.ALL[held.id].tank else nil
		local kind = if held then (if tank then "gas" else Data.ALL[held.id].ammo) else nil
		local drv = state.driving
		locked.Visible = drv ~= nil and drv.driver
		ammo.Visible = kind ~= nil and not locked.Visible
		if touch and keys.aim then
			keys.aim.Visible = held ~= nil and (Data.ALL[held.id].aim ~= nil or Data.ALL[held.id].upgradePower ~= nil) -- it also repairs
			if held then
				local repairs = Data.ALL[held.id].upgradePower ~= nil;
				(keys.aim:FindFirstChild("Repair") :: Frame).Visible = repairs;
				(keys.aim:FindFirstChild("Glyph") :: Frame).Visible = not repairs
			end
		end
		if held and kind then
			ItemModels.show(ammoView, kind)
			ammoText.Text = `{if tank then math.ceil((held.fuel or 0) / tank * 100) .. "%" else held.clip or 0}{tint(" / " .. Data.count(state.bag, kind) + Data.count(state.belt, kind), rgb(190, 186, 176))}`
		end
		if touch then
			state.sprinting = state.sprinting and state.stamina > 0 and state.brokenLeg <= 0 -- the server stops a run for these
			gait.run.Color = if state.sprinting then Kit.AMBER else rgb(140, 146, 138)
			gait.sneak.Color = if state.crouching then Kit.AMBER else rgb(140, 146, 138)
		end
		vehBar.Visible = drv ~= nil
		if drv then
			vehTitle.Text = string.upper(drv.name or "VEHICLE")
			vehSpeed.Text = if drv.flying then `{drv.speed or 0} km/h · {drv.alt or 0}m` else `{drv.speed or 0} km/h`
			if (drv.fuelMax or 0) > 0 then
				vehFuelFill.Size = UDim2.fromScale(math.clamp((drv.fuel or 0) / math.max(1, drv.fuelMax), 0, 1), 1)
				vehFuelFill.BackgroundColor3 = if (drv.fuel or 0) < drv.fuelMax * 0.2 then Kit.RED else rgb(214, 146, 44)
			else
				vehFuelFill.Size = UDim2.fromScale(math.clamp((state.stamina or 100) / 100, 0, 1), 1)
				vehFuelFill.BackgroundColor3 = rgb(168, 124, 34)
			end
			local hpFrac = math.clamp((drv.hp or 100) / math.max(1, drv.maxHp or 100), 0, 1)
			vehHpFill.Size = UDim2.fromScale(hpFrac, 1)
			vehHpFill.BackgroundColor3 = if hpFrac < 0.35 then Kit.RED elseif hpFrac < 0.65 then Kit.AMBER else rgb(78, 178, 92)
			local hullPct = math.round(hpFrac * 100)
			if drv.flying then
				vehFuelLbl.Text = `Hull {hullPct}%  ·  [E] Climb · [Q] Descend · [F] Lights`
			else
				vehFuelLbl.Text = if touch then `Hull {hullPct}% · Jump: exit` else named(`Hull {hullPct}%  ·  [F] Lights {if drv.lights then "ON" else "OFF"}  ·  Jump: exit`)
			end
		end
	end

	self.placeMap = placeMap
	function self.step(dt: number, yaw: number, hordeBearing: number?, extraBearings: { way: number?, drop: number?, quest: number?, town: number?, bag: number?, squad: number? }?, at: Vector3?)
		if mini and field.Visible then
			mini.step(dt, at, yaw)
		end
		if hordeBearing then
			hordePinEntry[2] = hordeBearing
		end
		local hasWay = extraBearings ~= nil and extraBearings.way ~= nil
		local hasDrop = extraBearings ~= nil and extraBearings.drop ~= nil
		local hasQuest = extraBearings ~= nil and extraBearings.quest ~= nil
		local hasSquad = extraBearings ~= nil and extraBearings.squad ~= nil
		if hasWay then
			wayPinEntry[2] = (extraBearings :: any).way
		end
		if hasDrop then
			dropPinEntry[2] = (extraBearings :: any).drop
		end
		if hasQuest then
			questPinEntry[2] = (extraBearings :: any).quest
		end
		if hasSquad then
			squadPinEntry[2] = (extraBearings :: any).squad
		end
		local hasTown = extraBearings ~= nil and extraBearings.town ~= nil
		if hasTown then
			townPinEntry[2] = (extraBearings :: any).town
		end
		local hasBag = extraBearings ~= nil and extraBearings.bag ~= nil
		if hasBag then
			bagPinEntry[2] = (extraBearings :: any).bag
		end
		for _, mark in marks do
			local off = (mark[2] - yaw + 180) % 360 - 180
			local x = off * PER_DEGREE
			local activePin = true
			if mark[1] == hordePin then
				activePin = state.horde == true
			elseif mark[1] == wayPin then
				activePin = hasWay
			elseif mark[1] == dropPin then
				activePin = hasDrop
			elseif mark[1] == questPin then
				activePin = hasQuest
			elseif mark[1] == squadPin then
				activePin = hasSquad
			elseif mark[1] == townPin or mark[1] == bagPin then
				activePin = if mark[1] == townPin then hasTown else hasBag
				x = math.clamp(x, 12 - compassW / 2, compassW / 2 - 12) -- behind you it waits at the end of the strip
			end
			mark[1].Visible = activePin and math.abs(x) < compassW / 2 - (if mark[3] == 1 then 11 else 2)
			mark[1].Position = UDim2.fromOffset(compassW / 2 + x, mark[3])
		end
		if recapLeft > 0 then
			recapLeft -= dt
			if recapLeft <= 0 then
				recapCard.Visible = false
			end
		end
		if hurtLeft > 0 then
			hurtLeft -= dt
			local a = math.clamp(hurtLeft / 0.55, 0, 1)
			hurtFlash.Visible = a > 0.01
			for _, side in hurtSides do
				side.BackgroundTransparency = 1 - a * 0.72
			end
		end
		if statusLeft > 0 then
			statusLeft -= dt
			local fade = math.clamp(1 - statusLeft / 0.4, 0, 1)
			status.TextTransparency = fade
			statusEdge.Transparency = 0.15 + fade * 0.85
		end
		if heldLeft > 0 then
			heldLeft -= dt
			local fade = math.clamp(1 - heldLeft / 0.45, 0, 1)
			heldName.TextTransparency = fade
			heldEdge.Transparency = 0.15 + fade * 0.85
		end
		if hitLeft > 0 then
			hitLeft -= dt
			local fade = math.clamp(1 - hitLeft / 0.14, 0, 1)
			for _, tick in hitTicks do
				tick.BackgroundTransparency = fade
			end
		end
		if blockLeft > 0 then
			blockLeft -= dt
			block.Visible = blockLeft > 0
		end
		for i = #feed, 1, -1 do
			feed[i][2] -= dt
			if feed[i][2] <= 0 then
				feed[i][1]:Destroy()
				table.remove(feed, i)
				placeFeed()
			end
		end
	end

	function self.showRecap(stats: any)
		if type(stats) ~= "table" then
			return
		end
		recapTitle.Text = `BLOOD MOON SURVIVED — DAY {stats.day or state.day}`
		recapSub.Text = "04:00 DAWN · THE HORDE RETREATS"
		recapBody.Text = table.concat({
			`Waves Cleared:   {stats.waves or 1}`,
			`Total Horde Kills:   {stats.kills or 0}   (Your Kills: {stats.myKills or 0})`,
			`Total XP Earned:   +{stats.xp or 0} XP`,
			`Base Blocks Lost:   {stats.blocksLost or 0}`,
		}, "\n")
		recapCard.Visible = true
		recapLeft = 18
	end

	function self.say(words: string, color: Color3?)
		status.Text = string.upper(words)
		status.TextColor3 = color or Kit.WHITE
		status.TextTransparency = 0
		statusEdge.Transparency = 0.15
		statusLeft = 3
	end

	-- What the player is looking at, and what pressing the key would do.
	function self.look(words: string?, note: string?, vehicle: boolean?)
		prompt.Visible = words ~= nil and blockLeft <= 0
		promptText.Text = if not words then "" elseif touch then words else `{tint(named("[E]"), Kit.AMBER)}  {words}`
		vehicleKeys.Visible = touch and vehicle == true and prompt.Visible
		promptNote.Text = if vehicleKeys.Visible then "" else named(note or "")
	end

	-- Custom prompt without [E] prefix (for building placement & hammer upgrade prompts)
	function self.lookRaw(words: string?, note: string?)
		prompt.Visible = words ~= nil and blockLeft <= 0
		vehicleKeys.Visible = false
		promptText.Text = named(words or "")
		promptNote.Text = named(note or "")
	end

	function self.hit(headshot: boolean?)
		hitLeft = if headshot then 0.22 else 0.15
		local col = if headshot then rgb(240, 44, 34) else Kit.AMBER
		local len = if headshot then 13 else 10
		for _, tick in hitTicks do
			tick.BackgroundColor3 = col
			tick.Size = UDim2.fromOffset(len, if headshot then 3 else 2)
			tick.BackgroundTransparency = 0
		end
	end

	function self.hurt()
		hurtLeft = 0.55
		hurtFlash.Visible = true
		for _, side in hurtSides do
			side.BackgroundTransparency = 0.28
		end
	end

	function self.aim(amount: number, optic: string?)
		local fade = math.clamp(amount, 0, 1)
		for _, pair in crossLines do
			(pair[1] :: Frame).BackgroundTransparency = 0.1 + fade * 0.9
			;(pair[2] :: UIStroke).Transparency = 0.55 + fade * 0.45
		end
		local holoAlpha = if optic == "holo" then math.clamp((fade - 0.55) / 0.35, 0, 1) else 0
		holo.Visible = holoAlpha > 0.01
		if holo.Visible then
			holoDot.BackgroundTransparency = 1 - holoAlpha
			holoDotEdge.Transparency = 0.55 + (1 - holoAlpha) * 0.45
			holoStroke.Transparency = 1 - holoAlpha * 0.6
			for _, tick in holoTicks do
				tick.BackgroundTransparency = 1 - holoAlpha * 0.7
			end
		end
		local scopeAlpha = if optic == "scope" then math.clamp((fade - 0.62) / 0.18, 0, 1) else 0
		scope.Visible = scopeAlpha > 0.01
		if scope.Visible then
			local inv = 1 - scopeAlpha
			circleMask.Transparency = inv
			bezelStroke.Transparency = 0.2 + inv * 0.8
			for _, pair in scopeParts do
				local base = pair[2] :: number
				;(pair[1] :: Frame).BackgroundTransparency = base + inv * (1 - base)
			end
		end
	end

	-- How much is left of the thing or zombie just hit.
	function self.struck(what: string, left: number, most: number, isZombie: boolean?, headshot: boolean?, sneak: boolean?)
		blockLeft = 2.5
		block.Visible, prompt.Visible = true, false
		blockGlyph.Visible = not isZombie
		blockSkull.Visible = isZombie == true
		local tag = if sneak and headshot then tint("SNEAK CRIT", rgb(84, 232, 255)) elseif sneak then tint("SNEAK 2.5x", rgb(84, 232, 255)) elseif headshot then tint("CRIT", rgb(238, 66, 52)) else nil
		blockName.Text = if tag then `{what}  {tag}` else what
		blockCount.Text = `{math.ceil(math.max(0, left))}/{most}`
		blockFill.BackgroundColor3 = if isZombie then rgb(208, 46, 38) else rgb(214, 208, 192)
		blockFill.Size = UDim2.fromScale(math.clamp(left / math.max(1, most), 0, 1), 1)
	end

	function self.pickup(id: string, n: number)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(240, 26) }, field)
		text(row, `+{n} {Data.ALL[id].name} {tint(`({Data.count(state.bag, id) + Data.count(state.belt, id)})`, rgb(176, 172, 162))}`, small + 2, { Size = UDim2.new(1, -32, 1, 0), TextXAlignment = RIGHT }, true)
		ItemModels.show(ItemModels.new(row, UDim2.new(1, -13, 0.5, 0), UDim2.fromOffset(26, 26)), id)
		table.insert(feed, { row, 4 })
		if #feed > feedMost then
			feed[1][1]:Destroy()
			table.remove(feed, 1)
		end
		placeFeed()
	end

	self.placeTouch = placeTouch

	function self.setHidden(hidden: boolean)
		field.Visible = not hidden
		-- the menu tabs sit exactly here
		strip.Visible, clock.Visible, countdown.Visible, alarm.Visible = not hidden, not hidden, not hidden, not hidden and state.horde
		if compact then -- a phone menu needs the whole screen; only status words stay
			for _, child in root:GetChildren() do
				if child:IsA("GuiObject") and child ~= status then
					child.Visible = not hidden
				end
			end
			self.refresh()
			countdown.Visible = not hidden
			danger.Visible = state.horde and not hidden
		end
	end

	self.refresh()
	self.step(0, 0)
	return self
end

return Hud
