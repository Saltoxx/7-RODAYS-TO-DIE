--!strict
-- Starts the screens and hands on this player's device, and keeps them in step with the server.
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Game = ReplicatedStorage:WaitForChild("Game")
local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))
local Items = require(Game:WaitForChild("Items"))
local Building = require(Game:WaitForChild("Building"))
local Progression = require(Game:WaitForChild("Progression"))
local BuildPreview = require(Game:WaitForChild("BuildPreview"))
local DigPreview = require(Game:WaitForChild("DigPreview"))
local Hands = require(Game:WaitForChild("Hands"))
local Rolling = require(Game:WaitForChild("Rolling"))
local Critters = require(Game:WaitForChild("Critters"))
local Painter = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Painter"))
local Sounds = require(Game:WaitForChild("Sounds"))
local ZombieFX = require(Game:WaitForChild("ZombieFX"))
local LobbyZombies = require(Game:WaitForChild("LobbyZombies"))
local AirdropFlight = require(Game:WaitForChild("AirdropFlight"))
local Act = ReplicatedStorage:WaitForChild("Act") :: RemoteEvent
local Tell = ReplicatedStorage:WaitForChild("Tell") :: RemoteEvent
local Hud = require(UI:WaitForChild("Hud"))
local Lobby = require(UI:WaitForChild("Lobby"))
local Rules = require(Game:WaitForChild("Rules"))
local Servers = require(Game:WaitForChild("Servers"))
local Menus = require(UI:WaitForChild("Menus"))
local Admin = require(UI:WaitForChild("Admin"))
local WorldMap = require(UI:WaitForChild("WorldMap"))
local TraderUI = require(UI:WaitForChild("TraderUI"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local state = {
	belt = {}, bag = {}, armor = {}, loot = {}, lootName = nil, queue = {}, -- the server's, copied here
	skins = {} :: { [string]: boolean }, -- the ones they own, also the server's
	held = 1, horde = false, hordeWave = 0, hordeWaves = 5, hordeLeft = 0,
	zombieCount = 0, kills = 0, baseBlocks = 0, baseSpikes = 0,
	menuOpen = false, adminOpen = false, mapOpen = false, traderOpen = false, trader = nil :: any, waypoint = nil :: Vector3?, town = nil :: any, face = nil :: Vector3?,
	prog = Progression.defaultState(), station = nil :: string?, driving = nil :: any, questText = "",
	isAdmin = false, godMode = false, infAmmo = false, speedMult = 1,
	autoSpawn = true, freezeAI = false, pauseClock = false,
	health = 100, stamina = 100, food = 80, water = 80,
	crouching = false, sprinting = false, bleed = 0, infection = 0, brokenLeg = 0, bruise = 0, maxHealth = 100, buffCoffee = 0, buffMask = 0, buffSnack = 0,
	day = 1, clockHour = 9.0, time = "09:00", hoursToHorde = 158, every = 7,
	place = "Harlow", skulls = 2, tempC = 9,
	running = false, inside = false, saveState = "new", savedDay = nil :: number?, savedHours = nil :: number?, savedRules = nil :: string?, entering = false, lobbyNote = nil :: string?,
	server = nil :: string?, servers = {} :: { [string]: { n: number, day: number } }, -- the listed server this is, and how all of them stand
	lobby = true, rules = Lobby.defaults("rules"), settings = Lobby.defaults("settings"), look = Lobby.defaults("look"),
}

local hud: any, menus: any, lobby: any, admin: any, worldMap: any, traderUI: any
local hands: any, builder: any, digs: any
local COLORS = { red = Kit.RED, green = Kit.GREEN }
local function send(...: any)
	Act:FireServer(...)
end
local function say(words: string, color: any?)
	if hud then
		hud.say(words, COLORS[color] or color)
	end
end
local screens: { ScreenGui } = {}
local function sprint(on: boolean)
	state.sprinting = on
	send("sprint", on)
	if hud then
		hud.refresh()
	end
end

-- Each scene recolours the place's own light; anything a scene leaves out goes back to the place's daytime value.
local sky = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local grade = Lighting:WaitForChild("Grade") :: ColorCorrectionEffect
local rgb = Color3.fromRGB
local SCENES: { [string]: { [Instance]: { [string]: any } } } = {
	day = { [Lighting] = { Ambient = rgb(186, 180, 168) } }, -- indoors only: OutdoorAmbient lights the streets
	night = {
		[Lighting] = { Brightness = 1.5, Ambient = rgb(36, 41, 54), OutdoorAmbient = rgb(84, 96, 124) },
		[sky] = { Density = 0.44, Color = rgb(58, 66, 86), Decay = rgb(24, 28, 40) },
	},
	horde = {
		[Lighting] = { ClockTime = 0, Brightness = 1.6, Ambient = rgb(66, 44, 40), OutdoorAmbient = rgb(128, 70, 62) },
		[sky] = { Color = rgb(110, 26, 20), Decay = rgb(60, 10, 8) },
	},
	lobby = {
		[Lighting] = { ClockTime = 17.66, Brightness = 3.2, Ambient = rgb(66, 65, 60), OutdoorAmbient = rgb(108, 94, 84), ExposureCompensation = 0.35 },
		[sky] = { Density = 0.38, Haze = 2.2, Glare = 0.5, Color = rgb(214, 156, 100), Decay = rgb(150, 82, 42) },
		[grade] = { TintColor = rgb(255, 232, 206), Saturation = -0.3 },
	},
}
-- What each kind of weather does to the air where it blows, on top of the scene. fall: what comes down.
local WEATHER: { [string]: { regions: { [string]: boolean }, air: { [string]: any }, fall: { color: Color3, size: number, speed: number, rate: number, wind: Vector3 }? } } = {
	ashstorm = {
		regions = { burnt = true, waste = true },
		air = { Density = 0.58, Haze = 4.2, Color = rgb(142, 118, 96) },
		fall = { color = rgb(158, 150, 142), size = 0.17, speed = 5, rate = 160, wind = Vector3.new(9, 0, 4) },
	},
	blizzard = {
		regions = { snow = true },
		air = { Density = 0.54, Haze = 3.8, Color = rgb(208, 224, 240) },
		fall = { color = rgb(244, 248, 255), size = 0.14, speed = 12, rate = 320, wind = Vector3.new(16, 0, 6) },
	},
	heatwave = { regions = { desert = true }, air = { Density = 0.36, Haze = 2.6, Color = rgb(226, 190, 140) } },
}
local day: { [Instance]: { [string]: any } } = {}
for _, scene in SCENES do
	for object, values in scene do
		day[object] = day[object] or {}
		for name in values do
			day[object][name] = (object :: any)[name]
		end
	end
end
day[sky].Haze = sky.Haze
local airNow = ""
local AIR = { day = Sounds.loop("birds", SoundService), night = Sounds.loop("crickets", SoundService) }
local airVolume = { day = AIR.day.Volume, night = AIR.night.Volume }
for _, sound in AIR do
	sound.Volume = 0
end
-- Birds by day, crickets by night; a horde silences both and sets off the old siren.
local function setAir(name: string)
	if name == airNow then
		return
	end
	airNow = name
	for when, sound in AIR do
		TweenService:Create(sound, TweenInfo.new(4), { Volume = if when == name then airVolume[when] else 0 }):Play()
	end
	if name == "horde" then
		local siren = Sounds.loop("siren", SoundService)
		siren.Looped = false
		siren.Ended:Once(function()
			siren:Destroy()
		end)
	end
end
local weatherHere: string? = nil -- the weather where this player stands, if any reaches it
local goal: { [Instance]: { [string]: any } } = {}
local moodNow = ""
local function setScene()
	local isNight = state.clockHour >= 20 or state.clockHour < 5.5
	local mood = if state.lobby then "lobby" elseif state.horde then "horde" elseif isNight then "night" else "day"
	local scene = SCENES[mood]
	setAir(mood)
	local air = if weatherHere and mood ~= "lobby" and mood ~= "horde" then WEATHER[weatherHere].air else {}
	local dark = if mood == "night" then 0.38 else 1 -- a storm at night is not lit up
	for object, values in day do
		local own, to = scene[object] or {}, {}
		for name, value in values do
			to[name] = if own[name] ~= nil then own[name] else value
			if object == sky and air[name] ~= nil then
				local blown = air[name]
				to[name] = if typeof(blown) == "Color3" then rgb(255 * blown.R * dark, 255 * blown.G * dark, 255 * blown.B * dark) else blown
			end
		end
		goal[object] = to
	end
	if not state.lobby and not state.horde then
		goal[Lighting].ClockTime = state.clockHour
	end
	if (mood == "lobby") ~= (moodNow == "lobby") then -- behind a black screen, so at once
		for object, values in goal do
			for name, value in values do
				(object :: any)[name] = value
			end
		end
	end
	moodNow = mood
end
-- The only place that touches the sky after that. It glides, so neither the clock nor the weather can make it jump.
local function driftSky(dt: number)
	local share = 1 - math.exp(-0.9 * dt)
	for object, values in goal do
		for name, value in values do
			local now = (object :: any)[name]
			local kind = typeof(value)
			if name == "ClockTime" then
				local gap = (value - now + 12) % 24 - 12
				local to = if math.abs(gap) > 1 then value else (now + gap * share) % 24 -- a night slept through is not played back
				if math.abs(gap) > 0.0005 then
					Lighting.ClockTime = to
				end
			elseif kind == "Color3" then
				if now ~= value then
					(object :: any)[name] = now:Lerp(value, share)
				end
			elseif kind == "number" then
				if math.abs(value - now) > 0.0005 then
					(object :: any)[name] = now + (value - now) * share
				end
			else
				(object :: any)[name] = value
			end
		end
	end
end

-- Snow and ash come down round the camera, but not under a roof.
local cloud = Kit.new("Part", { Name = "Weather", Size = Vector3.new(70, 1, 70), Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1 }, workspace)
local flakes = Kit.new("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/smoke_main.dds", EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(14, 14), Lifetime = NumberRange.new(3.4), LightInfluence = 1, Rotation = NumberRange.new(0, 360) }, cloud)
local function blow()
	local kind = if weatherHere then WEATHER[weatherHere].fall else nil
	local eye = camera.CFrame.Position
	local open = false
	if kind and not state.lobby then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { player.Character :: Instance }
		open = workspace:Raycast(eye, Vector3.new(0, 60, 0), params) == nil
	end
	flakes.Enabled = open
	if kind and open then
		cloud.CFrame = CFrame.new(eye + Vector3.new(0, 18, 0) - kind.wind * 1.4 + camera.CFrame.LookVector * Vector3.new(14, 0, 14))
		flakes.Color, flakes.Rate, flakes.Speed = ColorSequence.new(kind.color), kind.rate, NumberRange.new(kind.speed * 0.8, kind.speed * 1.2)
		flakes.Size, flakes.Transparency = NumberSequence.new(kind.size), NumberSequence.new(0.15)
		flakes.Acceleration = kind.wind * 0.8
	end
end

-- Where the front menu looks: low sun through the pines above Harlow.
local VIEW = CFrame.lookAt(Vector3.new(500, 125.5, -150), Vector3.new(400, 127, -152))
local function settle()
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if body then
		body.Anchored = state.lobby -- nobody walks off while the menu is up
	end
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if human then
		camera.CameraSubject = human -- a body replaced behind the menu would leave the view on the old one
	end
	camera.CameraType = if state.lobby then Enum.CameraType.Scriptable else Enum.CameraType.Custom
	camera.FieldOfView = if state.lobby then 62 else state.settings.fov
end

-- blender/cut_intro.py makes this song: its opening plays once, then the loop region repeats without a seam.
local MUSIC_ID = 0 -- the uploaded HarlowMenuMusic.ogg; 0 keeps the menu silent
local music = Kit.new("Sound", { Name = "MenuMusic", SoundId = if MUSIC_ID > 0 then `rbxassetid://{MUSIC_ID}` else "", Volume = 0, Looped = true, PlaybackRegionsEnabled = true, LoopRegion = NumberRange.new(57.132, 183.8) }, SoundService)
local function playMusic(seconds: number)
	if state.lobby and MUSIC_ID > 0 and not music.Playing then
		music.TimePosition = 0
		music:Play()
	end
	local fade = TweenService:Create(music, TweenInfo.new(seconds), { Volume = if state.lobby then state.settings.music else 0 })
	fade.Completed:Connect(function(how)
		if how == Enum.PlaybackState.Completed and not state.lobby then
			music:Stop()
		end
	end)
	fade:Play()
end

local function applySettings()
	player:SetAttribute("GrassDistance", state.settings.grass)
	UserInputService.MouseDeltaSensitivity = state.settings.mouse
	playMusic(0.4)
	settle()
end

-- Looks and settings are sent once the clicking stops, and come back from the save when somebody joins again.
local asked: { [string]: number } = {}
local function keep(what: string)
	asked[what] = (asked[what] or 0) + 1
	local mine = asked[what]
	task.delay(0.4, function()
		if asked[what] == mine then
			Act:FireServer(what, state[what])
		end
	end)
end

-- what a controller points at: one amber line, in place of Roblox's blue glow
local pointer = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
Kit.edge(pointer, Kit.AMBER, 3)
playerGui.SelectionImageObject = pointer
local cover = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new() }, Kit.new("ScreenGui", { Name = "Cover", DisplayOrder = 100, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None }, playerGui))
local function dim(to: number, seconds: number)
	local tween = TweenService:Create(cover, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { BackgroundTransparency = to })
	tween:Play()
	tween.Completed:Wait()
