--!strict
-- Crafting, looting and horde pages. One left panel per page, a shared detail panel and inventory on the right.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Data = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Items"))
local Progression = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Progression"))
local ItemModels = require(script.Parent.ItemModels)
local SkinMenu = require(script.Parent.SkinMenu)
local Registry = require(game:GetService("ReplicatedStorage"):WaitForChild("Cosmetics"):WaitForChild("Registry"))

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local DIM = rgb(182, 178, 169) -- lighter than Kit.DIM: this text sits on textured panels
local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local BAG_PLACES, LIGHT_PLACES, LOOT_PLACES, QUEUE_PLACES = 45, 36, 21, 4
local KEY, KEY_ON, KEY_GO = rgb(38, 38, 37), rgb(104, 104, 102), Kit.ACTION
local PAGES = {
	{ "craft", "hammer", "CRAFTING", 78 },
	{ "loot", "crate", "LOOTING", 72 },
	{ "skills", "check", "SKILLS", 60 },
	{ "gear", "bag", "GEAR", 52 },
	{ "horde", "skull", "HORDE", 58 },
	{ "squad", "people", "SQUAD", 60 },
} -- last: width of the word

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
	return Data.ALL[id].name
end

local function haveCount(state: any, id: string): number
	return Data.count(state.bag, id) + Data.count(state.belt, id)
end

local function magLock(state: any, recipe: any): string?
	if recipe.locked then
		return recipe.locked
	end
	if recipe.magReq then
		local magId, req = recipe.magReq[1] :: string, recipe.magReq[2] :: number
		local have = if state.prog and state.prog.mags then (state.prog.mags[magId] or 0) else 0
		if have < req then
			return `{Progression.magazineName(magId)} {have}/{req}`
		end
	end
	return nil
end

local STATION_NAMES: { [string]: string } = {
	campfire = "Campfire",
	forge = "Forge",
	workbench = "Workbench",
	cementmixer = "Cement Mixer",
	chemstation = "Chemistry Station",
}

local function stationLabel(st: string?, upg: string?): string?
	if not st then
		return nil
	end
	local base = STATION_NAMES[st] or (st:sub(1, 1):upper() .. st:sub(2))
	if upg == "pot" then
		return `{base} + Cooking Pot`
	elseif upg == "crucible" then
		return `{base} + Crucible`
	end
	return base
end

