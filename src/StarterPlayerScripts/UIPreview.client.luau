--!strict
-- Runs the UI on its own, with made-up data. No game rules live here.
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
local Data = require(UI:WaitForChild("PreviewData"))
local Hud = require(UI:WaitForChild("Hud"))
local Lobby = require(UI:WaitForChild("Lobby"))
local Menus = require(UI:WaitForChild("Menus"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local state = {
	belt = Data.belt, bag = Data.bag, loot = Data.loot,
	held = 1, horde = false, menuOpen = false,
	health = 82, stamina = 74, food = 61, water = 48,
	day = 6, time = "17:42", hoursToHorde = 28, every = 7,
	lobby = true, rules = Lobby.defaults("rules"), settings = Lobby.defaults("settings"),
}

local hud: any, menus: any, lobby: any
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

local function setMenu(page: string?)
	state.menuOpen = page ~= nil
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

local function hold(place: number)
	state.held = place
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
		use = function() setMenu("loot") end,
		hit = function() hud.say("OUT OF STAMINA", Kit.RED) end,
		reload = function() hud.say("RELOADING", Kit.WHITE) end,
		bag = function() setMenu("craft") end,
		hold = hold,
		toggleHorde = function() setHorde(not state.horde) end,
	})
	menus = Menus.new(roots[2], view, state, {
		close = function() setMenu(nil) end,
		changed = function() hud.refresh() end,
		say = function(words: string, color: Color3) hud.say(words, color) end,
		pickup = function(id: string, n: number) hud.pickup(id, n) end,
	})
	lobby = Lobby.new(roots[3], view, state, {
		play = function(rules: any?) setLobby(false, rules) end,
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

local keys = Kit.new("InputContext", { Name = "UIPreviewKeys" }, script)
local function bind(name: string, codes: { Enum.KeyCode }, run: () -> ())
	local action = Kit.new("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, keys)
	for _, code in codes do
		Kit.new("InputBinding", { KeyCode = code }, action)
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
bind("Loot", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, function() toggle("loot") end)
bind("Horde", { Enum.KeyCode.H }, function() setHorde(not state.horde) end)
bind("Back", { Enum.KeyCode.ButtonB }, function() setMenu(nil) end)
for place, code in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine, Enum.KeyCode.Zero } do
	bind(`Hold{place}`, { code }, function() hold(place) end)
end

for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
	StarterGui:SetCoreGuiEnabled(kind, false)
end

setScene()
applySettings()
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	settle()
end)
while camera.ViewportSize.Y < 100 do
	task.wait()
end
build()
task.delay(1.5, dim, 1, 1.2)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rebuild)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rebuild)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rebuild)
playerGui.DescendantAdded:Connect(function(added)
	if added.Name == "JumpButton" then
		rebuild()
	end
end)
RunService.RenderStepped:Connect(function(dt)
	if state.lobby then
		camera.CameraType = Enum.CameraType.Scriptable -- Roblox's own camera script takes it back when the character loads
		local t = os.clock()
		camera.CFrame = VIEW * CFrame.new(math.sin(t * 0.11) * 1.6, math.sin(t * 0.17) * 0.25, 0) * CFrame.Angles(math.sin(t * 0.13) * 0.006, math.sin(t * 0.09) * 0.02, 0)
	end
	local look = camera.CFrame.LookVector
	hud.step(dt, math.deg(math.atan2(look.X, -look.Z)) % 360)
end)

-- Lets a test jump to a screen: set Preview to lobby, hud, horde, craft, loot or ready.
player:GetAttributeChangedSignal("Preview"):Connect(function()
	local want = player:GetAttribute("Preview")
	if want then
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