end

-- First person, as the game will be played. A visible Modal button is what frees the mouse for menus.
player.CameraMinZoomDistance = 0.5
player.CameraMaxZoomDistance = 0.5
local freeMouse: TextButton

local opened: Instance? = nil -- the box being searched
local function updateMouse()
	if freeMouse then
		freeMouse.Visible = state.menuOpen or state.adminOpen or state.mapOpen or state.traderOpen or state.lobby
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then -- a controller has no pointer: start it off on the page that opened
			local page = if state.lobby then 3 elseif state.traderOpen then 6 elseif state.adminOpen then 4 elseif state.mapOpen then 5 elseif state.menuOpen then 2 else nil
			GuiService.SelectedObject = nil
			if page then
				task.defer(function()
					if screens[page] and screens[page].Parent then
						GuiService:Select(screens[page])
					end
				end)
			end
		end
	end
end

local function setTrader(payload: any?)
	if payload and state.adminOpen then
		state.adminOpen = false
		if admin then admin.setOpen(false) end
	end
	if payload and state.mapOpen then
		state.mapOpen = false
		if worldMap then worldMap.setOpen(false) end
	end
	if payload and state.menuOpen then
		state.menuOpen = false
		if menus and menus.page() then menus.close() end
	end
	state.traderOpen, state.trader = payload ~= nil, payload
	if payload and hands then
		hands.press(false)
		hands.aim(false)
		sprint(false)
	end
	if traderUI then
		if payload then
			traderUI.open(payload)
		else
			traderUI.close()
		end
	end
	updateMouse()
end

local function setMap(open: boolean)
	if open and state.traderOpen then
		setTrader(nil)
	end
	if open and state.adminOpen then
		state.adminOpen = false
		if admin then
			admin.setOpen(false)
		end
	end
	if open and state.menuOpen then
		if opened then
			opened = nil
			table.clear(state.loot)
			state.lootName = nil
			send("close")
		end
		state.menuOpen = false
		if menus and menus.page() then
			menus.close()
		end
	end
	state.mapOpen = open
	if open and hands then
		hands.press(false)
		hands.aim(false)
		sprint(false)
	end
	if worldMap then
		worldMap.setOpen(open)
	end
	if hud then
		hud.setHidden(state.menuOpen)
	end
	updateMouse()
end