local function most(state: any, recipe: any): number
	if magLock(state, recipe) then
		return 0
	end
	local times = 99
	for _, need in recipe.needs do
		times = math.min(times, haveCount(state, need[1]) // need[2])
	end
	return times
end

function Menus.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local page: string? = nil
	local kind, makeableOnly = "All", false
	local recipe: any = Data.RECIPES[1]
	local inspected: number? = nil -- bag place shown in the detail panel instead of the recipe
	local amount = 1
	local queue = state.queue
	local menus = {}
	local refresh: () -> ()
	local screen: Frame
	local skins: any -- the skin window
	local function openSkins(stack: any?)
		if stack and stack.uid and skins.open(stack.uid) then
			screen.Visible = false -- the mouse wheel would scroll the lists behind the window
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = skins.first()
			end
		end
	end

	local LEFT = if compact then 296 else 336
	local WIDE = if compact then 362 else 434
	local HEAD = if compact then 50 else 40
	local TOP = if compact then 58 else 56
	local BOTTOM = if compact then view.h - 4 else math.min(view.h - 74, TOP + 592)
	local TALL = BOTTOM - TOP
	local X = math.floor((view.w - LEFT - 6 - WIDE) / 2)
	local X2 = X + LEFT + 6
	local BODY = if compact then 15 else 17

	screen = new("Frame", { Name = "Menus", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)

	local function bigger(panel: any)
		panel.title.TextSize = 23
		return panel
	end

	-- TAB STRIP -----------------------------------------------------------
	local tabH = if compact then 50 else 40
	local tabS, tabL = if compact then 46 else 50, if compact then 132 else 150
	local stripW = tabS * (#PAGES - 1) + tabL + tabH + 4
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
			if i == 0 then
				state.station = nil
			end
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
		local lack = text(row, "", if compact then 14 else 15, { Body = true, TextColor3 = DIM, Position = UDim2.new(0, ROW + 16, 0.5, 2), Size = UDim2.new(1, -ROW - 60, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd })
		local lockIcon = Kit.glyph(row, "lock", LEFT - 34, (ROW - 20) / 2, 20, DIM, rgb(50, 48, 46))
		lockIcon.Visible = false
		rows[i] = { button = row, title = title, note = note, lack = lack, lockIcon = lockIcon }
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
	-- Under the description, right above the Quality row. Only for what can have a skin.
	local SKIN_H = 32
	local skinButton, skinWords = key(detail.body, WIDE - 134, PIC - SKIN_H - 4, 126, SKIN_H, "CHANGE SKIN", function()
		openSkins(if inspected then state.bag[inspected] else nil)
	end)
	skinButton.Name, skinButton.Visible = "ChangeSkin", false
	skinWords.TextSize = 18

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
		amount = math.clamp(amount + by, 1, math.max(1, most(state, recipe)))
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
		local locked = magLock(state, recipe)
		if locked then
			return act.say(`Need {locked}`, Kit.AMBER)
		end
		act.send("make", table.find(Data.RECIPES, recipe), amount)
		amount = 1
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
		inspected = nil
		act.send("sort", "bag")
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
	local function itemKey(words: string, ask: string): (TextButton, TextLabel)
		return key(itemKeys, 0, 0, 10, keyH, words, function()
			if inspected then
				act.send(ask, "bag", inspected)
			end
		end)
	end
	local useKey, useText = itemKey("USE", "use")
	local storeKey = itemKey("STORE", "put")
	local dropKey = itemKey("DROP", "drop")
	local skinKey = key(itemKeys, 0, 0, 10, keyH, "SKIN", function() -- on a phone, where the description is not shown
		openSkins(if inspected then state.bag[inspected] else nil)
	end)
	skinKey.Name = "ChangeSkin"

	-- LOOT ----------------------------------------------------------------
	local LCOL = if compact then 5 else 7
	local LSLOT = if compact then 56 else 48
	local lootRows = math.ceil(LOOT_PLACES / LCOL)
	local lootH = if compact then TALL else HEAD + 2 + lootRows * LSLOT + 1 + keyH
	local loot = bigger(Kit.panel(screen, X, TOP, LEFT, lootH, "", "crate", HEAD))
	tone(key(loot.head, LEFT - HEAD, 0, HEAD, HEAD, "", function()
		act.send("sort", "loot")
	end, "sort"), Kit.INK)
	local lootBody = lootH - HEAD - 2
	local lootGrid = scroller(loot.body, 0, 0, LEFT, lootBody - keyH - 1, lootRows * LSLOT)

	local lootSlots = {}
	for place = 1, LOOT_PLACES do
		local i = place - 1
		lootSlots[place] = Kit.slot(lootGrid, i % LCOL * LSLOT + (if compact then 2 else 0), i // LCOL * LSLOT, LSLOT, function()
			if state.loot[place] then
				act.send("loot", place)
			end
		end)
	end
	local takeKey, takeText = key(loot.body, 0, lootBody - keyH, LEFT, keyH, "TAKE ALL", function()
		act.send("loot")
	end)
	takeText.TextSize = 23
	worn(takeKey)

	-- SKILLS & MAGAZINES --------------------------------------------------
	local skills = bigger(Kit.panel(screen, X, TOP, LEFT, TALL, "Skills & Magazines", "check", HEAD))
	local spBadge = text(skills.head, "SP: 0", 17, { Body = true, Position = UDim2.new(1, -110, 0, 0), Size = UDim2.new(0, 100, 1, 0), TextXAlignment = RIGHT, TextColor3 = Kit.AMBER })
	local xpBarWrap = new("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(LEFT, 52), BackgroundColor3 = rgb(24, 24, 22), BackgroundTransparency = 0.2 }, skills.body)
	Kit.edge(xpBarWrap)
	local lvlLabel = text(xpBarWrap, "LEVEL 1", 20, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(120, 22), TextColor3 = Kit.WHITE })
	local dukesLabel = text(xpBarWrap, "100 SCRIP", 17, { Body = true, Position = UDim2.new(1, -140, 0, 6), Size = UDim2.fromOffset(130, 20), TextXAlignment = RIGHT, TextColor3 = rgb(246, 206, 66) })
	local xpTrack = new("Frame", { Position = UDim2.fromOffset(10, 30), Size = UDim2.fromOffset(LEFT - 20, 12), BackgroundColor3 = rgb(16, 16, 15) }, xpBarWrap)
	Kit.edge(xpTrack)
	local xpFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Kit.ACTION }, xpTrack)
	local xpText = text(xpTrack, "0 / 120 XP", 12, { Body = true, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, ZIndex = 2 })

	local skillScroll = scroller(skills.body, 0, 54, LEFT, TALL - HEAD - 2 - 54, 0)
	local perkRows: { [string]: { rankLbl: TextLabel, btn: TextButton, btnLbl: TextLabel } } = {}
	local magRows: { [string]: { rankLbl: TextLabel, fill: Frame, nextLbl: TextLabel } } = {}
	local sy = 6
	text(skillScroll, "SURVIVOR PERKS", 15, { Position = UDim2.fromOffset(10, sy), Size = UDim2.fromOffset(LEFT - 20, 20), TextColor3 = Kit.AMBER })
	sy += 22
	for _, perkId in Progression.PERK_ORDER do
		local p = Progression.PERKS[perkId]
		local row = new("Frame", { Position = UDim2.fromOffset(0, sy), Size = UDim2.fromOffset(LEFT - 6, 56), BackgroundColor3 = rgb(36, 35, 33), BackgroundTransparency = 0.25 }, skillScroll)
		Kit.edge(row)
		text(row, `[{p.attr}] {p.name}`, 18, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(LEFT - 110, 22), TextColor3 = Kit.WHITE })
		local rLbl = text(row, `0/{p.maxRank}`, 16, { Body = true, Position = UDim2.new(1, -104, 0, 6), Size = UDim2.fromOffset(48, 20), TextXAlignment = RIGHT, TextColor3 = Kit.AMBER })
		text(row, p.desc, 13, { Body = true, Position = UDim2.fromOffset(10, 27), Size = UDim2.fromOffset(LEFT - 70, 26), TextWrapped = true, TextColor3 = DIM })
		local upBtn, upLbl = key(row, LEFT - 56, 10, 42, 36, "+", function()
			act.send("perk", perkId)
		end)
		upLbl.TextSize = 24
		perkRows[perkId] = { rankLbl = rLbl, btn = upBtn, btnLbl = upLbl }
		sy += 60
	end
	sy += 6
	text(skillScroll, "CRAFTING MAGAZINES", 15, { Position = UDim2.fromOffset(10, sy), Size = UDim2.fromOffset(LEFT - 20, 20), TextColor3 = Kit.AMBER })
	sy += 22
	for _, magId in Progression.MAG_ORDER do
		local m = Progression.MAGS[magId]
		local row = new("Frame", { Position = UDim2.fromOffset(0, sy), Size = UDim2.fromOffset(LEFT - 6, 48), BackgroundColor3 = rgb(32, 31, 30), BackgroundTransparency = 0.25 }, skillScroll)
		Kit.edge(row)
		text(row, m.name, 17, { Position = UDim2.fromOffset(10, 3), Size = UDim2.fromOffset(LEFT - 90, 20), TextColor3 = m.color })
		local rLbl = text(row, "Lv 0/10", 15, { Body = true, Position = UDim2.new(1, -82, 0, 4), Size = UDim2.fromOffset(72, 18), TextXAlignment = RIGHT, TextColor3 = Kit.WHITE })
		local bar = new("Frame", { Position = UDim2.fromOffset(10, 24), Size = UDim2.fromOffset(LEFT - 26, 6), BackgroundColor3 = rgb(16, 16, 15) }, row)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = m.color }, bar)
		local nextLbl = text(row, "", 12, { Body = true, Position = UDim2.fromOffset(10, 31), Size = UDim2.fromOffset(LEFT - 26, 15), TextColor3 = DIM, TextTruncate = Enum.TextTruncate.AtEnd })
		magRows[magId] = { rankLbl = rLbl, fill = fill, nextLbl = nextLbl }
		sy += 52
	end
	skillScroll.CanvasSize = UDim2.fromOffset(0, sy + 8)

	local function showSkills()
		local prog = state.prog
		if not prog then
			return
		end
		local needXp = Progression.xpForNext(prog.level or 1)
		lvlLabel.Text = `LEVEL {prog.level or 1}`
		spBadge.Text = `SP: {prog.points or 0}`
		spBadge.TextColor3 = if (prog.points or 0) > 0 then Kit.GREEN else DIM
		dukesLabel.Text = `{prog.dukes or 0} SCRIP`
		xpFill.Size = UDim2.fromScale(math.clamp((prog.xp or 0) / math.max(1, needXp), 0, 1), 1)
		xpText.Text = `{prog.xp or 0} / {needXp} XP`

		for _, perkId in Progression.PERK_ORDER do
			local p = Progression.PERKS[perkId]
			local r = (prog.perks and prog.perks[perkId]) or 0
			local ui = perkRows[perkId]
			ui.rankLbl.Text = `{r}/{p.maxRank}`
			local canBuy = (prog.points or 0) > 0 and r < p.maxRank
			tone(ui.btn, if canBuy then KEY_GO else KEY)
			ui.btnLbl.TextColor3 = if canBuy then Kit.WHITE else DIM
			ui.btnLbl.Text = if r >= p.maxRank then "MAX" else "+"
			ui.btnLbl.TextSize = if r >= p.maxRank then 14 else 24
		end
		for _, magId in Progression.MAG_ORDER do
			local m = Progression.MAGS[magId]
			local r = (prog.mags and prog.mags[magId]) or 0
			local ui = magRows[magId]
			ui.rankLbl.Text = `Lv {r}/10`
			ui.fill.Size = UDim2.fromScale(math.clamp(r / 10, 0, 1), 1)
			local nextText = "All tiers unlocked!"
			for _, ms in m.milestones do
				if r < ms.rank then
					nextText = `Next (Lv {ms.rank}): {ms.label}`
					break
				end
			end
			ui.nextLbl.Text = nextText
		end
	end

	-- GEAR (4-SLOT ARMOR & WEAPON MODS) -----------------------------------
	local gear = bigger(Kit.panel(screen, X, TOP, LEFT, TALL, "Armor & Weapon Mods", "bag", HEAD))
	local drBadge = text(gear.head, "DR: 0%", 17, { Body = true, Position = UDim2.new(1, -110, 0, 0), Size = UDim2.new(0, 100, 1, 0), TextXAlignment = RIGHT, TextColor3 = Kit.GREEN })
	local gearScroll = scroller(gear.body, 0, 0, LEFT, TALL - HEAD - 2, 0)

	local function showGear()
		gearScroll:ClearAllChildren()
		local armor = state.armor or {}
		local gy = 8
		text(gearScroll, if view.touch then "ARMOR YOU WEAR (TAP TO TAKE OFF)" else "ARMOR YOU WEAR (CLICK TO TAKE OFF)", 14, { Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 20, 20), TextColor3 = Kit.AMBER })
		gy += 24
		local drTotal = 0
		local setCounts: { [string]: number } = {}
		local slotLabels = { head = "HEAD", chest = "CHEST", gloves = "GLOVES", boots = "BOOTS" }
		for _, slotName in Progression.ARMOR_SLOTS do
			local st = armor[slotName]
			local item = st and Data.ALL[st.id]
			if item and item.armorDR then
				local qScale = 1 + ((st.grade or 1) - 1) * 0.06
				drTotal += item.armorDR * qScale
			end
			if item and item.armorSet then
				setCounts[item.armorSet] = (setCounts[item.armorSet] or 0) + 1
			end
			local row = Kit.button(gearScroll, 6, gy, LEFT - 18, 48, function()
				if st then
					act.send("unequipArmor", slotName)
				end
			end)
			tone(row, if st then rgb(44, 43, 40) else rgb(28, 28, 26))
			Kit.edge(row)
			if st and item then
				ItemModels.show(ItemModels.new(row, UDim2.fromOffset(26, 24), UDim2.fromOffset(38, 38)), st.id)
				local g = math.clamp(math.floor(st.grade or 1), 1, 6)
				text(row, `{slotLabels[slotName]}: {item.name} [Q{g}]`, 16, { Position = UDim2.fromOffset(50, 4), Size = UDim2.new(1, -60, 0, 20), TextColor3 = Progression.QUALITY_COLORS[g], TextTruncate = Enum.TextTruncate.AtEnd })
				text(row, `+{math.round((item.armorDR or 0) * (1 + (g - 1) * 0.06) * 100)}% Damage Reduction`, 12, { Body = true, Position = UDim2.fromOffset(50, 26), Size = UDim2.new(1, -60, 0, 16), TextColor3 = DIM })
			else
				text(row, `{slotLabels[slotName]}: Empty`, 16, { Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -24, 0, 22), TextColor3 = DIM })
			end
			gy += 52
		end

		local drPct = math.round(math.min(0.72, drTotal) * 100)
		drBadge.Text = `DR: {drPct}%`
		local activeSetName, activeBonus = "No 4-Piece Set Active", "Equip 4 pieces of Prowler, Forager, Quarry, or Trooper armor."
		local bonusColor = DIM
		for setId, count in setCounts do
			if count >= 4 and Progression.ARMOR_SETS[setId] then
				activeSetName = `4/4 {Progression.ARMOR_SETS[setId].name} ACTIVE`
				activeBonus = Progression.ARMOR_SETS[setId].bonus
				bonusColor = Kit.GREEN
				break
			end
		end
		local setCard = new("Frame", { Position = UDim2.fromOffset(6, gy + 4), Size = UDim2.fromOffset(LEFT - 18, 52), BackgroundColor3 = rgb(28, 30, 26), BackgroundTransparency = 0.2 }, gearScroll)
		Kit.edge(setCard, if bonusColor == Kit.GREEN then Kit.GREEN else rgb(64, 64, 60), 1)
		text(setCard, activeSetName, 15, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), TextColor3 = bonusColor })
		text(setCard, activeBonus, 12, { Body = true, Position = UDim2.fromOffset(10, 25), Size = UDim2.new(1, -20, 0, 24), TextWrapped = true, TextColor3 = Kit.WHITE })
		gy += 64

		-- Held Weapon Mods Section
		text(gearScroll, "HELD BELT WEAPON MODS", 14, { Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 20, 20), TextColor3 = Kit.AMBER })
		gy += 24
		local held = state.belt[state.held]
		local hItem = held and Data.ALL[held.id]
		if held and hItem and hItem.uses then
			local maxS = Progression.modSlots(held.grade)
			local mods = held.mods or {}
			text(gearScroll, `{hItem.name} (Q{held.grade or 1}) — {#mods}/{maxS} Slots`, 16, { Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 20, 22), TextColor3 = Kit.WHITE })
			gy += 26
			if Registry.supports(held.id) then
				local skinName, skinColor = SkinMenu.label(held)
				local b = key(gearScroll, LEFT - 138, gy, 126, 38, "CHANGE SKIN", function() openSkins(held) end)
				b.Name = "ChangeSkin"
				text(gearScroll, `Skin: <font color="#{skinColor:ToHex()}">{skinName}</font>`, 16, { Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 154, 38), TextTruncate = Enum.TextTruncate.AtEnd })
				gy += 44
			end
			for idx, modId in mods do
				local mItem = Data.ALL[modId]
				local b = Kit.button(gearScroll, 6, gy, LEFT - 18, 38, function()
					act.send("removeMod", idx)
				end)
				tone(b, rgb(42, 48, 44))
				Kit.edge(b, Kit.GREEN, 1)
				text(b, `{if mItem then mItem.name else modId}   {if view.touch then "[TAP TO REMOVE]" else "[CLICK TO REMOVE]"}`, 14, { Body = true, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), TextColor3 = Kit.WHITE })
				gy += 42
			end
			if #mods == 0 then
				text(gearScroll, "Select any Mod in your Inventory and pick INSTALL to attach it here.", 13, { Body = true, Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 24, 34), TextWrapped = true, TextColor3 = DIM })
				gy += 38
			end
		else
			text(gearScroll, "Hold a weapon or tool in your belt to view or install Weapon Mods.", 13, { Body = true, Position = UDim2.fromOffset(10, gy), Size = UDim2.fromOffset(LEFT - 24, 34), TextWrapped = true, TextColor3 = DIM })
			gy += 38
		end
		gearScroll.CanvasSize = UDim2.fromOffset(0, gy + 8)
	end

	-- CO-OP SQUAD / PARTY -------------------------------------------------
	local squadPanel = bigger(Kit.panel(screen, X, TOP, LEFT, TALL, "Co-op Squad", "people", HEAD))
	local squadScroll = scroller(squadPanel.body, 0, 0, LEFT, TALL - HEAD - 4, 400)
	local function showSquad()
		squadScroll:ClearAllChildren()
		local sq = state.squad or { inSquad = false, isLeader = false, members = {}, others = {} }
		local sy = 8
		if sq.invite then
			local invCard = new("Frame", { Position = UDim2.fromOffset(6, sy), Size = UDim2.fromOffset(LEFT - 18, 76), BackgroundColor3 = rgb(36, 48, 34), BackgroundTransparency = 0.15 }, squadScroll)
			Kit.edge(invCard, Kit.GREEN, 2)
			text(invCard, `SQUAD INVITE FROM {string.upper(sq.invite.fromName)}`, 16, { Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 22), TextColor3 = Kit.GREEN })
			local acc = key(invCard, 10, 34, 130, 34, "ACCEPT", function() act.send("squad", "accept") end)
			tone(acc, rgb(58, 98, 42))
			local dec = key(invCard, 148, 34, 120, 34, "DECLINE", function() act.send("squad", "decline") end)
			tone(dec, rgb(128, 36, 32))
			sy += 84
		end
		text(squadScroll, "SHARED: LCB PERMS · QUESTS · COMPASS PIN · 50% KILL XP", 12, { Body = true, Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(LEFT - 20, 18), TextColor3 = Kit.AMBER })
		sy += 24
		if sq.inSquad then
			for _, m in sq.members do
				local row = new("Frame", { Position = UDim2.fromOffset(6, sy), Size = UDim2.fromOffset(LEFT - 18, 42), BackgroundColor3 = rgb(34, 34, 32), BackgroundTransparency = 0.2 }, squadScroll)
				Kit.edge(row, if m.leader then Kit.AMBER else rgb(70, 68, 64), 1)
				local tag = if m.leader then " [LDR]" else ""
				text(row, `{m.name}{tag}`, 16, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(170, 20), TextColor3 = Kit.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
				text(row, `HP {m.hp}%  ·  ({m.x}, {m.z})`, 12, { Body = true, Position = UDim2.fromOffset(10, 23), Size = UDim2.fromOffset(180, 16), TextColor3 = DIM })
				if sq.isLeader and not m.leader then
					local kb = key(row, LEFT - 88, 6, 62, 30, "KICK", function() act.send("squad", "kick", m.userId) end)
					tone(kb, rgb(128, 36, 32))
				end
				sy += 46
			end
			local pinBtn = key(squadScroll, 6, sy + 2, LEFT - 18, 36, "SET SHARED SQUAD PIN HERE", function()
				local plr = game:GetService("Players").LocalPlayer
				local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					act.send("squad", "pin", root.Position)
				end
			end)
			tone(pinBtn, rgb(44, 96, 108))
			sy += 44
			local leaveBtn = key(squadScroll, 6, sy, LEFT - 18, 34, "LEAVE SQUAD", function() act.send("squad", "leave") end)
			tone(leaveBtn, rgb(128, 36, 32))
			sy += 44
		else
			text(squadScroll, "Not in a Squad yet. Invite any survivor below to start a Co-op Squad!", 14, { Body = true, Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(LEFT - 20, 36), TextWrapped = true, TextColor3 = DIM })
			sy += 42
		end
		text(squadScroll, "SURVIVORS ON SERVER", 14, { Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(LEFT - 20, 20), TextColor3 = Kit.AMBER })
		sy += 24
		if #sq.others == 0 then
			text(squadScroll, "No other survivors online to invite right now.", 13, { Body = true, Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(LEFT - 20, 24), TextColor3 = DIM })
			sy += 28
		else
			for _, o in sq.others do
				local row = new("Frame", { Position = UDim2.fromOffset(6, sy), Size = UDim2.fromOffset(LEFT - 18, 38), BackgroundColor3 = rgb(34, 34, 32), BackgroundTransparency = 0.25 }, squadScroll)
				Kit.edge(row)
				text(row, o.name, 16, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(LEFT - 120, 22), TextColor3 = Kit.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
				local ib = key(row, LEFT - 102, 4, 78, 30, "INVITE", function() act.send("squad", "invite", o.userId) end)
				tone(ib, rgb(58, 98, 42))
				sy += 42
			end
		end
		squadScroll.CanvasSize = UDim2.fromOffset(0, sy + 12)
	end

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
	local readyCount = text(horde.head, "", 18, { Body = true, Position = UDim2.new(1, -90, 0, 0), Size = UDim2.new(0, 80, 1, 0), TextXAlignment = RIGHT })
	local readyRows = {}
	local checks = scroller(horde.body, 0, above, LEFT, hordeH - HEAD - 2 - above, #Data.READY * READY)
	for i, item in Data.READY do
		local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * READY), Size = UDim2.fromOffset(LEFT, READY), BackgroundTransparency = 0.65 }, checks)
		Kit.edge(row)
		local box = new("Frame", { Position = UDim2.fromOffset(12, (READY - 20) / 2), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 0.3 }, row)
		Kit.edge(box, DIM, 2)
		local track = new("Frame", { Position = UDim2.new(0, 44, 1, -10), Size = UDim2.new(1, -56, 0, 6) }, row)
		readyRows[i] = {
			check = Kit.glyph(box, "check", -1, -4, 25, Kit.GREEN),
			words = text(row, item.words, 20, { Position = UDim2.fromOffset(44, -3), Size = UDim2.new(1, -140, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd }),
			count = text(row, "", 20, { Position = UDim2.new(1, -102, 0, -3), Size = UDim2.new(0, 90, 1, 0), TextXAlignment = RIGHT }),
			track = track,
			fill = new("Frame", { BackgroundColor3 = rgb(176, 118, 40) }, track),
		}
	end
	local function showReady()
		local done = 0
		for i, item in Data.READY do
			local have = if item.stat then (state :: any)[item.stat] or 0 else 0
			for _, id in item.ids or {} do
				have += Data.count(state.bag, id) + Data.count(state.belt, id)
			end
			local ok, row = have >= item.want, readyRows[i]
			done += if ok then 1 else 0
			row.check.Visible, row.track.Visible = ok, not ok
			row.words.TextColor3 = if ok then DIM else Kit.WHITE
			row.count.Text, row.count.TextColor3 = `{have}/{item.want}`, if ok then DIM else Kit.AMBER
			row.fill.Size = UDim2.fromScale(math.min(1, have / item.want), 1)
		end
		readyCount.Text, readyCount.TextColor3 = `{done} of {#Data.READY}`, if done == #Data.READY then Kit.GREEN else Kit.AMBER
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
		local function recipeOf(job: any): any
			return Data.RECIPES[job.recipe]
		end
		local job = queue[1]
		local left = if job then job.ends - workspace:GetServerTimeNow() else 0
		for i, spot in queueSlots do
			local own = queue[i]
			spot.slot.show(if own then { id = recipeOf(own).id, n = own.left * recipeOf(own).makes } else nil)
			spot.cover.Size = UDim2.fromScale(1, if own and i == 1 then 1 - math.clamp(left / recipeOf(own).seconds, 0, 1) else 0)
		end
		queueText.Text = if job then `Making... {math.max(0, math.ceil(left))}s` else "Queue empty"
		queueText.TextColor3 = if job then Kit.WHITE else DIM
	end
	menus.step = showQueue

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
		local st = stationLabel(state.station)
		craft.title.Text = if st then `{st} Recipes` elseif kind == "All" then "All Recipes" else kind
		tone(filterKey, if makeableOnly then KEY_ON else Kit.INK)
		filterText.TextColor3 = if makeableOnly then Kit.WHITE else DIM
		for title, button in kinds do
			tone(button, if title == kind then KEY_ON else KEY)
		end
		local order = {}
		for i, item in Data.RECIPES do
			local times = most(state, item)
			local locked = magLock(state, item)
			local row = rows[i]
			local stationMatch = (not state.station) or (item.station == state.station)
			row.button.Visible = stationMatch and (kind == "All" or item.kind == kind) and (times > 0 or not makeableOnly)
			row.note.Text = if times > 0 then `can make {times * item.makes}` else ""
			row.lockIcon.Visible = locked ~= nil
			if locked then
				row.lack.Text = `Read {locked}`
				row.lack.TextColor3 = Kit.AMBER
				row.title.Position = UDim2.fromOffset(ROW + 16, -8)
			else
				local short = ""
				for _, need in item.needs do
					if short == "" and haveCount(state, need[1]) < need[2] then
						short = `Short on {name(need[1])}`
					end
				end
				if short == "" and item.station and state.station ~= item.station then
					short = `Requires {stationLabel(item.station, item.stationUpgrade)}`
					row.lack.TextColor3 = Kit.AMBER
				else
					row.lack.TextColor3 = DIM
				end
				row.lack.Text = short
				row.title.Position = UDim2.fromOffset(ROW + 16, if short == "" then -1 else -8)
			end
			row.title.TextColor3 = if times > 0 then Kit.WHITE else DIM
			local on = item == recipe and not inspected
			tone(row.button, if on then KEY_ON else rgb(54, 52, 49))
			row.button.BackgroundTransparency = if on then 0.1 else 0.45
			if row.button.Visible then
				table.insert(order, { i = i, rank = if times > 0 then i elseif locked then 200 + i else 100 + i })
			end
		end
		table.sort(order, function(a, b)
			return a.rank < b.rank
		end)
		for spot, entry in order do
			rows[entry.i].button.Position = UDim2.fromOffset(0, (spot - 1) * ROW)
		end
		if #order > 0 and state.station and recipe.station ~= state.station then
			recipe = Data.RECIPES[order[1].i]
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
		about.Text = if blank then "" else Data.ALL[id].text
		local skinnable = stack ~= nil and stack.uid ~= nil and Registry.supports(id)
		skinButton.Visible = skinnable
		about.Size = UDim2.new(1, -PIC - 24, 0, PIC - 14 - (if skinnable then SKIN_H else 0))
		needs:ClearAllChildren()
		makeKeys.Visible = crafting
		itemKeys.Visible = stack ~= nil or compact
		timeText.Text = ""
		if blank then
			for i, words in { if view.touch then "Tap an item to look at it." else "Pick an item to look at it.", if view.touch then "Tap a stack on the left to take it." else "Pick a stack on the left to take it.", "Pick an item, then a belt slot, to carry it in hand." } do
				text(needs, words, BODY, { Body = true, Position = UDim2.fromOffset(18, (i - 1) * 28 + 4), Size = UDim2.new(1, -30, 0, 26), TextColor3 = Kit.WHITE })
			end
			needs.Position = UDim2.fromOffset(0, 12)
		else
			needs.Position = UDim2.fromOffset(0, PIC + 1)
		end
		if crafting then
			local engRank = if state.prog and state.prog.perks then (state.prog.perks.engineer or 0) else 0
			local secs = math.max(0.5, math.round((recipe.seconds / (1 + engRank * 0.15)) * 10) / 10)
			timeText.Text = `Makes {recipe.makes * amount}   {math.round(secs * amount * 10) / 10} sec`
			local rowIdx = 0
			if recipe.station then
				rowIdx += 1
				local stRow = new("Frame", { Position = UDim2.fromOffset(0, (rowIdx - 1) * NEED), Size = UDim2.fromOffset(WIDE, NEED), BackgroundTransparency = 0.5 }, needs)
				text(stRow, "Station", BODY + 1, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(120, NEED), TextColor3 = DIM })
				text(stRow, stationLabel(recipe.station, recipe.stationUpgrade) :: string, BODY + 1, { Body = true, Position = UDim2.fromOffset(130, 0), Size = UDim2.new(1, -144, 1, 0), TextXAlignment = RIGHT, TextColor3 = if state.station == recipe.station then Kit.GREEN else Kit.AMBER })
			end
			if recipe.magReq then
				rowIdx += 1
				local magId, req = recipe.magReq[1] :: string, recipe.magReq[2] :: number
				local have = if state.prog and state.prog.mags then (state.prog.mags[magId] or 0) else 0
				local mRow = new("Frame", { Position = UDim2.fromOffset(0, (rowIdx - 1) * NEED), Size = UDim2.fromOffset(WIDE, NEED), BackgroundTransparency = 0.5 }, needs)
				text(mRow, Progression.magazineName(magId), BODY + 1, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(180, NEED), TextColor3 = DIM })
				text(mRow, `Rank {have}/{req}`, BODY + 1, { Body = true, Position = UDim2.fromOffset(190, 0), Size = UDim2.new(1, -204, 1, 0), TextXAlignment = RIGHT, TextColor3 = if have >= req then Kit.GREEN else Kit.RED })
			end
			for _, need in recipe.needs do
				rowIdx += 1
				local have, want = haveCount(state, need[1]), need[2] * amount
				local row = new("Frame", { Position = UDim2.fromOffset(0, (rowIdx - 1) * NEED), Size = UDim2.fromOffset(WIDE, NEED), BackgroundTransparency = if rowIdx % 2 == 1 then 0.6 else 0.8 }, needs)
				ItemModels.show(ItemModels.new(row, UDim2.fromOffset(24, NEED / 2), UDim2.fromOffset(NEED - 2, NEED - 2)), need[1])
				text(row, name(need[1]), BODY + 2, { Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -170, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
				text(row, `{have}/{want}`, BODY + 1, { Body = true, Position = UDim2.new(1, -124, 0, 0), Size = UDim2.new(0, 110, 1, 0), TextXAlignment = RIGHT, TextColor3 = if have < want then rgb(238, 84, 66) else Kit.WHITE })
			end
			needs.CanvasSize = UDim2.fromOffset(0, rowIdx * NEED)
			local locked = magLock(state, recipe)
			local able = most(state, recipe) > 0
			amountText.Text = tostring(amount)
			makeText.Text = if locked then "LOCKED" elseif able then "MAKE" else "NOT ENOUGH"
			makeText.TextColor3 = if able then Kit.WHITE else DIM
			tone(makeKey, if able then KEY_GO else KEY)
		elseif stack then
			local info = Data.ALL[stack.id]
			local stats: { { any } } = {}
			if stack.grade then
				local g = math.clamp(math.floor(stack.grade), 1, 6)
				table.insert(stats, { "Quality", `Q{g} {Progression.QUALITY_NAMES[g]}`, Progression.QUALITY_COLORS[g] })
			end
			if skinnable then
				local skinName, skinColor = SkinMenu.label(stack)
				table.insert(stats, { "Skin", skinName, skinColor })
			end
			if type(info.mag) == "string" then -- on a gun, mag is where the hand goes to reload
				local m = Progression.MAGS[info.mag]
				local cur = if state.prog and state.prog.mags then (state.prog.mags[info.mag] or 0) else 0
				table.insert(stats, { "Series", if m then m.name else info.mag, if m then m.color else Kit.AMBER })
				table.insert(stats, { "Current Rank", `Lv {cur} -> {cur + 1}`, Kit.GREEN })
			elseif info.armorSlot then
				local g = math.clamp(math.floor(stack.grade or 1), 1, 6)
				table.insert(stats, { "Armor Slot", string.upper(info.armorSlot), Kit.WHITE })
				table.insert(stats, { "Protection", `+{math.round((info.armorDR or 0) * (1 + (g - 1) * 0.06) * 100)}% DR`, Kit.GREEN })
				if info.armorSet and Progression.ARMOR_SETS[info.armorSet] then
					table.insert(stats, { "4-Pc Bonus", Progression.ARMOR_SETS[info.armorSet].bonus, Kit.AMBER })
				end
			elseif info.modEffect then
				table.insert(stats, { "Mod Slot", "Installs onto held weapon", Kit.AMBER })
			elseif info.uses then
				local pct = math.round((stack.wear or 1) * 100)
				table.insert(stats, { "Condition", `{pct}%`, Kit.wear(stack.wear or 1) })
				if info.damage then
					local scaled = math.round(info.damage * Progression.damageMult(stack.grade))
					local dmg = if info.pellets and info.pellets > 1 then `{scaled} x {info.pellets}` else tostring(scaled)
					table.insert(stats, { "Damage", dmg, Kit.WHITE })
				end
				if info.ammo then
					local ext = stack.mods and table.find(stack.mods, "mod_extmag") ~= nil
					local maxC = if ext then math.ceil((info.clip or 0) * 1.5) else (info.clip or 0)
					table.insert(stats, { "Ammo", `{name(info.ammo)} ({stack.clip or 0}/{maxC})`, DIM })
				elseif info.wood or info.stone or info.metal then
					table.insert(stats, { "Harvest", `Wood {info.wood or 0}  ·  Stone {info.stone or 0}  ·  Metal {info.metal or 0}`, DIM })
				end
				local modCount = if stack.mods then #stack.mods else 0
				table.insert(stats, { "Mod Slots", `{modCount} / {Progression.modSlots(stack.grade)}`, if modCount > 0 then Kit.GREEN else DIM })
				if (stack.wear or 1) <= 0.95 then
					table.insert(stats, { "Repair", "1 Duct Tape", Kit.AMBER })
				end
			else
				if info.health then
					table.insert(stats, { "Health", `+{info.health}`, Kit.GREEN })
				end
				if info.food then
					table.insert(stats, { "Food", `+{info.food}`, Kit.GREEN })
				end
				if info.water then
					table.insert(stats, { "Water", if info.water > 0 then `+{info.water}` else tostring(info.water), if info.water > 0 then Kit.GREEN else Kit.RED })
				end
				if info.light then
					table.insert(stats, { "Light", "Hold in belt for light", Kit.AMBER })
				end
			end
			for i, line in stats do
				local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * NEED), Size = UDim2.fromOffset(WIDE, NEED), BackgroundTransparency = if i % 2 == 1 then 0.6 else 0.8 }, needs)
				text(row, line[1] :: string, BODY + 1, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(120, NEED), TextColor3 = DIM })
				text(row, line[2] :: string, BODY + 1, { Body = true, Position = UDim2.fromOffset(130, 0), Size = UDim2.new(1, -144, 1, 0), TextXAlignment = RIGHT, TextColor3 = line[3] :: Color3 })
			end
			needs.CanvasSize = UDim2.fromOffset(0, #stats * NEED)
		else
			needs.CanvasSize = UDim2.new()
		end
		useText.Text = if stack and Data.ALL[stack.id].armorSlot then "EQUIP" elseif stack and Data.ALL[stack.id].modEffect then "INSTALL" elseif stack and type(Data.ALL[stack.id].mag) == "string" then "READ" elseif stack and Data.ALL[stack.id].uses then "FIX" else "USE"
		local shown = {}
		for _, pair in { { useKey, stack ~= nil and (Data.ALL[stack.id].said ~= nil or Data.ALL[stack.id].uses ~= nil or Data.ALL[stack.id].mag ~= nil or Data.ALL[stack.id].armorSlot ~= nil or Data.ALL[stack.id].modEffect ~= nil) }, { storeKey, stack ~= nil and page == "loot" }, { dropKey, stack ~= nil }, { skinKey, compact and skinnable } } do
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
		amount = math.clamp(amount, 1, math.max(1, most(state, recipe)))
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
		loot.title.Text = state.lootName or "Nothing open"
		showClock()
		showReady()
		showSkills()
		showGear()
		showSquad()
		showList()
		showDetail()
		showQueue()
		skins.refresh()
	end
	menus.refresh = refresh

	skins = SkinMenu.new(root, view, state, {
		send = act.send,
		closed = function()
			screen.Visible = page ~= nil
			if page and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = tabs[page].button
			end
		end,
	})

	-- Closes the skin window if it is open, and says whether it was.
	function menus.back(): boolean
		local was = skins.isOpen()
		skins.close()
		return was
	end

	-- A belt place was pressed while a page is open: put the picked item there, or take what is there into the bag.
	function menus.belt(place: number)
		if skins.isOpen() then
			return
		end
		if inspected and state.bag[inspected] then
			act.send("move", "bag", inspected, "belt", place)
			inspected = nil
		elseif state.belt[place] then
			for spot = 1, BAG_PLACES do
				if not state.bag[spot] then
					return act.send("move", "belt", place, "bag", spot)
				end
			end
			act.say("No room in your bag", Kit.RED)
		end
	end

	function menus.page(): string?
		return page
	end

	function menus.open(to: string)
		skins.close()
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
		skills.frame.Visible = to == "skills"
		gear.frame.Visible = to == "gear"
		horde.frame.Visible = to == "horde"
		squadPanel.frame.Visible = to == "squad"
		if to == "squad" then
			act.send("squad", "sync")
		end
		detail.frame.Visible = not compact or to == "craft"
		bagPanel.frame.Visible = not compact or to == "loot"
		if clock then
			clock.frame.Visible = to == "horde"
		end
		refresh()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = tabs[to].button
		end
		if state.skinning then -- the screen was built again under an open window
			openSkins({ uid = state.skinning })
		end
	end

	function menus.close()
		page = nil
		skins.close()
		screen.Visible = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(screen) then
			GuiService.SelectedObject = nil
		end
	end

	return menus
end

return Menus
