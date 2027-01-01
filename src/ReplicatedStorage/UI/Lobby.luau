--!strict
-- The front menu, drawn over a live view of the map.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Rules = require(script.Parent.Parent:WaitForChild("Game"):WaitForChild("Rules"))
local Servers = require(script.Parent.Parent:WaitForChild("Game"):WaitForChild("Servers"))
local Survivor = require(script.Parent.Parent:WaitForChild("Game"):WaitForChild("Survivor"))
local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local RIGHT, CENTER = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local Lobby = {}

type Choice = Rules.Choice
local RULES = Rules.LIST
local SETTINGS = Rules.SETTINGS
local NOTES = {
	{ "skull", "They know where you are", "On horde night they all come at once. Be behind something solid by dark." },
	{ "hammer", "Fix it before it breaks", "A cracked wall costs a few planks. A new one costs a whole day." },
	{ "health", "Patch yourself up", "A bandage takes two seconds. Limping through the night takes a lot longer." },
	{ "weight", "Drop what you do not need", "A full bag makes you slow, and slow gets caught." },
	{ "cold", "Dress for the north", "The snow is quiet and full of loot. It will also freeze you by midnight." },
	{ "water", "Boil it", "Lake water keeps you alive tonight and makes you sick tomorrow." },
}

function Lobby.defaults(kind: string): { [string]: any }
	return Rules.pick(if kind == "rules" then RULES elseif kind == "look" then Survivor.LIST else SETTINGS, nil)
end

