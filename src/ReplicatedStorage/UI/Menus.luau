--!strict
-- Crafting, looting and horde pages. One left panel per page, a shared detail panel and inventory on the right.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Data = require(script.Parent.PreviewData)
local ItemModels = require(script.Parent.ItemModels)

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local DIM = rgb(182, 178, 169) -- lighter than Kit.DIM: this text sits on textured panels
local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local BAG_PLACES, LIGHT_PLACES, LOOT_PLACES, QUEUE_PLACES = 45, 36, 21, 4
local KEY, KEY_ON, KEY_GO = rgb(38, 38, 37), rgb(104, 104, 102), Kit.ACTION
local USES: { [string]: string } = { bandage = "Patched up", can = "You ate something", water = "You drank something" }
local TOOLS: { [string]: number } = { club = 1, hammer = 1, axe = 1, pistol = 1 } -- quality of a crafted tool; graded items never stack
local PAGES = { { "craft", "hammer", "CRAFTING", 78 }, { "loot", "crate", "LOOTING", 72 }, { "horde", "skull", "HORDE", 58 } } -- last: width of the word

local Menus = {}

local function tone(button: TextButton, color: Color3)
	button:SetAttribute("Rest", color)
	button.BackgroundColor3 = color
end

-- Labelled key. Returns the button and its label.
local function key(parent: Instance, x: number, y: number, w: number, h: number, words: string, press: () -> (), glyph: string?): (TextButton, TextLabel)
	local button = Kit.button(parent, x, y, w, h, press)
	tone(button, KEY)
	Kit.edge(button)
	if glyph then
		local size = 20
		Kit.glyph(button, glyph, if words == "" then (w - size) / 2 else 9, (h - size) / 2, size, nil, KEY)
	end
	local inset = if glyph then 34 else 0
	local label = text(button, words, 20, { Position = UDim2.fromOffset(inset, 0), Size = UDim2.new(1, -inset - (if glyph then 6 else 0), 1, -1), TextXAlignment = if glyph then Enum.TextXAlignment.Left else CENTER })
	return button, label
end

-- Scuffed painted plate for the one main action on a page
local function worn(button: TextButton)
	Kit.grime(button, Enum.Material.CorrodedMetal, rgb(120, 110, 96), 0.72)
	new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.72 }, button)
	new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3), BackgroundTransparency = 0.6 }, button)
end

