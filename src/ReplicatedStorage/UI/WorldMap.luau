--!strict
-- Interactive 10,000-stud World Map (press M): renders biome terrain from TerrainGen,
-- highway network, all 10 cities, Traders, Airdrops, Bedroll, Base Marker, Quest POI,
-- live player arrow, zoom/pan, and click-to-place custom Waypoint (synced to HUD Compass).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen")) :: any
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town")) :: any

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local WorldMap = {}

local HALF = Gen.HALF :: number -- 5120
local GRID_N = 40 -- 40x40 biome backdrop tiles (fast to build, crisp overview)

local BIOME_COLOR: { [string]: Color3 } = {
	forest = rgb(62, 82, 54),
	snow = rgb(168, 180, 190),
	burnt = rgb(68, 60, 56),
	desert = rgb(156, 126, 86),
	waste = rgb(94, 92, 68),
}

local function worldToNorm(wx: number, wz: number): (number, number)
	return math.clamp((wx + HALF) / (HALF * 2), 0, 1), math.clamp((wz + HALF) / (HALF * 2), 0, 1)
end

local function normToWorld(nx: number, nz: number): (number, number)
	return (nx * 2 - 1) * HALF, (nz * 2 - 1) * HALF
end

-- Precompute 40x40 biome colors once per client session
local biomeGrid: { { Color3 } } = {}
do
	local step = (HALF * 2) / GRID_N
	for ix = 1, GRID_N do
		biomeGrid[ix] = {}
		local wx = -HALF + (ix - 0.5) * step
		for iz = 1, GRID_N do
			local wz = -HALF + (iz - 0.5) * step
			local reg = Gen.region(wx, wz)
			local h = Gen.height(wx, wz)
			if h < 0 then
				biomeGrid[ix][iz] = rgb(46, 74, 92) -- water
			else
				biomeGrid[ix][iz] = BIOME_COLOR[reg] or BIOME_COLOR.forest
			end
		end
	end
end

