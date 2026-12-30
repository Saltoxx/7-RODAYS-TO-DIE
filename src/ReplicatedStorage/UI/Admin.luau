--!strict
-- Developer / QA Console: left-rail navigation, live telemetry header, persistent quick-toggles,
-- searchable & filterable item catalog, enemy/bandit spawner, biome teleports, world/time tools, and skins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Registry = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Registry"))
local ZData = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Zombies"))

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

-- Industrial tactical dark palette (matches Kit typography & accents)
local BG_SHELL = rgb(16, 17, 19)
local BG_HEAD = rgb(12, 13, 15)
local BG_RAIL = rgb(21, 22, 25)
local BG_BODY = rgb(24, 25, 28)
local BG_CARD = rgb(31, 32, 36)
local BG_INPUT = rgb(17, 18, 21)
local BORDER = rgb(52, 54, 60)
local BORDER_SOFT = rgb(40, 42, 47)

local KEY = rgb(39, 41, 46)
local KEY_DARK = rgb(30, 31, 35)
local KEY_GREEN = rgb(46, 98, 44)
local KEY_RED = rgb(138, 38, 34)
local KEY_DANGER = rgb(176, 36, 30)
local KEY_AMBER = Kit.ACTION
local ACCENT = Kit.AMBER
local GOLD = rgb(246, 206, 66)
local DIM = rgb(156, 158, 166)
local MUTED = rgb(116, 118, 126)

local Admin = {}

local NAV_TABS = {
	{ id = "gear", label = "ITEMS & GEAR", glyph = "bag" },
	{ id = "zombies", label = "ENEMIES & AI", glyph = "skull" },
	{ id = "teleports", label = "TELEPORTS", glyph = "pin" },
	{ id = "player", label = "PLAYER & PROG", glyph = "person" },
	{ id = "world", label = "WORLD & TIME", glyph = "globe" },
	{ id = "skins", label = "SKINS", glyph = "gear" },
}

local ITEM_GROUPS: { { key: string, chip: string, title: string, ids: { string } } } = {
	{ key = "weapons", chip = "WEAPONS", title = "FIREARMS, BOWS & EXPLOSIVES", ids = { "pistol", "magnum", "shotgun", "smg5", "ar", "rifle", "rocketlauncher", "bow", "crossbow", "molotov", "pipebomb", "grenade", "timedcharge" } },
	{ key = "ammo", chip = "AMMO", title = "AMMUNITION", ids = { "bullets", "ammo44", "shells", "rounds", "arrows", "bolts", "rockets" } },
	{ key = "melee", chip = "TOOLS", title = "MELEE, DIGGING & TOOLS", ids = { "hammer", "shovel", "pickaxe", "auger", "chainsaw", "lockpick", "repairkit", "dirt", "sledge", "stoneaxe", "axe", "crowbar", "wrench", "woodclub", "club", "machete", "knife", "spear", "torch" } },
	{ key = "vehicles", chip = "VEHICLES", title = "VEHICLES (LMB TO DEPLOY)", ids = { "bicycle", "minibike", "motorcycle", "truck", "gyrocopter" } },
	{ key = "build", chip = "BUILD", title = "BASE BUILDING & WORKSTATIONS", ids = { "frame", "concreteblock", "panel", "stairs", "door", "bars", "barricade", "window", "shutters", "ladder", "walltorch", "lantern", "spikes", "wire", "sandbag", "palisade", "crate", "campfire", "forge", "workbench", "cementmixer", "chemstation", "dewcollector", "farmplot", "cookingpot", "crucible", "floodlight", "bedroll", "claimblock" } },
	{ key = "traps", chip = "TRAPS", title = "ELECTRICITY & POWERED TRAPS", ids = { "wiretool", "generator", "efence", "bladetrap", "darttrap", "turret" } },
	{ key = "armor", chip = "ARMOR", title = "ARMOR SETS (4-PIECE BONUSES)", ids = { "armor_rogue_head", "armor_rogue_chest", "armor_rogue_gloves", "armor_rogue_boots", "armor_scav_head", "armor_scav_chest", "armor_scav_gloves", "armor_scav_boots", "armor_miner_head", "armor_miner_chest", "armor_miner_gloves", "armor_miner_boots", "armor_cmd_head", "armor_cmd_chest", "armor_cmd_gloves", "armor_cmd_boots" } },
	{ key = "mods", chip = "MODS", title = "WEAPON & MELEE MODS", ids = { "mod_suppressor", "mod_extmag", "mod_grip", "mod_radremover", "mod_burningshaft", "mod_weightedhead" } },
	{ key = "mags", chip = "MAGS", title = "CRAFTING MAGAZINES", ids = { "mag_forge", "mag_guns", "mag_vehicles", "mag_cooking", "mag_medical", "mag_traps" } },
	{ key = "meds", chip = "MEDS", title = "FIRST AID, BUFFS & FOOD", ids = { "bandage", "firstaid", "wrap", "honey", "broth", "honeysoup", "herbaltea", "splint", "dustmask", "trailmix", "coffee", "yucca", "stew", "rawmeat", "grilledmeat", "boiledmeat", "corn", "yuccafruit", "herbs", "corn_seed", "yucca_seed", "herbs_seed", "can", "water" } },
	{ key = "mats", chip = "MATS", title = "MATERIALS & FORGED", ids = { "wood", "stone", "concrete_mix", "scrap", "forgediron", "forgedsteel", "gunpowder", "nails", "cloth", "leather", "tape", "gas", "battery" } },
}

local function corner(parent: Instance, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or 4) }, parent)
end

