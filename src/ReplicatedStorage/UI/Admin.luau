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
	{ title = "FIREARMS (SPAWNS LOADED)", ids = { "pistol", "shotgun", "ar", "rifle" } },
	{ title = "AMMUNITION", ids = { "bullets", "shells", "rounds" } },
	{ title = "BASE BUILDING & TRAPS", ids = { "frame", "panel", "stairs", "door", "bars", "barricade", "ladder", "spikes", "wire", "sandbag", "palisade", "crate", "campfire", "floodlight" } },
	{ title = "MELEE, DIGGING & TOOLS", ids = { "hammer", "sledge", "stoneaxe", "axe", "crowbar", "wrench", "woodclub", "club", "machete", "knife", "spear", "torch", "lantern" } },
	{ title = "MEDICAL & SUPPLIES", ids = { "bandage", "pills", "can", "water", "tape", "gas", "battery" } },
	{ title = "BUILDING MATERIALS", ids = { "wood", "stone", "scrap", "nails", "cloth" } },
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
	local zRowH = if compact then 38 else 46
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
		stats = "Random mix of Drifters, Farmers, Runners & Bloaters",
	})

	for _, entry in spawnRows do
		local row = new("Frame", {
			Position = UDim2.fromOffset(0, zy),
			Size = UDim2.fromOffset(innerW, zRowH),
			BackgroundColor3 = rgb(30, 30, 28),
			BackgroundTransparency = 0.2,
		}, zPage)
		Kit.edge(row)
		Kit.glyph(row, "skull", 10, (zRowH - 22) / 2, 22, rgb(216, 68, 56), rgb(30, 30, 28))
		text(row, entry.title, if compact then 16 else 19, {
			Position = UDim2.fromOffset(40, 2),
			Size = UDim2.fromOffset(200, zRowH * 0.54),
		})
		text(row, entry.stats, if compact then 12 else 14, {
			Body = true,
			Position = UDim2.fromOffset(40, zRowH * 0.52),
			Size = UDim2.new(1, -240, 0, 18),
			TextColor3 = DIM,
		})
		btn(row, innerW - 186, 5, 86, zRowH - 10, "+1 NEAR", KEY_AMBER, function()
			act.admin("spawn", entry.id, 1)
		end, 15)
		btn(row, innerW - 94, 5, 88, zRowH - 10, "+5 PACK", KEY_RED, function()
			act.admin("spawn", entry.id, 5)
		end, 15)
		zy += zRowH + 5
	end

	zy += 6
	local ctrlW = math.floor((innerW - 12) / 4)
	local ctrlH = if compact then 38 else 44
	local freezeBtn, freezeLabel = btn(zPage, 0, zy, ctrlW, ctrlH, "FREEZE AI: OFF", KEY, function()
		act.admin("freezeAI")
	end, 14)
	local autoBtn, autoLabel = btn(zPage, ctrlW + 4, zy, ctrlW, ctrlH, "AUTO-SPAWN: ON", KEY_GREEN, function()
		act.admin("autoSpawn")
	end, 14)
	local hordeBtn, hordeLabel = btn(zPage, (ctrlW + 4) * 2, zy, ctrlW, ctrlH, "START HORDE", KEY_RED, function()
		act.admin("horde")
	end, 14)
	btn(zPage, (ctrlW + 4) * 3, zy, innerW - (ctrlW + 4) * 3, ctrlH, "CLEAR ALL", rgb(74, 28, 24), function()
		act.admin("clearZombies")
	end, 14)

	-- 3. PLAYER TAB ---------------------------------------------------------------------------------------
	local pPage = makePage("player")
	local py = 6
	local pBtnH = if compact then 36 else 44
	local halfW = math.floor((innerW - 6) / 2)

	local godBtn, godLabel = btn(pPage, 0, py, halfW, pBtnH, "GOD MODE: OFF", KEY, function()
		act.admin("god")
	end, 17)
	local infBtn, infLabel = btn(pPage, halfW + 6, py, innerW - halfW - 6, pBtnH, "INF AMMO & DURABILITY: OFF", KEY, function()
		act.admin("infAmmo")
	end, 17)
	py += pBtnH + 8

	btn(pPage, 0, py, halfW, pBtnH, "FULL HEAL + VITALS", KEY_GREEN, function()
		act.admin("heal")
	end, 17)
	local speedBtn, speedLabel = btn(pPage, halfW + 6, py, innerW - halfW - 6, pBtnH, "SPEED BOOST: 1x", KEY, function()
		act.admin("speed")
	end, 17)
	py += pBtnH + 16

	text(pPage, "QUICK TELEPORT (HARLOW)", 16, {
		Position = UDim2.fromOffset(2, py),
		Size = UDim2.fromOffset(innerW, 22),
		TextColor3 = Kit.AMBER,
	})
	py += 26
	local teleports = {
		{ "TOWN SPAWN", "spawn" },
		{ "MAIN STREET", "street" },
		{ "GARAGE", "garage" },
		{ "WATER TOWER", "tower" },
	}
	local tpW = math.floor((innerW - 12) / 4)
	for i, tp in teleports do
		btn(pPage, (i - 1) * (tpW + 4), py, tpW, pBtnH, tp[1], KEY, function()
			act.admin("tp", tp[2])
		end, 15)
	end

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
	btn(wPage, 0, wy, innerW, pBtnH, "CLEAR ALL PLAYER BASE BLOCKS", KEY_RED, function()
		act.admin("clearBase")
	end, 17)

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
