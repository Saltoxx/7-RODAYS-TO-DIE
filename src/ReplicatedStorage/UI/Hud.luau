--!strict
-- Everything on screen while playing. Hugs the edges so the middle stays clear.
local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Items"))
local new, text, rgb = Kit.new, Kit.text, Color3.fromRGB

local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local Hud = {}

export type View = { w: number, h: number, compact: boolean, touch: boolean, topLeft: number, topRight: number }

local function timeLeft(hours: number): string
	local days, rest = hours // 24, hours % 24
	return if days > 0 then `{days}D {rest}H` else `{rest}H`
end

local function tint(words: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{words}</font>`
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

	-- Blood damage vignette when a zombie hits the player
	local hurtFlash = new("Frame", { Name = "HurtFlash", BackgroundTransparency = 1, Position = UDim2.fromOffset(-90, -90), Size = UDim2.new(1, 180, 1, 180), ZIndex = -4, Visible = false }, root)
	local hurtSides: { Frame } = {}
	local hurtDeep, hurtTall = 90 + w * 0.19, 90 + h * 0.21
	for turn, size in { [0] = UDim2.new(0, hurtDeep, 1, 0), [180] = UDim2.new(0, hurtDeep, 1, 0), [90] = UDim2.new(1, 0, 0, hurtTall), [270] = UDim2.new(1, 0, 0, hurtTall) } do
		local far = if turn == 180 or turn == 270 then 1 else 0
		local side = new("Frame", { AnchorPoint = Vector2.new(far, far), Position = UDim2.fromScale(far, far), Size = size, BackgroundColor3 = rgb(146, 12, 8), BackgroundTransparency = 1 }, hurtFlash)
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

	local clock = text(root, "", big, { Position = UDim2.fromOffset(middle - 200, 35), Size = UDim2.fromOffset(400, 24), TextXAlignment = CENTER }, true)
	local alarm = text(root, "HORDE NIGHT", if compact then 20 else 26, { Position = UDim2.fromOffset(middle - 200, if compact then 54 else 60), Size = UDim2.fromOffset(400, 28), TextXAlignment = CENTER, TextColor3 = rgb(232, 52, 40) }, true)
	local countdown = text(root, "", small, { Position = UDim2.fromOffset(middle - 200, if compact then 55 else 60), Size = UDim2.fromOffset(400, 20), TextXAlignment = CENTER }, true)

	-- Place and goal --------------------------------------------------------
	local rightEdge = math.min(view.topRight, w) - edge
	local placeW = if compact then 168 else 214
	local place = new("Frame", { Position = UDim2.fromOffset(rightEdge - placeW, 6), Size = UDim2.fromOffset(placeW, if compact then 24 else 27), BackgroundTransparency = 0.22 }, root)
	Kit.grime(place, Enum.Material.Rock, rgb(96, 94, 90), 0.75)
	Kit.edge(place)
	text(place, "Harlow", if compact then 15 else 19, { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -9, 1, -1) })
	for i = 1, 3 do
		Kit.glyph(place, "skull", placeW - 68 + i * 16, if compact then 5 else 6, 14, if i < 3 then Kit.AMBER else rgb(70, 68, 64))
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

	-- Touch buttons ----------------------------------------------------------------
	local keys: { [string]: TextButton } = {}
	if touch then
		for name, spec in { hit = { 60, "fist", act.hit }, reload = { 52, "reload", act.reload }, use = { 52, "look", act.use }, aim = { 52, "look", act.aim } } :: { [string]: { any } } do
			local size = spec[1]
			local key = Kit.button(field, 0, 0, size, size, spec[3])
			key.BackgroundTransparency = 0.35
			Kit.edge(key, rgb(150, 146, 136))
			Kit.glyph(key, spec[2], size / 2 - 15, size / 2 - 15, 30, nil, rgb(38, 37, 35))
			keys[name] = key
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
		keys.aim.Position = UDim2.fromOffset(low.X - 124, high.Y - 60)
	end
	placeTouch(nil)

	-- Dev / Admin panel shortcut (only visible for Studio / place owner)
	local devH = if touch then 44 else 28
	local devBtn = Kit.button(field, rightEdge - 118, y + 6, 118, devH, function()
		if act.toggleAdmin then
			act.toggleAdmin()
		end
	end)
	devBtn.BackgroundColor3 = rgb(36, 34, 30)
	devBtn:SetAttribute("Rest", rgb(36, 34, 30))
	devBtn.BackgroundTransparency = 0.25
	Kit.edge(devBtn, Kit.AMBER, 1)
	local devText = text(devBtn, if touch then "DEV PANEL" else "DEV  [F2]", small, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Kit.AMBER })
	devBtn.Visible = state.isAdmin == true

	local self = {}

	function self.refresh()
		local horde = state.horde
		for i, slot in slots do
			slot.show(state.belt[i])
			slot.pick(i == state.held)
		end
		stamina.set(math.floor(state.stamina), 100)
		health.set(math.ceil(state.health), 100)
		food.set(math.ceil(state.food), 100)
		water.set(math.ceil(state.water), 100)
		clock.Text = `DAY {if horde then tint(tostring(state.day), rgb(232, 48, 38)) else state.day}    {state.time}    9°C`
		local waveNum = math.max(1, state.hordeWave or 1)
		local waveTotal = math.max(1, state.hordeWaves or 5)
		local hordeLeft = state.hordeLeft or 0
		countdown.Text = if horde then `WAVE {waveNum}/{waveTotal}    {hordeLeft} LEFT` else tint(`HORDE IN {timeLeft(state.hoursToHorde)}`, rgb(206, 200, 186))
		hordePin.Visible = horde
		alarm.Visible = horde and not state.menuOpen
		countdown.Position = UDim2.fromOffset(middle - 200, (if compact then 55 else 60) + (if horde then (if compact then 24 else 29) else 0))
		danger.Visible = horde
		goals[1].Text = if horde then "SURVIVE THE HORDE" else if (state.kills or 0) > 0 then `Kills: {tint(tostring(state.kills), Kit.AMBER)}` else ""
		goals[2].Text = if horde then `Infected alive: {tint(tostring(state.zombieCount or 0), rgb(232, 68, 56))}` else if (state.zombieCount or 0) > 0 then `Nearby: {tint(tostring(state.zombieCount), Kit.DIM)}` else ""
		goals[3].Text = if horde then `Base: {tint(tostring(state.baseBlocks or 0), Kit.AMBER)}  ·  Spikes: {tint(tostring(state.baseSpikes or 0), Kit.AMBER)}` elseif (state.baseBlocks or 0) > 0 then `Base: {tint(tostring(state.baseBlocks), Kit.DIM)} blocks` else ""
		devBtn.Visible = state.isAdmin == true
		devText.Text = if touch then "DEV PANEL" else "DEV  [F2]"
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
		local kind = if held then Data.ALL[held.id].ammo else nil
		ammo.Visible = kind ~= nil
		if touch and keys.aim then
			keys.aim.Visible = held ~= nil and Data.ALL[held.id].aim ~= nil
		end
		if held and kind then
			ItemModels.show(ammoView, kind)
			ammoText.Text = `{held.clip or 0}{tint(" / " .. Data.count(state.bag, kind) + Data.count(state.belt, kind), rgb(190, 186, 176))}`
		end
	end

	function self.step(dt: number, yaw: number, hordeBearing: number?)
		if hordeBearing then
			hordePinEntry[2] = hordeBearing
		end
		for _, mark in marks do
			local off = (mark[2] - yaw + 180) % 360 - 180
			local x = off * PER_DEGREE
			mark[1].Visible = math.abs(x) < compassW / 2 - (if mark[3] == 1 then 11 else 2) and (mark[1] ~= hordePin or state.horde)
			mark[1].Position = UDim2.fromOffset(compassW / 2 + x, mark[3])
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

	function self.say(words: string, color: Color3?)
		status.Text = string.upper(words)
		status.TextColor3 = color or Kit.WHITE
		status.TextTransparency = 0
		statusEdge.Transparency = 0.15
		statusLeft = 3
	end

	-- What the player is looking at, and what pressing the key would do.
	function self.look(words: string?, note: string?)
		prompt.Visible = words ~= nil and blockLeft <= 0
		promptText.Text = if not words then "" elseif touch then words else `{tint("[E]", Kit.AMBER)}  {words}`
		promptNote.Text = note or ""
	end

	-- Custom prompt without [E] prefix (for building placement & hammer upgrade prompts)
	function self.lookRaw(words: string?, note: string?)
		prompt.Visible = words ~= nil and blockLeft <= 0
		promptText.Text = words or ""
		promptNote.Text = note or ""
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
	function self.struck(what: string, left: number, most: number, isZombie: boolean?, headshot: boolean?)
		blockLeft = 2.5
		block.Visible, prompt.Visible = true, false
		blockGlyph.Visible = not isZombie
		blockSkull.Visible = isZombie == true
		blockName.Text = if headshot then `{what}  {tint("CRIT", rgb(238, 66, 52))}` else what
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
