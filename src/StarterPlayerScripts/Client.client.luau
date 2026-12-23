--!strict
-- Starts the screens and hands on this player's device, and keeps them in step with the server.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Game = ReplicatedStorage:WaitForChild("Game")
local Items = require(Game:WaitForChild("Items"))
local Hands = require(Game:WaitForChild("Hands"))
local Sounds = require(Game:WaitForChild("Sounds"))
local Act = ReplicatedStorage:WaitForChild("Act") :: RemoteEvent
local Tell = ReplicatedStorage:WaitForChild("Tell") :: RemoteEvent
local Hud = require(UI:WaitForChild("Hud"))
local Lobby = require(UI:WaitForChild("Lobby"))
local Menus = require(UI:WaitForChild("Menus"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local state = {
	belt = {}, bag = {}, loot = {}, lootName = nil, queue = {}, -- the server's, copied here
	held = 1, horde = false, menuOpen = false,
	health = 100, stamina = 100, food = 80, water = 80,
	day = 6, time = "17:42", hoursToHorde = 28, every = 7,
	lobby = true, rules = Lobby.defaults("rules"), settings = Lobby.defaults("settings"),
}

local hud: any, menus: any, lobby: any
local hands: any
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

-- Each scene recolours the place's own light; anything a scene leaves out goes back to the place's daytime value.
local sky = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local grade = Lighting:WaitForChild("Grade") :: ColorCorrectionEffect
local rgb = Color3.fromRGB
local SCENES: { [string]: { [Instance]: { [string]: any } } } = {
	day = {},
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
local day: { [Instance]: { [string]: any } } = {}
for _, scene in SCENES do
	for object, values in scene do
		day[object] = day[object] or {}
		for name in values do
			day[object][name] = (object :: any)[name]
		end
	end
end
local function setScene()
	local scene = SCENES[if state.lobby then "lobby" elseif state.horde then "horde" else "day"]
	for object, values in day do
		for name, value in values do
			local own = scene[object]
			;(object :: any)[name] = if own and own[name] ~= nil then own[name] else value
		end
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
	camera.CameraType = if state.lobby then Enum.CameraType.Scriptable else Enum.CameraType.Custom
	camera.FieldOfView = if state.lobby then 62 else state.settings.fov
end

-- blender/cut_intro.py makes this song: its opening plays once, then the loop region repeats without a seam.
local MUSIC_ID = 0 -- the uploaded HarlowMenuMusic.ogg; 0 keeps the menu silent
local music = Kit.new("Sound", { Name = "MenuMusic", SoundId = if MUSIC_ID > 0 then `rbxassetid://{MUSIC_ID}` else "", Volume = 0, Looped = true, PlaybackRegionsEnabled = true, LoopRegion = NumberRange.new(57.132, 183.8) }, game:GetService("SoundService"))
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
local function setMenu(page: string?)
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
		send("sprint", false)
	end
	freeMouse.Visible = state.menuOpen or state.lobby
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
local function setLobby(on: boolean, rules: any?)
	if moving or state.lobby == on then
		return
	end
	moving = true
	dim(0, 0.45)
	state.lobby = on
	playMusic(2.5)
	if rules then -- a new world opens on the first morning
		state.day, state.time, state.every, state.hoursToHorde = 1, "07:00", rules.every, rules.every * 24 - 9
	end
	settle()
	setScene()
	setMenu(nil)
	build()
	GuiService.SelectedObject = nil
	dim(1, 0.8)
	moving = false
end

local function setHorde(on: boolean)
	state.horde = on
	state.day, state.every = if on then 7 else 6, 7
	state.time = if on then "23:06" else "17:42"
	state.hoursToHorde = if on then 0 else 28
	setScene()
	hud.refresh()
	menus.refresh()
end

-- LOOKING AT THINGS ------------------------------------------------------
local REACH = 9
local focus: Instance?, focusIs: any = nil, nil
local function lookAround()
	local character = player.Character
	local thing, def = nil, nil
	if character and not state.lobby and not state.menuOpen then
		local params = RaycastParams.new()
		local ignore: { Instance } = { character }
		local vm = workspace:FindFirstChild("_Viewmodel")
		if vm then
			table.insert(ignore, vm)
		end
		params.FilterDescendantsInstances = ignore
		local eye = camera.CFrame
		local hit = workspace:Raycast(eye.Position, eye.LookVector * REACH, params)
		thing, def = Items.thing(hit and hit.Instance)
		if not def or not (def.take or def.loot) then -- small things are easy to miss by a finger
			hit = workspace:Spherecast(eye.Position, 0.45, eye.LookVector * REACH, params)
			thing, def = Items.thing(hit and hit.Instance)
		end
	end
	if not def or not (def.take or def.loot) then
		thing, def = nil, nil
	end
	focus, focusIs = thing, def
	if def and def.take then
		hud.look(`Take {def.name}`, if def.take[2] > 1 then `{def.take[2]} of them` else nil)
	elseif def and thing then
		local note = if thing:GetAttribute("Empty") then "Empty" elseif thing:GetAttribute("Searched") then "Searched" else nil
		hud.look(`Search {def.name}`, note)
	else
		hud.look(nil)
	end
end
local function use()
	if state.menuOpen then
		setMenu(nil)
	elseif focus and focusIs.take then
		send("take", focus)
	elseif focus then
		opened = focus
		send("open", focus)
		Sounds.play("open", camera)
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

local function hold(place: number)
	if state.menuOpen then
		menus.belt(place)
		return
	end
	state.held = place
	send("hold", place)
	hud.refresh()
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
	for order, name in { "HUD", "Menu", "Lobby" } do
		local gui = Kit.new("ScreenGui", {
			Name = name, DisplayOrder = order * 10, ResetOnSpawn = false,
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
			w = space.X / scale, h = space.Y / scale, compact = compact, touch = touch,
			topLeft = math.max(0, free.Min.X - gui.AbsolutePosition.X) / scale,
			topRight = math.min(space.X, free.Max.X - gui.AbsolutePosition.X) / scale,
		}
	end

	freeMouse = Kit.new("TextButton", { Name = "FreeMouse", Text = "", Modal = true, Selectable = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Visible = false }, roots[2])

	hud = Hud.new(roots[1], view, state, {
		use = function() use() end,
		hit = function() hands.press(true) hands.press(false) end,
		reload = function() hands.reload() end,
		aim = function() hands.aim(not hands.isAiming()) end,
		bag = function() setMenu("craft") end,
		hold = hold,
		toggleHorde = function() setHorde(not state.horde) end,
	})
	menus = Menus.new(roots[2], view, state, {
		close = function() setMenu(nil) end,
		changed = function() hud.refresh() end,
		say = say,
		send = send,
	})
	lobby = Lobby.new(roots[3], view, state, {
		play = function(rules: any?)
			send("play")
			setLobby(false, rules)
		end,
		settings = applySettings,
	})
	screens[1].Enabled, screens[3].Enabled = not state.lobby, state.lobby
	hud.refresh()
	task.defer(function()
		hud.placeTouch(jumpRect(roots[1], scale))
	end)
	setMenu(page)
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
bind("Craft", { Enum.KeyCode.Tab, Enum.KeyCode.C, Enum.KeyCode.ButtonY }, function() toggle("craft") end)
bind("Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, use)
bind("Reload", { Enum.KeyCode.R, Enum.KeyCode.ButtonL1 }, function() hands.reload() end)
bind("Drop", { Enum.KeyCode.G }, function()
	if not state.menuOpen then
		send("drop", "belt", state.held)
	end
end)
bind("Swing", { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 }, function()
	if not state.menuOpen then
		hands.press(true)
	end
end, function() hands.press(false) end)
bind("Aim", { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 }, function() hands.aim(not state.menuOpen) end, function() hands.aim(false) end)
bind("Sprint", { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 }, function() send("sprint", true) end, function() send("sprint", false) end)
bind("Horde", { Enum.KeyCode.H }, function() setHorde(not state.horde) end)
bind("Back", { Enum.KeyCode.ButtonB }, function() setMenu(nil) end)
for place, code in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine, Enum.KeyCode.Zero } do
	bind(`Hold{place}`, { code }, function() hold(place) end)
end
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and not state.lobby and not state.menuOpen then
		local dir = if input.Position.Z > 0 then -1 else 1
		hold((state.held - 1 + dir) % Items.BELT + 1)
	end
end)

for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
	StarterGui:SetCoreGuiEnabled(kind, false)
end

-- FROM THE SERVER ----------------------------------------------------------
local function watchHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local function read()
		state.health = humanoid.Health / humanoid.MaxHealth * 100
		if hud then -- the first body can arrive before the screens do
			hud.refresh()
		end
	end
	humanoid.HealthChanged:Connect(read)
	read()
end
hands = Hands.new(state, {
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
local HEAR: { [string]: (...any) -> () } = {
	bag = function(belt, bag, queue)
		Items.unpack(belt, state.belt)
		Items.unpack(bag, state.bag)
		table.clear(state.queue)
		table.move(queue, 1, #queue, 1, state.queue)
		hud.refresh()
		menus.refresh()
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
	say = say,
	used = function(id) Sounds.play(if Items.ALL[id].food or Items.ALL[id].water == 35 then "drink" else "cloth", camera) end,
	reload = function(seconds) hands.reloading(seconds) end,
	shot = function(character, id) hands.shot(character, id) end,
	broke = Hands.broke,
}

setScene()
applySettings()
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	settle()
	watchHealth(character)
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
task.delay(1.5, dim, 1, 1.2)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rebuild)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rebuild)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rebuild)
playerGui.DescendantAdded:Connect(function(added)
	if added.Name == "JumpButton" then
		rebuild()
	end
end)
local lookWait = 0
RunService.RenderStepped:Connect(function(dt)
	if state.lobby then
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox's own camera script takes it back when the character loads
		local t = os.clock()
		camera.CFrame = VIEW * CFrame.new(math.sin(t * 0.11) * 1.6, math.sin(t * 0.17) * 0.25, 0) * CFrame.Angles(math.sin(t * 0.13) * 0.006, math.sin(t * 0.09) * 0.02, 0)
	end
	local look = camera.CFrame.LookVector
	lookWait -= dt
	if lookWait <= 0 then
		lookWait = 0.08
		lookAround()
		menus.step()
	end
	hud.step(dt, math.deg(math.atan2(look.X, -look.Z)) % 360)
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
		setHorde(want == "horde")
	elseif want then
		setHorde(false)
		setMenu(if want == "ready" then "horde" else want :: string)
	end
end)