local function setAdmin(open: boolean)
	if open and not state.isAdmin then
		return
	end
	if open and state.traderOpen then
		setTrader(nil)
	end
	if open and state.mapOpen then
		setMap(false)
	end
	if open and state.menuOpen then
		if opened then
			opened = nil
			table.clear(state.loot)
			state.lootName = nil
			send("close")
		end
		state.menuOpen = false
		if menus and menus.page() then
			menus.close()
		end
	end
	state.adminOpen = open
	if open and hands then
		hands.press(false)
		hands.aim(false)
		sprint(false)
	end
	if admin then
		admin.setOpen(open)
	end
	if hud then
		hud.setHidden(state.menuOpen)
	end
	updateMouse()
end

local function setMenu(page: string?)
	if page and state.traderOpen then
		setTrader(nil)
	end
	if page and state.adminOpen then
		setAdmin(false)
	end
	if page and state.mapOpen then
		setMap(false)
	end
	if page ~= "craft" then
		state.station = nil
	end
	if page ~= "loot" and opened then
		opened = nil
		table.clear(state.loot)
		state.lootName = nil
		send("close")
	end
	state.menuOpen = page ~= nil
	if state.menuOpen and hands then
		hands.press(false)
		hands.aim(false)
		sprint(false)
	end
	updateMouse()
	if page then
		menus.open(page)
	elseif menus.page() then
		menus.close()
	end
	hud.setHidden(state.menuOpen)
	player:SetAttribute("Page", page)
end

local build: () -> ()
local moving = false
local function setLobby(on: boolean)
	if moving or state.lobby == on then
		return
	end
	moving = true
	dim(0, 0.45)
	state.lobby = on
	LobbyZombies.setActive(on)
	playMusic(2.5)
	settle()
	setScene()
	setMenu(nil)
	build()
	GuiService.SelectedObject = nil
	dim(1, 0.8)
	moving = false
end

-- The world does not stop for one survivor, so nothing is unloaded and CONTINUE walks straight back in.
local function toMenu()
	if state.driving then
		return say("Get out of the vehicle first", "red")
	end
	setAdmin(false)
	setMap(false)
	setTrader(nil)
	state.lobbyNote = "Your survivor is still out there. The dead do not wait"
	setLobby(true)
end

local function setHorde(on: boolean)
	if state.isAdmin then
		send("admin", "horde", on)
		return
	end
	state.horde = on
	setScene()
	if hud then
		hud.refresh()
	end
	if menus then
		menus.refresh()
	end
end

-- LOOKING AT THINGS ------------------------------------------------------
local REACH = 9
local focus: Instance?, focusIs: any = nil, nil
local focusBase: Model? = nil
local focusVehicle: Model? = nil
local focusTrader: Model? = nil
local focusSatchel: Model? = nil
local wireSource: Model? = nil

local function findAttrModel(inst: Instance?, attrName: string): Model?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and cur:GetAttribute(attrName) then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function findVehicle(inst: Instance?): Model?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and cur:GetAttribute("Vehicle") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function findBaseBlock(inst: Instance?): Model?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and cur:GetAttribute("BaseBlock") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

-- What E opens or starts, but can also be picked up, by whoever placed it.
local function packable(model: Model?): boolean
	local pid = model and model:GetAttribute("Piece") :: string?
	local piece = if pid then Building.PIECES[pid] else nil
	return piece ~= nil and piece.pickupItem ~= nil and (piece.station ~= nil or piece.electric == "generator") and (model :: Model):GetAttribute("Owner") == player.UserId
end
local function upgradeHint(model: Model): string?
	local stack = state.belt[state.held]
	local item = stack and Items.ALL[stack.id]
	if not item or not item.upgradePower then
		return nil
	end
	local pid = model:GetAttribute("Piece") :: string?
	local piece = if pid then Building.PIECES[pid] else nil
	if not piece then
		return nil
	end
	local hp = (model:GetAttribute("Health") or piece.health) :: number
	if hp < piece.health then
		local matName = Items.ALL[piece.repairItem].name
		return `[RMB] Repair {piece.name} ({hp}/{piece.health}) · {matName}`
	elseif piece.upgrade then
		local nextP = Building.PIECES[piece.upgrade.to]
		local parts = {}
		for _, c in piece.upgrade.cost do
			table.insert(parts, `{c[2]} {Items.ALL[c[1] :: string].name}`)
		end
		return `[RMB] Upgrade to {nextP.name} ({table.concat(parts, " + ")})`
	end
	return `{piece.name} ({hp}/{piece.health}) · Max tier`
end