local function stroke(parent: Instance, color: Color3?, thickness: number?)
	return new("UIStroke", {
		Color = color or BORDER,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function tone(button: TextButton, color: Color3)
	button:SetAttribute("Rest", color)
	button.BackgroundColor3 = color
end

local function makeBtn(parent: Instance, x: number, y: number, w: number, h: number, label: string, color: Color3, press: () -> (), fontSize: number?, radius: number?): (TextButton, TextLabel)
	local b = Kit.button(parent, x, y, w, h, press)
	b.BackgroundTransparency = 0
	tone(b, color)
	corner(b, radius or 4)
	stroke(b, color:Lerp(Color3.new(1, 1, 1), 0.14), 1)
	local t = text(b, label, fontSize or 15, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = CENTER,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return b, t
end

local function makeCard(parent: Instance, x: number, y: number, w: number, h: number, titleStr: string?, accentColor: Color3?): Frame
	local card = new("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = BG_CARD,
		BackgroundTransparency = 0,
	}, parent)
	corner(card, 5)
	stroke(card, BORDER_SOFT, 1)
	if titleStr then
		new("Frame", {
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(0, 3, 0, 24),
			BackgroundColor3 = accentColor or ACCENT,
		}, card)
		text(card, titleStr, 14, {
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.new(1, -18, 0, 18),
			TextColor3 = accentColor or ACCENT,
		})
	end
	return card
end

function Admin.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = if compact then math.min(view.w - 16, 680) else math.min(view.w - 40, 940)
	local H = if compact then math.min(view.h - 24, 380) else math.min(view.h - 68, 600)
	local X = math.floor((view.w - W) / 2)
	local Y = math.floor((view.h - H) / 2) + (if compact then 4 else 10)
	local HEAD_H = if compact then 40 else 46
	local BAR_H = if compact then 32 else 36
	local FOOT_H = 26
	local RAIL_W = if compact then 118 else 164

	local screen = new("Frame", { Name = "AdminPanel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)

	-- Outer shell
	local shell = new("Frame", {
		Name = "Shell",
		Position = UDim2.fromOffset(X, Y),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = BG_SHELL,
		ClipsDescendants = true,
		Active = true,
	}, screen)
	corner(shell, 6)
	stroke(shell, rgb(66, 68, 76), 1.5)

	-- Top accent hairline
	new("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = ACCENT,
		ZIndex = 5,
	}, shell)

	-- HEADER BAR ------------------------------------------------------------------------------------------
	local head = new("Frame", {
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.new(1, 0, 0, HEAD_H - 2),
		BackgroundColor3 = BG_HEAD,
	}, shell)
	new("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = BORDER_SOFT,
	}, head)

	local badge = new("Frame", {
		Position = UDim2.fromOffset(12, math.floor((HEAD_H - 24) / 2)),
		Size = UDim2.fromOffset(40, 22),
		BackgroundColor3 = ACCENT,
	}, head)
	corner(badge, 3)
	text(badge, "DEV", 14, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = BG_HEAD })

	text(head, "DEVELOPER CONSOLE", if compact then 17 else 20, {
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(0, 200, 1, 0),
		TextColor3 = Kit.WHITE,
	})

	if not compact then
		local keyHint = new("Frame", {
			Position = UDim2.fromOffset(236, math.floor((HEAD_H - 22) / 2)),
			Size = UDim2.fromOffset(30, 20),
			BackgroundColor3 = KEY_DARK,
		}, head)
		corner(keyHint, 3)
		stroke(keyHint, BORDER, 1)
		text(keyHint, "F2", 12, { Body = true, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = DIM })
	end

	-- Live telemetry pills in header
	local pillRight = W - HEAD_H - 8
	local function makeStatPill(w: number, dotColor: Color3): (TextLabel, Frame)
		pillRight -= w + 6
		local p = new("Frame", {
			Position = UDim2.fromOffset(pillRight + 6, math.floor((HEAD_H - 26) / 2)),
			Size = UDim2.fromOffset(w, 24),
			BackgroundColor3 = BG_CARD,
		}, head)
		corner(p, 4)
		stroke(p, BORDER_SOFT, 1)
		local dot = new("Frame", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = dotColor,
		}, p)
		corner(dot, 4)
		local lbl = text(p, "", if compact then 11 else 13, {
			Body = true,
			Position = UDim2.fromOffset(21, 0),
			Size = UDim2.new(1, -26, 1, 0),
			TextColor3 = Kit.WHITE,
		})
		return lbl, dot
	end

	local killsPillLbl = makeStatPill(if compact then 76 else 92, Kit.GREEN)
	local zombiesPillLbl = makeStatPill(if compact then 86 else 108, Kit.RED)
	local clockPillLbl, clockDot = makeStatPill(if compact then 104 else 128, ACCENT)

	local closeBtn = Kit.button(head, W - HEAD_H + 4, 4, HEAD_H - 10, HEAD_H - 10, function()
		act.close()
	end)
	closeBtn.BackgroundTransparency = 0
	tone(closeBtn, KEY_DARK)
	corner(closeBtn, 4)
	stroke(closeBtn, BORDER_SOFT, 1)
	Kit.glyph(closeBtn, "close", math.floor((HEAD_H - 26) / 2), math.floor((HEAD_H - 26) / 2), 16, DIM)

	-- FOOTER FEEDBACK BAR ---------------------------------------------------------------------------------
	local footer = new("Frame", {
		Position = UDim2.fromOffset(0, H - FOOT_H),
		Size = UDim2.new(1, 0, 0, FOOT_H),
		BackgroundColor3 = BG_HEAD,
	}, shell)
	new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = BORDER_SOFT }, footer)
	local footText = text(footer, "Ready — press F2 or ESC to close", 12, {
		Body = true,
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		TextColor3 = MUTED,
	})

	local function notify(msg: string, col: Color3?)
		footText.Text = msg
		footText.TextColor3 = col or DIM
	end

	local function runCmd(cmd: string, a: any?, b: any?, note: string?)
		act.admin(cmd, a, b)
		if note then
			notify(note, Kit.WHITE)
		end
	end

	-- Two-click confirmation helper for destructive actions
	local function makeConfirmBtn(parent: Instance, x: number, y: number, w: number, h: number, label: string, restCol: Color3, confirmText: string, onConfirm: () -> (), fontSize: number?): (TextButton, TextLabel)
		local armedUntil = 0
		local b: TextButton
		local lbl: TextLabel
		b, lbl = makeBtn(parent, x, y, w, h, label, restCol, function()
			local now = os.clock()
			if now < armedUntil then
				armedUntil = 0
				lbl.Text = label
				tone(b, restCol)
				onConfirm()
			else
				armedUntil = now + 3
				lbl.Text = confirmText
				tone(b, KEY_DANGER)
				notify(`Click "{confirmText}" again within 3s to confirm`, Kit.RED)
				task.delay(3.05, function()
					if os.clock() >= armedUntil and b.Parent then
						lbl.Text = label
						tone(b, restCol)
					end
				end)
			end
		end, fontSize)
		return b, lbl
	end

	-- PERSISTENT QUICK-ACTION STRIP -----------------------------------------------------------------------
	local quickBar = new("Frame", {
		Position = UDim2.fromOffset(0, HEAD_H),
		Size = UDim2.new(1, 0, 0, BAR_H),
		BackgroundColor3 = rgb(20, 21, 24),
	}, shell)
	new("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = BORDER_SOFT,
	}, quickBar)

	local qPad = 8
	local qGap = 6
	local qCount = 6
	local qBtnW = math.floor((W - qPad * 2 - qGap * (qCount - 1)) / qCount)
	local qBtnH = BAR_H - 8

	local function makeQuickToggle(idx: number, label: string, press: () -> ()): (TextButton, TextLabel, Frame)
		local bx = qPad + (idx - 1) * (qBtnW + qGap)
		local b, lbl = makeBtn(quickBar, bx, 4, qBtnW, qBtnH, label, KEY_DARK, press, if compact then 11 else 13, 4)
		lbl.Position = UDim2.fromOffset(16, 0)
		lbl.Size = UDim2.new(1, -20, 1, 0)
		local dot = new("Frame", {
			Position = UDim2.fromOffset(7, math.floor((qBtnH - 7) / 2)),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = MUTED,
		}, b)
		corner(dot, 4)
		return b, lbl, dot
	end

	local qGodBtn, qGodLbl, qGodDot = makeQuickToggle(1, "GOD: OFF", function() runCmd("god", nil, nil, "Toggled God Mode") end)
	local qInfBtn, qInfLbl, qInfDot = makeQuickToggle(2, "INF AMMO: OFF", function() runCmd("infAmmo", nil, nil, "Toggled Infinite Ammo & Durability") end)
	local qFreezeBtn, qFreezeLbl, qFreezeDot = makeQuickToggle(3, "FREEZE AI: OFF", function() runCmd("freezeAI", nil, nil, "Toggled Freeze AI") end)
	local qSpeedBtn, qSpeedLbl, qSpeedDot = makeQuickToggle(4, "SPEED: 1x", function() runCmd("speed", nil, nil, "Cycled Speed Boost") end)
	makeBtn(quickBar, qPad + 4 * (qBtnW + qGap), 4, qBtnW, qBtnH, "FULL HEAL", KEY_GREEN, function()
		runCmd("heal", nil, nil, "Restored full health, food, water, stamina & cured injuries")
	end, if compact then 11 else 13, 4)
	makeBtn(quickBar, qPad + 5 * (qBtnW + qGap), 4, W - qPad - (qPad + 5 * (qBtnW + qGap)), qBtnH, "REFILL ALL", KEY_AMBER, function()
		runCmd("refill", nil, nil, "Repaired gear & refilled magazines")
	end, if compact then 11 else 13, 4)

	-- MAIN WORKSPACE (LEFT RAIL + CONTENT AREA) -----------------------------------------------------------
	local mainY = HEAD_H + BAR_H
	local mainH = H - mainY - FOOT_H

	local rail = new("Frame", {
		Position = UDim2.fromOffset(0, mainY),
		Size = UDim2.fromOffset(RAIL_W, mainH),
		BackgroundColor3 = BG_RAIL,
	}, shell)
	new("Frame", {
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = BORDER_SOFT,
	}, rail)

	local bodyX = RAIL_W
	local bodyW = W - RAIL_W
	local body = new("Frame", {
		Position = UDim2.fromOffset(bodyX, mainY),
		Size = UDim2.fromOffset(bodyW, mainH),
		BackgroundColor3 = BG_BODY,
	}, shell)

	local innerPad = if compact then 8 else 12
	local innerW = bodyW - innerPad * 2
	local innerH = mainH - innerPad * 2

	local navButtons: { [string]: { btn: TextButton, accent: Frame, lbl: TextLabel, glyph: Frame } } = {}
	local pages: { [string]: Frame } = {}

	local function makePage(id: string): Frame
		local f = new("Frame", {
			Name = id,
			Position = UDim2.fromOffset(innerPad, innerPad),
			Size = UDim2.fromOffset(innerW, innerH),
			BackgroundTransparency = 1,
			Visible = false,
		}, body)
		pages[id] = f
		return f
	end

	local function selectTab(id: string)
		for tid, nav in navButtons do
			local on = tid == id
			tone(nav.btn, if on then rgb(36, 38, 44) else BG_RAIL)
			nav.accent.Visible = on
			nav.lbl.TextColor3 = if on then Kit.WHITE else DIM
			Kit.tint(nav.glyph, if on then ACCENT else MUTED)
		end
		for pid, p in pages do
			p.Visible = pid == id
		end
	end

	local navH = if compact then 34 else 40
	for i, info in NAV_TABS do
		local ny = 8 + (i - 1) * (navH + 4)
		local b = Kit.button(rail, 6, ny, RAIL_W - 12, navH, function()
			selectTab(info.id)
		end)
		b.BackgroundTransparency = 0
		tone(b, BG_RAIL)
		corner(b, 4)
		local acc = new("Frame", {
			Position = UDim2.fromOffset(0, 6),
			Size = UDim2.fromOffset(3, navH - 12),
			BackgroundColor3 = ACCENT,
			Visible = false,
		}, b)
		corner(acc, 2)
		local gSize = if compact then 14 else 16
		local g = Kit.glyph(b, info.glyph, 10, math.floor((navH - gSize) / 2), gSize, MUTED)
		local lbl = text(b, info.label, if compact then 12 else 14, {
			Position = UDim2.fromOffset(10 + gSize + 8, 0),
			Size = UDim2.new(1, -(10 + gSize + 12), 1, 0),
			TextColor3 = DIM,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		navButtons[info.id] = { btn = b, accent = acc, lbl = lbl, glyph = g }
	end

	-- Sidebar bottom info card (hidden on compact)
	if not compact and mainH > 320 then
		local infoBox = new("Frame", {
			Position = UDim2.fromOffset(8, mainH - 64),
			Size = UDim2.fromOffset(RAIL_W - 16, 56),
			BackgroundColor3 = BG_CARD,
		}, rail)
		corner(infoBox, 4)
		stroke(infoBox, BORDER_SOFT, 1)
		text(infoBox, "SAFE ACTIONS", 11, { Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 14), TextColor3 = ACCENT })
		text(infoBox, "Destructive buttons ask for a 2nd click.", 11, {
			Body = true,
			Position = UDim2.fromOffset(8, 20),
			Size = UDim2.new(1, -16, 0, 32),
			TextWrapped = true,
			TextColor3 = MUTED,
		})
	end

	-- ====================================================================================================
	-- 1. ITEMS & GEAR TAB (Search + Category Chips + Quick Kits + Live Filtered Item Grid)
	-- ====================================================================================================
	local gearPage = makePage("gear")

	-- Row 1: Search bar + Quick Kits
	local topH = if compact then 30 else 34
	local searchW = math.floor(innerW * 0.42)
	local searchBox = new("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(searchW, topH),
		BackgroundColor3 = BG_INPUT,
	}, gearPage)
	corner(searchBox, 4)
	stroke(searchBox, BORDER, 1)
	Kit.glyph(searchBox, "look", 8, math.floor((topH - 14) / 2), 14, MUTED)

	local searchInput = new("TextBox", {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -54, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold),
		TextSize = if compact then 13 else 15,
		TextColor3 = Kit.WHITE,
		PlaceholderText = "Search items, guns, mods, blocks...",
		PlaceholderColor3 = MUTED,
		Text = "",
		TextXAlignment = LEFT,
		ClearTextOnFocus = false,
	}, searchBox)

	local clearSearchBtn = makeBtn(searchBox, searchW - 24, 4, 20, topH - 8, "X", KEY_DARK, function()
		searchInput.Text = ""
	end, 11, 3)
	clearSearchBtn.Visible = false

	-- Quick loadouts right of search bar
	local kitDefs = {
		{ "GUNS KIT", KEY_AMBER, "preset", "guns" },
		{ "BUILD KIT", KEY_AMBER, "preset", "build" },
		{ "MELEE", KEY, "preset", "melee" },
		{ "MEDS", KEY, "preset", "meds" },
	}
	local kitsX = searchW + 8
	local kitsAvail = innerW - kitsX
	local kitGap = 4
	local kitW = math.floor((kitsAvail - kitGap * (#kitDefs - 1)) / #kitDefs)
	for i, k in kitDefs do
		local bx = kitsX + (i - 1) * (kitW + kitGap)
		local bw = if i == #kitDefs then (innerW - bx) else kitW
		makeBtn(gearPage, bx, 0, bw, topH, k[1] :: string, k[2] :: Color3, function()
			runCmd(k[3] :: string, k[4], nil, `Equipped {k[1]}`)
		end, if compact then 11 else 13, 4)
	end

	-- Row 2: Horizontal Category Filter Chips
	local chipY = topH + 6
	local chipH = if compact then 24 else 26
	local chipScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, chipY),
		Size = UDim2.fromOffset(innerW, chipH + 4),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.fromOffset(0, 0),
	}, gearPage)

	local activeCat = "all"
	local chipBtns: { [string]: TextButton } = {}
	local chipsList: { { key: string, label: string } } = { { key = "all", label = "ALL" } }
	for _, grp in ITEM_GROUPS do
		table.insert(chipsList, { key = grp.key, label = grp.chip })
	end

	local gearTop = chipY + chipH + 8
	local gearScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, gearTop),
		Size = UDim2.fromOffset(innerW, innerH - gearTop),
		BackgroundColor3 = rgb(19, 20, 23),
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, gearPage)
	corner(gearScroll, 5)
	stroke(gearScroll, BORDER_SOFT, 1)

	-- Build item cards once, then reflow dynamically on search / category filter
	type ItemCard = {
		id: string,
		cat: string,
		haystack: string,
		btn: TextButton,
	}
	local groupHeaders: { { key: string, label: TextLabel, cards: { ItemCard } } } = {}
	local emptySearchLbl = text(gearScroll, "No matching items found.", 15, {
		Body = true,
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = CENTER,
		TextColor3 = MUTED,
		Visible = false,
	})

	local gScrollW = innerW - 14
	local minCellW = if compact then 132 else 156
	local gCols = math.max(2, math.floor((gScrollW - 8) / (minCellW + 6)))
	local cellW = math.floor((gScrollW - 8 - (gCols - 1) * 6) / gCols)
	local cellH = if compact then 44 else 50

	for _, grp in ITEM_GROUPS do
		local hdr = text(gearScroll, grp.title, 13, {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.fromOffset(gScrollW - 16, 20),
			TextColor3 = ACCENT,
		})
		local cards: { ItemCard } = {}
		for _, id in grp.ids do
			local item = Items.ALL[id]
			if not item then
				continue
			end
			local giveN = if item.uses then 1 elseif item.place then math.min(20, item.stack or 10) elseif (item.stack or 1) >= 100 then 100 elseif (item.stack or 1) >= 10 then 5 else 1
			local b = Kit.button(gearScroll, 0, 0, cellW, cellH, function()
				runCmd("give", id, giveN, `Given {giveN}x {item.name}`)
			end)
			b.BackgroundTransparency = 0
			tone(b, BG_CARD)
			corner(b, 4)
			stroke(b, BORDER_SOFT, 1)

			local iconSize = if compact then 32 else 38
			ItemModels.show(ItemModels.new(b, UDim2.fromOffset(6 + iconSize / 2, cellH / 2), UDim2.fromOffset(iconSize, iconSize)), id)
			local txtX = 12 + iconSize
			text(b, item.name, if compact then 13 else 14, {
				Body = true,
				Position = UDim2.fromOffset(txtX, 5),
				Size = UDim2.new(1, -(txtX + 6), 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local sub = if item.ammo then `{item.damage} DMG · {item.clip} MAG` elseif item.place then `+{giveN} PLACE` elseif item.dig then `{item.damage} DMG · DIG` elseif item.damage then `{item.damage} DMG` elseif item.armorDR then `+{math.round(item.armorDR * 100)}% DR` else `+{giveN}`
			text(b, sub, 11, {
				Body = true,
				Position = UDim2.fromOffset(txtX, if compact then 23 else 26),
				Size = UDim2.new(1, -(txtX + 6), 0, 16),
				TextColor3 = MUTED,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			table.insert(cards, {
				id = id,
				cat = grp.key,
				haystack = string.lower(item.name .. " " .. id .. " " .. grp.title),
				btn = b,
			})
		end
		table.insert(groupHeaders, { key = grp.key, label = hdr, cards = cards })
	end

	local function reflowGear()
		local q = string.lower(string.gsub(searchInput.Text, "^%s*(.-)%s*$", "%1"))
		clearSearchBtn.Visible = q ~= ""
		local gy = 8
		local totalShown = 0
		for _, g in groupHeaders do
			local catOk = activeCat == "all" or activeCat == g.key
			local visibleCards: { ItemCard } = {}
			if catOk then
				for _, card in g.cards do
					if q == "" or string.find(card.haystack, q, 1, true) ~= nil then
						table.insert(visibleCards, card)
					else
						card.btn.Visible = false
					end
				end
			else
				for _, card in g.cards do
					card.btn.Visible = false
				end
			end

			if #visibleCards > 0 then
				g.label.Visible = true
				g.label.Position = UDim2.fromOffset(10, gy)
				gy += 22
				for idx, card in visibleCards do
					local col = (idx - 1) % gCols
					local row = (idx - 1) // gCols
					card.btn.Visible = true
					card.btn.Position = UDim2.fromOffset(8 + col * (cellW + 6), gy + row * (cellH + 6))
				end
				gy += math.ceil(#visibleCards / gCols) * (cellH + 6) + 8
				totalShown += #visibleCards
			else
				g.label.Visible = false
			end
		end
		emptySearchLbl.Visible = totalShown == 0
		gearScroll.CanvasSize = UDim2.fromOffset(0, gy + 8)
		gearScroll.CanvasPosition = Vector2.zero
	end

	local cx = 0
	for _, ch in chipsList do
		local cw = math.max(52, #ch.label * 8 + 18)
		local b = makeBtn(chipScroll, cx, 0, cw, chipH, ch.label, KEY_DARK, function()
			activeCat = ch.key
			for k, cb in chipBtns do
				tone(cb, if k == activeCat then KEY_AMBER else KEY_DARK)
			end
			reflowGear()
		end, 12, 4)
		chipBtns[ch.key] = b
		cx += cw + 4
	end
	chipScroll.CanvasSize = UDim2.fromOffset(cx, 0)
	tone(chipBtns.all, KEY_AMBER)
	searchInput:GetPropertyChangedSignal("Text"):Connect(reflowGear)
	reflowGear()

	-- ====================================================================================================
	-- 2. ENEMIES & AI TAB (Zombie Archetypes + Variants + Bandits + AI Control Footer)
	-- ====================================================================================================
	local zPage = makePage("zombies")
	local zCtrlH = if compact then 34 else 38
	local zScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(innerW, innerH - zCtrlH - 8),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, zPage)

	local zRowW = innerW - 10
	local zRowH = if compact then 40 else 46
	local zy = 0

	local spawnRows: { { id: string, title: string, stats: string, tagColor: Color3 } } = {}
	for _, id in ZData.ORDER do
		local s = ZData.ALL[id]
		local tagCol = if id == "demolisher" then rgb(224, 72, 54) elseif id == "cop" then rgb(104, 210, 68) elseif id == "screamer" then rgb(224, 224, 218) elseif id == "bloater" then rgb(214, 152, 54) else DIM
		table.insert(spawnRows, {
			id = id,
			title = string.upper(s.name),
			stats = `HP {s.health}  ·  DMG {s.damage}  ·  RUN {s.run}`,
			tagColor = tagCol,
		})
	end
	table.insert(spawnRows, {
		id = "mixed",
		title = "MIXED PACK",
		stats = "Biome-weighted mix including specials",
		tagColor = ACCENT,
	})

	for _, entry in spawnRows do
		local row = new("Frame", {
			Position = UDim2.fromOffset(0, zy),
			Size = UDim2.fromOffset(zRowW, zRowH),
			BackgroundColor3 = BG_CARD,
		}, zScroll)
		corner(row, 4)
		stroke(row, BORDER_SOFT, 1)
		new("Frame", { Size = UDim2.fromOffset(3, zRowH), BackgroundColor3 = entry.tagColor }, row)
		Kit.glyph(row, "skull", 12, math.floor((zRowH - 18) / 2), 18, entry.tagColor)
		text(row, entry.title, if compact then 14 else 16, {
			Position = UDim2.fromOffset(38, 4),
			Size = UDim2.fromOffset(180, 20),
		})
		text(row, entry.stats, if compact then 11 else 12, {
			Body = true,
			Position = UDim2.fromOffset(38, if compact then 22 else 25),
			Size = UDim2.new(1, -296, 0, 16),
			TextColor3 = MUTED,
		})
		local bH = zRowH - 12
		makeBtn(row, zRowW - 246, 6, 54, bH, "+1", KEY_AMBER, function()
			runCmd("spawn", entry.id, 1, `Spawned 1x {entry.title}`)
		end, 13, 4)
		makeBtn(row, zRowW - 188, 6, 62, bH, "RABID", rgb(172, 102, 24), function()
			runCmd("spawn", "feral:" .. entry.id, 1, `Spawned Rabid {entry.title}`)
		end, 12, 4)
		makeBtn(row, zRowW - 122, 6, 60, bH, "TOXIC", rgb(44, 124, 44), function()
			runCmd("spawn", "rad:" .. entry.id, 1, `Spawned Toxic {entry.title}`)
		end, 12, 4)
		makeBtn(row, zRowW - 58, 6, 52, bH, "+5", KEY_RED, function()
			runCmd("spawn", entry.id, 5, `Spawned 5x {entry.title}`)
		end, 13, 4)
		zy += zRowH + 5
	end

	-- Bandit Camp Spawner row
	local bRow = new("Frame", {
		Position = UDim2.fromOffset(0, zy + 2),
		Size = UDim2.fromOffset(zRowW, zRowH),
		BackgroundColor3 = BG_CARD,
	}, zScroll)
	corner(bRow, 4)
	stroke(bRow, BORDER_SOFT, 1)
	new("Frame", { Size = UDim2.fromOffset(3, zRowH), BackgroundColor3 = GOLD }, bRow)
	Kit.glyph(bRow, "weapon", 12, math.floor((zRowH - 18) / 2), 18, GOLD)
	text(bRow, "BANDIT CAMP", if compact then 14 else 16, { Position = UDim2.fromOffset(38, 4), Size = UDim2.fromOffset(200, 20), TextColor3 = GOLD })
	text(bRow, "Summons an armed bandit camp nearby (gun & melee AI)", if compact then 11 else 12, {
		Body = true,
		Position = UDim2.fromOffset(38, if compact then 22 else 25),
		Size = UDim2.new(1, -210, 0, 16),
		TextColor3 = MUTED,
	})
	makeBtn(bRow, zRowW - 154, 6, 148, zRowH - 12, "SUMMON BANDITS", rgb(118, 86, 30), function()
		runCmd("bandits", nil, nil, "Requested Bandit Camp nearby")
	end, 13, 4)
	zy += zRowH + 8
	zScroll.CanvasSize = UDim2.fromOffset(0, zy)

	-- Enemy Control Footer
	local ctrlY = innerH - zCtrlH
	local ctrlGap = 6
	local ctrlW = math.floor((innerW - ctrlGap * 3) / 4)
	local freezeBtn, freezeLabel = makeBtn(zPage, 0, ctrlY, ctrlW, zCtrlH, "FREEZE AI: OFF", KEY, function()
		runCmd("freezeAI", nil, nil, "Toggled Freeze AI")
	end, 13, 4)
	local autoBtn, autoLabel = makeBtn(zPage, ctrlW + ctrlGap, ctrlY, ctrlW, zCtrlH, "AUTO-SPAWN: ON", KEY_GREEN, function()
		runCmd("autoSpawn", nil, nil, "Toggled Ambient Spawns")
	end, 13, 4)
	local hordeBtn, hordeLabel = makeBtn(zPage, (ctrlW + ctrlGap) * 2, ctrlY, ctrlW, zCtrlH, "START HORDE", KEY_RED, function()
		runCmd("horde", nil, nil, "Toggled Horde Night")
	end, 13, 4)
	makeConfirmBtn(zPage, (ctrlW + ctrlGap) * 3, ctrlY, innerW - (ctrlW + ctrlGap) * 3, zCtrlH, "CLEAR ALL", rgb(78, 30, 28), "CONFIRM CLEAR?", function()
		runCmd("clearZombies", nil, nil, "Cleared all active zombies")
	end, 13)

	-- ====================================================================================================
	-- 3. TELEPORTS TAB (Dedicated Hub: Traders, Harlow Local, All 9 Biome Cities)
	-- ====================================================================================================
	local tpPage = makePage("teleports")
	local tpScroll = new("ScrollingFrame", {
		Size = UDim2.fromOffset(innerW, innerH),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, tpPage)
	local tpW = innerW - 10
	local tpBtnH = if compact then 32 else 36
	local tpy = 0

	-- Card A: 5 Biome Traders
	local traderTps = {
		{ "ODELL", "Pinewood", "trader_rekt" },
		{ "WREN", "Burnt", "trader_jen" },
		{ "AXLE", "Desert", "trader_bob" },
		{ "SILAS", "Snow", "trader_hugh" },
		{ "VESPER", "Wasteland", "trader_joel" },
	}
	local trCardH = 34 + tpBtnH + 10
	local trCard = makeCard(tpScroll, 0, tpy, tpW, trCardH, "5 BIOME TRADERS", GOLD)
	local trInnerW = tpW - 16
	local trBW = math.floor((trInnerW - 16) / 5)
	for i, tr in traderTps do
		local bx = 8 + (i - 1) * (trBW + 4)
		local bw = if i == 5 then (tpW - 8 - bx) else trBW
		local b = Kit.button(trCard, bx, 30, bw, tpBtnH + 4, function()
			runCmd("tp", tr[3], nil, `Teleported to Trader {tr[1]} ({tr[2]})`)
		end)
		b.BackgroundTransparency = 0
		tone(b, rgb(74, 62, 28))
		corner(b, 4)
		stroke(b, rgb(138, 114, 48), 1)
		text(b, tr[1], if compact then 13 else 14, { Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = CENTER, TextColor3 = GOLD })
		text(b, tr[2], 11, { Body = true, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = CENTER, TextColor3 = DIM })
	end
	tpy += trCardH + 10

	-- Card B: Harlow POIs
	local harlowTps = {
		{ "ROADSIDE START", "start" },
		{ "TOWN SQUARE", "spawn" },
		{ "MAIN STREET", "street" },
		{ "GARAGE", "garage" },
		{ "WATER TOWER", "tower" },
	}
	local hCardH = 32 + tpBtnH + 10
	local hCard = makeCard(tpScroll, 0, tpy, tpW, hCardH, "HARLOW — STARTER TOWN", Kit.GREEN)
	local hBW = math.floor((trInnerW - 16) / 5)
	for i, tp in harlowTps do
		local bx = 8 + (i - 1) * (hBW + 4)
		local bw = if i == 5 then (tpW - 8 - bx) else hBW
		makeBtn(hCard, bx, 30, bw, tpBtnH, tp[1], KEY, function()
			runCmd("tp", tp[2], nil, `Teleported to Harlow · {tp[1]}`)
		end, if compact then 11 else 13, 4)
	end
	tpy += hCardH + 10

	-- Card C: All 9 World Cities
	local cityTeleports = {
		{ "PINEBROOK", "Forest NE", "NorthEast", rgb(46, 72, 46) },
		{ "MILLHAVEN", "Forest S", "South", rgb(46, 72, 46) },
		{ "CINDERFALL", "Burnt", "Burnt", rgb(82, 52, 38) },
		{ "EMBER JCT", "Burnt S", "BurntSouth", rgb(82, 52, 38) },
		{ "RED MESA", "Desert", "Desert", rgb(108, 72, 38) },
		{ "DUSTWATCH", "Desert S", "DesertSouth", rgb(108, 72, 38) },
		{ "FROSTPINE", "Snow", "Snow", rgb(48, 72, 92) },
		{ "COLDCREEK", "Snow W", "SnowWest", rgb(48, 72, 92) },
		{ "ASHENFORD", "Wasteland", "Wasteland", rgb(104, 38, 36) },
	}
	local cCols = 3
	local cRows = math.ceil(#cityTeleports / cCols)
	local cRowH = if compact then 38 else 44
	local cCardH = 34 + cRows * (cRowH + 6) + 6
	local cCard = makeCard(tpScroll, 0, tpy, tpW, cCardH, "WORLD CITIES & BIOMES", ACCENT)
	local cBW = math.floor((trInnerW - 12) / cCols)
	for i, city in cityTeleports do
		local col = (i - 1) % cCols
		local row = (i - 1) // cCols
		local bx = 8 + col * (cBW + 6)
		local by = 30 + row * (cRowH + 6)
		local bw = if col == cCols - 1 then (tpW - 8 - bx) else cBW
		local b = Kit.button(cCard, bx, by, bw, cRowH, function()
			runCmd("tp", city[3], nil, `Teleported to {city[1]} ({city[2]})`)
		end)
		b.BackgroundTransparency = 0
		tone(b, city[4] :: Color3)
		corner(b, 4)
		stroke(b, (city[4] :: Color3):Lerp(Color3.new(1, 1, 1), 0.2), 1)
		text(b, city[1] :: string, if compact then 13 else 15, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 18) })
		text(b, city[2] :: string, 11, { Body = true, Position = UDim2.fromOffset(10, if compact then 20 else 24), Size = UDim2.new(1, -20, 0, 14), TextColor3 = rgb(220, 218, 212) })
	end
	tpy += cCardH + 8
	tpScroll.CanvasSize = UDim2.fromOffset(0, tpy)

	-- ====================================================================================================
	-- 4. PLAYER & PROGRESSION TAB
	-- ====================================================================================================
	local pPage = makePage("player")
	local pScroll = new("ScrollingFrame", {
		Size = UDim2.fromOffset(innerW, innerH),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, pPage)
	local pW = innerW - 10
	local pBtnH = if compact then 34 else 38
	local py = 0

	-- Live Vitals & Status readout card
	local vitCard = makeCard(pScroll, 0, py, pW, 66, "SURVIVOR TELEMETRY", Kit.GREEN)
	local vitLine = text(vitCard, "", if compact then 12 else 14, {
		Body = true,
		Position = UDim2.fromOffset(10, 28),
		Size = UDim2.new(1, -20, 0, 16),
		TextColor3 = Kit.WHITE,
	})
	local statLine = text(vitCard, "", if compact then 11 else 13, {
		Body = true,
		Position = UDim2.fromOffset(10, 46),
		Size = UDim2.new(1, -20, 0, 16),
		TextColor3 = DIM,
	})
	py += 76

	-- Cheats & Combat Toggles card
	local cheatCardH = 34 + 3 * (pBtnH + 6) + 4
	local cheatCard = makeCard(pScroll, 0, py, pW, cheatCardH, "CHEATS & SURVIVOR TOOLS", ACCENT)
	local pInnerW = pW - 16
	local halfW = math.floor((pInnerW - 6) / 2)

	local godBtn, godLabel = makeBtn(cheatCard, 8, 30, halfW, pBtnH, "GOD MODE: OFF", KEY, function()
		runCmd("god", nil, nil, "Toggled God Mode")
	end, 14)
	local infBtn, infLabel = makeBtn(cheatCard, 8 + halfW + 6, 30, pInnerW - halfW - 6, pBtnH, "INF AMMO & DURABILITY: OFF", KEY, function()
		runCmd("infAmmo", nil, nil, "Toggled Infinite Ammo & Durability")
	end, 14)

	makeBtn(cheatCard, 8, 30 + pBtnH + 6, halfW, pBtnH, "FULL HEAL + CURE ALL", KEY_GREEN, function()
		runCmd("heal", nil, nil, "Healed & cured all status effects")
	end, 14)
	local speedBtn, speedLabel = makeBtn(cheatCard, 8 + halfW + 6, 30 + pBtnH + 6, pInnerW - halfW - 6, pBtnH, "SPEED BOOST: 1x", KEY, function()
		runCmd("speed", nil, nil, "Cycled movement speed multiplier")
	end, 14)

	makeBtn(cheatCard, 8, 30 + (pBtnH + 6) * 2, halfW, pBtnH, "FIX & REFILL GEAR", KEY_AMBER, function()
		runCmd("refill", nil, nil, "Repaired tools & refilled ammo")
	end, 14)
	makeConfirmBtn(cheatCard, 8 + halfW + 6, 30 + (pBtnH + 6) * 2, pInnerW - halfW - 6, pBtnH, "CLEAR INVENTORY", KEY_RED, "CONFIRM CLEAR BAG?", function()
		runCmd("clearBag", nil, nil, "Cleared inventory")
	end, 14)
	py += cheatCardH + 10

	-- Progression & Economy card
	local progCardH = 34 + pBtnH + 10
	local progCard = makeCard(pScroll, 0, py, pW, progCardH, "PROGRESSION & ECONOMY", GOLD)
	makeBtn(progCard, 8, 30, halfW, pBtnH, "MAX MAGS + 10 SP + 5K SCRIP", KEY_AMBER, function()
		runCmd("allMags", nil, nil, "Granted all magazine ranks, +10 SP, and +5,000 Scrip")
	end, 13)
	makeBtn(progCard, 8 + halfW + 6, 30, pInnerW - halfW - 6, pBtnH, "+500 XP (LEVEL UP)", KEY_GREEN, function()
		runCmd("addXp", nil, nil, "Granted +500 XP")
	end, 14)
	py += progCardH + 8
	pScroll.CanvasSize = UDim2.fromOffset(0, py)

	-- ====================================================================================================
	-- 5. WORLD & TIME TAB
	-- ====================================================================================================
	local wPage = makePage("world")
	local wScroll = new("ScrollingFrame", {
		Size = UDim2.fromOffset(innerW, innerH),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, wPage)
	local wW = innerW - 10
	local wInnerW = wW - 16
	local wHalfW = math.floor((wInnerW - 6) / 2)
	local wy = 0

	-- Time of Day Card
	local times = {
		{ "DAWN · 06:00", 6 },
		{ "MORNING · 09:00", 9 },
		{ "NOON · 12:00", 12 },
		{ "DUSK · 18:00", 18 },
		{ "NIGHT · 22:30", 22.5 },
		{ "MIDNIGHT · 00:00", 0 },
	}
	local tCardH = 34 + 3 * (pBtnH + 6) + 8
	local tCard = makeCard(wScroll, 0, wy, wW, tCardH, "CLOCK & TIME OF DAY", ACCENT)
	local tBW = math.floor((wInnerW - 12) / 3)
	for i, t in times do
		local col = (i - 1) % 3
		local row = (i - 1) // 3
		local bx = 8 + col * (tBW + 6)
		local bw = if col == 2 then (wW - 8 - bx) else tBW
		makeBtn(tCard, bx, 30 + row * (pBtnH + 6), bw, pBtnH, t[1] :: string, KEY, function()
			runCmd("time", t[2], nil, `Set world clock to {t[1]}`)
		end, 14)
	end
	local stepY = 30 + 2 * (pBtnH + 6) + 2
	local pauseBtn, pauseLabel = makeBtn(tCard, 8, stepY, tBW, pBtnH, "CLOCK: RUNNING", KEY_GREEN, function()
		runCmd("pauseClock", nil, nil, "Toggled world clock pause")
	end, 13)
	makeBtn(tCard, 8 + tBW + 6, stepY, tBW, pBtnH, "+1 GAME HOUR", KEY, function()
		runCmd("addHour", 1, nil, "Advanced clock +1 hour")
	end, 14)
	makeBtn(tCard, 8 + (tBW + 6) * 2, stepY, wW - 8 - (8 + (tBW + 6) * 2), pBtnH, "+1 DAY (MORNING)", KEY_AMBER, function()
		runCmd("nextDay", nil, nil, "Advanced to next morning")
	end, 13)
	wy += tCardH + 10

	-- World Events & Base Maintenance Card
	local evCardH = 34 + 2 * (pBtnH + 6) + 4
	local evCard = makeCard(wScroll, 0, wy, wW, evCardH, "WORLD EVENTS & RESET", Kit.RED)
	local wHordeBtn, wHordeLabel = makeBtn(evCard, 8, 30, wHalfW, pBtnH, "START HORDE NIGHT", KEY_RED, function()
		runCmd("horde", nil, nil, "Toggled Blood Moon Horde Night")
	end, 14)
	makeBtn(evCard, 8 + wHalfW + 6, 30, wInnerW - wHalfW - 6, pBtnH, "CALL SUPPLY AIRDROP", KEY_AMBER, function()
		runCmd("airdrop", nil, nil, "Called Supply Airdrop overhead")
	end, 14)
	makeBtn(evCard, 8, 30 + pBtnH + 6, wHalfW, pBtnH, "SUMMON BANDIT CAMP", rgb(118, 86, 30), function()
		runCmd("bandits", nil, nil, "Summoned Bandit Camp nearby")
	end, 14)
	makeConfirmBtn(evCard, 8 + wHalfW + 6, 30 + pBtnH + 6, wInnerW - wHalfW - 6, pBtnH, "CLEAR PLAYER BASE", rgb(78, 30, 28), "CONFIRM WIPE BASE?", function()
		runCmd("clearBase", nil, nil, "Cleared all player-built base blocks")
	end, 14)
	wy += evCardH + 8
	wScroll.CanvasSize = UDim2.fromOffset(0, wy)

	-- ====================================================================================================
	-- 6. SKINS TAB (Weapon & Vehicle Cosmetics Toggle Grid)
	-- ====================================================================================================
	local sPage = makePage("skins")
	text(sPage, "WEAPON & VEHICLE SKINS — CLICK TO UNLOCK OR REVOKE", 13, {
		Position = UDim2.fromOffset(2, 0),
		Size = UDim2.fromOffset(innerW, 20),
		TextColor3 = ACCENT,
	})
	local sScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.fromOffset(innerW, innerH - 24),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = BORDER,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, sPage)

	local skinIds: { string } = {}
	for id in Registry.ALL do
		table.insert(skinIds, id)
	end
	table.sort(skinIds)

	local skinButtons: { [string]: { btn: TextButton, badge: TextLabel } } = {}
	local sCols = if compact then 2 else 3
	local sInnerW = innerW - 10
	local sCellW = math.floor((sInnerW - (sCols - 1) * 6) / sCols)
	local sCellH = if compact then 40 else 46
	for i, id in skinIds do
		local col = (i - 1) % sCols
		local row = (i - 1) // sCols
		local b = Kit.button(sScroll, col * (sCellW + 6), row * (sCellH + 6), sCellW, sCellH, function()
			local owned = state.skins[id] == true
			runCmd("skin", id, owned, if owned then `Revoked skin: {Registry.ALL[id].name}` else `Unlocked skin: {Registry.ALL[id].name}`)
		end)
		b.BackgroundTransparency = 0
		tone(b, BG_CARD)
		corner(b, 4)
		stroke(b, BORDER_SOFT, 1)
		text(b, Registry.ALL[id].name:upper(), if compact then 13 else 15, {
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.new(1, -20, 0, 20),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local badgeLbl = text(b, "LOCKED", 11, {
			Body = true,
			Position = UDim2.fromOffset(10, if compact then 22 else 25),
			Size = UDim2.new(1, -20, 0, 14),
			TextColor3 = MUTED,
		})
		skinButtons[id] = { btn = b, badge = badgeLbl }
	end
	sScroll.CanvasSize = UDim2.fromOffset(0, math.ceil(#skinIds / sCols) * (sCellH + 6) + 8)

	selectTab("gear")

	-- PUBLIC INTERFACE ------------------------------------------------------------------------------------
	local self = {}
	local isOpen = false

	function self.refresh()
		for id, entry in skinButtons do
			local owned = state.skins[id] == true
			tone(entry.btn, if owned then rgb(38, 66, 38) else BG_CARD)
			entry.badge.Text = if owned then "UNLOCKED" else "LOCKED"
			entry.badge.TextColor3 = if owned then Kit.GREEN else MUTED
		end

		local live = state.zombieCount or 0
		local kills = state.kills or 0
		local horde = state.horde == true
		clockPillLbl.Text = `DAY {state.day or 1} · {state.time or "09:00"}`
		clockDot.BackgroundColor3 = if horde then Kit.RED else ACCENT
		zombiesPillLbl.Text = `ZOMBIES: {live}`
		killsPillLbl.Text = `KILLS: {kills}`

		-- Live player telemetry
		local hp = math.round(state.health or 100)
		local stam = math.round(state.stamina or 100)
		local fd = math.round(state.food or 80)
		local wt = math.round(state.water or 80)
		local lvl = (state.prog and state.prog.level) or 1
		local dukes = (state.prog and state.prog.dukes) or 0
		vitLine.Text = `HP {hp}   ·   STAM {stam}   ·   FOOD {fd}%   ·   WATER {wt}%   ·   LVL {lvl}   ·   {dukes} SCRIP`
		local flags = {}
		if (state.bleed or 0) > 0 then table.insert(flags, `BLEED {state.bleed}s`) end
		if (state.infection or 0) > 0 then table.insert(flags, `INFECT {state.infection}%`) end
		if (state.brokenLeg or 0) > 0 then table.insert(flags, `LEG {state.brokenLeg}s`) end
		statLine.Text = if #flags > 0 then `Active Injuries: {table.concat(flags, " · ")}` else `Location: {state.place or "Harlow"}   ·   Status: Healthy`
		statLine.TextColor3 = if #flags > 0 then Kit.RED else DIM

		local frozen = state.freezeAI == true
		freezeLabel.Text = if frozen then "FREEZE AI: ON" else "FREEZE AI: OFF"
		tone(freezeBtn, if frozen then KEY_AMBER else KEY)
		qFreezeLbl.Text = if frozen then "FREEZE AI: ON" else "FREEZE AI: OFF"
		tone(qFreezeBtn, if frozen then KEY_AMBER else KEY_DARK)
		qFreezeDot.BackgroundColor3 = if frozen then GOLD else MUTED

		local auto = state.autoSpawn ~= false
		autoLabel.Text = if auto then "AUTO-SPAWN: ON" else "AUTO-SPAWN: OFF"
		tone(autoBtn, if auto then KEY_GREEN else KEY)

		hordeLabel.Text = if horde then "STOP HORDE" else "START HORDE"
		tone(hordeBtn, if horde then KEY_AMBER else KEY_RED)
		wHordeLabel.Text = if horde then "STOP HORDE NIGHT" else "START HORDE NIGHT"
		tone(wHordeBtn, if horde then KEY_AMBER else KEY_RED)

		local god = state.godMode == true
		godLabel.Text = if god then "GOD MODE: ON" else "GOD MODE: OFF"
		tone(godBtn, if god then KEY_GREEN else KEY)
		qGodLbl.Text = if god then "GOD: ON" else "GOD: OFF"
		tone(qGodBtn, if god then KEY_GREEN else KEY_DARK)
		qGodDot.BackgroundColor3 = if god then Kit.GREEN else MUTED

		local inf = state.infAmmo == true
		infLabel.Text = if inf then "INF AMMO & DURABILITY: ON" else "INF AMMO & DURABILITY: OFF"
		tone(infBtn, if inf then KEY_GREEN else KEY)
		qInfLbl.Text = if inf then "INF AMMO: ON" else "INF AMMO: OFF"
		tone(qInfBtn, if inf then KEY_GREEN else KEY_DARK)
		qInfDot.BackgroundColor3 = if inf then Kit.GREEN else MUTED

		local spd = state.speedMult or 1
		speedLabel.Text = `SPEED BOOST: {spd}x`
		tone(speedBtn, if spd > 1 then KEY_AMBER else KEY)
		qSpeedLbl.Text = `SPEED: {spd}x`
		tone(qSpeedBtn, if spd > 1 then KEY_AMBER else KEY_DARK)
		qSpeedDot.BackgroundColor3 = if spd > 1 then GOLD else MUTED

		local paused = state.pauseClock == true
		pauseLabel.Text = if paused then "CLOCK: PAUSED" else "CLOCK: RUNNING"
		tone(pauseBtn, if paused then KEY_AMBER else KEY_GREEN)
	end

	function self.setOpen(open: boolean)
		isOpen = open
		screen.Visible = open
		if open then
			self.refresh()
		end
	end

	function self.isOpen(): boolean
		return isOpen
	end

	self.refresh()
	return self
end

return Admin