function WorldMap.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = if compact then math.min(view.w - 16, 610) else math.min(view.w - 40, 820)
	local H = if compact then math.min(view.h - 24, 344) else math.min(view.h - 76, 590)
	local X = math.floor((view.w - W) / 2)
	local Y = math.floor((view.h - H) / 2) + (if compact then 4 else 10)
	local HEAD = if compact then 36 else 40

	local screen = new("Frame", { Name = "WorldMap", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)
	local panel = Kit.panel(screen, X, Y, W, H, "WORLD MAP  —  10 KM", "look", HEAD)
	panel.title.TextSize = if compact then 18 else 21
	panel.title.TextColor3 = Kit.AMBER

	local coordText = text(panel.head, "X: 0   Z: 0", if compact then 13 else 16, {
		Body = true,
		Position = UDim2.new(0, 195, 0, 0),
		Size = UDim2.new(1, -195 - HEAD - 12, 1, 0),
		TextXAlignment = RIGHT,
		TextColor3 = rgb(196, 192, 182),
	})

	local closeBtn = Kit.button(panel.head, W - HEAD, 0, HEAD, HEAD, function()
		act.close()
	end)
	closeBtn:SetAttribute("Rest", Kit.INK)
	closeBtn.BackgroundColor3 = Kit.INK
	Kit.edge(closeBtn)
	Kit.glyph(closeBtn, "close", (HEAD - 18) / 2, (HEAD - 18) / 2, 18)

	local bodyW = W
	local bodyH = H - HEAD - 2
	local sideW = if compact then 176 else 224
	local mapSize = math.min(bodyW - sideW - 18, bodyH - 16)
	local mapX = 8
	local mapY = math.floor((bodyH - mapSize) / 2)

	-- Clipped map viewport
	local viewport = new("Frame", {
		Name = "Viewport",
		Position = UDim2.fromOffset(mapX, mapY),
		Size = UDim2.fromOffset(mapSize, mapSize),
		BackgroundColor3 = rgb(24, 28, 26),
		ClipsDescendants = true,
	}, panel.body)
	Kit.edge(viewport, rgb(120, 116, 108), 1)

	-- Zoomable & pannable map canvas inside viewport
	local canvas = new("Frame", {
		Name = "Canvas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, viewport)

	-- 1. Biome tiles
	local tileScale = 1 / GRID_N
	for ix = 1, GRID_N do
		for iz = 1, GRID_N do
			new("Frame", {
				Position = UDim2.fromScale((ix - 1) * tileScale, (iz - 1) * tileScale),
				Size = UDim2.new(tileScale, 1, tileScale, 1),
				BackgroundColor3 = biomeGrid[ix][iz],
				ZIndex = 1,
			}, canvas)
		end
	end

	-- 2. Highway lines between towns
	local highways = Gen.HIGHWAYS or {}
	for _, pair in highways do
		local a, b = Gen.TOWNS[pair[1]], Gen.TOWNS[pair[2]]
		if a and b then
			local ax, az = worldToNorm(a.x, a.z)
			local bx, bz = worldToNorm(b.x, b.z)
			local dx, dz = bx - ax, bz - az
			local len = math.sqrt(dx * dx + dz * dz)
			local deg = math.deg(math.atan2(dz, dx))
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale((ax + bx) * 0.5, (az + bz) * 0.5),
				Size = UDim2.new(len, 0, 0, 2),
				Rotation = deg,
				BackgroundColor3 = rgb(36, 36, 34),
				BackgroundTransparency = 0.25,
				ZIndex = 2,
			}, canvas)
		end
	end

	-- 3. Clickable overlay button to place custom Waypoint
	local clickCatcher = new("TextButton", {
		Name = "ClickCatcher",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Selectable = not view.pad, -- it pins where the pointer is, and a controller has none
	}, canvas)

	-- Side info & legend panel
	local sideX = mapX + mapSize + 10
	local side = new("Frame", {
		Position = UDim2.fromOffset(sideX, 8),
		Size = UDim2.fromOffset(bodyW - sideX - 8, bodyH - 16),
		BackgroundColor3 = rgb(28, 28, 26),
		BackgroundTransparency = 0.25,
	}, panel.body)
	Kit.edge(side)
	local sw = bodyW - sideX - 8

	local sy = 8
	text(side, "CONTROLS", 15, { Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(sw - 16, 18), TextColor3 = Kit.AMBER })
	sy += 22

	local zoom = 1
	local panX, panZ = 0.5, 0.5 -- normalized center (0..1)
	local function applyView()
		panX = math.clamp(panX, 0.5 / zoom, 1 - 0.5 / zoom)
		panZ = math.clamp(panZ, 0.5 / zoom, 1 - 0.5 / zoom)
		canvas.Size = UDim2.fromScale(zoom, zoom)
		canvas.Position = UDim2.fromScale(0.5 + (0.5 - panX) * zoom, 0.5 + (0.5 - panZ) * zoom)
	end

	local function sideBtn(x: number, y: number, w: number, h: number, label: string, col: Color3, cb: () -> ())
		local b = Kit.button(side, x, y, w, h, cb)
		b:SetAttribute("Rest", col)
		b.BackgroundColor3 = col
		Kit.edge(b)
		text(b, label, 13, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
	end

	local zbW = math.floor((sw - 24) / 3)
	sideBtn(8, sy, zbW, 28, "1x", rgb(46, 45, 42), function() zoom = 1; panX, panZ = 0.5, 0.5; applyView() end)
	sideBtn(12 + zbW, sy, zbW, 28, "2x", rgb(46, 45, 42), function() zoom = 2; applyView() end)
	sideBtn(16 + zbW * 2, sy, sw - 24 - zbW * 2, 28, "3.5x", rgb(46, 45, 42), function() zoom = 3.5; applyView() end)
	sy += 34

	local halfBtn = math.floor((sw - 20) / 2)
	sideBtn(8, sy, halfBtn, 28, "CENTER ME", Kit.ACTION, function()
		local plr = Players.LocalPlayer
		local rPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if rPart then
			panX, panZ = worldToNorm(rPart.Position.X, rPart.Position.Z)
			zoom = math.max(zoom, 2)
			applyView()
		end
	end)
	sideBtn(12 + halfBtn, sy, sw - 20 - halfBtn, 28, "CLEAR PIN", rgb(82, 34, 30), function()
		act.setWaypoint(nil)
	end)
	sy += 38

	-- Selected location info card
	local selTitle = text(side, if view.touch then "TAP MAP TO PIN" elseif view.pad then "PICK A CITY TO PIN" else "CLICK MAP TO PIN", 15, { Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(sw - 16, 20), TextColor3 = Kit.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
	sy += 20
	local selSub = text(side, if view.touch then "Tap any city for details, or tap the ground to drop a compass waypoint." elseif view.pad then "Pick any city for details and a compass waypoint." else "Click any city for details, or click terrain to drop a compass waypoint.", 13, {
		Body = true,
		Position = UDim2.fromOffset(8, sy),
		Size = UDim2.fromOffset(sw - 16, 46),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = rgb(186, 182, 172),
	})
	sy += 50

	local selectedCityId: string? = nil
	local tpBtn = Kit.button(side, 8, sy, sw - 16, 28, function()
		if selectedCityId and state.isAdmin then
			act.teleport(selectedCityId)
			act.close()
		end
	end)
	tpBtn:SetAttribute("Rest", rgb(58, 98, 42))
	tpBtn.BackgroundColor3 = rgb(58, 98, 42)
	Kit.edge(tpBtn)
	local tpLabel = text(tpBtn, "DEV TELEPORT HERE", 13, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
	tpBtn.Visible = false
	sy += 36

	-- Legend
	text(side, "LEGEND", 14, { Position = UDim2.fromOffset(8, sy), Size = UDim2.fromOffset(sw - 16, 18), TextColor3 = Kit.AMBER })
	sy += 20
	local legendItems = {
		{ rgb(255, 255, 255), "You (Player)" },
		{ rgb(64, 212, 236), "Waypoint / Bedroll" },
		{ rgb(92, 224, 126), "Base Marker" },
		{ rgb(255, 138, 42), "Supply Airdrop" },
		{ rgb(242, 198, 62), "Trader / Quest" },
		{ rgb(228, 72, 58), "High-Tier City (4-5★)" },
	}
	for _, entry in legendItems do
		if sy + 18 <= bodyH - 22 then
			new("Frame", { Position = UDim2.fromOffset(10, sy + 4), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = entry[1] :: Color3 }, side)
			text(side, entry[2] :: string, 13, { Body = true, Position = UDim2.fromOffset(26, sy), Size = UDim2.fromOffset(sw - 32, 18), TextColor3 = rgb(206, 202, 194) })
			sy += 19
		end
	end

	-- 4. City buttons on canvas
	for _, city in Town.CITIES do
		local nx, nz = worldToNorm(city.x, city.z)
		local isMajor = city.blocks == 1
		local dotSz = if isMajor then 12 else 8
		local dotCol = if city.skulls >= 4 then rgb(228, 72, 58) elseif city.skulls == 3 then rgb(232, 162, 52) else rgb(236, 232, 220)
		local btn = new("TextButton", {
			Name = "City_" .. city.id,
			Text = "",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(nx, nz),
			Size = UDim2.fromOffset(dotSz, dotSz),
			BackgroundColor3 = dotCol,
			ZIndex = 5,
		}, canvas)
		Kit.edge(btn, Color3.new(), 1)
		local lbl = text(canvas, city.displayName, if isMajor then 13 else 11, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(nx, 0, nz, -dotSz * 0.5 - 2),
			Size = UDim2.fromOffset(96, 15),
			TextXAlignment = CENTER,
			TextColor3 = if isMajor then Kit.WHITE else rgb(216, 212, 202),
			ZIndex = 6,
		}, true)
		lbl.Active = false
		btn.Activated:Connect(function()
			selectedCityId = city.id
			local plr = Players.LocalPlayer
			local rPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local distStr = if rPart then string.format("%.0fm away", (Vector3.new(city.x, rPart.Position.Y, city.z) - rPart.Position).Magnitude) else ""
			selTitle.Text = string.upper(city.displayName)
			selSub.Text = `{city.subtitle} · {city.skulls}★ · {city.tempC}°C\n{distStr}`
			tpBtn.Visible = state.isAdmin == true
			tpLabel.Text = `TP TO {string.upper(city.displayName)}`
			act.setWaypoint(Vector3.new(city.x, city.y, city.z))
		end)
	end

	-- Click canvas to drop a custom Waypoint anywhere
	clickCatcher.Activated:Connect(function()
		local mouse = Players.LocalPlayer:GetMouse()
		local absPos = canvas.AbsolutePosition
		local absSize = canvas.AbsoluteSize
		if absSize.X <= 1 or absSize.Y <= 1 then
			return
		end
		local nx = math.clamp((mouse.X - absPos.X) / absSize.X, 0, 1)
		local nz = math.clamp((mouse.Y - absPos.Y) / absSize.Y, 0, 1)
		local wx, wz = normToWorld(nx, nz)
		local wy = Gen.height(wx, wz)
		selectedCityId = nil
		tpBtn.Visible = false
		local pName, pSkulls, pTemp = Town.infoAt(wx, wz)
		selTitle.Text = "CUSTOM WAYPOINT"
		selSub.Text = string.format("%s (%d★, %d°C)\nX: %d  Z: %d", pName, pSkulls, pTemp, math.round(wx), math.round(wz))
		act.setWaypoint(Vector3.new(wx, wy, wz))
	end)

	-- Dynamic markers container
	local dynLayer = new("Frame", { Name = "DynamicPins", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, canvas)

	-- Player marker
	local playerPin = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = Kit.WHITE,
		ZIndex = 12,
	}, canvas)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, playerPin)
	Kit.edge(playerPin, Color3.new(), 2)

	local self = {}
	local isOpen = false

	local function addPin(wx: number, wz: number, color: Color3, tag: string, size: number)
		local nx, nz = worldToNorm(wx, wz)
		local p = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(nx, nz),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			Rotation = 45,
			ZIndex = 9,
		}, dynLayer)
		Kit.edge(p, Color3.new(), 1)
		text(dynLayer, tag, 11, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(nx, 0, nz, size * 0.65),
			Size = UDim2.fromOffset(80, 14),
			TextXAlignment = CENTER,
			TextColor3 = color,
			ZIndex = 10,
		}, true)
	end

	function self.refresh()
		if not isOpen then
			return
		end
		local plr = Players.LocalPlayer
		local rPart = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if rPart then
			local nx, nz = worldToNorm(rPart.Position.X, rPart.Position.Z)
			playerPin.Position = UDim2.fromScale(nx, nz)
			playerPin.Visible = true
			coordText.Text = string.format("X: %d   Z: %d   |   %s", math.round(rPart.Position.X), math.round(rPart.Position.Z), state.place or "Harlow")
		else
			playerPin.Visible = false
		end

		dynLayer:ClearAllChildren()

		-- Bedroll & Base Marker
		local bedPos = plr:GetAttribute("BedrollPos")
		if typeof(bedPos) == "Vector3" then
			addPin(bedPos.X, bedPos.Z, rgb(74, 218, 240), "BEDROLL", 9)
		end
		local claimPos = plr:GetAttribute("ClaimPos")
		if typeof(claimPos) == "Vector3" then
			addPin(claimPos.X, claimPos.Z, rgb(92, 224, 126), "CLAIM", 10)
		end

		-- Custom Waypoint
		if typeof(state.waypoint) == "Vector3" then
			addPin(state.waypoint.X, state.waypoint.Z, rgb(84, 232, 255), "WAYPOINT", 10)
		end

		-- Active Supply Airdrops
		local rawDrops = ReplicatedStorage:GetAttribute("Airdrops")
		if type(rawDrops) == "string" then
			local ok, list = pcall(HttpService.JSONDecode, HttpService, rawDrops)
			if ok and type(list) == "table" then
				for _, d in list :: { any } do
					addPin(d.x, d.z, rgb(255, 138, 42), "AIRDROP", 10)
				end
			end
		end

		-- Traders (populated when Traders module is active)
		local rawTraders = ReplicatedStorage:GetAttribute("Traders")
		if type(rawTraders) == "string" then
			local ok, list = pcall(HttpService.JSONDecode, HttpService, rawTraders)
			if ok and type(list) == "table" then
				for _, t in list :: { any } do
					addPin(t.x, t.z, rgb(242, 198, 62), t.name or "TRADER", 10)
				end
			end
		end

		-- Active Quest POI
		local qPos = plr:GetAttribute("QuestPos")
		if typeof(qPos) == "Vector3" then
			addPin(qPos.X, qPos.Z, rgb(255, 226, 72), "QUEST", 11)
		end

		-- Parked / active Vehicles
		local rawVehs = ReplicatedStorage:GetAttribute("Vehicles")
		if type(rawVehs) == "string" then
			local ok, list = pcall(HttpService.JSONDecode, HttpService, rawVehs)
			if ok and type(list) == "table" then
				for _, v in list :: { any } do
					addPin(v.x, v.z, rgb(120, 200, 255), string.upper(v.name or "VEH"), 9)
				end
			end
		end

		-- Other players
		for _, other in Players:GetPlayers() do
			if other ~= plr then
				local oRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if oRoot then
					addPin(oRoot.Position.X, oRoot.Position.Z, rgb(120, 236, 124), other.Name, 8)
				end
			end
		end
	end

	function self.setOpen(open: boolean)
		isOpen = open
		screen.Visible = open
		if open then
			self.refresh()
		end
	end

	return self
end

return WorldMap