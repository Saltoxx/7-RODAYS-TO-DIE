-- Studio command bar, Edit mode. Finishing touches for the towns; safe to run again, each part skips what is done.
-- 1 a name of its own on every shop sign, 2 furniture on the opened upper floors, 3 street props down onto the road,
-- 4 burnt brick light enough to see.
-- Undo: destroy everything with the attribute Finish = true; lift models by their attribute Lowered; put each
-- SurfaceAppearance back to its attribute OldColor.
local SIGNS = {
	NorthEast = { GeneralStore = "PINEBROOK GENERAL", HardwareOffice = "TIMBER HARDWARE", RoadsideGarage = "PINEBROOK GARAGE" },
	South = { SupplyPost = "MILLHAVEN SUPPLY", ArmoryPost = "BORDER SURPLUS" },
	SnowWest = { FrostLodgeStore = "FROST LODGE STORE", RangerStation = "RANGER STATION", ColdcreekFuel = "COLDCREEK FUEL" },
	Burnt = { CharredMarket = "CINDERFALL MARKET", ScorchedGarage = "HIGHWAY GARAGE" },
	BurntSouth = { FoundryHallA = "EMBER FOUNDRY" },
	Desert = {
		Shop1 = "RED MESA GROCERY", Shop2 = "CANYON TOOLS", Shop3 = "MESA DRY GOODS", Shop8 = "SUNDOWN GOODS",
		Shop10 = "MESA PAWN & TRADE", DesertTruckStop = "RED MESA FUEL", Cross1 = "CANYON OUTFITTERS",
	},
	DesertSouth = { DustwatchTruckStop = "DUSTWATCH FUEL", FrontierStore = "FRONTIER STORE", SheriffOffice = "SHERIFF" },
	Snow = {
		Shop1 = "FROSTPINE GROCERY", Shop2 = "ALPINE HARDWARE", Shop4 = "MINERS' SUPPLY", Shop8 = "SUMMIT SPORTS",
		Shop10 = "FROSTPINE GENERAL", Garage = "SUMMIT GARAGE",
	},
	Wasteland = { Tower1 = "ASHENFORD MARKET", Tower7 = "METRO HARDWARE", Tower10 = "CITY SURPLUS", QuarantineDepot = "QUARANTINE DEPOT" },
	Trader_rekt = { Store = "ODELL'S TRADING POST" },
	Trader_jen = { Store = "WREN'S TRADING POST" },
	Trader_bob = { Store = "AXLE'S TRADING POST" },
	Trader_hugh = { Store = "SILAS'S TRADING POST" },
	Trader_joel = { Store = "VESPER'S TRADING POST" },
}
local BURNT = { Burnt = true, BurntSouth = true, Wasteland = true }
for _, p in require(game.ReplicatedStorage.World.TerrainGen:Clone()).ROADSIDE do
	if p.name:upper() == p.name then -- the ones with a signboard
		SIGNS[p.id] = { Building = p.name }
	end
	local region = workspace[p.id]:GetAttribute("Region")
	BURNT[p.id] = region == "burnt" or region == "waste"
end
-- each upper floor gets one of these, in this order until the walls are full; none of them holds loot
local ROOMS = {
	{ "Bookshelf", "TableWood", "ChairWood", "CardboardStack", "FloorLamp", "Armchair", "TrashPile" },
	{ "BedFrame", "FloorLamp", "Sofa", "CRTTelevision", "ChairBroken", "CardboardStack", "Bookshelf" },
	{ "CardboardStack", "Pallet", "TyreStack", "ChairBroken", "CardboardStack", "TableWood", "TrashPile" },
}
local buildings = game.ServerStorage.Buildings
local rng = Random.new(41)
local done = { signs = 0, pieces = 0, lowered = 0, lighter = 0 }

local function lowest(m: Model): number
	local low = math.huge
	for _, b in m:GetDescendants() do
		if b:IsA("BasePart") then
			local s, c = b.Size, b.CFrame
			low = math.min(low, b.Position.Y - (math.abs(c.XVector.Y) * s.X + math.abs(c.YVector.Y) * s.Y + math.abs(c.ZVector.Y) * s.Z) / 2)
		end
	end
	return low
end

for town, shops in SIGNS do
	for shop, words in shops do
		local home = workspace[town][shop]
		local sign = home:FindFirstChild("ShopSign") or home:FindFirstChild("DisplayShopSign")
		if not sign or sign:FindFirstChild("SignName") then
			continue
		end
		local wood = sign:FindFirstChildWhichIsA("BasePart", true)
		local board = Instance.new("Part")
		board.Name, board.Size = "SignName", Vector3.new(16.1, 1.86, 0.1)
		board.CFrame = wood.CFrame * CFrame.new(0, 0, -wood.Size.Z / 2 - 0.02)
		board.Material, board.Color = Enum.Material.WoodPlanks, if BURNT[town] then Color3.fromRGB(96, 80, 60) else Color3.fromRGB(150, 122, 78)
		board.Anchored, board.CanCollide, board.CanTouch, board.CanQuery, board.CastShadow = true, false, false, false, false
		board:SetAttribute("Finish", true)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 1, 260
		local text = Instance.new("TextLabel")
		text.Size, text.Position, text.BackgroundTransparency = UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07), 1
		text.Text, text.TextScaled, text.TextColor3, text.TextTransparency = words, true, Color3.fromRGB(38, 28, 20), 0.12
		text.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
		text.Parent = gui
		gui.Parent = board
		board.Parent = sign
		done.signs += 1
	end
