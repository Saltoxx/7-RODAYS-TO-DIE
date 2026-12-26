--!strict
-- Developer / Admin testing panel: quick weapon & ammo loadouts, zombie spawning & Target Dummy freeze,
-- player godmode / infinite ammo / speed / teleports, and time-of-day & horde wave controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local ZData = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Zombies"))

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local KEY = rgb(40, 39, 37)
local KEY_ON = rgb(98, 94, 86)
local KEY_GREEN = rgb(58, 98, 42)
local KEY_RED = rgb(138, 36, 30)
local KEY_AMBER = Kit.ACTION
local DIM = rgb(182, 178, 169)

local Admin = {}

local TABS = {
	{ "gear", "GEAR & GUNS" },
	{ "zombies", "ZOMBIES" },
	{ "player", "PLAYER" },
	{ "world", "WORLD" },
}

local ITEM_GROUPS: { { title: string, ids: { string } } } = {
	{ title = "FIREARMS, BOWS & EXPLOSIVES", ids = { "pistol", "shotgun", "ar", "rifle", "bow", "crossbow", "molotov", "pipebomb", "grenade" } },
	{ title = "VEHICLES (LMB TO DEPLOY)", ids = { "bicycle", "minibike", "motorcycle", "truck" } },
	{ title = "AMMUNITION", ids = { "bullets", "shells", "rounds", "arrows", "bolts" } },
	{ title = "BASE BUILDING & WORKSTATIONS", ids = { "frame", "panel", "stairs", "door", "bars", "barricade", "window", "shutters", "ladder", "walltorch", "lantern", "spikes", "wire", "sandbag", "palisade", "crate", "campfire", "forge", "workbench", "floodlight", "bedroll", "claimblock" } },
	{ title = "ELECTRICITY & POWERED TRAPS", ids = { "wiretool", "generator", "efence", "bladetrap", "darttrap", "turret" } },
	{ title = "ARMOR SETS (4-PIECE BONUSES)", ids = { "armor_rogue_head", "armor_rogue_chest", "armor_rogue_gloves", "armor_rogue_boots", "armor_scav_head", "armor_scav_chest", "armor_scav_gloves", "armor_scav_boots", "armor_miner_head", "armor_miner_chest", "armor_miner_gloves", "armor_miner_boots", "armor_cmd_head", "armor_cmd_chest", "armor_cmd_gloves", "armor_cmd_boots" } },
	{ title = "WEAPON MODS (EQUIP IN BAG)", ids = { "mod_suppressor", "mod_extmag", "mod_grip", "mod_radremover" } },
	{ title = "CRAFTING MAGAZINES", ids = { "mag_forge", "mag_guns", "mag_vehicles", "mag_cooking", "mag_medical", "mag_traps" } },
	{ title = "MELEE, DIGGING & TOOLS", ids = { "hammer", "shovel", "pickaxe", "auger", "dirt", "sledge", "stoneaxe", "axe", "crowbar", "wrench", "woodclub", "club", "machete", "knife", "spear", "torch" } },
	{ title = "FIRST AID, BUFFS & FOOD", ids = { "bandage", "firstaid", "wrap", "honey", "broth", "honeysoup", "splint", "dustmask", "trailmix", "coffee", "yucca", "stew", "can", "water" } },
	{ title = "MATERIALS & FORGED", ids = { "wood", "stone", "scrap", "forgediron", "forgedsteel", "gunpowder", "nails", "cloth", "tape", "gas", "battery" } },
}

local function tone(button: TextButton, color: Color3)
	button:SetAttribute("Rest", color)
	button.BackgroundColor3 = color
end