local function lookAround()
	local character = player.Character
	local thing, def = nil, nil
	focusBase = nil
	focusVehicle = nil
	focusTrader = nil
	focusSatchel = nil

	if state.driving then
		focus, focusIs = nil, nil
		hud.look(nil)
		return
	end

	-- If holding a placeable building item, show live hologram snap/support hint
	if builder and builder.active() then
		focus, focusIs = nil, nil
		local mainHint, subHint = builder.hint()
		hud.lookRaw(mainHint, subHint)
		return
	end

	if character and not state.lobby and not state.menuOpen and not state.adminOpen and not state.mapOpen and not state.traderOpen then
		local params = RaycastParams.new()
		local ignore: { Instance } = { character }
		local vm = workspace:FindFirstChild("_Viewmodel")
		if vm then
			table.insert(ignore, vm)
		end
		local bp = workspace:FindFirstChild("_BuildPreview")
		if bp then
			table.insert(ignore, bp)
		end
		params.FilterDescendantsInstances = ignore
		local eye = camera.CFrame
		local hit = workspace:Raycast(eye.Position, eye.LookVector * Building.REACH, params)
		if hit then
			local trM = findAttrModel(hit.Instance, "TraderId")
			if trM and hit.Distance <= 16 then
				focusTrader = trM
			end
			local satM = findAttrModel(hit.Instance, "QuestSatchel")
			if satM and hit.Distance <= 14 then
				focusSatchel = satM
			end
			local vehM = findVehicle(hit.Instance)
			if vehM and hit.Distance <= 14 then
				focusVehicle = vehM
			end
			local baseM = findBaseBlock(hit.Instance)
			if baseM then
				focusBase = baseM
			end
			if hit.Distance <= REACH then
				thing, def = Items.thing(hit.Instance)
			end
		end
		if not focusTrader and not focusSatchel and not focusVehicle and not focusBase and (not def or not (def.take or def.takeMag or def.loot or def.station)) then -- small things are easy to miss by a finger
			hit = workspace:Spherecast(eye.Position, 0.45, eye.LookVector * REACH, params)
			thing, def = Items.thing(hit and hit.Instance)
		end
	end

	if focusTrader then
		focus, focusIs = nil, nil
		local tName = (focusTrader:GetAttribute("TraderName") or "Trader") :: string
		local spec = (focusTrader:GetAttribute("TraderSpecialty") or "Shop & Quests") :: string
		hud.look(`Talk to {tName}`, `{spec} — Buy · Sell · Quests`)
		return
	end
	if focusSatchel then
		focus, focusIs = nil, nil
		hud.look("Grab Courier Satchel", "Active Fetch Quest Objective")
		return
	end

	if focusVehicle then
		focus, focusIs = nil, nil
		local vName = (focusVehicle:GetAttribute("VehicleName") or "Vehicle") :: string
		local fuel = (focusVehicle:GetAttribute("Fuel") or 0) :: number
		local fuelMax = (focusVehicle:GetAttribute("FuelMax") or 0) :: number
		local hp = (focusVehicle:GetAttribute("Health") or 100) :: number
		local maxHp = (focusVehicle:GetAttribute("MaxHealth") or 100) :: number
		local hullPct = math.round(hp / math.max(1, maxHp) * 100)
		local fuelStr = if fuelMax > 0 then `Fuel {math.round(fuel / fuelMax * 100)}%` else "Pedal Power"
		local repStr = if hullPct < 100 then "  ·  [V] Repair" else ""
		hud.look(`Drive {vName} ({fuelStr} · Hull {hullPct}%)`, `[T] Trunk  ·  [R] Refuel{repStr}  ·  [P] Pack Up`, true)
		return
	end

	if focusBase then
		focus, focusIs = nil, nil
		local pid = focusBase:GetAttribute("Piece") :: string?
		local piece = if pid then Building.PIECES[pid] else nil
		local upNote = upgradeHint(focusBase)
		local heldStack = state.belt[state.held]
		if heldStack and heldStack.id == "wiretool" and piece and piece.electric then
			if wireSource and wireSource.Parent and wireSource ~= focusBase then
				hud.lookRaw(`[LMB] Connect Wire -> {piece.name}`, `From {wireSource:GetAttribute("Piece") or "Source"}`)
			else
				hud.lookRaw(`[LMB] Start Wire from {piece.name}`, "Then to a trap, light, or fence post")
			end
			return
		end
		if piece and piece.door then
			local action = if focusBase:GetAttribute("Open") then "Close" else "Open"
			hud.look(`{action} {piece.name}`, upNote)
			return
		elseif piece and piece.electric == "generator" then
			local on = focusBase:GetAttribute("GenOn") == true
			local fuel = (focusBase:GetAttribute("GenFuel") or 0) :: number
			local loadW = (focusBase:GetAttribute("GenLoad") or 0) :: number
			hud.look(`{if on then "Stop" else "Start"} Generator (Fuel {fuel}/200 · {loadW}W/300W)`, if packable(focusBase) then "Hold [E] to pick up · Gas Can refuels · Wire Tool connects traps" else "Hold a Gas Can to refuel · Use a Wire Tool to connect traps")
			return
		elseif piece and piece.station == "dew" then
			local wCount = (focusBase:GetAttribute("DewWater") or 0) :: number
			hud.look(`Collect Dew Collector ({wCount}/4 Boiled Water)`, "Passively condenses clean water outdoors · Hold [E] to pick up")
			return
		elseif piece and piece.station == "farm" then
			local crop = (focusBase:GetAttribute("FarmCrop") or "") :: string
			local stage = (focusBase:GetAttribute("FarmStage") or 0) :: number
			if crop == "" then
				hud.look("Plant Seed on Farm Plot", "Hold Corn, Yucca, or Herb Seeds and press [E]")
			elseif stage >= 100 then
				hud.look(`Harvest {crop:sub(1, 1):upper() .. crop:sub(2)} (READY!)`, "Yields 3x Crop + 1x Seed")
			else
				hud.look(`Farm Plot: {crop:sub(1, 1):upper() .. crop:sub(2)} ({stage}%)`, "Growing outdoors...")
			end
			return
		elseif piece and piece.station then
			local stUpg = focusBase:GetAttribute("StationUpgrade") :: string?
			local upgBadge = if stUpg == "pot" then " [Cooking Pot]" elseif stUpg == "crucible" then " [Crucible]" else ""
			local sub = if piece.station == "campfire" and stUpg ~= "pot" then "Hold Cooking Pot + [E] to upgrade · Hold [E] to pick up"
				elseif piece.station == "forge" and stUpg ~= "crucible" then "Hold Crucible + [E] to upgrade · Hold [E] to pick up"
				elseif packable(focusBase) then "Hold [E] to pick up"
				else "Crafting Station"
			hud.look(`Use {piece.name}{upgBadge}`, upNote or sub)
			return
		elseif piece and piece.storage then
			hud.look(`Open {piece.name}`, upNote)
			return
		elseif piece and piece.pickupItem then
			hud.look(`Pick up {piece.name}`, upNote)
			return
		elseif upNote then
			hud.lookRaw(upNote, if piece then `HP: {focusBase:GetAttribute("Health") or piece.health}/{piece.health}` else nil)
			return
		end
	end

	if not def or not (def.take or def.takeMag or def.loot or def.station) then
		thing, def = nil, nil
	end
	focus, focusIs = thing, def
	if def and def.takeMag then
		hud.look(`Take {def.name}`, "Read in bag to unlock recipes")
	elseif def and def.take then
		hud.look(`Take {def.name}`, if def.take[2] > 1 then `{def.take[2]} of them` else nil)
	elseif def and def.station and (not def.loot or (thing and thing:GetAttribute("Empty"))) then
		hud.look(`Use {def.name}`, "Crafting Station")
	elseif def and thing then
		if thing:GetAttribute("Locked") == true then
			local tier = (thing:GetAttribute("LockTier") or 1) :: number
			local hasPick = Items.count(state.bag, "lockpick") + Items.count(state.belt, "lockpick") > 0
			hud.look(`Pick Lock: {def.name} (Tier {tier})`, if hasPick then "Uses Lockpick (Quiet) — or throw Timed Charge (C4)" else "LOCKED · Craft Lockpicks or throw Timed Charge (C4)")
		else
			local note = if thing:GetAttribute("Empty") then "Empty" elseif thing:GetAttribute("Searched") then "Searched" else nil
			hud.look(`Search {def.name}`, note)
		end
	elseif digs and digs.hint() then
		hud.lookRaw(digs.hint())
	else
		hud.look(nil)
	end
end
local function use()
	if state.traderOpen then
		setTrader(nil)
	elseif state.mapOpen then
		setMap(false)
	elseif state.adminOpen then
		setAdmin(false)
	elseif state.menuOpen then
		setMenu(nil)
	elseif focusTrader then
		send("trader", "open", focusTrader:GetAttribute("TraderId"))
	elseif focusSatchel then
		send("takeSatchel", focusSatchel)
	elseif focusVehicle then
		send("vehicle", "mount", focusVehicle)
	elseif focusBase then
		local pid = focusBase:GetAttribute("Piece") :: string?
		local piece = if pid then Building.PIECES[pid] else nil
		if piece and piece.storage then
			opened = focusBase
			Sounds.play("open", camera)
		end
		local inHand = state.belt[state.held]
		if inHand and Items.ALL[inHand.id].plantCrop then
			hands.play("work")
		end
		send("interact", focusBase)
	elseif focus and (focusIs.take or focusIs.takeMag) then
		send("take", focus)
	elseif focus and focusIs.station and (not focusIs.loot or focus:GetAttribute("Empty")) then
		send("station", focus)
	elseif focus then
		opened = focus
		send("open", focus)
		Sounds.play("open", camera)
	end
end
-- What E opens or starts is picked up by holding E, so there a short press only counts once it is let go.
local useHeld: Model? = nil
local function usePress(on: boolean)
	local mine = useHeld
	useHeld = nil
	if not on then
		if mine and mine == focusBase then
			use()
		end
	elseif state.menuOpen or state.adminOpen or state.mapOpen or state.traderOpen or focusTrader or focusSatchel or focusVehicle or not packable(focusBase) then
		use()
	else
		local model = focusBase
		useHeld = model
		task.delay(0.7, function()
			if useHeld == model then
				useHeld = nil
				if focusBase == model then
					send("pack", model)
				end
			end
		end)
	end
end
-- Shows how much of a tree, car or wall is left once the server has counted the hit.
local function struck(part: Instance)
	if hud then
		hud.hit()
	end
	local thing, def = Items.thing(part)
	if thing and def and def.health then
		task.delay(0.12, function()
			if hud then
				hud.struck(def.name, thing:GetAttribute("Health") or def.health, def.health)
			end
		end)
	end
end

local function atWheel(): boolean -- the belt is locked for the driver, not for whoever sits beside them
	return state.driving ~= nil and state.driving.driver
end
local function hold(place: number)
	if atWheel() then
		return
	end
	if state.menuOpen then
		menus.belt(place)
		return
	end
	state.held = place
	send("hold", place)
	hud.refresh()
end

local function free(): boolean -- nothing open over the world
	return not (state.menuOpen or state.adminOpen or state.mapOpen or state.traderOpen)
end
local function vehicleAct(what: string)
	if free() and focusVehicle then
		if what == "trunk" then
			opened = focusVehicle
			Sounds.play("open", camera)
		end
		if what == "repair" and state.belt[state.held] then
			hands.play("work")
		end
		send("vehicle", what, focusVehicle)
	end
