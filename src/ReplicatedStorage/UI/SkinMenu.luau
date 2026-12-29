--!strict
-- The skin window: one item to turn around, and the skins it can wear. Picking one only paints the preview.
-- Nothing changes until the server has agreed to Apply Skin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Cosmetics = ReplicatedStorage:WaitForChild("Cosmetics")
local Registry = require(Cosmetics:WaitForChild("Registry"))
local Painter = require(Cosmetics:WaitForChild("Painter"))

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local DIM = rgb(182, 178, 169)
local KEY, KEY_ON = rgb(38, 38, 37), rgb(104, 104, 102)
local ROW_REST = rgb(54, 52, 49)
local DEFAULT = Registry.DEFAULT
local FOV = 20
local WAIT = 0.6 -- the server takes one change every half second
local HOW = { -- how a skin that is not theirs yet is had
	dev = "Test skin. Not unlocked yet", achievement = "Earned from an achievement", blueprint = "Learned from a blueprint",
	quest = "A quest reward", event = "From a seasonal event", pass = "A battle pass reward", admin = "Given out by the developers",
} :: { [string]: string }

local SkinMenu = {}

local function tone(button: TextButton, color: Color3)
	button:SetAttribute("Rest", color)
	button.BackgroundColor3 = color
end

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

-- What the item is seen wearing: a skin id, or "default".
function SkinMenu.worn(stack: any): string
	return if Registry.shown(stack.skin, stack.id) then stack.skin else DEFAULT
end

-- Its name and colour, for a line in a list.
function SkinMenu.label(stack: any): (string, Color3)
	local skin = Registry.shown(stack.skin, stack.id)
	return if skin then skin.name else Registry.DEFAULT_NAME, if skin then Registry.RARITIES[skin.rarity].color else DIM
end