local function btn(parent: Instance, x: number, y: number, w: number, h: number, label: string, color: Color3, press: () -> (), fontSize: number?): (TextButton, TextLabel)
	local b = Kit.button(parent, x, y, w, h, press)
	tone(b, color)
	Kit.edge(b)
	local t = text(b, label, fontSize or 17, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
	return b, t
end

function Admin.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = if compact then math.min(view.w - 16, 620) else math.min(view.w - 40, 740)
	local H = if compact then math.min(view.h - 24, 340) else math.min(view.h - 90, 520)
	local X = math.floor((view.w - W) / 2)
	local Y = math.floor((view.h - H) / 2) + (if compact then 6 else 16)
	local HEAD = if compact then 38 else 42
	local TAB_H = if compact then 34 else 38

	local screen = new("Frame", { Name = "AdminPanel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)
	local panel = Kit.panel(screen, X, Y, W, H, "DEV / ADMIN PANEL", "hammer", HEAD)
	panel.title.TextSize = if compact then 19 else 22
	panel.title.TextColor3 = Kit.AMBER

	local statusText = text(panel.head, "", if compact then 13 else 16, {
		Body = true,
		Position = UDim2.new(0, 210, 0, 0),
		Size = UDim2.new(1, -210 - HEAD - 12, 1, 0),
		TextXAlignment = RIGHT,
		TextColor3 = DIM,
	})

	local closeBtn = Kit.button(panel.head, W - HEAD, 0, HEAD, HEAD, function()
		act.close()
	end)
	tone(closeBtn, Kit.INK)
	Kit.edge(closeBtn)
	Kit.glyph(closeBtn, "close", (HEAD - 18) / 2, (HEAD - 18) / 2, 18)

	local bodyW = W
	local bodyH = H - HEAD - 2

	-- Tab bar
	local tabBar = new("Frame", { Size = UDim2.fromOffset(bodyW, TAB_H), BackgroundTransparency = 1 }, panel.body)
	local tabButtons: { [string]: TextButton } = {}
	local pages: { [string]: Frame } = {}
	local activeTab = "gear"
	local tabW = bodyW / #TABS

	local contentY = TAB_H + 4
	local contentH = bodyH - contentY - 6

	local function makePage(id: string): Frame
		local f = new("Frame", {
			Name = id,
			Position = UDim2.fromOffset(8, contentY),
			Size = UDim2.fromOffset(bodyW - 16, contentH),
			BackgroundTransparency = 1,
			Visible = false,
		}, panel.body)
		pages[id] = f
		return f
	end

	local function selectTab(id: string)
		activeTab = id
		for tid, b in tabButtons do
			tone(b, if tid == id then KEY_AMBER else KEY)
		end
		for pid, p in pages do
			p.Visible = pid == id
		end
	end

	for i, info in TABS do
		local tx = math.round((i - 1) * tabW)
		local tw = math.round(i * tabW) - tx
		local b = btn(tabBar, tx, 0, tw, TAB_H, info[2], KEY, function()
			selectTab(info[1])
		end, if compact then 15 else 18)
		tabButtons[info[1]] = b
	end

	local innerW = bodyW - 16

	-- 1. GEAR & GUNS TAB ----------------------------------------------------------------------------------
	local gearPage = makePage("gear")
	local presetH = if compact then 32 else 36
	local presets = {
		{ "ALL GUNS + AMMO", KEY_AMBER, "preset", "guns" },
		{ "BUILD KIT", KEY_AMBER, "preset", "build" },
		{ "ALL MELEE", KEY, "preset", "melee" },
		{ "MEDS & FOOD", KEY, "preset", "meds" },
		{ "FIX & REFILL", KEY_GREEN, "refill", nil },
		{ "CLEAR BAG", KEY_RED, "clearBag", nil },
	}
	local cols = if compact then 3 else 6
	local pGap = 4
	local pW = math.floor((innerW - pGap * (cols - 1)) / cols)
	for i, p in presets do
		local col = (i - 1) % cols
		local row = (i - 1) // cols
		btn(gearPage, col * (pW + pGap), row * (presetH + 4), pW, presetH, p[1] :: string, p[2] :: Color3, function()
			act.admin(p[3], p[4])
		end, if compact then 13 else 14)
	end

	local presetRows = math.ceil(#presets / cols)
	local gridTop = presetRows * (presetH + 4) + 6
	local gearScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, gridTop),
		Size = UDim2.fromOffset(innerW, contentH - gridTop),
		BackgroundColor3 = rgb(24, 24, 23),
		BackgroundTransparency = 0.35,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, gearPage)
	Kit.edge(gearScroll)

	local cellW = if compact then 112 else 132
	local cellH = if compact then 44 else 48
	local gCols = math.max(2, math.floor((innerW - 14) / (cellW + 4)))
	local realCellW = math.floor((innerW - 14 - (gCols - 1) * 4) / gCols)
	local gy = 6
	for _, grp in ITEM_GROUPS do
		text(gearScroll, grp.title, 15, {
			Position = UDim2.fromOffset(8, gy),
			Size = UDim2.fromOffset(innerW - 20, 20),
			TextColor3 = Kit.AMBER,
		})
		gy += 22
		for idx, id in grp.ids do
			local item = Items.ALL[id]
			if not item then
				continue
			end
			local c = (idx - 1) % gCols
			local rIdx = (idx - 1) // gCols
			local bx = 6 + c * (realCellW + 4)
			local by = gy + rIdx * (cellH + 4)
			local b = Kit.button(gearScroll, bx, by, realCellW, cellH, function()
				local giveN = if item.uses then 1 elseif item.place then math.min(20, item.stack or 10) elseif (item.stack or 1) >= 100 then 100 elseif (item.stack or 1) >= 10 then 5 else 1
				act.admin("give", id, giveN)
			end)
			tone(b, rgb(44, 43, 40))
			Kit.edge(b)
			ItemModels.show(ItemModels.new(b, UDim2.fromOffset(22, cellH / 2), UDim2.fromOffset(36, 36)), id)
			text(b, item.name, 14, {
				Body = true,
				Position = UDim2.fromOffset(42, 4),
				Size = UDim2.new(1, -46, 0, 20),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local sub = if item.ammo then `{item.damage} DMG · {item.clip} MAG` elseif item.place then `+{math.min(20, item.stack or 10)} PLACE` elseif item.dig then `{item.damage} DMG · DIG` elseif item.damage then `{item.damage} DMG` elseif item.stack and item.stack >= 100 then "+100" elseif item.stack and item.stack >= 10 then "+5" else "+1"
			text(b, sub, 12, {
				Body = true,
				Position = UDim2.fromOffset(42, 24),
				Size = UDim2.new(1, -46, 0, 16),
				TextColor3 = DIM,
			})
		end
		gy += math.ceil(#grp.ids / gCols) * (cellH + 4) + 8
	end
	gearScroll.CanvasSize = UDim2.fromOffset(0, gy + 6)

	-- 2. ZOMBIES TAB --------------------------------------------------------------------------------------
	local zPage = makePage("zombies")
	local zRowH = if compact then 36 else 42
	local zCtrlH = if compact then 36 else 42
	local zScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(innerW, contentH - zCtrlH - 8),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, zPage)
	local zInnerW = innerW - 10
	local zy = 4
	local spawnRows: { { id: string, title: string, stats: string } } = {}
	for _, id in ZData.ORDER do
		local s = ZData.ALL[id]
		table.insert(spawnRows, {
			id = id,
			title = string.upper(s.name),
			stats = `HP {s.health}  ·  DMG {s.damage}  ·  RUN {s.run}`,
		})
	end
	table.insert(spawnRows, {
		id = "mixed",
		title = "MIXED PACK",
		stats = "Random biome mix including Specials",
	})

	for _, entry in spawnRows do
		local row = new("Frame", {
			Position = UDim2.fromOffset(0, zy),
			Size = UDim2.fromOffset(zInnerW, zRowH),
			BackgroundColor3 = rgb(30, 30, 28),
			BackgroundTransparency = 0.2,
		}, zScroll)
		Kit.edge(row)
		Kit.glyph(row, "skull", 10, (zRowH - 20) / 2, 20, rgb(216, 68, 56), rgb(30, 30, 28))
		text(row, entry.title, if compact then 15 else 18, {
			Position = UDim2.fromOffset(38, 2),
			Size = UDim2.fromOffset(180, zRowH * 0.54),
		})
		text(row, entry.stats, if compact then 11 else 13, {
			Body = true,
			Position = UDim2.fromOffset(38, zRowH * 0.52),
			Size = UDim2.new(1, -300, 0, 16),
			TextColor3 = DIM,
		})
		btn(row, zInnerW - 246, 5, 62, zRowH - 10, "+1", KEY_AMBER, function()
			act.admin("spawn", entry.id, 1)
		end, 14)
		btn(row, zInnerW - 180, 5, 58, zRowH - 10, "RABID", rgb(186, 114, 24), function()
			act.admin("spawn", "feral:" .. entry.id, 1)
		end, 13)
		btn(row, zInnerW - 118, 5, 54, zRowH - 10, "TOXIC", rgb(48, 128, 42), function()
			act.admin("spawn", "rad:" .. entry.id, 1)
		end, 13)
		btn(row, zInnerW - 60, 5, 54, zRowH - 10, "+5", KEY_RED, function()
			act.admin("spawn", entry.id, 5)
		end, 14)
		zy += zRowH + 4
	end
	zScroll.CanvasSize = UDim2.fromOffset(0, zy + 4)

	local ctrlY = contentH - zCtrlH - 2
	local ctrlW = math.floor((innerW - 12) / 4)
	local freezeBtn, freezeLabel = btn(zPage, 0, ctrlY, ctrlW, zCtrlH, "FREEZE AI: OFF", KEY, function()
		act.admin("freezeAI")
	end, 14)
	local autoBtn, autoLabel = btn(zPage, ctrlW + 4, ctrlY, ctrlW, zCtrlH, "AUTO-SPAWN: ON", KEY_GREEN, function()
		act.admin("autoSpawn")
	end, 14)
	local hordeBtn, hordeLabel = btn(zPage, (ctrlW + 4) * 2, ctrlY, ctrlW, zCtrlH, "START HORDE", KEY_RED, function()
		act.admin("horde")
	end, 14)
	btn(zPage, (ctrlW + 4) * 3, ctrlY, innerW - (ctrlW + 4) * 3, zCtrlH, "CLEAR ALL", rgb(74, 28, 24), function()
		act.admin("clearZombies")
	end, 14)

	-- 3. PLAYER TAB ---------------------------------------------------------------------------------------
	local pPage = makePage("player")
	local pScroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(innerW, contentH),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, pPage)
	local pInnerW = innerW - 10
	local py = 4
	local pBtnH = if compact then 34 else 40
	local halfW = math.floor((pInnerW - 6) / 2)

	local godBtn, godLabel = btn(pScroll, 0, py, halfW, pBtnH, "GOD MODE: OFF", KEY, function()
		act.admin("god")
	end, 16)
	local infBtn, infLabel = btn(pScroll, halfW + 6, py, pInnerW - halfW - 6, pBtnH, "INF AMMO & DURABILITY: OFF", KEY, function()
		act.admin("infAmmo")
	end, 16)
	py += pBtnH + 6

	btn(pScroll, 0, py, halfW, pBtnH, "FULL HEAL + VITALS", KEY_GREEN, function()
		act.admin("heal")
	end, 16)
	local speedBtn, speedLabel = btn(pScroll, halfW + 6, py, pInnerW - halfW - 6, pBtnH, "SPEED BOOST: 1x", KEY, function()
		act.admin("speed")
	end, 16)
	py += pBtnH + 6

	btn(pScroll, 0, py, halfW, pBtnH, "MAX MAGS + 10 SP + 5K SCRIP", KEY_AMBER, function()
		act.admin("allMags")
	end, 14)
	btn(pScroll, halfW + 6, py, pInnerW - halfW - 6, pBtnH, "+500 XP (LEVEL UP)", KEY_GREEN, function()
		act.admin("addXp")
	end, 15)
	py += pBtnH + 12

	text(pScroll, "QUICK TELEPORT — HARLOW", 15, {
		Position = UDim2.fromOffset(2, py),
		Size = UDim2.fromOffset(pInnerW, 20),
		TextColor3 = Kit.AMBER,
	})
	py += 22
	local teleports = {
		{ "ROADSIDE START", "start" },
		{ "TOWN SQUARE", "spawn" },
		{ "MAIN STREET", "street" },
		{ "GARAGE", "garage" },
		{ "WATER TOWER", "tower" },
	}
	local tpW = math.floor((pInnerW - 16) / 5)
	for i, tp in teleports do
		btn(pScroll, (i - 1) * (tpW + 4), py, tpW, pBtnH - 2, tp[1], KEY, function()
			act.admin("tp", tp[2])
		end, 14)
	end
	py += pBtnH + 10

	text(pScroll, "QUICK TELEPORT — 5 BIOME TRADERS", 15, {
		Position = UDim2.fromOffset(2, py),
		Size = UDim2.fromOffset(pInnerW, 20),
		TextColor3 = rgb(246, 206, 66),
	})
	py += 22
	local traderTps = {
		{ "ODELL (PINEWOOD)", "trader_rekt" },
		{ "WREN (CINDER)", "trader_jen" },
		{ "AXLE (REDROCK)", "trader_bob" },
		{ "SILAS (FROST)", "trader_hugh" },
		{ "VESPER (DEADLANDS)", "trader_joel" },
	}
	local trW = math.floor((pInnerW - 16) / 5)
	for i, tp in traderTps do
		btn(pScroll, (i - 1) * (trW + 4), py, trW, pBtnH - 4, tp[1], rgb(82, 72, 34), function()
			act.admin("tp", tp[2])
		end, 12)
	end
	py += pBtnH + 8

	text(pScroll, "QUICK TELEPORT — ALL CITIES & TOWNS", 15, {
		Position = UDim2.fromOffset(2, py),
		Size = UDim2.fromOffset(pInnerW, 20),
		TextColor3 = Kit.AMBER,
	})
	py += 22
	local cityTeleports = {
		{ "FROSTPINE (SNOW)", "Snow", rgb(54, 72, 88) },
		{ "RED MESA (DESERT)", "Desert", rgb(104, 72, 46) },
		{ "ASHENFORD (WASTE)", "Wasteland", rgb(92, 40, 36) },
		{ "PINEBROOK (FOREST)", "NorthEast", rgb(54, 72, 48) },
		{ "MILLHAVEN (BORDER)", "South", rgb(54, 72, 48) },
		{ "COLDCREEK (SNOW W)", "SnowWest", rgb(54, 72, 88) },
		{ "CINDERFALL (BURNT)", "Burnt", rgb(76, 52, 42) },
		{ "EMBER JCT (BURNT S)", "BurntSouth", rgb(76, 52, 42) },
		{ "DUSTWATCH (DESERT S)", "DesertSouth", rgb(104, 72, 46) },
	}
	local cCols = 3
	local cW = math.floor((pInnerW - 8) / cCols)
	local cH = if compact then 32 else 36
	for i, tp in cityTeleports do
		local c = (i - 1) % cCols
		local rIdx = (i - 1) // cCols
		btn(pScroll, c * (cW + 4), py + rIdx * (cH + 4), cW, cH, tp[1] :: string, tp[3] :: Color3, function()
			act.admin("tp", tp[2])
		end, if compact then 12 else 13)
	end
	py += math.ceil(#cityTeleports / cCols) * (cH + 4) + 6
	pScroll.CanvasSize = UDim2.fromOffset(0, py)

	-- 4. WORLD TAB ----------------------------------------------------------------------------------------
	local wPage = makePage("world")
	local wy = 6
	text(wPage, "SET TIME OF DAY", 16, {
		Position = UDim2.fromOffset(2, wy),
		Size = UDim2.fromOffset(innerW, 22),
		TextColor3 = Kit.AMBER,
	})
	wy += 26
	local times = {
		{ "DAWN 06:00", 6 },
		{ "MORNING 09:00", 9 },
		{ "NOON 12:00", 12 },
		{ "DUSK 18:00", 18 },
		{ "NIGHT 22:30", 22.5 },
		{ "MIDNIGHT 00:00", 0 },
	}
	local tCols = 3
	local tW = math.floor((innerW - 8) / tCols)
	for i, t in times do
		local c = (i - 1) % tCols
		local rIdx = (i - 1) // tCols
		btn(wPage, c * (tW + 4), wy + rIdx * (pBtnH + 6), tW, pBtnH, t[1] :: string, KEY, function()
			act.admin("time", t[2])
		end, 16)
	end
	wy += 2 * (pBtnH + 6) + 14

	local pauseBtn, pauseLabel = btn(wPage, 0, wy, halfW, pBtnH, "CLOCK: RUNNING", KEY_GREEN, function()
		act.admin("pauseClock")
	end, 17)
	local wHordeBtn, wHordeLabel = btn(wPage, halfW + 6, wy, innerW - halfW - 6, pBtnH, "START HORDE NIGHT", KEY_RED, function()
		act.admin("horde")
	end, 17)
	wy += pBtnH + 8
	btn(wPage, 0, wy, halfW, pBtnH, "+1 GAME HOUR", KEY, function()
		act.admin("addHour", 1)
	end, 17)
	btn(wPage, halfW + 6, wy, innerW - halfW - 6, pBtnH, "+1 DAY (NEXT MORNING)", KEY_AMBER, function()
		act.admin("nextDay")
	end, 17)
	wy += pBtnH + 8
	btn(wPage, 0, wy, halfW, pBtnH, "CALL SUPPLY AIRDROP", KEY_AMBER, function()
		act.admin("airdrop")
	end, 16)
	btn(wPage, halfW + 6, wy, innerW - halfW - 6, pBtnH, "CLEAR PLAYER BASE", KEY_RED, function()
		act.admin("clearBase")
	end, 16)

	selectTab("gear")

	local self = {}
	local isOpen = false

	function self.refresh()
		local live = state.zombieCount or 0
		local kills = state.kills or 0
		statusText.Text = `ZOMBIES: {live}   ·   KILLS: {kills}   ·   DAY {state.day}  {state.time}`

		local frozen = state.freezeAI == true
		freezeLabel.Text = if frozen then "FREEZE AI: ON" else "FREEZE AI: OFF"
		tone(freezeBtn, if frozen then KEY_AMBER else KEY)

		local auto = state.autoSpawn ~= false
		autoLabel.Text = if auto then "AUTO-SPAWN: ON" else "AUTO-SPAWN: OFF"
		tone(autoBtn, if auto then KEY_GREEN else KEY)

		local horde = state.horde == true
		hordeLabel.Text = if horde then "STOP HORDE" else "START HORDE"
		tone(hordeBtn, if horde then KEY_AMBER else KEY_RED)
		wHordeLabel.Text = if horde then "STOP HORDE NIGHT" else "START HORDE NIGHT"
		tone(wHordeBtn, if horde then KEY_AMBER else KEY_RED)

		local god = state.godMode == true
		godLabel.Text = if god then "GOD MODE: ON" else "GOD MODE: OFF"
		tone(godBtn, if god then KEY_GREEN else KEY)

		local inf = state.infAmmo == true
		infLabel.Text = if inf then "INF AMMO & DURABILITY: ON" else "INF AMMO & DURABILITY: OFF"
		tone(infBtn, if inf then KEY_GREEN else KEY)

		local spd = state.speedMult or 1
		speedLabel.Text = `SPEED BOOST: {spd}x`
		tone(speedBtn, if spd > 1 then KEY_AMBER else KEY)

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