end
-- Left click, right trigger or the fist button; right click, left trigger or the aim button
local function primary()
	if free() and not atWheel() then
		local heldStack = state.belt[state.held]
		if heldStack and heldStack.id == "wiretool" and focusBase then
			local pid = focusBase:GetAttribute("Piece") :: string?
			local piece = if pid then Building.PIECES[pid] else nil
			if piece and piece.electric then
				hands.play("work")
				if not wireSource or not wireSource.Parent or wireSource == focusBase then
					wireSource = focusBase
					say(`Wire started on {piece.name} — now pick another electric device`)
				else
					send("wire", wireSource, focusBase)
					wireSource = nil
				end
				return
			end
		end
		if builder and builder.active() then
			builder.tryPlace()
		elseif digs.active() then
			digs.fill()
		else
			hands.press(true)
		end
	end
end
local function secondary(on: boolean)
	if not free() or atWheel() then
		return
	end
	local stack = state.belt[state.held]
	local item = stack and Items.ALL[stack.id]
	if item and item.upgradePower and focusBase then
		if on then
			hands.play("tap")
			send("upgrade", focusBase)
		end
		return
	end
	if on and item and item.effort and not item.ammo and not item.tank then
		hands.powerSwing()
		return
	end
	hands.aim(on)
end
local function lights()
	if free() and state.driving then
		send("vehicle", "lights")
	end
end
local function crouch()
	if free() then
		state.sprinting = false
		send("crouch", not state.crouching)
	end
end

local function jumpRect(root: Frame, scale: number): Rect?
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
	if not jump then
		return nil
	end
	local low = (jump.AbsolutePosition - root.AbsolutePosition) / scale
	return Rect.new(low, low + jump.AbsoluteSize / scale)
end

function build()
	local page = if menus then menus.page() else nil
	for _, gui in screens do
		gui:Destroy()
	end
	screens = {}

	local roots: { Frame } = {}
	local scale, view
	for order, name in { "HUD", "Menu", "Lobby", "Admin", "Map", "Trader" } do
		local gui = Kit.new("ScreenGui", {
			Name = name, DisplayOrder = if name == "Trader" then 26 elseif name == "Admin" or name == "Map" then 25 else order * 10, ResetOnSpawn = false,
			ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ClipToDeviceSafeArea = false,
		}, playerGui)
		table.insert(screens, gui)
		local space = gui.AbsoluteSize
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local compact = space.Y < 560
		scale = if compact then math.clamp(math.min(space.Y / 375, space.X / 667), 0.9, 1.4) else math.clamp(math.min(space.Y / 720, space.X / 940), 0.78, 3)
		local root = Kit.new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1 / scale, 1 / scale) }, gui)
		Kit.new("UIScale", { Scale = scale }, root)
		table.insert(roots, root)
		local free = GuiService.TopbarInset
		if free.Width < 100 then -- reads as zero until Roblox's own bar has loaded
			free = Rect.new(0, 0, space.X, 0)
		end
		view = {
			w = space.X / scale, h = space.Y / scale, compact = compact, touch = touch, pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad,
			topLeft = math.max(0, free.Min.X - gui.AbsolutePosition.X) / scale,
			topRight = math.min(space.X, free.Max.X - gui.AbsolutePosition.X) / scale,
		}
	end

	freeMouse = Kit.new("TextButton", { Name = "FreeMouse", Text = "", Modal = true, Selectable = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Visible = false }, roots[2])

	hud = Hud.new(roots[1], view, state, {
		use = usePress,
		hit = function(on: boolean)
			if on then
				primary()
			else
				hands.press(false)
			end
		end,
		reload = function()
			if builder and builder.active() then
				builder.rotate()
			else
				hands.reload()
			end
		end,
		aim = function() secondary(not hands.isAiming()) end,
		bag = function() setMenu("craft") end,
		hold = hold,
		toggleHorde = function() setHorde(not state.horde) end,
		toggleAdmin = function() setAdmin(not state.adminOpen) end,
		toggleMap = function() setMap(not state.mapOpen) end,
		toMenu = toMenu,
		vehicle = vehicleAct, lights = lights, crouch = crouch,
		run = function() sprint(not state.sprinting) end,
	})
	menus = Menus.new(roots[2], view, state, {
		close = function() setMenu(nil) end,
		changed = function() hud.refresh() end,
		say = say,
		send = send,
	})
	lobby = Lobby.new(roots[3], view, state, {
		feedback = function() -- Roblox's own form; the answers are on the Creator Dashboard, under Audience
			task.spawn(function()
				local ok, err = pcall(function()
					game:GetService("SocialService"):PromptFeedbackSubmissionAsync({})
				end)
				if not ok then
					warn(`No feedback form: {err}`)
					state.lobbyNote = "The feedback form only opens in the published game"
					lobby.refresh()
				end
			end)
		end,
		play = function(rules: any?, erase: boolean?)
			if not state.entering then -- the server answers "playing" or "refused"
				state.entering, state.lobbyNote = true, "Opening the world..."
				lobby.refresh()
				send("play", rules, erase)
			end
		end,
		server = function(id: string?) -- nil: back to their own world
			if not state.entering then
				local entry = Servers.find("id", id)
				state.entering, state.lobbyNote = true, `Taking you to {if entry then entry.name else "your own world"}...`
				lobby.refresh()
				send("server", id)
			end
		end,
		settings = function()
			applySettings()
			hud.placeMap()
			keep("settings")
		end,
		look = function() keep("look") end,
	})
	admin = Admin.new(roots[4], view, state, {
		close = function() setAdmin(false) end,
		admin = function(cmd: string, a: any?, b: any?)
			send("admin", cmd, a, b)
		end,
	})
	worldMap = WorldMap.new(roots[5], view, state, {
		close = function() setMap(false) end,
		setWaypoint = function(pos: Vector3?)
			state.waypoint = pos
			if worldMap then
				worldMap.refresh()
			end
			say(if pos then "Waypoint pinned on compass" else "Waypoint cleared")
		end,
		teleport = function(cityId: string)
			send("admin", "tp", cityId)
		end,
	})
	traderUI = TraderUI.new(roots[6], view, state, {
		close = function() setTrader(nil) end,
		send = send,
	})
	screens[1].Enabled, screens[3].Enabled, screens[4].Enabled, screens[5].Enabled, screens[6].Enabled = not state.lobby, state.lobby, not state.lobby, not state.lobby, not state.lobby
	hud.refresh()
	if state.adminOpen then
		admin.setOpen(true)
	end
	if state.mapOpen then
		worldMap.setOpen(true)
	end
	if state.traderOpen then
		traderUI.open(state.trader)
	end
	task.defer(function()
		hud.placeTouch(jumpRect(roots[1], scale))
	end)
	setMenu(page)
	updateMouse()
end

local pending = false
local function rebuild()
	if pending then
		return
	end
	pending = true
	task.delay(0.15, function()
		pending = false
		build()
	end)
end