-- A survivor to look at in a viewport. Nothing moves in there, so the clothes are placed, not joined.
local function still(window: Instance): Model
	local body = Survivor.body()
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	body.Parent = window
	return body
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
	local ROW = if compact then 37 else 50
	local TITLE = if compact then 48 else 122 -- as wide as the list under it; smaller on a phone, so the last button fits
	local top = if compact then 50 else math.max(64, view.h * 0.13)
	local lobby = {}
	local page: string? = nil
	local pages: { [string]: Frame } = {}
	local keys: { [string]: TextButton } = {}
	local marks: { [string]: Frame } = {} -- the amber edge of the page that is open
	local first: { [string]: TextButton } = {}
	local rows: { [string]: { count: TextLabel, day: TextLabel, button: TextButton } } = {} -- the page of servers
	local home: TextButton
	local go: TextLabel, under: TextLabel, start: TextLabel
	local sure = false -- START was pressed once over a world that would be lost

	-- darkens the side the menu sits on, past the edge of the safe area
	local shade = new("Frame", { Position = UDim2.fromOffset(-300, -100), Size = UDim2.new(0, 300 + W * 2.3, 1, 200), BackgroundColor3 = rgb(6, 5, 4) }, root)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, shade)

	for line, words in { "7 RODAYS", "TO SURVIVE" } do
		local scale = TITLE / 100 * (if line == 2 then 0.83 else 0.76) -- the first line leaves room for the scratches; both end at the same place
		local y = top + TITLE * (if line == 2 then 0.44 else -0.17)
		local label = text(root, words, 100, { Position = UDim2.fromOffset(X - 2, y), Size = UDim2.fromOffset(600, 115) }, true)
		new("UIScale", { Scale = scale }, label) -- Roblox draws no text above size 100
		weather(label, rgb(226, 219, 203))
	end
	tally(root, X + TITLE * 2.06, top + TITLE * 0.08, TITLE * 0.42)

	function lobby.refresh()
		local day = if state.running then state.day else state.savedDay
		local hours = if state.running then state.hoursToHorde else state.savedHours
		local looking = state.saveState == "new" or state.saveState == "loading"
		under.Text = if not day then (if looking then (if compact then "Loading" else "Looking for your world...") elseif compact then "New" else "Start your first world")
			elseif compact then `Day {day}`
			else `Day {day}. Horde in {hours} hours`
		go.Text = if state.running and not state.inside then "JOIN" elseif day or looking then "CONTINUE" else "PLAY"
		start.Text = if state.running then "JOIN" elseif sure and compact then "ERASE?" elseif sure then `ERASE DAY {state.savedDay}?` else "START"
		local note = state.lobbyNote or ""
		local here = Servers.find("id", state.server)
		if here and not state.running then -- what was saved is their own world, which is not on this server
			go.Text, under.Text = "JOIN", if compact then "" else here.name
		end
		lobby.note.Text = if note ~= "" then note elseif here then `You are on {here.name}` elseif not state.running then state.savedRules or "" else ""
		for id, row in rows do
			local now = state.servers[id]
			local mine = id == state.server
			local n = if mine then #Players:GetPlayers() elseif now then now.n else 0
			row.count.Text = `{n} / {Players.MaxPlayers}`
			row.count.TextColor3 = if mine then Kit.AMBER elseif n > 0 then Kit.GREEN else Kit.DIM
			row.day.Text = if mine and state.running then `Day {state.day}` elseif now then `Day {now.day}` else "Not started"
			local rest = if mine then rgb(104, 84, 44) else rgb(38, 38, 37)
			if row.button:GetAttribute("Rest") ~= rest then -- not every time, or it would put out the light under the mouse
				row.button:SetAttribute("Rest", rest)
				row.button.BackgroundColor3 = rest
			end
		end
		home.Visible = here ~= nil
	end

	local function open(to: string?)
		page, sure = to, false
		lobby.refresh()
		for name, frame in pages do
			frame.Visible = name == to
		end
		for name, button in keys do
			local rest = if name == to then rgb(104, 104, 102) else rgb(38, 38, 37)
			button:SetAttribute("Rest", rest)
			button.BackgroundColor3 = rest
			marks[name].Visible = name == to
		end
		local camp = pages.camp
		camp.Visible = to == nil or not compact and view.w > 1240
		state.lobbyPage = to
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = first[to or "front"]
		end
	end

	-- the main list
	local y = top + TITLE * 1.27 + (if compact then 6 else 28)
	local function entry(name: string, glyph: string, words: string, main: boolean, press: () -> (), half: number?) -- half: 1 and 2 share a line
		local h = if main and not compact then ROW + 20 else ROW
		local button = Kit.button(root, if half == 2 then X + W / 2 + 1 else X, y, if half then W / 2 - 1 else W, h, press)
		button:SetAttribute("Rest", if main then Kit.ACTION else rgb(38, 38, 37))
		button.BackgroundColor3 = button:GetAttribute("Rest") :: Color3
		Kit.edge(button)
		Kit.grime(button, if main then Enum.Material.CorrodedMetal else Enum.Material.Rock, rgb(120, 112, 100), if main then 0.72 else 0.84)
		new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0.78 }, button)
		local size = (if half then 16 elseif compact then 22 else 28) + (if main then 2 else 0)
		local inset = if half then 32 elseif compact then 44 else 60 -- the glyph sits in the middle of this
		Kit.glyph(button, glyph, (inset - size) / 2, (h - size) / 2, size, nil, button.BackgroundColor3)
		local label = text(button, words, if half then 16 elseif compact then 20 elseif main then 30 else 24, { Position = UDim2.fromOffset(inset, if main and not compact then 6 else 0), Size = UDim2.new(1, -inset, 0, if main and not compact then 36 else h - 1) }, main)
		if main then
			go = label
			if compact then
				under = text(button, "", 15, { Body = true, Size = UDim2.new(1, -10, 1, 0), TextXAlignment = RIGHT }, true)
			else
				under = text(button, "", 17, { Body = true, Position = UDim2.fromOffset(inset, 42), Size = UDim2.new(1, -inset, 0, 20) }, true)
			end
		end
		first.front = first.front or button
		if not main then
			keys[name] = button
			marks[name] = new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Kit.AMBER, Visible = false }, button)
		end
		if half ~= 1 then
			y += h + (if main and not compact then 10 else 2)
		end
	end
	entry("continue", "play", "CONTINUE", true, function()
		act.play(nil)
	end)
	local function flip(to: string): () -> ()
		return function()
			open(if page == to then nil else to)
		end
	end
	entry("servers", "people", "SERVERS", false, flip("servers"))
	entry("rules", "globe", "NEW WORLD", false, flip("rules"))
	entry("survivor", "person", "SURVIVOR", false, flip("survivor"))
	entry("notes", "notes", "FIELD NOTES", false, flip("notes"))
	entry("settings", "gear", "SETTINGS", false, flip("settings"), if compact then 1 else nil) -- a phone has no room for another line
	entry("feedback", "chat", if compact then "FEEDBACK" else "SEND FEEDBACK", false, act.feedback, if compact then 2 else nil)
	lobby.note = text(root, "", if compact then 15 else 18, { Body = true, TextColor3 = Kit.AMBER, Position = UDim2.fromOffset(X, y + (if compact then 2 else 10)), Size = UDim2.fromOffset(view.w - X * 2, 20) }, true)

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
			local box = if compact or name == "survivor" then 184 else 236 -- the survivor page shares its width with the picture
			local value = text(row, "", if compact then 18 else 21, { Position = UDim2.new(1, -box, 0, 0), Size = UDim2.fromOffset(box - 8, LINE), TextXAlignment = CENTER }, true)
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

	local SERVER = if compact then 50 else 54
	local servers, serversIn = board("servers", "Servers", "people", #Servers.LIST * SERVER, FOOT)
	foot(servers, serversIn, "Always open to everybody. Your survivor and what you carry come with you.", if compact then 120 else 160)
	for i, entry in Servers.LIST do
		local button = Kit.button(serversIn, 0, (i - 1) * SERVER, 0, SERVER - 2, function()
			act.server(entry.id)
		end)
		button.Size = UDim2.new(1, 0, 0, SERVER - 2)
		first.servers = first.servers or button
		local function word(at: number): string
			local c = Rules.LIST[at]
			return c.words[table.find(c.values, (entry.rules :: any)[c.key]) or c.start]
		end
		text(button, entry.name, if compact then 18 else 21, { Position = UDim2.fromOffset(14, if compact then 2 else 3), Size = UDim2.new(1, -110, 0, 24) }, true)
		text(button, `{word(1)}. Horde every {word(2)}, {word(3)}. {word(4)} a day`, if compact then 14 else 16, { Body = true, TextColor3 = rgb(206, 202, 193), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(14, if compact then 26 else 29), Size = UDim2.new(1, -110, 0, 18) }, true)
		rows[entry.id] = {
			button = button,
			count = text(button, "", if compact then 17 else 19, { Body = true, Position = UDim2.new(1, -94, 0, 4), Size = UDim2.fromOffset(80, 22), TextXAlignment = RIGHT }, true),
			day = text(button, "", if compact then 14 else 16, { Body = true, TextColor3 = Kit.DIM, Position = UDim2.new(1, -94, 0, if compact then 26 else 29), Size = UDim2.fromOffset(80, 18), TextXAlignment = RIGHT }, true),
		}
	end
	home = Kit.button(servers.body, 0, 0, if compact then 104 else 150, FOOT - 8, function()
		act.server(nil)
	end)
	home.AnchorPoint, home.Position = Vector2.new(1, 1), UDim2.new(1, -5, 1, -4)
	Kit.edge(home)
	text(home, "MY OWN WORLD", if compact then 16 else 20, { Size = UDim2.new(1, 0, 1, -1), TextXAlignment = CENTER }, true)

	local rules, rulesIn = board("rules", "New world", "globe", #RULES * LINE, FOOT)
	local begin = if compact then 104 else 150
	choices("rules", RULES, rulesIn, foot(rules, rulesIn, "The usual rules. Anything you change turns amber.", begin), state.rules, function() end)
	local go = Kit.button(rules.body, 0, 0, begin, FOOT - 8, function()
		if state.savedDay and not state.running and not sure then
			sure = true
			return lobby.refresh()
		end
		act.play(state.rules, sure)
	end)
	go.AnchorPoint, go.Position = Vector2.new(1, 1), UDim2.new(1, -5, 1, -4)
	go:SetAttribute("Rest", Kit.ACTION)
	go.BackgroundColor3 = Kit.ACTION
	Kit.edge(go)
	Kit.grime(go, Enum.Material.CorrodedMetal, rgb(120, 110, 96), 0.72)
	start = text(go, "START", if compact then 20 else 24, { Size = UDim2.new(1, 0, 1, -1), TextXAlignment = CENTER }, true)

	local shown = {}
	for _, c in SETTINGS do
		if c.key ~= "mouse" or not view.touch then
			table.insert(shown, c)
		end
	end
	local settings, settingsIn = board("settings", "Settings", "gear", #shown * LINE, FOOT)
	choices("settings", shown, settingsIn, foot(settings, settingsIn, "Changes count straight away.", 0), state.settings, act.settings)

	-- the survivor page: how they look on the left, what can be changed on the right
	local SHOW = if compact then 130 else 200
	local person, personIn = board("survivor", "Your survivor", "person", #Survivor.LIST * LINE, FOOT)
	local window = new("ViewportFrame", { Size = UDim2.new(0, SHOW, 1, -FOOT), BackgroundColor3 = rgb(46, 42, 37), BackgroundTransparency = 0.25, Ambient = rgb(150, 140, 128), LightColor = rgb(255, 226, 190), LightDirection = Vector3.new(0.6, -0.7, 1) }, person.body)
	local eye = new("Camera", { FieldOfView = 26 }, window)
	window.CurrentCamera = eye
	local shownBody = still(window)
	local myFace: Model? = nil -- the small one in the list of who is here
	local function showLook()
		Survivor.dress(shownBody, state.look)
		if myFace then
			Survivor.dress(myFace, state.look)
		end
	end
	choices("survivor", Survivor.LIST, personIn, foot(person, personIn, "Everybody else sees you like this.", 0), state.look, function()
		showLook()
		act.look()
	end)
	personIn.Position, personIn.Size = UDim2.fromOffset(SHOW, 0), UDim2.new(1, -SHOW, 1, -FOOT)
	showLook()
	local turning = RunService.RenderStepped:Connect(function()
		if page == "survivor" then
			local around = CFrame.new(0, 3, 0) * CFrame.Angles(0, math.sin(os.clock() * 0.5) * 2.4 + math.pi, 0)
			eye.CFrame = around * CFrame.new(0, 0.5, 15.5) * CFrame.Angles(-0.03, 0, 0)
		end
	end)

	local NOTE = if compact then 62 else 66
	local _, notesIn = board("notes", "Field notes", "notes", #NOTES * NOTE, 0)
	for i, note in NOTES do
		local row = new("Frame", { Position = UDim2.fromOffset(0, (i - 1) * NOTE), Size = UDim2.new(1, 0, 0, NOTE), BackgroundColor3 = Color3.new(), BackgroundTransparency = if i % 2 == 1 then 0.78 else 0.9 }, notesIn)
		Kit.glyph(row, note[1], 14, (NOTE - 28) / 2, 28, if i == 1 then Kit.RED else nil, rgb(58, 58, 57))
		text(row, note[2], if compact then 18 else 21, { Position = UDim2.fromOffset(56, if compact then 3 else 7), Size = UDim2.new(1, -66, 0, 24) }, true)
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
		local panel = Kit.panel(camp, 0, 0, CW, HEAD + 2 + rows * PERSON, "Survivors here", "people", HEAD)
		text(panel.head, `{#here} of {Players.MaxPlayers}`, 17, { Body = true, Size = UDim2.new(1, -12, 1, 0), TextXAlignment = RIGHT, TextColor3 = Kit.DIM })
		for i = 1, rows do
			local person = here[i]
			local size = PERSON - 8
			local face = new("ViewportFrame", { Position = UDim2.fromOffset(6, (i - 1) * PERSON + 4), Size = UDim2.fromOffset(size, size), BackgroundColor3 = rgb(30, 30, 29), Ambient = rgb(170, 160, 148) }, panel.body)
			Kit.edge(face)
			face.CurrentCamera = new("Camera", { FieldOfView = 24, CFrame = CFrame.lookAt(Vector3.new(0, 5.4, -5.2), Vector3.new(0, 5.25, 0)) }, face)
			local sent = person:GetAttribute("Look")
			local bust = still(face)
			if person == Players.LocalPlayer then
				myFace = bust
			end
			Survivor.dress(bust, if person == Players.LocalPlayer then state.look else Survivor.clean(sent and HttpService:JSONDecode(sent)))
			text(panel.body, person.DisplayName, 18, { Body = true, RichText = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(size + 18, (i - 1) * PERSON), Size = UDim2.new(1, -size - 28, 0, PERSON), TextColor3 = if person == Players.LocalPlayer then Kit.AMBER else Kit.WHITE }, true)
		end
	end
	local joined = Players.PlayerAdded:Connect(function() roll() end)
	local left = Players.PlayerRemoving:Connect(roll)
	root.Destroying:Once(function()
		turning:Disconnect()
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