-- act: send, and closed, which runs when the window goes away.
function SkinMenu.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = math.floor(math.min(view.w - 16, if compact then 700 else 880))
	local H = math.floor(math.min(view.h - (if compact then 10 else 90), 560))
	local HEAD = if compact then 42 else 46
	local RIGHT_W = if compact then 276 else 344
	local LEFT_W = W - RIGHT_W
	local BODY_H = H - HEAD - 2
	local BODY = if compact then 15 else 17
	local INFO = if compact then 78 else 104
	local KEYS = if compact then 48 else 50

	local self = {}
	local uid: string? = nil -- the item in the window; its place in the bag may change under it
	local picked = DEFAULT
	local sure: string? = nil -- what they were asked about: taking off a skin they cannot put back
	local waiting: string? = nil -- what the server was asked for
	local asked, lastSent = 0, 0
	local note: string? = nil
	local model: Model? = nil
	local base, middle, reach = CFrame.identity, Vector3.zero, 1
	local yaw, pitch, zoom = 0, 0, 1
	local conns: { RBXScriptConnection } = {}
	local refresh: () -> ()

	local STOP = Enum.SelectionBehavior.Stop -- a controller stays inside the window
	local screen = new("Frame", {
		Name = "Skins", BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10, Active = true,
		SelectionGroup = true, SelectionBehaviorUp = STOP, SelectionBehaviorDown = STOP, SelectionBehaviorLeft = STOP, SelectionBehaviorRight = STOP,
	}, root)
	local panel = Kit.panel(screen, math.floor((view.w - W) / 2), math.floor((view.h - H) / 2), W, H, "", "look", HEAD)
	panel.title.TextSize = 23
	panel.title.Size = UDim2.new(1, -44 - HEAD, 1, -1)
	panel.title.TextTruncate = Enum.TextTruncate.AtEnd
	local closeKey = Kit.button(panel.head, W - HEAD, 0, HEAD, HEAD, function() self.close() end)
	closeKey.Name = "Close"
	tone(closeKey, Kit.INK)
	Kit.edge(closeKey)
	Kit.glyph(closeKey, "close", (HEAD - 20) / 2, (HEAD - 20) / 2, 20)

	-- PREVIEW ---------------------------------------------------------------
	local stage = new("Frame", { Name = "Stage", Size = UDim2.fromOffset(LEFT_W, BODY_H - INFO), BackgroundColor3 = rgb(64, 64, 62), BackgroundTransparency = 0.25, Active = true, ClipsDescendants = true }, panel.body)
	Kit.edge(stage)
	local preview: ViewportFrame = ItemModels.new(stage, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1))
	preview.Name = "Preview"
	local camera = new("Camera", { FieldOfView = FOV }, preview)
	preview.CurrentCamera = camera

	local function pose()
		if not model then
			return
		end
		-- turned about its middle; the light stays where it is
		model:PivotTo(CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), 0) * CFrame.new(-middle) * base)
		local wide = LEFT_W / (BODY_H - INFO)
		local far = reach / math.tan(math.rad(FOV / 2)) / math.clamp(wide, 1, 1.45) * 1.04 / zoom
		camera.CFrame = CFrame.new(0, 0, math.max(far, reach * 1.1))
	end
	local function zoomBy(by: number)
		zoom = math.clamp(zoom * by, 0.6, 3)
		pose()
	end
	local function turn(x: number, y: number)
		yaw = (yaw + x) % 360
		pitch = math.clamp(pitch + y, -80, 80)
		pose()
	end

	local ZOOM = if compact then 42 else 38
	for i, by in { 1.25, 1 / 1.25 } do
		local button = Kit.button(stage, LEFT_W - ZOOM - 8, 8 + (i - 1) * (ZOOM + 5), ZOOM, ZOOM, function() zoomBy(by) end)
		button.Name = if i == 1 then "ZoomIn" else "ZoomOut"
		button.ZIndex = 4
		Kit.edge(button)
		text(button, if i == 1 then "+" else "-", 28, { Size = UDim2.new(1, 0, 1, -2), TextXAlignment = CENTER })
	end
	text(stage, if view.touch then "Drag to turn. Pinch to zoom" elseif view.pad then "Right stick to turn" else "Drag to turn. Scroll to zoom", BODY - 2, {
		Body = true, Position = UDim2.new(0, 12, 1, -26), Size = UDim2.new(1, -24, 0, 20), TextColor3 = DIM, ZIndex = 3,
	})

	local info = new("Frame", { Position = UDim2.fromOffset(0, BODY_H - INFO), Size = UDim2.fromOffset(LEFT_W, INFO), BackgroundTransparency = 0.45 }, panel.body)
	local title = text(info, "", if compact then 21 else 25, { Name = "SkinName", Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 28), TextTruncate = Enum.TextTruncate.AtEnd })
	local about = text(info, "", BODY, { Name = "About", Body = true, Position = UDim2.fromOffset(12, 33), Size = UDim2.new(1, -24, 1, -36), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })

	-- LIST ------------------------------------------------------------------
	local ROW = if compact then 54 else 56
	local keysY = BODY_H - KEYS * 2
	local list = new("ScrollingFrame", {
		Name = "List", Position = UDim2.fromOffset(LEFT_W + 1, 0), Size = UDim2.fromOffset(RIGHT_W - 1, keysY - 1), CanvasSize = UDim2.new(),
		BackgroundTransparency = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = DIM, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
	}, panel.body)
	local rows: { [string]: any } = {}

	local function wide(y: number, name: string, press: () -> ()): (TextButton, TextLabel)
		local button = Kit.button(panel.body, LEFT_W + 1, y, RIGHT_W - 1, KEYS, press)
		button.Name = name
		Kit.edge(button)
		return button, text(button, "", 22, { Size = UDim2.new(1, 0, 1, -1), TextXAlignment = CENTER })
	end

	-- The item as it is now, and where it is.
	local function find(): (any?, string?, number?)
		for which, store in { bag = state.bag, belt = state.belt } do
			for place, stack in store do
				if uid and stack.uid == uid then
					return stack, which, place
				end
			end
		end
		return nil, nil, nil
	end
	local function owned(id: string): boolean
		return id == DEFAULT or state.skins[id] == true
	end

	local function ask(id: string)
		local stack = find()
		if not stack or waiting or not owned(id) or SkinMenu.worn(stack) == id then
			return
		end
		if not owned(SkinMenu.worn(stack)) and sure ~= id then
			sure = id
			return refresh()
		end
		sure, note, waiting = nil, nil, id
		asked += 1
		local mine = asked
		task.delay(math.max(0, lastSent + WAIT - os.clock()), function()
			local _, which, place = find() -- it may have been moved meanwhile
			if asked == mine and which then
				lastSent = os.clock()
				act.send("skin", which, place, uid, id)
			end
		end)
		task.delay(4, function()
			if asked == mine and waiting then
				waiting, note = nil, "That did not go through. Try again"
				refresh()
			end
		end)
		refresh()
	end

	local applyKey, applyText = wide(keysY, "Apply", function() ask(picked) end)
	local defaultKey, defaultText = wide(keysY + KEYS, "RestoreDefault", function()
		picked = DEFAULT
		ask(DEFAULT)
		refresh()
	end)

	local function pick(id: string)
		picked, sure, note = id, nil, nil
		refresh()
	end

	local function fill(stack: any)
		list:ClearAllChildren()
		table.clear(rows)
		list.CanvasPosition = Vector2.zero
		local ids = Registry.list(stack.id, state.isAdmin or RunService:IsStudio())
		table.insert(ids, 1, DEFAULT)
		for i, id in ids do
			local skin = Registry.ALL[id]
			local rarity = if skin then Registry.RARITIES[skin.rarity] else Registry.RARITIES.Common
			local row = Kit.button(list, 0, (i - 1) * ROW, RIGHT_W - 1, ROW, function() pick(id) end)
			row.Name = id
			Kit.edge(row)
			new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = rarity.color, ZIndex = 3 }, row)
			local cell = new("Frame", { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, ROW + 4, 1, 0), BackgroundColor3 = rgb(20, 20, 19), BackgroundTransparency = 0.45 }, row)
			if skin and skin.thumb then
				new("ImageLabel", { Image = skin.thumb, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ROW - 6, ROW - 6) }, cell)
			else
				local small = ItemModels.new(cell, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(ROW - 6, ROW - 6))
				ItemModels.show(small, stack.id)
				Painter.paint(small, stack.id, id)
			end
			local label = text(row, if skin then skin.name else Registry.DEFAULT_NAME, 20, { Position = UDim2.fromOffset(ROW + 18, 5), Size = UDim2.new(1, -ROW - 60, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd })
			text(row, if skin then skin.rarity else "As it was made", BODY - 2, { Body = true, Position = UDim2.fromOffset(ROW + 18, 29), Size = UDim2.fromOffset(100, 18), TextColor3 = if skin then rarity.color else DIM })
			local status = text(row, "", BODY - 2, { Name = "Status", Body = true, Position = UDim2.new(1, -112, 0, 29), Size = UDim2.fromOffset(98, 18), TextXAlignment = RIGHT })
			local lock = Kit.glyph(row, "lock", RIGHT_W - 36, 8, 18, DIM, ROW_REST)
			local check = Kit.glyph(row, "check", RIGHT_W - 36, 8, 18, Kit.GREEN, ROW_REST)
			rows[id] = { button = row, label = label, status = status, lock = lock, check = check }
		end
		list.CanvasSize = UDim2.fromOffset(0, #ids * ROW)
	end

	function refresh()
		if not screen.Visible then
			return
		end
		local stack = find()
		if not stack then -- dropped, stored or lost while the window was open
			return self.close()
		end
		local worn = SkinMenu.worn(stack)
		if waiting and waiting == worn then
			waiting = nil
		end
		for id, row in rows do
			local on, have = id == worn, owned(id)
			tone(row.button, if id == picked then KEY_ON else ROW_REST)
			row.button.BackgroundTransparency = if id == picked then 0.1 else 0.45
			row.label.TextColor3 = if have or on then Kit.WHITE else DIM
			row.status.Text = if on then "EQUIPPED" elseif have then "OWNED" else "LOCKED"
			row.status.TextColor3 = if on then Kit.GREEN elseif have then Kit.WHITE else DIM
			row.lock.Visible, row.check.Visible = not have and not on, on
		end
		if model then
			Painter.paint(model, stack.id, picked)
		end

		local skin = Registry.ALL[picked]
		title.Text = if skin then `{skin.name}  <font color="{hex(Registry.RARITIES[skin.rarity].color)}">{skin.rarity}</font>` else Registry.DEFAULT_NAME
		local words, color = if skin then skin.text else "The way it was made.", Kit.WHITE
		if note then
			words, color = note :: string, Kit.AMBER
		elseif sure then
			words, color = `You don't own {SkinMenu.label(stack)}. Once it is off, you can't put it back. Press again to go ahead.`, Kit.AMBER
		elseif not owned(picked) then
			words, color = `{words}\n{HOW[skin.unlock.kind] or "Not unlocked yet"}.`, DIM
		end
		about.Text, about.TextColor3 = words, color

		local able = not waiting and owned(picked) and picked ~= worn
		applyText.Text = if waiting then "APPLYING..." elseif picked == worn then "EQUIPPED" elseif not owned(picked) then "LOCKED" elseif sure == picked then "APPLY ANYWAY" else "APPLY SKIN"
		applyText.TextColor3 = if able then Kit.WHITE else DIM
		tone(applyKey, if able then Kit.ACTION else KEY)
		local bare = worn == DEFAULT
		defaultText.Text = "RESTORE DEFAULT"
		defaultText.TextColor3 = if bare or waiting then DIM else Kit.WHITE
		tone(defaultKey, KEY)
	end
	self.refresh = refresh

	-- TURNING ---------------------------------------------------------------
	local function listen()
		local drag: InputObject? = nil
		local at, pinched, stick = Vector3.zero, 1, Vector2.zero
		local function on(signal: any, run: (...any) -> ())
			table.insert(conns, signal:Connect(run))
		end
		on(stage.InputBegan, function(input: InputObject)
			if not drag and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				drag, at = input, input.Position
			end
		end)
		on(stage.InputChanged, function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				zoomBy(1.12 ^ input.Position.Z)
			end
		end)
		on(stage.TouchPinch, function(_, scale: number, _, phase: Enum.UserInputState)
			drag = nil
			if phase == Enum.UserInputState.Change then
				zoomBy(scale / pinched)
			end
			pinched = if phase == Enum.UserInputState.Change then scale else 1
		end)
		on(UserInputService.InputChanged, function(input: InputObject)
			if drag and (input == drag or drag.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
				local by = input.Position - at
				at = input.Position
				turn(by.X * 0.5, by.Y * 0.5)
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
				stick = if input.Position.Magnitude > 0.2 then Vector2.new(input.Position.X, -input.Position.Y) else Vector2.zero
			end
		end)
		on(UserInputService.InputEnded, function(input: InputObject)
			if drag and (input == drag or input.UserInputType == drag.UserInputType) then
				drag = nil
			end
		end)
		on(RunService.PreRender, function(dt: number)
			if stick ~= Vector2.zero then
				turn(stick.X * 160 * dt, stick.Y * 110 * dt)
			end
		end)
	end
	local function deafen()
		for _, conn in conns do
			conn:Disconnect()
		end
		table.clear(conns)
	end
	screen.Destroying:Connect(deafen)

	-- OPENING ---------------------------------------------------------------
	function self.open(id: string): boolean
		uid = id
		local stack = find()
		if not stack or not Registry.supports(stack.id) then
			uid = nil
			return false
		end
		picked, sure, note, waiting = SkinMenu.worn(stack), nil, nil, nil
		yaw, pitch, zoom = 0, 0, 1
		panel.title.Text = Items.ALL[stack.id].name
		ItemModels.show(preview, nil)
		ItemModels.show(preview, stack.id)
		model = preview:FindFirstChildOfClass("Model")
		preview:FindFirstChildOfClass("Camera"):Destroy() -- the slot picture's own
		camera = new("Camera", { FieldOfView = FOV }, preview)
		preview.CurrentCamera = camera
		local size
		base = (model :: Model):GetPivot()
		local box: CFrame
		box, size = (model :: Model):GetBoundingBox()
		middle, reach = box.Position, size.Magnitude / 2
		fill(stack)
		screen.Visible = true
		state.skinning = id -- so that it comes back if the screen is built again
		deafen()
		listen()
		pose()
		refresh()
		return true
	end

	function self.close()
		if not screen.Visible then
			return
		end
		screen.Visible = false
		state.skinning, uid, model, waiting = nil, nil, nil, nil
		asked += 1
		deafen()
		ItemModels.show(preview, nil)
		list:ClearAllChildren()
		table.clear(rows)
		act.closed()
	end

	function self.isOpen(): boolean
		return screen.Visible
	end

	-- For a controller, which has no pointer.
	function self.first(): GuiObject?
		return if rows[picked] then rows[picked].button else nil
	end

	return self
end

return SkinMenu