local function scroller(parent: Instance, x: number, y: number, w: number, h: number, canvas: number): ScrollingFrame
	return new("ScrollingFrame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		CanvasSize = UDim2.fromOffset(0, canvas),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, parent)
end

local function name(id: string): string
	return Data.ITEMS[id][1]
end

local function most(bag: any, recipe: any): number
	if recipe.locked then
		return 0
	end
	local times = 99
	for _, need in recipe.needs do
		times = math.min(times, Data.count(bag, need[1]) // need[2])
	end
	return times
end

local function sort(store: any, places: number)
	local list = {}
	for _, stack in store do
		table.insert(list, stack)
	end
	table.sort(list, function(a, b)
		if (a.grade ~= nil) ~= (b.grade ~= nil) then
			return a.grade ~= nil
		end
		return if a.id == b.id then a.n > b.n else name(a.id) < name(b.id)
	end)
	table.clear(store)
	for _, stack in list do
		Data.add(store, stack, places)
	end
end

function Menus.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local page: string? = nil
	local kind, makeableOnly = "All", false
	local recipe: any = Data.RECIPES[1]
	local inspected: number? = nil -- bag place shown in the detail panel instead of the recipe
	local amount = 1
	local queue = state.queue or {}
	state.queue = queue -- lives in state so a rebuild for another screen size keeps running jobs
	local menus = {}
	local refresh: () -> ()

	local LEFT = if compact then 296 else 336
	local WIDE = if compact then 362 else 434
	local HEAD = if compact then 50 else 40
	local TOP = if compact then 58 else 56
	local BOTTOM = if compact then view.h - 4 else math.min(view.h - 74, TOP + 592)
	local TALL = BOTTOM - TOP
	local X = math.floor((view.w - LEFT - 6 - WIDE) / 2)
	local X2 = X + LEFT + 6
	local BODY = if compact then 15 else 17

	local screen = new("Frame", { Name = "Menus", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)

	local function bigger(panel: any)
		panel.title.TextSize = 23
		return panel
	end

	-- TAB STRIP -----------------------------------------------------------
	local tabH = if compact then 50 else 40
	local tabS, tabL = if compact then 50 else 52, if compact then 138 else 158
	local stripW = tabS * 2 + tabL + tabH + 4
	local low, high = if compact then view.topLeft else 0, if compact then view.topRight else view.w
	local strip = new("Frame", {
		Position = UDim2.fromOffset(math.floor(math.clamp((view.w - stripW) / 2, low, math.max(low, high - stripW))), if compact then 5 else 8),
		Size = UDim2.fromOffset(stripW, tabH),
		BackgroundTransparency = 1,
	}, screen)
	local tabs = {}
	for _, info in PAGES do
		local button, label = key(strip, 0, 0, tabS, tabH, info[3], function()
			menus.open(info[1])
		end, info[2])
		label.TextSize = 23
		label.Position = UDim2.fromOffset(40, 0)
		tabs[info[1]] = { button = button, label = label }
	end
	local closeKey = key(strip, stripW - tabH, 0, tabH, tabH, "", function()
		act.close()
	end, "close")
	tone(closeKey, Kit.INK)

	-- CRAFT LIST ----------------------------------------------------------
	local queueH = if compact then 0 else 54
	local craft = bigger(Kit.panel(screen, X, TOP, LEFT, TALL - queueH, "All Recipes", "hammer", HEAD))
	local filterW = if compact then 116 else 122
	local filterKey, filterText
	filterKey, filterText = key(craft.head, LEFT - filterW, 0, filterW, HEAD, "Can make", function()
		makeableOnly = not makeableOnly
		refresh()
	end, "check")
	filterText.TextSize = 18

	local kindW = LEFT / (#Data.KINDS + 1)
	local kinds = {}
	for i = 0, #Data.KINDS do
		local info = Data.KINDS[i] or { nil, "All" }
		local button = key(craft.body, math.round(i * kindW), 0, math.round((i + 1) * kindW) - math.round(i * kindW), HEAD, if i == 0 then "ALL" else "", function()
			kind = info[2] :: string
			refresh()
		end, info[1])
		kinds[info[2] :: string] = button
	end

	local ROW = if compact then 50 else 42
	local list = scroller(craft.body, 0, HEAD + 1, LEFT, TALL - queueH - HEAD * 2 - 3, 0)
	local nothing = text(list, "Nothing you can make here yet.", BODY, { Body = true, Size = UDim2.new(1, 0, 0, 70), TextXAlignment = CENTER, TextColor3 = DIM })
	local rows = {}
	for i, item in Data.RECIPES do
		local row = Kit.button(list, 0, 0, LEFT, ROW, function()
			recipe, inspected, amount = item, nil, 1
			refresh()
		end)
		Kit.edge(row)
		local cell = new("Frame", { Size = UDim2.new(0, ROW + 6, 1, 0), BackgroundColor3 = rgb(20, 20, 19), BackgroundTransparency = 0.45 }, row)
		ItemModels.show(ItemModels.new(cell, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(ROW - 4, ROW - 4)), item.id)
		local title = text(row, name(item.id), 21, { Position = UDim2.fromOffset(ROW + 16, if item.locked then -8 else -1), Size = UDim2.new(1, -ROW - 120, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
		local note = text(row, "", BODY, { Body = true, Position = UDim2.new(1, -122, 0, 0), Size = UDim2.new(0, 110, 1, 0), TextXAlignment = RIGHT, TextColor3 = DIM })
		local lack = text(row, item.locked or "", if compact then 14 else 16, { Body = true, TextColor3 = DIM, Position = UDim2.new(0, ROW + 16, 0.5, 2), Size = UDim2.new(1, -ROW - 60, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd })
		if item.locked then
			Kit.glyph(row, "lock", LEFT - 34, (ROW - 20) / 2, 20, DIM, rgb(50, 48, 46))
		end
		rows[i] = { button = row, title = title, note = note, lack = lack }
	end

	-- DETAIL --------------------------------------------------------------
	local GRID = 48 * 5
	local detailH = if compact then TALL else TALL - HEAD - 2 - GRID - 6
	local detailHead = if compact then 36 else 40
	local detail = bigger(Kit.panel(screen, X2, TOP, WIDE, detailH, "", "look", detailHead))
	local timeText = text(detail.head, "", 18, { Body = true, Position = UDim2.new(1, -150, 0, 0), Size = UDim2.new(0, 140, 1, 0), TextXAlignment = RIGHT })
	local PIC = if compact then 84 else 108
	local picture = Kit.slot(detail.body, 0, 0, PIC, function() end)
	picture.button.Interactable = false
	picture.button.Selectable = false
	local about = text(detail.body, "", BODY, { Body = true, Position = UDim2.fromOffset(PIC + 12, 8), Size = UDim2.new(1, -PIC - 24, 0, PIC - 14), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })

	local NEED = 28
	local keyH = if compact then 50 else 44
	local bodyH = detailH - detailHead - 2
	local keysY = if compact then bodyH - keyH - 50 else bodyH - keyH
	local needs = scroller(detail.body, 0, PIC + 1, WIDE, keysY - PIC - 2, 0)

	local function group(): Frame
		return new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, keysY), Size = UDim2.fromOffset(WIDE, keyH) }, detail.body)
	end
	local makeKeys, itemKeys = group(), group()
	local function step(by: number)
		amount = math.clamp(amount + by, 1, math.max(1, most(state.bag, recipe)))
		refresh()
	end
	local _, minus = key(makeKeys, 0, 0, keyH + 4, keyH, "-", function() step(-1) end)
	local amountCell = new("Frame", { Position = UDim2.fromOffset(keyH + 4, 0), Size = UDim2.fromOffset(58, keyH), BackgroundTransparency = 0.1 }, makeKeys)
	Kit.edge(amountCell)
	local amountText = text(amountCell, "1", 21, { Body = true, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
	local _, plus = key(makeKeys, keyH + 62, 0, keyH + 4, keyH, "+", function() step(1) end)
	minus.TextSize, plus.TextSize = 32, 32
	local makeX = keyH * 2 + 66
	local makeKey, makeText

	local function make()
		if recipe.locked then
			return act.say(string.upper(recipe.locked), Kit.AMBER)
		end
		if #queue >= QUEUE_PLACES then
			return act.say("CRAFTING QUEUE IS FULL", Kit.RED)
		end
		local made = 0
		while made < amount and Data.spend(state.bag, recipe) do
			made += 1
		end
		if made == 0 then
			return act.say("NOT ENOUGH MATERIALS", Kit.RED)
		end
		table.insert(queue, { recipe = recipe, left = made, ends = if #queue == 0 then os.clock() + recipe.seconds else 0 })
		amount = 1
		act.changed()
		refresh()
		menus.run()
	end
	makeKey, makeText = key(makeKeys, makeX, 0, WIDE - makeX, keyH, "MAKE", make)
	makeText.TextSize = 24
	worn(makeKey)

	-- INVENTORY -----------------------------------------------------------
	local SLOT = if compact then 50 else 48
	local COLUMNS = if compact then 7 else 9
	local STRIP = if compact then 52 else 0
	local bagY = if compact then TOP else TOP + detailH + 6
	local bagPanel = bigger(Kit.panel(screen, X2, bagY, WIDE, BOTTOM - bagY, "Inventory", "bag", HEAD))
	local bagCount = text(bagPanel.head, "", 18, { Body = true, Position = UDim2.new(1, -HEAD - 100, 0, 0), Size = UDim2.new(0, 88, 1, 0), TextXAlignment = RIGHT })
	tone(key(bagPanel.head, WIDE - HEAD, 0, HEAD, HEAD, "", function()
		sort(state.bag, BAG_PLACES)
		inspected = nil
		act.changed()
		refresh()
	end, "sort"), Kit.INK)
	local grid = scroller(bagPanel.body, 0, 0, WIDE, BOTTOM - bagY - HEAD - 2 - STRIP, math.ceil(BAG_PLACES / COLUMNS) * SLOT)
	local bagSlots = {}
	for place = 1, BAG_PLACES do
		local i = place - 1
		bagSlots[place] = Kit.slot(grid, i % COLUMNS * SLOT + 1, i // COLUMNS * SLOT, SLOT, function()
			inspected = if state.bag[place] and inspected ~= place then place else nil
			refresh()
		end, place > LIGHT_PLACES)
	end

	-- Item keys sit in the detail panel, or in a strip under the inventory on a phone.
	local stripText: TextLabel? = nil
	if compact then
		itemKeys.Parent = bagPanel.body
		itemKeys.Position = UDim2.fromOffset(0, BOTTOM - bagY - HEAD - 2 - 51)
		itemKeys.Size = UDim2.fromOffset(WIDE, 51)
		itemKeys.BackgroundTransparency = 0.25
		stripText = text(itemKeys, "", 17, { Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(140, 48), TextTruncate = Enum.TextTruncate.AtEnd })
	end
	local function itemKey(words: string, press: (any, number) -> ()): TextButton
		return (key(itemKeys, 0, 0, 10, keyH, words, function()
			local place = inspected
			if place and state.bag[place] then
				press(state.bag[place], place)
				if not state.bag[place] then
					inspected = nil
				end
				act.changed()
				refresh()
			end
		end))
	end
	local useKey = itemKey("USE", function(stack, place)
		stack.n -= 1
		if stack.n <= 0 then
			state.bag[place] = nil
		end
		act.say(string.upper(USES[stack.id]), Kit.GREEN)
	end)
	local storeKey = itemKey("STORE", function(stack, place)
		if Data.add(state.loot, stack, LOOT_PLACES) then
			state.bag[place] = nil
		else
			act.say("THE LOCKER IS FULL", Kit.RED)
		end
	end)
	local dropKey = itemKey("DROP", function(stack, place)
		state.bag[place] = nil
		act.say(`DROPPED {string.upper(name(stack.id))}`, Kit.WHITE)
	end)

	-- LOOT ----------------------------------------------------------------
	local LCOL = if compact then 5 else 7
	local LSLOT = if compact then 56 else 48
	local lootRows = math.ceil(LOOT_PLACES / LCOL)
	local lootH = if compact then TALL else HEAD + 2 + lootRows * LSLOT + 1 + keyH
	local loot = bigger(Kit.panel(screen, X, TOP, LEFT, lootH, "Tool Locker", "crate", HEAD))
	tone(key(loot.head, LEFT - HEAD, 0, HEAD, HEAD, "", function()
		sort(state.loot, LOOT_PLACES)
		refresh()
	end, "sort"), Kit.INK)
	local lootBody = lootH - HEAD - 2
	local lootGrid = scroller(loot.body, 0, 0, LEFT, lootBody - keyH - 1, lootRows * LSLOT)

	local function move(place: number): boolean
		local stack = state.loot[place]
		if not Data.add(state.bag, stack, BAG_PLACES) then
			act.say("NO ROOM IN YOUR BAG", Kit.RED)
			return false
		end
		state.loot[place] = nil
		act.pickup(stack.id, stack.n)
		return true
	end
	local lootSlots = {}
	for place = 1, LOOT_PLACES do
		local i = place - 1
		lootSlots[place] = Kit.slot(lootGrid, i % LCOL * LSLOT + (if compact then 2 else 0), i // LCOL * LSLOT, LSLOT, function()
			if state.loot[place] and move(place) then
				act.changed()
				refresh()
			end
		end)
	end
	local takeKey, takeText = key(loot.body, 0, lootBody - keyH, LEFT, keyH, "TAKE ALL", function()
		for place = 1, LOOT_PLACES do
			if state.loot[place] and not move(place) then
				break
			end
		end
		act.changed()
		refresh()
	end)
	takeText.TextSize = 23
	worn(takeKey)

	-- HORDE ---------------------------------------------------------------
	local hours = state.hoursToHorde or 62
	local every = state.every -- days from one horde to the next
	local today = math.max(1, every - hours // 24)
	local big: TextLabel, under: TextLabel
	local SLASH = { { -38, 36, 3 }, { -52, 30, 2 }, { -30, 40, 3 }, { -44, 33, 4 }, { -35, 38, 2 }, { -48, 34, 3 } } -- turn, length, thickness: crossed off by hand
	local function countdown(parent: Instance, w: number)
		local cell = w / every
		for day = 1, every do
			local x = math.round((day - 1) * cell)
			local box = new("Frame", {
				Position = UDim2.fromOffset(x, 0),
				Size = UDim2.fromOffset(math.round(day * cell) - x, 44),
				BackgroundColor3 = if day == today then KEY_ON elseif day == every then rgb(94, 20, 16) else rgb(20, 20, 19),
				BackgroundTransparency = if day < today then 0.55 else 0.15,
			}, parent)
			Kit.edge(box)
			if day == today then
				Kit.edge(new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), ZIndex = 3 }, box), Kit.WHITE, 2)
			end
			if day == every then
				local size = math.min(26, math.floor(cell) - 4)
				Kit.glyph(box, "skull", math.floor((cell - size) / 2), math.floor((44 - size) / 2), size, nil, rgb(60, 12, 10))
			else
				text(box, tostring(day), if every > 10 then 17 else 21, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = if day < today then DIM else Kit.WHITE })
				if day < today then
					local slash = SLASH[(day - 1) % #SLASH + 1]
					new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.min(slash[2], cell), slash[3]), Rotation = slash[1], BackgroundColor3 = rgb(168, 38, 30) }, box)
				end
			end
		end
		big = text(parent, "", 34, { Position = UDim2.fromOffset(12, 50), Size = UDim2.fromOffset(w - 24, 44) })
		under = text(parent, "", BODY, { Body = true, Position = UDim2.fromOffset(12, 92), Size = UDim2.fromOffset(w - 24, 20), TextColor3 = DIM })
	end

	local READY = if compact then 50 else 46
	local above = if compact then 0 else 124
	local hordeH = if compact then TALL else math.min(TALL, HEAD + 2 + above + #Data.READY * READY)
	local horde = bigger(Kit.panel(screen, X, TOP, LEFT, hordeH, "Before the horde", "skull", HEAD))
	local done = 0
	for _, item in Data.READY do
		done += if item[2] then 1 else 0
	end
	text(horde.head, `{done} of {#Data.READY}`, 18, { Body = true, Position = UDim2.new(1, -90, 0, 0), Size = UDim2.new(0, 80, 1, 0), TextXAlignment = RIGHT, TextColor3 = if done == #Data.READY then Kit.GREEN else Kit.AMBER })
	local checks = scroller(horde.body, 0, above, LEFT, hordeH - HEAD - 2 - above, #Data.READY * READY)
	for i, item in Data.READY do
		local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * READY), Size = UDim2.fromOffset(LEFT, READY), BackgroundTransparency = 0.65 }, checks)
		Kit.edge(row)
		local box = new("Frame", { Position = UDim2.fromOffset(12, (READY - 20) / 2), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 0.3 }, row)
		Kit.edge(box, DIM, 2)
		if item[2] then
			Kit.glyph(box, "check", -1, -4, 25, Kit.GREEN)
		end
		text(row, item[1], 20, { Position = UDim2.fromOffset(44, -3), Size = UDim2.new(1, -120, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if item[2] then DIM else Kit.WHITE })
		text(row, item[3], 20, { Position = UDim2.new(1, -82, 0, -3), Size = UDim2.new(0, 70, 1, 0), TextXAlignment = RIGHT, TextColor3 = if item[2] then DIM else Kit.AMBER })
		local have, want = string.match(item[3], "(%d+)/(%d+)")
		if have and want and not item[2] then
			local track = new("Frame", { Position = UDim2.new(0, 44, 1, -10), Size = UDim2.new(1, -56, 0, 6) }, row)
			new("Frame", { Size = UDim2.fromScale(math.clamp(tonumber(have) :: number / math.max(1, tonumber(want) :: number), 0, 1), 1), BackgroundColor3 = rgb(176, 118, 40) }, track)
		end
	end
	local clock: any = nil
	if compact then
		clock = bigger(Kit.panel(screen, X2, TOP, WIDE, HEAD + 2 + 124, "Next horde", "skull", HEAD))
		countdown(clock.body, WIDE)
	else
		countdown(horde.body, LEFT)
	end

	-- CRAFT QUEUE ---------------------------------------------------------
	local qParent: Instance = if compact then detail.body else screen
	local qx, qy, qw = if compact then 0 else X, if compact then bodyH - 48 else BOTTOM - 48, if compact then WIDE else LEFT
	local queueFrame = new("Frame", { Position = UDim2.fromOffset(qx, qy), Size = UDim2.fromOffset(qw, 48), BackgroundColor3 = rgb(40, 39, 37), BackgroundTransparency = 0.1, Active = true }, qParent)
	Kit.edge(queueFrame)
	local queueText = text(queueFrame, "", BODY, { Body = true, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -48 * QUEUE_PLACES - 16, 1, 0), TextWrapped = true })
	local queueSlots = {}
	for i = 1, QUEUE_PLACES do
		local slot = Kit.slot(queueFrame, qw - 48 * (QUEUE_PLACES - i + 1), 0, 48, function() end)
		slot.button.Interactable = false
		slot.button.Selectable = false
		local cover = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Kit.GREEN, BackgroundTransparency = 0.72 }, slot.button)
		queueSlots[i] = { slot = slot, cover = cover }
	end

	local function showQueue()
		for i, spot in queueSlots do
			local job = queue[i]
			spot.slot.show(if job then { id = job.recipe.id, n = job.left * job.recipe.makes } else nil)
			spot.cover.Size = UDim2.fromScale(1, if job and i == 1 then 1 - math.clamp((job.ends - os.clock()) / job.recipe.seconds, 0, 1) else 0)
		end
		local job = queue[1]
		local left = if job then job.ends - os.clock() else 0
		queueText.Text = if not job then "Queue empty" elseif left <= 0 then "Bag is full" else `Making... {math.ceil(left)}s`
		queueText.TextColor3 = if not job then DIM elseif left <= 0 then Kit.RED else Kit.WHITE
	end

	local running = false
	function menus.run()
		if running then
			return
		end
		running = true
		task.spawn(function()
			while screen.Parent and queue[1] do
				local job = queue[1]
				-- A full bag holds the finished item here until there is room; it is never lost.
				if os.clock() >= job.ends and Data.add(state.bag, { id = job.recipe.id, n = job.recipe.makes, grade = TOOLS[job.recipe.id] }, BAG_PLACES) then
					act.pickup(job.recipe.id, job.recipe.makes)
					job.left -= 1
					if job.left == 0 then
						table.remove(queue, 1)
						job = queue[1]
					end
					if job then
						job.ends = os.clock() + job.recipe.seconds
					end
					act.changed()
					refresh()
				end
				showQueue()
				task.wait(0.1)
			end
			running = false
		end)
	end

	-- SHOWING -------------------------------------------------------------
	local function showClock()
		local left = state.hoursToHorde or hours
		local days, rest = left // 24, left % 24
		local function count(n: number, word: string): string
			return `{n} {word}{if n == 1 then "" else "S"}`
		end
		big.Text = if state.horde then "THEY ARE HERE" elseif days > 0 then `{count(days, "DAY")} {count(rest, "HOUR")}` else count(rest, "HOUR")
		big.TextColor3 = if state.horde or left < 24 then Kit.RED else Kit.WHITE
		under.Text = if state.horde then "hold until 04:00" else "until the horde"
	end

	local function showList()
		craft.title.Text = if kind == "All" then "All Recipes" else kind
		tone(filterKey, if makeableOnly then KEY_ON else Kit.INK)
		filterText.TextColor3 = if makeableOnly then Kit.WHITE else DIM
		for title, button in kinds do
			tone(button, if title == kind then KEY_ON else KEY)
		end
		local order = {}
		for i, item in Data.RECIPES do
			local times = most(state.bag, item)
			local row = rows[i]
			row.button.Visible = (kind == "All" or item.kind == kind) and (times > 0 or not makeableOnly)
			row.note.Text = if times > 0 then `can make {times * item.makes}` else ""
			if not item.locked then
				local short = ""
				for _, need in item.needs do
					if short == "" and Data.count(state.bag, need[1]) < need[2] then
						short = `Short on {name(need[1])}`
					end
				end
				row.lack.Text = short
				row.title.Position = UDim2.fromOffset(ROW + 16, if short == "" then -1 else -8)
			end
			row.title.TextColor3 = if times > 0 then Kit.WHITE else DIM
			local on = item == recipe and not inspected
			tone(row.button, if on then KEY_ON else rgb(54, 52, 49))
			row.button.BackgroundTransparency = if on then 0.1 else 0.45
			if row.button.Visible then
				table.insert(order, { i = i, rank = if times > 0 then i elseif item.locked then 200 + i else 100 + i })
			end
		end
		table.sort(order, function(a, b)
			return a.rank < b.rank
		end)
		for spot, entry in order do
			rows[entry.i].button.Position = UDim2.fromOffset(0, (spot - 1) * ROW)
		end
		nothing.Visible = #order == 0
		list.CanvasSize = UDim2.fromOffset(0, #order * ROW)
	end

	local function showDetail()
		local stack = if inspected then state.bag[inspected] else nil
		local id = if stack then stack.id else recipe.id
		local crafting = not stack and page == "craft"
		local blank = not stack and not crafting
		detail.title.Text = if blank then "Inspect" else name(id)
		picture.button.Visible = not blank
		picture.show(if blank then nil elseif stack then stack else { id = id, n = 1 })
		about.Text = if blank then "" else Data.ITEMS[id][2]
		needs:ClearAllChildren()
		makeKeys.Visible = crafting
		itemKeys.Visible = stack ~= nil or compact
		timeText.Text = ""
		if blank then
			for i, words in { if view.touch then "Tap an item to look at it." else "Click an item to look at it.", if view.touch then "Tap a stack in the locker to take it." else "Click a stack in the locker to take it.", "Items in the dark row slow you down." } do
				text(needs, words, BODY, { Body = true, Position = UDim2.fromOffset(18, (i - 1) * 28 + 4), Size = UDim2.new(1, -30, 0, 26), TextColor3 = Kit.WHITE })
			end
			needs.Position = UDim2.fromOffset(0, 12)
		else
			needs.Position = UDim2.fromOffset(0, PIC + 1)
		end
		if crafting then
			timeText.Text = `Makes {recipe.makes * amount}   {recipe.seconds * amount} sec`
			for i, need in recipe.needs do
				local have, want = Data.count(state.bag, need[1]), need[2] * amount
				local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * NEED), Size = UDim2.fromOffset(WIDE, NEED), BackgroundTransparency = if i % 2 == 1 then 0.6 else 0.8 }, needs)
				ItemModels.show(ItemModels.new(row, UDim2.fromOffset(24, NEED / 2), UDim2.fromOffset(NEED - 2, NEED - 2)), need[1])
				text(row, name(need[1]), BODY + 2, { Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -170, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
				text(row, `{have}/{want}`, BODY + 1, { Body = true, Position = UDim2.new(1, -124, 0, 0), Size = UDim2.new(0, 110, 1, 0), TextXAlignment = RIGHT, TextColor3 = if have < want then rgb(238, 84, 66) else Kit.WHITE })
			end
			needs.CanvasSize = UDim2.fromOffset(0, #recipe.needs * NEED)
			local able = Data.canMake(state.bag, recipe)
			amountText.Text = tostring(amount)
			makeText.Text = if recipe.locked then string.upper(recipe.locked) elseif able then "MAKE" else "NOT ENOUGH"
			makeText.TextColor3 = if able then Kit.WHITE else DIM
			tone(makeKey, if able then KEY_GO else KEY)
		else
			needs.CanvasSize = UDim2.new()
		end
		local shown = {}
		for _, pair in { { useKey, stack ~= nil and USES[stack.id] ~= nil }, { storeKey, stack ~= nil and page == "loot" }, { dropKey, stack ~= nil } } do
			local button = pair[1] :: TextButton
			button.Visible = pair[2] :: boolean
			if button.Visible then
				table.insert(shown, button)
			end
		end
		local from = if compact then WIDE - 66 * #shown else 0
		local wide = (WIDE - from) / math.max(1, #shown)
		for i, button in shown do
			button.Position = UDim2.fromOffset(from + (i - 1) * wide, if compact then 1 else 0)
			button.Size = UDim2.fromOffset(wide, keyH)
		end
		if stripText then
			stripText.Text = if stack then name(stack.id) else "Tap an item to use or drop it"
			stripText.TextColor3 = if stack then Kit.WHITE else DIM
			stripText.Size = UDim2.fromOffset(from - 14, 48)
		end
	end

	function refresh()
		if not page then
			return
		end
		if inspected and not state.bag[inspected] then
			inspected = nil
		end
		amount = math.clamp(amount, 1, math.max(1, most(state.bag, recipe)))
		local used = 0
		for place, slot in bagSlots do
			slot.show(state.bag[place])
			slot.pick(place == inspected)
			used += if state.bag[place] then 1 else 0
		end
		bagCount.Text = `{used}/{LIGHT_PLACES}`
		bagCount.TextColor3 = if used > LIGHT_PLACES then Kit.RED else DIM
		for place, slot in lootSlots do
			slot.show(state.loot[place])
		end
		local any = next(state.loot) ~= nil
		takeText.Text = if any then "TAKE ALL" else "EMPTY"
		takeText.TextColor3 = if any then Kit.WHITE else DIM
		tone(takeKey, if any then KEY_GO else KEY)
		showClock()
		showList()
		showDetail()
		showQueue()
	end
	menus.refresh = refresh

	function menus.page(): string?
		return page
	end

	function menus.open(to: string)
		page, inspected = to, nil
		if to ~= "craft" and not compact then -- never open on an empty panel
			for place = BAG_PLACES, 1, -1 do
				inspected = if state.bag[place] then place else inspected
			end
		end
		screen.Visible = true
		local x = 0
		for _, info in PAGES do
			local tab, on = tabs[info[1]], info[1] == to
			local w = if on then tabL else tabS
			tab.button.Position = UDim2.fromOffset(x, 0)
			tab.button.Size = UDim2.fromOffset(w, tabH)
			tab.label.Visible = on
			local inset = if on then (w - 30 - info[4] :: number) / 2 else (w - 20) / 2
			local icon = tab.button:FindFirstChild("Glyph") :: Frame
			icon.Position = UDim2.fromOffset(inset, icon.Position.Y.Offset)
			tab.label.Position = UDim2.fromOffset(inset + 30, 0)
			tone(tab.button, if on then KEY_ON else Kit.INK)
			x += w
		end
		craft.frame.Visible = to == "craft"
		queueFrame.Visible = to == "craft"
		loot.frame.Visible = to == "loot"
		horde.frame.Visible = to == "horde"
		detail.frame.Visible = not compact or to == "craft"
		bagPanel.frame.Visible = not compact or to == "loot"
		if clock then
			clock.frame.Visible = to == "horde"
		end
		refresh()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = tabs[to].button
		end
	end

	function menus.close()
		page = nil
		screen.Visible = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(screen) then
			GuiService.SelectedObject = nil
		end
	end

	menus.run()
	return menus
end

return Menus
