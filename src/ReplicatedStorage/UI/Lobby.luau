--!strict
-- The front menu, drawn over a live view of the map.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local Lobby = {}

type Choice = { key: string, name: string, values: { any }, words: { string }, start: number, help: string }

-- What a new world can be set to. `start` is the usual choice.
local RULES: { Choice } = {
	{ key = "difficulty", name = "Difficulty", values = { 1, 2, 3, 4 }, words = { "Drifter", "Survivor", "Hardened", "Last one left" }, start = 2, help = "How hard they hit, and how much it takes to drop one." },
	{ key = "every", name = "Horde comes every", values = { 3, 5, 7, 10, 14 }, words = { "3 days", "5 days", "7 days", "10 days", "14 days" }, start = 3, help = "Fewer days means less time to loot and build." },
	{ key = "size", name = "Horde size", values = { 8, 16, 24, 32 }, words = { "8 each", "16 each", "24 each", "32 each" }, start = 1, help = "How many come at once for every survivor." },
	{ key = "length", name = "Length of a day", values = { 30, 60, 90 }, words = { "30 minutes", "60 minutes", "90 minutes" }, start = 2, help = "Real minutes from one morning to the next." },
	{ key = "loot", name = "Loot comes back", values = { 0, 7, 14, 30 }, words = { "Never", "After 7 days", "After 14 days", "After 30 days" }, start = 3, help = "Searched buildings fill up again after this long." },
}
local SETTINGS: { Choice } = {
	{ key = "fov", name = "Field of view", values = { 60, 70, 80, 90, 100 }, words = { "60", "70", "80", "90", "100" }, start = 2, help = "Wider shows more to each side. You will see it once you are in the world." },
	{ key = "grass", name = "Undergrowth", values = { 0, 60, 100, 150, 200 }, words = { "Off", "Near", "Medium", "Far", "Very far" }, start = 4, help = "Tall grass, ferns and weeds around you. Bring this down first if the game runs slowly." },
	{ key = "music", name = "Menu music", values = { 0, 0.15, 0.3, 0.5, 0.8 }, words = { "Off", "Quiet", "Low", "Normal", "Loud" }, start = 4, help = "How loud the song on this menu plays." },
	{ key = "mouse", name = "Mouse speed", values = { 0.4, 0.7, 1, 1.4, 2 }, words = { "Slowest", "Slow", "Normal", "Fast", "Fastest" }, start = 3, help = "How far you turn when the mouse moves." },
}
local NOTES = {
	{ "skull", "They know where you are", "On horde night they all come at once. Be behind something solid by dark." },
	{ "hammer", "Fix it before it breaks", "A cracked wall costs a few planks. A new one costs a whole day." },
	{ "blood", "Stop the bleeding first", "A bandage takes two seconds. Running with an open cut takes longer to forgive." },
	{ "weight", "Drop what you do not need", "A full bag makes you slow, and slow gets caught." },
	{ "cold", "Dress for the north", "The snow is quiet and full of loot. It will also freeze you by midnight." },
	{ "water", "Boil it", "Lake water keeps you alive tonight and makes you sick tomorrow." },
}

function Lobby.defaults(kind: string): { [string]: any }
	local set = {}
	for _, c in if kind == "rules" then RULES else SETTINGS do
		set[c.key] = c.values[c.start]
	end
	return set
end

-- Paint that has been out in the weather: uneven, thin in places
local function weather(label: TextLabel, color: Color3)
	local keys, r = {}, Random.new(7)
	for i = 0, 18 do
		table.insert(keys, ColorSequenceKeypoint.new(i / 18, color:Lerp(rgb(70, 62, 54), r:NextNumber() ^ 2 * 0.55)))
	end
	label.TextColor3 = Color3.new(1, 1, 1)
	new("UIGradient", { Rotation = 12, Color = ColorSequence.new(keys) }, label)
end

