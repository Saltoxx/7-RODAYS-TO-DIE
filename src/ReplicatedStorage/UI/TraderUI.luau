--!strict
-- Trader Outpost UI: Buy biome-specialized gear with Scrip, Sell bag loot, and Accept/Turn-In Tier 1-5 Quests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local ItemModels = require(script.Parent.ItemModels)
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Progression = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Progression"))

local new, text = Kit.new, Kit.text
local rgb = Color3.fromRGB
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local KEY = rgb(40, 39, 37)
local KEY_GO = Kit.ACTION
local KEY_GREEN = rgb(58, 98, 42)
local KEY_RED = rgb(138, 36, 30)
local GOLD = rgb(246, 206, 66)
local DIM = rgb(182, 178, 169)

local TraderUI = {}

local function tone(button: TextButton, color: Color3)
	button:SetAttribute("Rest", color)
	button.BackgroundColor3 = color
end

local function btn(parent: Instance, x: number, y: number, w: number, h: number, label: string, color: Color3, press: () -> (), fontSize: number?): (TextButton, TextLabel)
	local b = Kit.button(parent, x, y, w, h, press)
	tone(b, color)
	Kit.edge(b)
	local t = text(b, label, fontSize or 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER })
	return b, t
end

function TraderUI.new(root: Frame, view: any, state: any, act: any)
	local compact = view.compact
	local W = if compact then math.min(view.w - 16, 600) else math.min(view.w - 40, 720)
	local H = if compact then math.min(view.h - 24, 340) else math.min(view.h - 90, 520)
	local X = math.floor((view.w - W) / 2)
	local Y = math.floor((view.h - H) / 2) + (if compact then 4 else 12)
	local HEAD = if compact then 38 else 42
	local TAB_H = if compact then 34 else 38

	local screen = new("Frame", { Name = "TraderPanel", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, root)
	local panel = Kit.panel(screen, X, Y, W, H, "TRADER OUTPOST", "crate", HEAD)
	panel.title.TextSize = if compact then 19 else 22
	panel.title.TextColor3 = GOLD

	local dukesLbl = text(panel.head, "100 SCRIP", if compact then 15 else 18, {
		Body = true,
		Position = UDim2.new(0, 220, 0, 0),
		Size = UDim2.new(1, -220 - HEAD - 12, 1, 0),
		TextXAlignment = RIGHT,
		TextColor3 = GOLD,
	})

	local closeBtn = Kit.button(panel.head, W - HEAD, 0, HEAD, HEAD, function()
		act.close()
	end)
	tone(closeBtn, Kit.INK)
	Kit.edge(closeBtn)
	Kit.glyph(closeBtn, "close", (HEAD - 18) / 2, (HEAD - 18) / 2, 18)

	local bodyH = H - HEAD - 2
	local tabBar = new("Frame", { Size = UDim2.fromOffset(W, TAB_H), BackgroundTransparency = 1 }, panel.body)
	local tabs: { [string]: TextButton } = {}
	local activeTab = "buy"

	local contentY = TAB_H + 6
	local contentH = bodyH - contentY - 6
	local innerW = W - 16

	local scroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, contentY),
		Size = UDim2.fromOffset(innerW, contentH),
		BackgroundColor3 = rgb(24, 24, 22),
		BackgroundTransparency = 0.3,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = DIM,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, panel.body)
	Kit.edge(scroll)

	local currentData: any = nil
	local isOpen = false
	local render: () -> ()

	local TABS = { { "buy", "BUY GEAR" }, { "sell", "SELL BAG" }, { "quests", "JOBS & QUESTS" } }
	local tw = W / #TABS
	for i, info in TABS do
		local tx = math.round((i - 1) * tw)
		local b = btn(tabBar, tx, 0, math.round(i * tw) - tx, TAB_H, info[2], KEY, function()
			activeTab = info[1]
			render()
		end, if compact then 15 else 17)
		tabs[info[1]] = b
	end

	local function sellValueClient(stack: any): number
		local item = Items.ALL[stack.id]
		if not item then
			return 0
		end
		local base = item.value or (if item.uses then 45 else 8)
		local qMult = if stack.grade then Progression.damageMult(stack.grade) else 1
		local wearMult = if stack.wear then (0.4 + 0.6 * stack.wear) else 1
		return math.max(2, math.floor(base * 0.55 * stack.n * qMult * wearMult))
	end

	function render()
		for tid, b in tabs do
			tone(b, if tid == activeTab then KEY_GO else KEY)
		end
		local dukes = (state.prog and state.prog.dukes) or 0
		dukesLbl.Text = `{dukes} SCRIP`
		scroll:ClearAllChildren()
		if not currentData then
			return
		end
		panel.title.Text = `{string.upper(currentData.name)} — {currentData.specialty}`
		local rowW = innerW - 14
		local y = 6

		if activeTab == "buy" then
			local rowH = 50
			for _, entry in currentData.stock do
				local item = Items.ALL[entry.id]
				if not item then
					continue
				end
				local row = new("Frame", { Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(rowW, rowH), BackgroundColor3 = rgb(36, 35, 33), BackgroundTransparency = 0.2 }, scroll)
				Kit.edge(row)
				ItemModels.show(ItemModels.new(row, UDim2.fromOffset(26, rowH / 2), UDim2.fromOffset(40, 40)), entry.id)
				local qStr = if entry.grade then ` [Q{entry.grade}]` else ""
				local qtyStr = if entry.n > 1 then ` x{entry.n}` else ""
				text(row, `{item.name}{qtyStr}{qStr}`, 17, { Position = UDim2.fromOffset(52, 4), Size = UDim2.fromOffset(rowW - 210, 22), TextColor3 = if entry.grade then Progression.QUALITY_COLORS[entry.grade] else Kit.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
				text(row, item.text, 12, { Body = true, Position = UDim2.fromOffset(52, 26), Size = UDim2.fromOffset(rowW - 210, 18), TextColor3 = DIM, TextTruncate = Enum.TextTruncate.AtEnd })
				local canAfford = dukes >= entry.price
				btn(row, rowW - 146, 8, 138, rowH - 16, `BUY · {entry.price} S`, if canAfford then KEY_GREEN else KEY, function()
					act.send("trader", "buy", currentData.id, entry.index)
				end, 15)
				y += rowH + 4
			end
		elseif activeTab == "sell" then
			local rowH = 48
			local any = false
			text(scroll, if currentData.purse > 1 then `{currentData.name} can still spend {currentData.purse} Scrip on your things today` else `{currentData.name} has no Scrip left for today. Come back tomorrow, or try another trader`, 15, { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(rowW - 16, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = DIM, TextTruncate = Enum.TextTruncate.AtEnd })
			y += 28
			for slotIdx = 1, Items.BAG do
				local stack = state.bag[slotIdx]
				if not stack then
					continue
				end
				local item = Items.ALL[stack.id]
				if not item then
					continue
				end
				any = true
				local val = sellValueClient(stack)
				local row = new("Frame", { Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(rowW, rowH), BackgroundColor3 = rgb(36, 35, 33), BackgroundTransparency = 0.2 }, scroll)
				Kit.edge(row)
				ItemModels.show(ItemModels.new(row, UDim2.fromOffset(26, rowH / 2), UDim2.fromOffset(38, 38)), stack.id, stack.skin)
				local qStr = if stack.grade then ` [Q{stack.grade}]` else ""
				text(row, `{item.name} x{stack.n}{qStr}`, 17, { Position = UDim2.fromOffset(52, 12), Size = UDim2.fromOffset(rowW - 210, 24), TextColor3 = Kit.WHITE, TextTruncate = Enum.TextTruncate.AtEnd })
				btn(row, rowW - 146, 7, 138, rowH - 14, if val <= currentData.purse then `SELL +{val} S` elseif stack.n > 1 and currentData.purse > 1 then "SELL SOME" else "CAN'T PAY", if val <= currentData.purse then KEY_GO else KEY, function()
					act.send("trader", "sell", currentData.id, slotIdx)
				end, 15)
				y += rowH + 4
			end
			if not any then
				text(scroll, "Your backpack is empty. Loot towns and bring items here to earn Scrip!", 16, { Body = true, Position = UDim2.fromOffset(12, 20), Size = UDim2.fromOffset(rowW - 24, 48), TextWrapped = true, TextColor3 = DIM })
				y = 80
			end
		else
			-- QUESTS TAB
			text(scroll, `TRADER JOB TIER {currentData.tier}/5   (Completed this tier: {currentData.completedInTier}/3)`, 15, { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(rowW - 16, 22), TextColor3 = GOLD })
			y += 26
			local aq = currentData.activeQuest
			if aq then
				local canTurnIn = aq.ready and (aq.kind ~= "route" or aq.destTraderId == currentData.id)
				local card = new("Frame", { Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(rowW, 118), BackgroundColor3 = rgb(40, 38, 30), BackgroundTransparency = 0.15 }, scroll)
				Kit.edge(card, if canTurnIn then Kit.GREEN else GOLD, 2)
				text(card, `ACTIVE JOB: TIER {aq.tier} {string.upper(aq.title)} — {aq.cityName}`, 18, { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(rowW - 24, 24), TextColor3 = if canTurnIn then Kit.GREEN else GOLD })
				local statusStr = if canTurnIn then "OBJECTIVE COMPLETE! Turn in below for your reward."
					elseif aq.kind == "route" then `Travel to {aq.cityName} and speak with the Trader there to open the trade route.`
					elseif aq.kind == "infested" then `Infested POI: {aq.done}/{aq.total} sleepers cleared. Grab the Locked End-Loot Stash with Lockpicks or C4!`
					elseif aq.kind == "fetch_clear" then `Infected: {aq.done}/{aq.total} · Satchel: {if aq.satchelDone then "Secured" else "Find glowing satchel"}`
					elseif aq.kind == "clear" then `Progress: {aq.done} / {aq.total} infected eliminated. Follow the gold pin on your compass & map [M].`
					elseif aq.kind == "buried" then `Dug: {aq.done}/{aq.total}. Follow the gold pin to a heap of earth and dig there. The noise will draw company.`
					else "Locate and grab the glowing golden Courier Satchel at the gold compass pin."
				text(card, statusStr, 14, { Body = true, Position = UDim2.fromOffset(12, 34), Size = UDim2.fromOffset(rowW - 24, 34), TextWrapped = true, TextColor3 = Kit.WHITE })
				if canTurnIn then
					btn(card, 12, 74, 210, 36, "TURN IN & CLAIM REWARD", KEY_GREEN, function()
						act.send("trader", "turnIn", currentData.id)
					end, 16)
				end
				btn(card, rowW - 142, 74, 130, 36, "ABANDON JOB", KEY_RED, function()
					act.send("trader", "abandon", currentData.id)
				end, 14)
				y += 126
			else
				for _, job in currentData.jobs do
					local card = new("Frame", { Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(rowW, 84), BackgroundColor3 = rgb(36, 35, 33), BackgroundTransparency = 0.2 }, scroll)
					Kit.edge(card)
					text(card, `TIER {job.tier} — {string.upper(job.title)}`, 18, { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(rowW - 180, 24), TextColor3 = Kit.WHITE })
					text(card, `Location: {job.cityName}  ·  Reward: {job.dukes} Scrip, {job.xp} XP, {job.bonus}`, 14, { Body = true, Position = UDim2.fromOffset(12, 34), Size = UDim2.fromOffset(rowW - 180, 40), TextWrapped = true, TextColor3 = GOLD })
					btn(card, rowW - 156, 22, 144, 40, "ACCEPT JOB", KEY_GREEN, function()
						act.send("trader", "accept", currentData.id, job.kind)
					end, 16)
					y += 90
				end
			end
		end
		scroll.CanvasSize = UDim2.fromOffset(0, y + 8)
	end

	local self = {}
	function self.open(payload: any)
		currentData = payload
		isOpen = true
		screen.Visible = true
		render()
	end
	function self.refresh(payload: any?)
		if payload then
			currentData = payload
		end
		if isOpen then
			render()
		end
	end
	function self.close()
		isOpen = false
		screen.Visible = false
	end
	function self.isOpen(): boolean
		return isOpen
	end
	return self
end

return TraderUI