end

local solid = OverlapParams.new()
for _, town in workspace:GetChildren() do
	for _, shop in if town:IsA("Folder") then town:GetChildren() else {} do
		for level = 1, 2 do
			if not shop:GetAttribute(`Open{level}`) or shop:GetAttribute(`Furnished{level}`) then
				continue
			end
			local base = math.huge
			for _, m in shop:GetChildren() do
				base = if m.Name == "ShopFloor" then math.min(base, m:GetBoundingBox().Position.Y) else base
			end
			local tiles, ladders = {}, {}
			for _, m in shop:GetChildren() do
				local box, size = m:GetBoundingBox()
				if m.Name == "ShopFloor" and math.round((box.Position.Y - base) / 12) == level then
					table.insert(tiles, { at = box.Position, top = box.Position.Y + size.Y / 2 })
				elseif m.Name == "Ladder" then
					table.insert(ladders, box.Position)
				end
			end
			local room = ROOMS[rng:NextInteger(1, #ROOMS)]
			for _, name in room do
				local model = buildings[name]
				for _ = 1, 60 do
					local tile = tiles[rng:NextInteger(1, #tiles)]
					local eye = Vector3.new(tile.at.X + rng:NextNumber(-5, 5), tile.top + 1.5, tile.at.Z + rng:NextNumber(-5, 5))
					local toWall = ({ Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis })[rng:NextInteger(1, 4)]
					local wall = workspace:Raycast(eye, toWall * 14)
					local panel = wall and wall.Instance:FindFirstAncestorOfClass("Model")
					if not panel or not panel.Name:find("^ShopWall") then
						continue
					end
					local box, size = model:GetBoundingBox()
					if size.Y > 4.5 and panel.Name:find("Window") then
						continue -- nothing tall in front of a window
					end
					local away = size.Z / 2 + 0.35
					local spot = wall.Position - toWall * away
					spot = Vector3.new(spot.X, tile.top + size.Y / 2 + 0.02, spot.Z)
					local put = CFrame.lookAt(spot, spot - toWall)
					local clear = #workspace:GetPartBoundsInBox(put, size * 0.94, solid) == 0
					for _, l in ladders do
						clear = clear and ((l - spot) * Vector3.new(1, 0, 1)).Magnitude > 5.5 + math.max(size.X, size.Z) / 2
					end
					for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do -- floor under every corner
						local foot = (put * CFrame.new(size.X / 2 * s[1], 0, size.Z / 2 * s[2])).Position
						local hit = workspace:Raycast(foot, Vector3.new(0, -size.Y / 2 - 0.6, 0))
						clear = clear and hit ~= nil
					end
					if clear then
						local m = model:Clone()
						m:PivotTo(put * box:ToObjectSpace(model:GetPivot()))
						m:SetAttribute("Finish", true)
						for _, b in m:GetDescendants() do
							if b:IsA("BasePart") then
								b.Anchored = true
							end
						end
						m.Parent = shop
						done.pieces += 1
						break
					end
				end
			end
			shop:SetAttribute(`Furnished{level}`, true)
			task.wait()
		end
	end
	local street = town:IsA("Folder") and town:FindFirstChild("Street")
	for _, m in if street then street:GetChildren() else {} do
		if m:IsA("Model") and not m:GetAttribute("Lowered") then
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { m }
			local low, box = lowest(m), m:GetBoundingBox()
			local hit = workspace:Raycast(Vector3.new(box.X, low + 1, box.Z), Vector3.new(0, -3, 0), params)
			local gap = if hit then low - hit.Position.Y else 0
			if gap > 0.12 and gap < 0.6 then
				m:PivotTo(m:GetPivot() - Vector3.new(0, gap - 0.02, 0))
				m:SetAttribute("Lowered", gap - 0.02)
				done.lowered += 1
			end
		end
	end
	for _, skin in if BURNT[town.Name] then town:GetDescendants() else {} do
		if skin:IsA("SurfaceAppearance") and not skin:GetAttribute("OldColor") then
			local h, s, v = skin.Color:ToHSV()
			if v < 0.8 then
				skin:SetAttribute("OldColor", skin.Color)
				skin.Color = Color3.fromHSV(h, s, math.min(0.95, v * 1.6))
				done.lighter += 1
			end
		end
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Finish towns")
return game:GetService("HttpService"):JSONEncode(done)