-- One scratch for each day survived; the seventh is the one that matters.
local function tally(parent: Instance, x: number, y: number, h: number)
	local r = Random.new(3)
	for day = 1, 7 do
		local last = day == 7
		local tall = h * r:NextNumber(0.82, 1.08) * (if last then 1.1 else 1)
		local mark = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x + (day - 0.5) * h * 0.2 + r:NextNumber(-1, 1), y + h / 2 + r:NextNumber(-1.5, 1.5)),
			Size = UDim2.fromOffset(if last then h * 0.1 else h * 0.075, tall),
			Rotation = r:NextNumber(-7, 9),
			BackgroundColor3 = if last then Kit.RED else rgb(214, 208, 194),
		}, parent)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.16, 0.05), NumberSequenceKeypoint.new(0.6, 0.15), NumberSequenceKeypoint.new(0.86, 0.3), NumberSequenceKeypoint.new(1, 0.9) }) }, mark)
	end
end

function Lobby.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local X = if compact then 14 else 52
	local W = if compact then 214 else 318
	local ROW = if compact then 44 else 50
	local TITLE = if compact then 82 else 122 -- as wide as the list under it
	local top = if compact then 50 else math.max(64, view.h * 0.13)
	local lobby = {}
	local page: string? = nil
	local pages: { [string]: Frame } = {}
	local keys: { [string]: TextButton } = {}
	local first: { [string]: TextButton } = {}

	-- darkens the side the menu sits on, past the edge of the safe area
	local shade = new("Frame", { Position = UDim2.fromOffset(-300, -100), Size = UDim2.new(0, 300 + W * 2.3, 1, 200), BackgroundColor3 = rgb(6, 5, 4) }, root)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, shade)

	for line, words in { "7 RODAYS", "TO DIE" } do
		local y = top + (line - 1) * TITLE * 0.72 - TITLE * 0.32
		local label = text(root, words, 100, { Position = UDim2.fromOffset(X - 2, y), Size = UDim2.fromOffset(600, 115) }, true)
		new("UIScale", { Scale = TITLE / 100 }, label) -- Roblox draws no text above size 100
		weather(label, rgb(226, 219, 203))
	end
	tally(root, X + TITLE * 1.84, top + TITLE * 0.72, TITLE * 0.55)

	local function open(to: string?)
		page = to
		for name, frame in pages do
			frame.Visible = name == to
		end
		for name, button in keys do
			local rest = if name == to then rgb(104, 104, 102) else rgb(38, 38, 37)
			button:SetAttribute("Rest", rest)
			button.BackgroundColor3 = rest
		end
		local camp = pages.camp
		camp.Visible = to == nil or not compact and view.w > 1240
		state.lobbyPage = to
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = first[to or "front"]
		end
	end

	-- the main list
	local y = top + TITLE * 1.27 + (if compact then 12 else 28)
	local function entry(name: string, glyph: string, words: string, under: string?, press: () -> ())
		local h = if under and not compact then ROW + 14 else ROW
		local button = Kit.button(root, X, y, W, h, press)
		button:SetAttribute("Rest", if under then Kit.ACTION else rgb(38, 38, 37))
		button.BackgroundColor3 = button:GetAttribute("Rest") :: Color3
		Kit.edge(button)
		Kit.grime(button, if under then Enum.Material.CorrodedMetal else Enum.Material.Rock, rgb(120, 112, 100), if under then 0.72 else 0.84)
		new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.78 }, button)
		local size = if compact then 20 else 24
		Kit.glyph(button, glyph, if compact then 11 else 15, (h - size) / 2, size, nil, button.BackgroundColor3)
		local inset = if compact then 42 else 54
		text(button, words, if compact then 20 else 24, { Position = UDim2.fromOffset(inset, if under and not compact then 5 else 0), Size = UDim2.new(1, -inset, 0, if under and not compact then 32 else h - 1) }, under ~= nil)
		if under then
			if compact then
				text(button, under, 15, { Body = true, Size = UDim2.new(1, -10, 1, 0), TextXAlignment = RIGHT }, true)
			else
				text(button, under, 17, { Body = true, Position = UDim2.fromOffset(inset, 35), Size = UDim2.new(1, -inset, 0, 20) }, true)
			end
		end
		first.front = first.front or button
		if not under then
			keys[name] = button
		end
		y += h + 2
	end
	entry("continue", "house", "CONTINUE", if compact then `Day {state.day}` else `Day {state.day}, Harlow. Horde in {state.hoursToHorde} hours`, function()
		act.play(nil)
	end)
	local function flip(to: string): () -> ()
		return function()
			open(if page == to then nil else to)
		end
	end
	entry("rules", "hammer", "NEW WORLD", nil, flip("rules"))
	entry("notes", "look", "FIELD NOTES", nil, flip("notes"))
	entry("settings", "sort", "SETTINGS", nil, flip("settings"))

	-- pages open beside the list
	local PX = X + W + (if compact then 10 else 26)
	local PW = math.min(view.w - PX - (if compact then 8 else 40), 560)
	local HEAD = if compact then 44 else 42
	local PY = if compact then 42 else top
	local MOST = view.h - PY - (if compact then 6 else 40)

	local function board(name: string, title: string, glyph: string, content: number, under: number): (any, ScrollingFrame)
		local h = math.min(HEAD + 4 + content + under, MOST)
		local panel = Kit.panel(root, PX, PY, PW, h, title, glyph, HEAD)
		pages[name] = panel.frame
		local shut = Kit.button(panel.head, PW - HEAD, 0, HEAD, HEAD, function()
			open(nil)
		end)
		Kit.glyph(shut, "close", (HEAD - 16) / 2, (HEAD - 16) / 2, 16)
		return panel, new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.fromOffset(0, content), ScrollBarThickness = 6, ScrollBarImageColor3 = Kit.DIM, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never, Selectable = false }, panel.body)
	end

	local LINE = if compact then 45 else 48
	local function choices(name: string, list: { Choice }, into: ScrollingFrame, help: TextLabel, set: { [string]: any }, changed: () -> ())
		for i, c in list do
			local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * LINE), Size = UDim2.new(1, 0, 0, LINE), BackgroundColor3 = Color3.new(), BackgroundTransparency = if i % 2 == 1 then 0.78 else 0.9 }, into)
			text(row, c.name, if compact then 17 else 19, { Body = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.5, -14, 1, 0) }, true)
			local box = if compact then 184 else 236
			local value = text(row, "", if compact then 17 else 19, { Position = UDim2.new(1, -box, 0, 0), Size = UDim2.fromOffset(box - 8, LINE), TextXAlignment = CENTER }, true)
			local function show()
				local at = table.find(c.values, set[c.key]) or c.start
				value.Text = c.words[at]
				value.TextColor3 = if at == c.start then Kit.WHITE else Kit.AMBER -- anything off the usual setting stands out
			end
			for _, step in { -1, 1 } do
				local side = if compact then 45 else 44 -- never smaller than a fingertip
				local button = Kit.button(row, 0, 0, side, side, function()
					local at = (table.find(c.values, set[c.key]) or c.start) + step
					set[c.key] = c.values[(at - 1) % #c.values + 1]
					help.Text = c.help
					show()
					changed()
				end)
				button.Position = UDim2.new(1, if step < 0 then -box else -side - 8, 0, (LINE - side) / 2)
				Kit.edge(button)
				Kit.glyph(button, "arrow", (side - 18) / 2, (side - 18) / 2, 18, nil, rgb(38, 37, 35)).Rotation = if step < 0 then 180 else 0
				button.MouseEnter:Connect(function() help.Text = c.help end)
				button.SelectionGained:Connect(function() help.Text = c.help end)
				first[name] = first[name] or button
			end
			show()
		end
	end

	local FOOT = if compact then 53 else 58
	local function foot(panel: any, into: ScrollingFrame, words: string, room: number): TextLabel
		into.Size = UDim2.new(1, 0, 1, -FOOT)
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, FOOT), BackgroundTransparency = 0.35 }, panel.body)
		return text(bar, words, if compact then 14 else 17, { Body = true, TextColor3 = Kit.DIM, TextWrapped = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -room - 24, 1, 0) })
	end

	local rules, rulesIn = board("rules", "New world", "hammer", #RULES * LINE, FOOT)
	local begin = if compact then 104 else 150
	choices("rules", RULES, rulesIn, foot(rules, rulesIn, "The usual rules. Anything you change turns amber.", begin), state.rules, function() end)
	local go = Kit.button(rules.body, 0, 0, begin, FOOT - 8, function()
		act.play(state.rules)
	end)
	go.AnchorPoint, go.Position = Vector2.new(1, 1), UDim2.new(1, -5, 1, -4)
	go:SetAttribute("Rest", Kit.ACTION)
	go.BackgroundColor3 = Kit.ACTION
	Kit.edge(go)
	Kit.grime(go, Enum.Material.CorrodedMetal, rgb(120, 110, 96), 0.72)
	text(go, "START", if compact then 20 else 24, { Size = UDim2.new(1, 0, 1, -1), TextXAlignment = CENTER }, true)

	local shown = {}
	for _, c in SETTINGS do
		if c.key ~= "mouse" or not view.touch then
			table.insert(shown, c)
		end
	end
	local settings, settingsIn = board("settings", "Settings", "sort", #shown * LINE, FOOT)
	choices("settings", shown, settingsIn, foot(settings, settingsIn, "Changes count straight away.", 0), state.settings, act.settings)

	local NOTE = if compact then 62 else 66
	local _, notesIn = board("notes", "Field notes", "look", #NOTES * NOTE, 0)
	for i, note in NOTES do
		local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * NOTE), Size = UDim2.new(1, 0, 0, NOTE), BackgroundColor3 = Color3.new(), BackgroundTransparency = if i % 2 == 1 then 0.78 else 0.9 }, notesIn)
		Kit.glyph(row, note[1], 14, (NOTE - 28) / 2, 28, if i == 1 then Kit.RED else nil, rgb(58, 58, 57))
		text(row, note[2], if compact then 17 else 19, { Position = UDim2.fromOffset(56, if compact then 3 else 7), Size = UDim2.new(1, -66, 0, 24) }, true)
		text(row, note[3], if compact then 14 else 16, { Body = true, TextWrapped = true, TextColor3 = rgb(206, 202, 193), TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(56, if compact then 26 else 32), Size = UDim2.new(1, -66, 0, NOTE - 28) }, true)
	end
	first.notes = first.front

	-- who else is on this server
	local CW, PERSON = if compact then 210 else 270, if compact then 38 else 44
	local SHOWN = if compact then 4 else 6
	local camp = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if compact then -10 else -40, 1, if compact then -10 else -40), BackgroundTransparency = 1 }, root)
	pages.camp = camp
	local function roll(leaving: Player?)
		camp:ClearAllChildren()
		local here = Players:GetPlayers()
		local gone = leaving and table.find(here, leaving)
		if gone then
			table.remove(here, gone)
		end
		local rows = math.min(#here, SHOWN)
		camp.Size = UDim2.fromOffset(CW, HEAD + 2 + rows * PERSON)
		local panel = Kit.panel(camp, 0, 0, CW, HEAD + 2 + rows * PERSON, "Survivors here", "house", HEAD)
		text(panel.head, `{#here} of {Players.MaxPlayers}`, 17, { Body = true, Size = UDim2.new(1, -12, 1, 0), TextXAlignment = RIGHT, TextColor3 = Kit.DIM })
		for i = 1, rows do
			local person = here[i]
			local size = PERSON - 8
			local face = new("ImageLabel", { Position = UDim2.fromOffset(6, (i - 1) * PERSON + 4), Size = UDim2.fromOffset(size, size), BackgroundColor3 = rgb(30, 30, 29), ImageColor3 = rgb(214, 206, 194), Image = `rbxthumb://type=AvatarHeadShot&id={person.UserId}&w=48&h=48` }, panel.body)
			Kit.edge(face)
			text(panel.body, person.DisplayName, 18, { Body = true, RichText = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(size + 18, (i - 1) * PERSON), Size = UDim2.new(1, -size - 28, 0, PERSON), TextColor3 = if person == Players.LocalPlayer then Kit.AMBER else Kit.WHITE }, true)
		end
	end
	local joined = Players.PlayerAdded:Connect(function() roll() end)
	local left = Players.PlayerRemoving:Connect(roll)
	root.Destroying:Once(function()
		joined:Disconnect()
		left:Disconnect()
	end)
	roll()

	function lobby.page(): string?
		return page
	end
	lobby.open = open
	open(state.lobbyPage)
	return lobby
end

return Lobby
