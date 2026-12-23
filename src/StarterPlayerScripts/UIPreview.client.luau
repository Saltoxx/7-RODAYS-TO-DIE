--!strict
-- Runs the UI on its own, with made-up data. No game rules live here.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Data = require(UI:WaitForChild("PreviewData"))
local Hud = require(UI:WaitForChild("Hud"))
local Menus = require(UI:WaitForChild("Menus"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local state = {
	belt = Data.belt, bag = Data.bag, loot = Data.loot,
	held = 1, horde = false, menuOpen = false,
	health = 82, stamina = 74, food = 61, water = 48,
	day = 6, time = "17:42", hoursToHorde = 28,
}

local hud: any, menus: any
local screens: { ScreenGui } = {}

-- Horde night recolours the place's own light; day puts it back.
local sky = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local day = {
	ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient,
	Color = sky.Color, Decay = sky.Decay,
}
local function setScene()
	Lighting.ClockTime = if state.horde then 0 else day.ClockTime
	Lighting.Brightness = if state.horde then 1.6 else day.Brightness
	Lighting.OutdoorAmbient = if state.horde then Color3.fromRGB(128, 70, 62) else day.OutdoorAmbient
	sky.Color = if state.horde then Color3.fromRGB(110, 26, 20) else day.Color
	sky.Decay = if state.horde then Color3.fromRGB(60, 10, 8) else day.Decay
end

-- First person, as the game will be played. A visible Modal button is what frees the mouse for menus.
player.CameraMinZoomDistance = 0.5
player.CameraMaxZoomDistance = 0.5
local freeMouse: TextButton

local function setMenu(page: string?)
	state.menuOpen = page ~= nil
	freeMouse.Visible = state.menuOpen
	if page then
		menus.open(page)
	elseif menus.page() then
		menus.close()
	end
	hud.setHidden(state.menuOpen)
	player:SetAttribute("Page", page)
end

local function setHorde(on: boolean)
	state.horde = on
	state.day = if on then 7 else 6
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

local function build()
	local page = if menus then menus.page() else nil
	for _, gui in screens do
		gui:Destroy()
	end
	screens = {}

	local roots: { Frame } = {}
	local scale, view
	for order, name in { "HUD", "Menu" } do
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
	action.Pressed:Connect(run)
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
while camera.ViewportSize.Y < 100 do
	task.wait()
end
build()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rebuild)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rebuild)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(rebuild)
playerGui.DescendantAdded:Connect(function(added)
	if added.Name == "JumpButton" then
		rebuild()
	end
end)
RunService.RenderStepped:Connect(function(dt)
	local look = camera.CFrame.LookVector
	hud.step(dt, math.deg(math.atan2(look.X, -look.Z)) % 360)
end)

-- Lets a test jump to a screen: set Preview to hud, horde, craft, loot or ready.
player:GetAttributeChangedSignal("Preview"):Connect(function()
	local want = player:GetAttribute("Preview")
	if want == "hud" or want == "horde" then
		setMenu(nil)
		setHorde(want == "horde")
	elseif want then
		setHorde(false)
		setMenu(if want == "ready" then "horde" else want :: string)
	end
end)