local keys = Kit.new("InputContext", { Name = "Keys" }, script)
local function bind(name: string, codes: { Enum.KeyCode }, run: () -> (), stop: (() -> ())?)
	local action = Kit.new("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, keys)
	for _, code in codes do
		Kit.new("InputBinding", { KeyCode = code }, action)
	end
	if stop then
		action.Released:Connect(stop)
	end
	action.Pressed:Connect(function()
		if not state.lobby then
			run()
		elseif name == "Back" then
			lobby.open(nil)
		end
	end)
end
local function toggle(page: string)
	setMenu(if menus.page() == page then nil else page)
end
bind("Craft", { Enum.KeyCode.Tab, Enum.KeyCode.ButtonY }, function() toggle("craft") end)
bind("Skills", { Enum.KeyCode.K }, function() toggle("skills") end)
bind("Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, function() usePress(true) end, function() usePress(false) end)
bind("Reload", { Enum.KeyCode.R, Enum.KeyCode.ButtonL1 }, function()
	if free() then
		if focusVehicle then
			if state.belt[state.held] then
				hands.play("work")
			end
			send("vehicle", "refuel", focusVehicle)
		elseif builder and builder.active() then
			builder.rotate()
		else
			hands.reload()
		end
	end
end)
bind("VehicleTrunk", { Enum.KeyCode.T }, function()
	vehicleAct("trunk")
end)
bind("VehiclePack", { Enum.KeyCode.P }, function()
	vehicleAct("pack")
end)
bind("VehicleRepair", { Enum.KeyCode.V }, function()
	vehicleAct("repair")
end)
bind("GyroClimb", { Enum.KeyCode.E }, function()
	if free() and state.driving and state.driving.flying then
		send("vehicle", "climb", 1)
	end
end, function()
	if state.driving and state.driving.flying then
		send("vehicle", "climb", 0)
	end
end)
bind("GyroDescend", { Enum.KeyCode.Q }, function()
	if free() and state.driving and state.driving.flying then
		send("vehicle", "climb", -1)
	end
end, function()
	if state.driving and state.driving.flying then
		send("vehicle", "climb", 0)
	end
end)
bind("Headlights", { Enum.KeyCode.F }, lights)
bind("Drop", { Enum.KeyCode.G }, function()
	if free() and not atWheel() then
		send("drop", "belt", state.held)
	end
end)
bind("Swing", { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 }, primary, function() hands.press(false) end)
bind("Aim", { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 }, function() secondary(true) end, function() hands.aim(false) end)
bind("Sprint", { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 }, function() sprint(true) end, function() sprint(false) end)
bind("CrouchToggle", { Enum.KeyCode.C, Enum.KeyCode.ButtonR3 }, crouch)
bind("CrouchHold", { Enum.KeyCode.LeftControl }, function()
	if free() then
		send("crouch", true)
	end
end, function()
	send("crouch", false)
end)
bind("Horde", { Enum.KeyCode.H }, function() setHorde(not state.horde) end)
bind("DevPanel", { Enum.KeyCode.F2 }, function()
	if state.isAdmin then
		setAdmin(not state.adminOpen)
	end
end)
bind("WorldMap", { Enum.KeyCode.M }, function()
	setMap(not state.mapOpen)
end)
bind("MainMenu", { Enum.KeyCode.L }, toMenu) -- the mouse is locked while looking around, so the button alone cannot be reached
local backDown = 0 -- when B went down with nothing open; holding it goes to the main menu
bind("Back", { Enum.KeyCode.ButtonB }, function()
	if free() then
		local mine = os.clock()
		backDown = mine
		task.delay(0.8, function()
			if backDown == mine and free() then
				backDown = 0
				toMenu()
			end
		end)
	elseif state.mapOpen then
		setMap(false)
	elseif state.adminOpen then
		setAdmin(false)
	elseif state.traderOpen then
		setTrader(nil)
	elseif not menus.back() then
		setMenu(nil)
	end
end, function()
	backDown = 0
end)
for place, code in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine, Enum.KeyCode.Zero } do
	bind(`Hold{place}`, { code }, function() hold(place) end)
end
local function cycle(by: number)
	hold((state.held - 1 + by) % Items.BELT + 1)
end
-- On a controller. While a page is open the same buttons move around that page.
for name, pad in {
	NextItem = { Enum.KeyCode.ButtonR1, function() cycle(1) end }, PadRight = { Enum.KeyCode.DPadRight, function() cycle(1) end }, PadLeft = { Enum.KeyCode.DPadLeft, function() cycle(-1) end },
	PadMap = { Enum.KeyCode.DPadUp, function() setMap(true) end },
} :: { [string]: { any } } do
	bind(name, { pad[1] }, function()
		if free() then
			pad[2]()
		end
	end)
end
local padDown = 0 -- when the vehicle button went down; a tap opens the trunk, holding it packs the vehicle up
bind("PadVehicle", { Enum.KeyCode.DPadDown }, function()
	if not free() then
		return
	elseif state.driving then
		return lights()
	end
	local mine = os.clock()
	padDown = mine
	task.delay(0.6, function()
		if padDown == mine then
			padDown = 0
			vehicleAct("pack")
		end
	end)
end, function()
	if padDown > 0 then
		padDown = 0
		vehicleAct("trunk")
	end
end)
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and not state.lobby and free() then
		cycle(if input.Position.Z > 0 then -1 else 1)
	end
end)

for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
	StarterGui:SetCoreGuiEnabled(kind, false)
end

-- FROM THE SERVER ----------------------------------------------------------
local function watchHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local function read()
		state.health, state.maxHealth = humanoid.Health, humanoid.MaxHealth
		if hud then -- the first body can arrive before the screens do
			hud.refresh()
		end
	end
	humanoid.HealthChanged:Connect(read)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(read)
	read()
end
local function play(name: string)
	if state.belt[state.held] then
		hands.play(name)
	end
end
digs = DigPreview.new(state, { send = send, play = play })
hands = Hands.new(state, {
	digs = digs,
	send = send,
	say = say,
	struck = struck,
	aimed = function(amount: number, optic: string?)
		if hud then
			hud.aim(amount, optic)
		end
	end,
	changed = function()
		if hud then
			hud.refresh()
		end
	end,
})
builder = BuildPreview.new(state, {
	play = play,
	send = send,
	say = say,
})
local HEAR: { [string]: (...any) -> () } = {
	bag = function(belt, bag, queue)
		Items.unpack(belt, state.belt)
		Items.unpack(bag, state.bag)
		table.clear(state.queue)
		table.move(queue, 1, #queue, 1, state.queue)
		hud.refresh()
		menus.refresh()
		if traderUI then
			traderUI.refresh()
		end
	end,
	loot = function(name, inside)
		if not opened then
			return
		end
		state.lootName = name
		Items.unpack(inside, state.loot)
		if menus.page() == "loot" then
			menus.refresh()
		else
			setMenu("loot")
		end
	end,
	shut = function()
		if menus.page() == "loot" then
			setMenu(nil)
		end
	end,
	pickup = function(id, n)
		task.defer(function() -- after the new bag has arrived, so the total is right
			hud.pickup(id, n)
		end)
		Sounds.play("grab", camera)
	end,
	playing = function()
		state.inside = true
		state.entering, state.lobbyNote = false, nil
		setLobby(false)
	end,
	refused = function(why: string)
		state.entering, state.lobbyNote = false, why
		lobby.refresh()
	end,
	say = say,
	used = function(id) Sounds.play(if Items.ALL[id].food or Items.ALL[id].water == 35 then "drink" else "cloth", camera) end,
	reload = function(seconds) hands.reloading(seconds) end,
	shot = function(character, id) hands.shot(character, id) end,
	broke = Hands.broke,
	zHit = function(zName: string, hp: number, maxHp: number, headshot: boolean, killed: boolean, sneak: boolean?)
		if hud then
			hud.hit(headshot or sneak == true)
			hud.struck(zName, hp, maxHp, true, headshot, sneak)
			if killed then
				local label = if sneak and headshot then `2.5x SNEAK CRIT — {zName} DOWN` elseif sneak then `2.5x SNEAK — {zName} DOWN` elseif headshot then `CRIT — {zName} DOWN` else `{zName} DOWN`
				hud.say(label, if sneak then Color3.fromRGB(84, 232, 255) elseif headshot then Kit.AMBER else Kit.WHITE)
			end
		end
	end,
	boom = function(pos: Vector3, kind: string)
		Sounds.at(if kind == "fire" then "crash" else "boom", pos)
		Hands.puff(pos, Vector3.yAxis, if kind == "fire" then "metal" else "stone")
		if kind ~= "fire" then
			local att = Instance.new("Attachment")
			att.Position = pos
			att.Parent = workspace.Terrain
			local blast = Instance.new("ParticleEmitter")
			blast.Enabled = false
			blast.Texture = "rbxasset://textures/particles/fire_main.dds"
			blast.Color = ColorSequence.new(Color3.fromRGB(255, 224, 120), Color3.fromRGB(160, 42, 16))
			blast.LightEmission = 1
			blast.Size = NumberSequence.new(3.5, 0.5)
			blast.Lifetime = NumberRange.new(0.25, 0.55)
			blast.Speed = NumberRange.new(18, 42)
			blast.SpreadAngle = Vector2.new(180, 180)
			blast.Parent = att
			blast:Emit(28)
			game:GetService("Debris"):AddItem(att, 1.5)
		end
	end,
	hurt = function(_damage: number, _fromPos: Vector3?)
		if hud then
			hud.hurt()
		end
		Sounds.play("body", camera)
	end,
	held = function(slot: number)
		state.held = slot
		if hud then
			hud.refresh()
		end
	end,
	built = function(pos: Vector3, made: string)
		Hands.puff(pos, Vector3.yAxis, made or "wood")
	end,
	collapsed = function(pos: Vector3, made: string)
		Sounds.at("crash", pos)
		Hands.puff(pos, Vector3.yAxis, made or "wood")
	end,
	bHit = function(name: string, hp: number, maxHp: number)
		if hud then
			hud.hit(false)
			hud.struck(name, hp, maxHp, false, false)
		end
	end,
	face = function(way: Vector3) -- a first-person body looks where the camera does, so the camera has to turn
		state.face = way
	end,
	prog = function(p: any)
		if type(p) == "table" then
			state.prog = p
			if menus then
				menus.refresh()
			end
			if hud then
				hud.refresh()
			end
			if traderUI then
				traderUI.refresh()
			end
		end
	end,
	armor = function(a: any)
		if type(a) == "table" then
			state.armor = a
			if menus then
				menus.refresh()
			end
		end
	end,
	skins = function(owned: { string })
		table.clear(state.skins)
		for _, id in owned do
			state.skins[id] = true
		end
		menus.refresh()
		admin.refresh()
	end,
	trader = function(payload: any)
		if payload then
			setTrader(payload)
		end
	end,
	turretShot = function(pos: Vector3, kind: string?)
		Sounds.at(kind or "pistol", pos)
	end,
	station = function(st: string)
		state.station = st
		setMenu("craft")
		if menus then
			menus.refresh()
		end
	end,
	squad = function(sq: any)
		state.squad = sq
		if menus then
			menus.refresh()
		end
	end,
	hordeRecap = function(stats: any)
		if hud then
			hud.showRecap(stats)
		end
	end,
}

setScene()
applySettings()
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	settle()
	watchHealth(character)
	setTrader(nil) -- whoever died at the counter stands somewhere else now
end)
while camera.ViewportSize.Y < 100 do
	task.wait()
end
build()
Tell.OnClientEvent:Connect(function(what: string, ...)
	HEAR[what](...)
end)
send("sync")
if player.Character then
	watchHealth(player.Character)
end
for _, name in { "Stamina", "Food", "Water" } do
	local function read()
		state[name:lower()] = player:GetAttribute(name) or 100
		hud.refresh()
	end
	player:GetAttributeChangedSignal(name):Connect(read)
	read()
end

local function readPlayerAdminAttrs()
	state.isAdmin = player:GetAttribute("IsAdmin") == true
	state.godMode = player:GetAttribute("GodMode") == true
	state.infAmmo = player:GetAttribute("InfAmmo") == true
	state.speedMult = (player:GetAttribute("SpeedMult") or 1) :: number
	state.kills = (player:GetAttribute("Kills") or 0) :: number
	state.crouching = player:GetAttribute("Crouching") == true
	state.bleed = (player:GetAttribute("Bleed") or 0) :: number
	state.infection = (player:GetAttribute("Infection") or 0) :: number
	state.brokenLeg = (player:GetAttribute("BrokenLeg") or 0) :: number
	state.bruise = (player:GetAttribute("Bruise") or 0) :: number
	state.buffCoffee = (player:GetAttribute("BuffCoffee") or 0) :: number
	state.buffMask = (player:GetAttribute("BuffMask") or 0) :: number
	state.buffSnack = (player:GetAttribute("BuffSnack") or 0) :: number
	state.buffWarm = (player:GetAttribute("BuffWarm") or 0) :: number
	state.buffCool = (player:GetAttribute("BuffCool") or 0) :: number
	state.tempC = (player:GetAttribute("TempC") or state.tempC or 9) :: number
	state.coldRisk = player:GetAttribute("ColdRisk") == true
	state.heatRisk = player:GetAttribute("HeatRisk") == true
	state.chunkHeat = (player:GetAttribute("ChunkHeat") or 0) :: number
	state.questText = (player:GetAttribute("QuestText") or "") :: string
	if hud then
		hud.refresh()
	end
	if admin then
		admin.refresh()
	end
end
for _, attr in { "IsAdmin", "GodMode", "InfAmmo", "SpeedMult", "Kills", "Crouching", "Bleed", "Infection", "BrokenLeg", "Bruise", "BuffCoffee", "BuffMask", "BuffSnack", "BuffWarm", "BuffCool", "TempC", "ColdRisk", "HeatRisk", "ChunkHeat", "QuestText" } do
	player:GetAttributeChangedSignal(attr):Connect(readPlayerAdminAttrs)
end
readPlayerAdminAttrs()

local function readSaveAttrs()
	state.saveState = player:GetAttribute("SaveState") or "new"
	state.savedDay, state.savedHours = player:GetAttribute("SavedDay"), player:GetAttribute("SavedHours")
	state.savedRules = player:GetAttribute("SavedRules")
	lobby.refresh()
end
for what, name in { look = "Look", settings = "Settings" } do
	local function read()
		local text = player:GetAttribute(name)
		if text then
			for key, value in HttpService:JSONDecode(text) do
				state[what][key] = value
			end
			applySettings()
			build()
		end
	end
	player:GetAttributeChangedSignal(name):Connect(read)
	read()
end
player:GetAttributeChangedSignal("SaveTrouble"):Connect(function()
	local before = state.saveTrouble
	state.saveTrouble = player:GetAttribute("SaveTrouble") == true
	if before and not state.saveTrouble then
		say("Saving works again. Your progress is safe", "green")
	end
	if hud then
		hud.refresh()
	end
end)
for _, attr in { "SaveState", "SavedDay", "SavedHours", "SavedRules" } do
	player:GetAttributeChangedSignal(attr):Connect(readSaveAttrs)
end
readSaveAttrs()

local function readServers()
	state.servers = HttpService:JSONDecode(ReplicatedStorage:GetAttribute("Servers") or "{}")
	lobby.refresh()
end
ReplicatedStorage:GetAttributeChangedSignal("Servers"):Connect(readServers)
readServers()

-- They picked this server on the menu of another one, so they go straight in.
local function arrive()
	state.server = ReplicatedStorage:GetAttribute("Server")
	if state.server and not state.entering and not state.inside then
		state.entering, state.lobbyNote = true, "Opening the world..."
		send("play")
	end
	lobby.refresh()
end
ReplicatedStorage:GetAttributeChangedSignal("Server"):Connect(arrive)
arrive()

local function readWorldAttrs()
	state.running = ReplicatedStorage:GetAttribute("WorldRunning") == true
	state.day = (ReplicatedStorage:GetAttribute("Day") or 1) :: number
	state.clockHour = (ReplicatedStorage:GetAttribute("ClockHour") or 9.0) :: number
	state.every = (ReplicatedStorage:GetAttribute("HordeEvery") or 7) :: number
	state.horde = ReplicatedStorage:GetAttribute("Horde") == true
	state.hordeWave = (ReplicatedStorage:GetAttribute("HordeWave") or 0) :: number
	state.hordeWaves = (ReplicatedStorage:GetAttribute("HordeWaves") or 5) :: number
	state.hordeLeft = (ReplicatedStorage:GetAttribute("HordeLeft") or 0) :: number
	state.zombieCount = (ReplicatedStorage:GetAttribute("ZombieCount") or 0) :: number
	state.baseBlocks = (ReplicatedStorage:GetAttribute("BaseBlocks") or 0) :: number
	state.baseSpikes = (ReplicatedStorage:GetAttribute("BaseSpikes") or 0) :: number
	state.autoSpawn = ReplicatedStorage:GetAttribute("AutoSpawn") ~= false
	state.freezeAI = ReplicatedStorage:GetAttribute("FreezeAI") == true
	state.pauseClock = ReplicatedStorage:GetAttribute("PauseClock") == true
	state.weather = (ReplicatedStorage:GetAttribute("Weather") or "clear") :: string

	local hh = math.floor(state.clockHour) % 24
	local mm = math.floor((state.clockHour % 1) * 60)
	state.time = string.format("%02d:%02d", hh, mm)
	if state.horde then
		state.hoursToHorde = 0
	else
		state.hoursToHorde = Rules.hoursToHorde(state.day, state.clockHour, state.every)
	end
	setScene()
	lobby.refresh()
	if hud then
		hud.refresh()
	end
	if menus then
		menus.refresh()
	end
	if admin then
		admin.refresh()
	end
end
for _, attr in { "Day", "ClockHour", "HordeEvery", "Horde", "HordeWave", "HordeWaves", "HordeLeft", "ZombieCount", "BaseBlocks", "BaseSpikes", "AutoSpawn", "FreezeAI", "PauseClock", "WorldRunning", "Weather" } do
	ReplicatedStorage:GetAttributeChangedSignal(attr):Connect(readWorldAttrs)
end
readWorldAttrs()
ZombieFX.start()
Painter.watch()
LobbyZombies.setActive(state.lobby)
task.spawn(AirdropFlight.start)
task.delay(1.5, dim, 1, 1.2)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rebuild)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rebuild)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rebuild)
playerGui.DescendantAdded:Connect(function(added)
	if added.Name == "JumpButton" then
		rebuild()
	end
end)
RunService.PreSimulation:Connect(function(dt)
	local vehicles = workspace:FindFirstChild("Vehicles")
	if vehicles then
		Rolling(vehicles, camera.CFrame.Position, dt)
	end
	local wildlife = workspace:FindFirstChild("Wildlife")
	if wildlife then
		Critters(wildlife, camera.CFrame.Position, dt)
	end
end)
local lookWait = 0
local locWait, skyWait = 0, 0
local lastCityId: string? = "Harlow"
RunService.RenderStepped:Connect(function(dt)
	if state.lobby then
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox's own camera script takes it back when the character loads
		local t = os.clock()
		camera.CFrame = VIEW * CFrame.new(math.sin(t * 0.11) * 1.6, math.sin(t * 0.17) * 0.25, 0) * CFrame.Angles(math.sin(t * 0.13) * 0.006, math.sin(t * 0.09) * 0.02, 0)
	end
	if state.face and not state.lobby and camera.CameraType == Enum.CameraType.Custom then
		camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, state.face)
		state.face = nil
	end
	local look = camera.CFrame.LookVector
	lookWait -= dt
	if lookWait <= 0 then
		lookWait = 0.08
		lookAround()
		menus.step()
	end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if myHum and not state.lobby then
		local seatVeh = if myHum.SeatPart then findVehicle(myHum.SeatPart) else nil
		if seatVeh then
			local prevNull = state.driving == nil
			state.driving = {
				driver = (myHum.SeatPart :: BasePart):IsA("VehicleSeat"),
				name = seatVeh:GetAttribute("VehicleName") or "Vehicle",
				speed = seatVeh:GetAttribute("Speed") or 0,
				fuel = seatVeh:GetAttribute("Fuel") or 0,
				fuelMax = seatVeh:GetAttribute("FuelMax") or 0,
				hp = seatVeh:GetAttribute("Health") or 100,
				maxHp = seatVeh:GetAttribute("MaxHealth") or 100,
				flying = seatVeh:GetAttribute("Flying") == true,
				alt = seatVeh:GetAttribute("Altitude") or 0,
				lights = seatVeh:GetAttribute("Lights") == true,
			}
			if prevNull then
				player.CameraMinZoomDistance = 12
				player.CameraMaxZoomDistance = 18
			end
			if hud then
				hud.refresh()
			end
		elseif state.driving ~= nil then
			state.driving = nil
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = 0.5
			if hud then
				hud.refresh()
			end
		end
		local targetOff = Vector3.new(0, if state.crouching and not state.driving then -1.45 else 0, 0)
		myHum.CameraOffset = myHum.CameraOffset:Lerp(targetOff, math.clamp(dt * 12, 0, 1))
	end
	skyWait += dt
	if skyWait >= 0.1 then
		driftSky(skyWait)
		blow()
		skyWait = 0
	end
	locWait -= dt
	if locWait <= 0 and myRoot then
		locWait = 0.5
		local pName, pSkulls, pTemp, cityId = Town.infoAt(myRoot.Position.X, myRoot.Position.Z)
		local srvTemp = player:GetAttribute("TempC")
		local liveTemp = if type(srvTemp) == "number" then srvTemp else pTemp
		if pName ~= state.place or pSkulls ~= state.skulls or liveTemp ~= state.tempC then
			state.place, state.skulls, state.tempC = pName, pSkulls, liveTemp
			if hud then
				hud.refresh()
			end
		end
		local blows = WEATHER[state.weather]
		local here = if blows and blows.regions[Gen.region(myRoot.Position.X, myRoot.Position.Z)] then state.weather else nil
		if here ~= weatherHere then
			weatherHere, state.weatherHere = here, here
			setScene()
			if hud then
				hud.refresh()
			end
		end
		local town = nil :: any -- shown the way there until they have searched something
		if not cityId and not state.prog.first.search then
			for _, c in Town.CITIES do
				local far = math.round(math.max(math.abs(c.x - myRoot.Position.X), math.abs(c.z - myRoot.Position.Z)) - c.half) -- to its first houses
				if not town or far < town.far then
					town = { name = c.displayName, at = Vector3.new(c.x, c.y, c.z), far = far }
				end
			end
		end
		if hud and (town and town.far) ~= (state.town and state.town.far) then
			state.town = town
			hud.refresh()
		end
		if cityId ~= lastCityId then
			lastCityId = cityId
			if cityId and not state.lobby and hud then
				hud.say(`ENTERING {pName}`, if pSkulls >= 4 then Kit.RED else Kit.AMBER)
			end
		end
	end
	local zBearing = if state.horde and myRoot then ZombieFX.nearestBearing(myRoot.Position) else nil
	local extra: { way: number?, drop: number?, quest: number?, town: number?, bag: number?, squad: number? } = {}
	if myRoot then
		local function bearingTo(target: Vector3): number
			local d = target - myRoot.Position
			return math.deg(math.atan2(d.X, -d.Z)) % 360
		end
		if typeof(state.waypoint) == "Vector3" then
			extra.way = bearingTo(state.waypoint)
		end
		local qPos = player:GetAttribute("QuestPos")
		if typeof(qPos) == "Vector3" then
			extra.quest = bearingTo(qPos)
		end
		local sqPin = player:GetAttribute("SquadPin")
		if typeof(sqPin) == "Vector3" then
			extra.squad = bearingTo(sqPin)
		end
		local bagPos = player:GetAttribute("BagPos")
		if typeof(bagPos) == "Vector3" then
			extra.bag = bearingTo(bagPos)
		end
		if state.town then
			extra.town = bearingTo(state.town.at)
		end
		local rawDrops = ReplicatedStorage:GetAttribute("Airdrops")
		if type(rawDrops) == "string" and #rawDrops > 2 then
			local ok, list = pcall(HttpService.JSONDecode, HttpService, rawDrops)
			if ok and type(list) == "table" then
				local bestD, bestPos = math.huge, nil
				for _, d in list :: { any } do
					local p = Vector3.new(d.x, myRoot.Position.Y, d.z)
					local dist = (p - myRoot.Position).Magnitude
					if dist < bestD then
						bestD, bestPos = dist, p
					end
				end
				if bestPos then
					extra.drop = bearingTo(bestPos)
				end
			end
		end
	end
	if state.mapOpen and worldMap and locWait == 0.5 then
		worldMap.refresh()
	end
	hud.step(dt, math.deg(math.atan2(look.X, -look.Z)) % 360, zBearing, extra, myRoot and myRoot.Position)
end)

-- Lets a test jump to a screen: set Preview to lobby, hud, horde, craft, loot or ready.
player:GetAttributeChangedSignal("Preview"):Connect(function()
	local want = player:GetAttribute("Preview")
	if want then
		if want ~= "lobby" then
			send("play")
		end
		setLobby(want == "lobby")
	end
	if want == "lobby" then
		return
	end
	if want == "hud" or want == "horde" then
		setMenu(nil)
		if (want == "horde") ~= state.horde then
			setHorde(want == "horde")
		end
	elseif want then
		if state.horde then
			setHorde(false)
		end
		setMenu(if want == "ready" then "horde" else want :: string)
	end
end)
