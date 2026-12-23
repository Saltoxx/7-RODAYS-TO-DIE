--!strict
-- Every item, recipe and searchable thing in the world, shared by server and client. Change numbers here.
local Items = {}

export type Stack = { id: string, n: number, grade: number?, wear: number?, clip: number? }
export type Store = { [number]: Stack }
export type Recipe = { id: string, makes: number, seconds: number, kind: string, needs: { { any } }, locked: string? }
export type Item = {
	name: string, text: string, model: string,
	scale: number?, tint: Color3?,
	stack: number?, -- most in one place; tools never stack
	-- tools and weapons
	uses: number?, damage: number?, wood: number?, stone: number?, metal: number?, dig: number?, upgradePower: number?, -- damage to bodies, materials, terrain, and base repair/upgrade speed
	seconds: number?, reach: number?, effort: number?, -- one swing or shot; stamina it costs
	thrust: boolean?, light: Color3?,
	-- placeable building piece id (in Building.PIECES)
	place: string?,
	-- guns
	ammo: string?, clip: number?, pellets: number?, spread: number?, reload: number?, auto: boolean?, sound: string?, muzzle: Vector3?, optic: string?, aimFov: number?,
	-- food and medicine
	food: number?, water: number?, health: number?, said: string?,
	-- how it is held: where the model's grip sits from the eye, and the second hand from the grip
	hold: CFrame?, aim: CFrame?, left: CFrame?, hand: CFrame?,
}
export type Thing = {
	name: string,
	take: { any }?, -- picked up whole: item, amount
	loot: string?, rolls: { number }?, -- searched
	made: string?, health: number?, gives: { any }?, -- broken up: what it is made of, item, total amount
	falls: boolean?,
}

local rad = math.rad
local function pose(x: number, y: number, z: number, pitch: number?, yaw: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(rad(pitch or 0), rad(yaw or 0), rad(roll or 0))
end
local ONE = pose(0.62, -0.68, -1.36, -14, 20, 8)
local UNDER = CFrame.Angles(0, 0, math.pi / 2) -- palm up under a barrel or shaft

Items.ALL = {
	-- melee and tools (each individually posed for first-person clarity, blade angle, and grip seat)
	stoneaxe = { name = "Stone Axe", text = "A sharp rock tied to a stick. Chops, digs, and upgrades frames.", model = "StoneAxe", uses = 120, damage = 14, wood = 22, stone = 20, metal = 9, dig = 42, upgradePower = 1, seconds = 0.85, reach = 7, effort = 7, hold = pose(0.68, -0.72, -1.52, -14, 24, 12), hand = CFrame.new(0, -0.1, 0) },
	woodclub = { name = "Wooden Club", text = "A heavy branch with the bark still on it.", model = "WoodenClub", uses = 110, damage = 20, wood = 7, stone = 4, metal = 3, seconds = 0.9, reach = 7.5, effort = 8, hold = pose(0.76, -0.68, -1.6, -16, 18, 12), hand = CFrame.new(0, -0.08, 0) },
	club = { name = "Nailed Bat", text = "Slow swing, heavy hit. Best aimed at the head.", model = "NailBat", uses = 140, damage = 32, wood = 9, stone = 4, metal = 4, seconds = 1, reach = 7.5, effort = 11, hold = pose(0.66, -0.84, -1.94, -12, 18, 28), hand = CFrame.new(0, 0.28, 0), left = pose(0, -0.22, 0, 0, -24, 0) },
	axe = { name = "Fire Axe", text = "Cuts wood fast. Cuts other things too.", model = "FireAxe", uses = 260, damage = 36, wood = 46, stone = 12, metal = 12, dig = 28, seconds = 1.05, reach = 7.5, effort = 11, hold = pose(0.72, -1.04, -2.02, -14, 30, 26), hand = CFrame.new(0, 0.48, 0), left = pose(0, -0.38, 0, 0, -26, 0) },
	sledge = { name = "Sledgehammer", text = "Breaks stone, doors, and digs rock fast.", model = "Sledgehammer", uses = 260, damage = 46, wood = 18, stone = 50, metal = 20, dig = 95, seconds = 1.35, reach = 7.5, effort = 16, hold = pose(0.68, -0.88, -1.88, -14, 28, 28), hand = CFrame.new(0, 0.36, 0), left = pose(0, -0.52, 0, 0, -26, 0) },
	hammer = { name = "Claw Hammer", text = "Right-click any base block to repair or upgrade it fast.", model = "ClawHammer", scale = 1.24, uses = 200, damage = 15, wood = 16, stone = 10, metal = 12, upgradePower = 2, seconds = 0.65, reach = 6.5, effort = 5, hold = pose(0.62, -0.44, -1.26, -12, 28, 12), hand = CFrame.new(0, -0.32, 0) },
	wrench = { name = "Wrench", text = "Takes cars and machines apart for more than a hammer will.", model = "Wrench", scale = 1.26, uses = 260, damage = 14, wood = 6, stone = 4, metal = 42, upgradePower = 1, seconds = 0.8, reach = 6.5, effort = 6, hold = pose(0.62, -0.44, -1.22, -12, 34, 12), hand = CFrame.new(0, -0.28, 0) },
	crowbar = { name = "Crowbar", text = "Pries open doors and digs stubborn dirt.", model = "Crowbar", uses = 300, damage = 24, wood = 20, stone = 8, metal = 24, dig = 36, seconds = 0.85, reach = 7, effort = 8, hold = pose(0.68, -0.52, -1.5, -14, 28, 12), hand = CFrame.new(0, -0.58, 0) },
	knife = { name = "Hunting Knife", text = "Quick and quiet. You have to be close.", model = "HuntingKnife", scale = 1.22, uses = 160, damage = 18, wood = 4, stone = 2, metal = 2, seconds = 0.5, reach = 6, effort = 4, thrust = true, hold = pose(0.56, -0.42, -1.16, -24, 34, 18), hand = CFrame.new(0, -0.22, 0) },
	machete = { name = "Machete", text = "Clears brush, clears a doorway.", model = "Machete", uses = 200, damage = 28, wood = 14, stone = 3, metal = 3, seconds = 0.7, reach = 7, effort = 7, hold = pose(0.66, -0.56, -1.44, -16, 36, 14), hand = CFrame.new(0, -0.06, 0) },
	spear = { name = "Spear", text = "Keeps them a body length away.", model = "Spear", uses = 120, damage = 27, wood = 6, stone = 3, metal = 3, seconds = 0.95, reach = 10, effort = 9, thrust = true, hold = pose(0.76, -0.54, -1.36, -60, 14, 6), hand = CFrame.new(0, -0.28, 0) * CFrame.Angles(rad(18), 0, 0), left = pose(0, 0.72, 0, 0, -10, 0) * UNDER },
	torch = { name = "Torch", text = "Light, heat, and a bad idea indoors.", model = "Torch", uses = 90, damage = 11, wood = 4, stone = 2, metal = 2, seconds = 0.85, reach = 6.5, effort = 6, light = Color3.fromRGB(255, 158, 74), hold = pose(0.72, -0.62, -1.44, -10, 14, -6), hand = CFrame.new(0, -0.18, 0) },
	lantern = { name = "Oil Lantern", text = "Light for one room.", model = "OilLantern", stack = 5, light = Color3.fromRGB(255, 190, 110), hold = pose(0.66, 0.14, -1.46, 0, -18, 0), hand = CFrame.new(-0.04, -0.02, 0.02) * CFrame.Angles(rad(-72), 0, 0) },
	-- guns (pistol untouched; long guns tucked into right shoulder pocket at chest-ready height)
	pistol = { name = "Old Pistol", text = "Loud. Every shot tells them where you are.", model = "Pistol", scale = 1.24, uses = 300, damage = 26, wood = 3, stone = 2, metal = 3, seconds = 0.2, reach = 260, ammo = "bullets", clip = 12, pellets = 1, spread = 0.9, reload = 1.7, sound = "pistol", muzzle = Vector3.new(0, 0.32, -0.68), aimFov = 0.82, hold = pose(0.36, -0.34, -1.26, 2, 6, 0), aim = pose(0, -0.38, -1.14), hand = CFrame.new(0.01, -0.08, 0.04), left = pose(-0.06, -0.18, 0.08, 0, -24, 10) },
	rifle = { name = "Hunting Rifle", text = "One round at a time. Make it count.", model = "HuntingRifle", uses = 300, damage = 85, wood = 8, stone = 5, metal = 8, seconds = 1.15, reach = 700, ammo = "rounds", clip = 5, pellets = 1, spread = 0.25, reload = 2.6, sound = "rifle", muzzle = Vector3.new(0, 0.2, -3.05), optic = "scope", aimFov = 0.3, hold = pose(0.48, -0.62, -0.74, 1, 3, 0), aim = pose(0, -0.38, -0.82), hand = CFrame.new(0.02, -0.1, 0.06), left = pose(-0.02, -0.04, -0.96, 0, -14, 0) * UNDER },
	ar = { name = "Assault Rifle", text = "Eats rounds faster than you can find them.", model = "AssaultRifle", uses = 500, damage = 32, wood = 4, stone = 3, metal = 5, seconds = 0.11, reach = 450, ammo = "rounds", clip = 30, pellets = 1, spread = 1.1, reload = 2.3, auto = true, sound = "ar", muzzle = Vector3.new(0, 0.22, -2.14), optic = "holo", aimFov = 0.66, hold = pose(0.48, -0.64, -0.68, 1, 3, 0), aim = pose(0, -0.5, -0.86), hand = CFrame.new(0.02, -0.12, 0.05), left = pose(-0.02, -0.06, -0.98, 0, -14, 0) * UNDER },
	shotgun = { name = "Shotgun", text = "Clears a hallway. Then you had better be moving.", model = "Shotgun", uses = 260, damage = 17, wood = 3, stone = 2, metal = 3, seconds = 0.95, reach = 110, ammo = "shells", clip = 6, pellets = 9, spread = 4, reload = 2.8, sound = "shotgun", muzzle = Vector3.new(0, 0.16, -2.78), aimFov = 0.8, hold = pose(0.48, -0.58, -0.74, 2, 4, 0), aim = pose(0, -0.28, -0.84), hand = CFrame.new(0.02, -0.17, 0.06) * CFrame.Angles(rad(10), 0, 0), left = pose(-0.02, -0.06, -0.98, 0, -14, 0) * UNDER },
	bullets = { name = "9mm Rounds", text = "Count them twice.", model = "AmmoBox", scale = 0.34, stack = 150 },
	rounds = { name = "Rifle Rounds", text = "For the hunting rifle and the assault rifle.", model = "AmmoBox", scale = 0.42, tint = Color3.fromRGB(196, 206, 170), stack = 150 },
	shells = { name = "Shotgun Shells", text = "Buckshot. Two still have price tags on.", model = "AmmoBox", scale = 0.38, tint = Color3.fromRGB(236, 150, 128), stack = 100 },
	-- food and medicine
	can = { name = "Canned Stew", text = "The label is gone. Smells fine. Probably fine.", model = "FoodCan", stack = 10, food = 30, water = 4, said = "You ate cold stew" },
	water = { name = "Jar of Water", text = "Boiled twice.", model = "WaterJar", stack = 10, water = 35, said = "You drank something" },
	bandage = { name = "Bandage", text = "Gives back a little health.", model = "BandageRoll", stack = 10, health = 25, said = "Patched up" },
	pills = { name = "Painkillers", text = "Out of date by six years. They still work.", model = "PillBottle", stack = 5, health = 45, water = -8, said = "The pain fades" },
	-- materials
	wood = { name = "Wood Planks", text = "Pulled off pallets and fences. Everything you build starts here.", model = "PlankBundle", scale = 0.5, stack = 500 },
	stone = { name = "Rubble", text = "Broken concrete and rock. Packs into walls that take a beating.", model = "StonePile", scale = 0.6, stack = 500 },
	scrap = { name = "Scrap Metal", text = "Bent pipe and plate. Rusted, but it still holds.", model = "ScrapMetalPile", scale = 0.5, stack = 500 },
	cloth = { name = "Rags", text = "Torn shirts and curtains, cut into strips.", model = "ClothPile", stack = 100 },
	nails = { name = "Nails", text = "Straightened by hand.", model = "NailPile", scale = 0.6, stack = 250 },
	gas = { name = "Gas Can", text = "Runs the generator for one night.", model = "FuelCan", scale = 0.7, stack = 5 },
	tape = { name = "Duct Tape", text = "Fixes nearly everything. Use a worn tool to patch it up.", model = "TapeRoll", stack = 10 },
	battery = { name = "Car Battery", text = "Heavy. Still holds a charge.", model = "CarBattery", scale = 0.7, stack = 1 },
	-- placeable building blocks, defences & base stations (LMB to place, R to rotate)
	frame = { name = "Wood Frame", text = "Place on the 4-stud grid, then upgrade with a Claw Hammer or Stone Axe.", model = "WoodFrame", scale = 0.2, stack = 100, place = "frame" },
	panel = { name = "Wood Wall Panel", text = "Thin timber cover. Upgrades to concrete.", model = "PlankPanel", scale = 0.2, stack = 50, place = "panel" },
	stairs = { name = "Wood Stairs", text = "Walkable ramp or staircase. Upgrades to concrete.", model = "PlankStairs", scale = 0.2, stack = 50, place = "stairs" },
	door = { name = "Wood Door", text = "Press E to open or shut. Upgrade to steel before Horde Night.", model = "WoodDoor", scale = 0.14, stack = 10, place = "door" },
	bars = { name = "Iron Bars", text = "Fire through the grate while keeping the infected back.", model = "IronBars", scale = 0.2, stack = 25, place = "bars" },
	barricade = { name = "Window Barricade", text = "Quick boards for sealing a breach or window.", model = "Barricade", scale = 0.2, stack = 25, place = "barricade" },
	ladder = { name = "Wood Ladder", text = "Climb straight up walls and watchtowers.", model = "Ladder", scale = 0.2, stack = 20, place = "ladder" },
	spikes = { name = "Wood Spikes", text = "Anything that walks over them bleeds. Lasts about 4 hits.", model = "SpikeTrap", scale = 0.2, stack = 50, place = "spikes" },
	wire = { name = "Barbed Wire", text = "Snags and slows the horde inside your kill lane.", model = "BarbedWire", scale = 0.14, stack = 20, place = "wire" },
	sandbag = { name = "Sandbag Wall", text = "Low heavy firing cover.", model = "SandbagWall", scale = 0.14, stack = 15, place = "sandbag" },
	palisade = { name = "Wood Palisade", text = "Tall spiked log perimeter wall.", model = "Palisade", scale = 0.12, stack = 15, place = "palisade" },
	crate = { name = "Storage Crate", text = "Placeable chest for stashing ammo and spare materials.", model = "StorageCrate", scale = 0.2, stack = 10, place = "crate" },
	campfire = { name = "Campfire", text = "Warm firelight for camp and night watches.", model = "Campfire", scale = 0.18, stack = 5, place = "campfire" },
	floodlight = { name = "Floodlight", text = "High-beam spotlight to light up the kill zone on Horde Night.", model = "Floodlight", scale = 0.14, stack = 5, place = "floodlight" },
} :: { [string]: Item }

Items.BELT, Items.BAG, Items.LOOT = 10, 45, 21

Items.KINDS = { { "hammer", "Basics" }, { "house", "Building" }, { "weapon", "Weapons" }, { "health", "Medical" }, { "food", "Food" } }

Items.RECIPES = {
	{ id = "stoneaxe", makes = 1, seconds = 4, kind = "Basics", needs = { { "wood", 6 }, { "stone", 6 }, { "cloth", 1 } } },
	{ id = "woodclub", makes = 1, seconds = 4, kind = "Weapons", needs = { { "wood", 14 } } },
	{ id = "torch", makes = 1, seconds = 2, kind = "Basics", needs = { { "wood", 4 }, { "cloth", 2 } } },
	{ id = "spear", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 12 }, { "stone", 6 }, { "cloth", 1 } } },
	{ id = "bandage", makes = 1, seconds = 2, kind = "Medical", needs = { { "cloth", 4 } } },
	{ id = "nails", makes = 12, seconds = 3, kind = "Basics", needs = { { "scrap", 4 } } },
	{ id = "hammer", makes = 1, seconds = 5, kind = "Basics", needs = { { "wood", 6 }, { "scrap", 10 } } },
	{ id = "club", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 12 }, { "nails", 10 }, { "tape", 1 } } },
	{ id = "axe", makes = 1, seconds = 6, kind = "Basics", needs = { { "wood", 10 }, { "scrap", 45 }, { "tape", 1 } } },
	{ id = "wrench", makes = 1, seconds = 6, kind = "Basics", needs = { { "scrap", 40 } } },
	{ id = "machete", makes = 1, seconds = 6, kind = "Weapons", needs = { { "wood", 4 }, { "scrap", 38 }, { "tape", 1 } } },
	{ id = "frame", makes = 2, seconds = 2, kind = "Building", needs = { { "wood", 6 } } },
	{ id = "panel", makes = 2, seconds = 2, kind = "Building", needs = { { "wood", 6 } } },
	{ id = "stairs", makes = 1, seconds = 3, kind = "Building", needs = { { "wood", 8 } } },
	{ id = "door", makes = 1, seconds = 4, kind = "Building", needs = { { "wood", 12 }, { "nails", 4 } } },
	{ id = "bars", makes = 2, seconds = 4, kind = "Building", needs = { { "scrap", 14 } } },
	{ id = "barricade", makes = 2, seconds = 3, kind = "Building", needs = { { "wood", 8 }, { "nails", 4 } } },
	{ id = "ladder", makes = 2, seconds = 3, kind = "Building", needs = { { "wood", 8 }, { "nails", 4 } } },
	{ id = "spikes", makes = 2, seconds = 4, kind = "Building", needs = { { "wood", 20 }, { "nails", 6 } } },
	{ id = "wire", makes = 1, seconds = 4, kind = "Building", needs = { { "scrap", 12 }, { "wood", 6 } } },
	{ id = "sandbag", makes = 1, seconds = 4, kind = "Building", needs = { { "stone", 16 }, { "cloth", 4 } } },
	{ id = "palisade", makes = 1, seconds = 5, kind = "Building", needs = { { "wood", 22 }, { "nails", 6 } } },
	{ id = "crate", makes = 1, seconds = 4, kind = "Building", needs = { { "wood", 14 }, { "nails", 6 } } },
	{ id = "campfire", makes = 1, seconds = 3, kind = "Building", needs = { { "stone", 10 }, { "wood", 8 } } },
	{ id = "floodlight", makes = 1, seconds = 5, kind = "Building", needs = { { "scrap", 14 }, { "battery", 1 } } },
	{ id = "lantern", makes = 1, seconds = 4, kind = "Building", needs = { { "scrap", 8 }, { "gas", 1 } } },
	{ id = "bullets", makes = 10, seconds = 6, kind = "Weapons", needs = { { "scrap", 12 } }, locked = "Needs Gunsmith 2" },
	{ id = "pistol", makes = 1, seconds = 12, kind = "Weapons", needs = { { "scrap", 60 }, { "tape", 3 } }, locked = "Needs Gunsmith 4" },
} :: { Recipe }

-- shortcut: made-up progress for the horde page, replace when hordes exist. Text, done, how far.
Items.READY = {
	{ "Walls standing", true, "24/24" }, { "Spikes placed", false, "18/30" }, { "Rounds stocked", false, "43/150" },
	{ "Bandages packed", true, "5/4" }, { "Generator fuelled", false, "0/2" }, { "Back exit clear", true, "" },
} :: { { any } }

-- WORLD: a model's name decides what can be done with it. --------------------------------------------------------------------------------
local THINGS: { [string]: Thing } = {}
Items.THINGS = THINGS
local function take(model: string, id: string, n: number)
	THINGS[model] = { name = Items.ALL[id].name, take = { id, n } }
end
take("FoodCan", "can", 1)
take("WaterJar", "water", 1)
take("BandageRoll", "bandage", 1)
take("PillBottle", "pills", 1)
take("FuelCan", "gas", 1)
take("CarBattery", "battery", 1)
take("PlankBundle", "wood", 24)
take("StonePile", "stone", 18)
take("ScrapMetalPile", "scrap", 20)
take("ClothPile", "cloth", 6)
take("Wrench", "wrench", 1)

local function search(models: { string }, name: string, loot: string, low: number, high: number)
	for _, model in models do
		THINGS[model] = { name = name, loot = loot, rolls = { low, high } }
	end
end
search({ "Fridge" }, "Fridge", "kitchen", 1, 4)
search({ "Stove" }, "Stove", "kitchen", 0, 2)
search({ "KitchenSinkUnit" }, "Kitchen Sink", "kitchen", 0, 3)
search({ "KitchenCupboard" }, "Cupboard", "kitchen", 1, 3)
search({ "MedicineCabinet" }, "Medicine Cabinet", "medical", 1, 4)
search({ "AmmoBox" }, "Ammo Box", "ammo", 2, 4)
search({ "WeaponCrate" }, "Weapon Crate", "guns", 3, 5)
search({ "Safe" }, "Safe", "guns", 2, 3)
search({ "ToolChest" }, "Tool Chest", "tools", 3, 5)
search({ "Workbench" }, "Workbench", "tools", 1, 3)
search({ "Locker" }, "Locker", "locker", 1, 4)
search({ "Backpack" }, "Backpack", "locker", 2, 4)
search({ "DuffelBag" }, "Duffel Bag", "locker", 2, 4)
search({ "StorageCrate" }, "Storage Crate", "tools", 2, 5)
search({ "CardboardStack" }, "Boxes", "junk", 1, 3)
search({ "TrashCan" }, "Trash Can", "junk", 0, 3)
search({ "TrashPile" }, "Trash", "junk", 1, 3)
search({ "Dumpster" }, "Dumpster", "junk", 2, 5)
search({ "Desk", "FilingCabinet" }, "Desk", "junk", 0, 3)
search({ "Mailbox" }, "Mailbox", "junk", 0, 1)
search({ "CashRegister" }, "Cash Register", "junk", 0, 2)
search({ "ShelfGondola" }, "Shop Shelf", "shop", 1, 4)
search({ "ShelfGondolaBroken" }, "Shop Shelf", "shop", 0, 2)
search({ "WreckedSedan", "WreckedPickup" }, "Wrecked Car", "car", 1, 3)
THINGS.FilingCabinet.name = "Filing Cabinet"

local function breaks(models: { string }, name: string, made: string, health: number, id: string, amount: number, falls: boolean?)
	for _, model in models do
		local thing: Thing = THINGS[model] or { name = name }
		thing.made, thing.health, thing.gives, thing.falls = made, health, { id, amount }, falls
		THINGS[model] = thing
	end
end
breaks({ "PineTallA", "PineTallB", "PineSnowA", "PineSnowB", "OakBig" }, "Tree", "wood", 420, "wood", 90, true)
breaks({ "OakAutumn", "DeadTree", "BurntPine", "BurntTreeA" }, "Tree", "wood", 260, "wood", 50, true)
breaks({ "PineYoung" }, "Young Pine", "wood", 130, "wood", 22, true)
breaks({ "FallenLog", "Stump" }, "Dead Wood", "wood", 150, "wood", 35)
breaks({ "BoulderA", "BoulderB", "BoulderRedA", "BoulderRedB" }, "Boulder", "stone", 340, "stone", 80)
breaks({ "RoadBarrier" }, "Concrete Barrier", "stone", 200, "stone", 30)
breaks({ "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt" }, "Burnt Car", "metal", 460, "scrap", 90)
breaks({ "TableWood", "ChairWood", "ChairBroken", "Bookshelf", "Desk", "Pallet", "SawhorseBlock" }, "Furniture", "wood", 70, "wood", 10)
breaks({ "Sofa", "Armchair", "BedFrame", "Curtains", "Rug" }, "Furniture", "wood", 80, "cloth", 9)
breaks({ "Fridge", "Stove", "KitchenSinkUnit", "Locker", "FilingCabinet", "Dumpster", "ShelfGondola", "ShelfGondolaBroken", "ShelfGondolaBare", "TrashCan", "Mailbox", "CRTTelevision", "FloorLamp", "OilDrum", "OilDrumPaint" }, "Scrap", "metal", 110, "scrap", 14)
THINGS.TableWood.name, THINGS.Bookshelf.name, THINGS.Pallet.name, THINGS.Sofa.name = "Table", "Bookshelf", "Pallet", "Sofa"
THINGS.CRTTelevision.name, THINGS.FloorLamp.name, THINGS.ShelfGondolaBare.name = "Television", "Lamp", "Empty Shelf"
THINGS.OilDrum.name, THINGS.OilDrumPaint.name = "Drum", "Drum"

-- The thing a part belongs to, or nothing. Items on the ground carry their own numbers.
function Items.thing(part: Instance?): (Instance?, Thing?)
	while part and part ~= workspace do
		local id = part:GetAttribute("Item")
		local n = part:GetAttribute("N")
		if id and n then
			return part, { name = Items.ALL[id :: string].name, take = { id, n } }
		end
		local thing = THINGS[part.Name]
		if thing and part:IsA("Model") then
			return part, thing
		end
		part = part.Parent
	end
	return nil, nil
end

-- STORES ----------------------------------------------------------------------------------------------------------------------------------
function Items.count(store: Store, id: string): number
	local total = 0
	for _, stack in store do
		total += if stack.id == id then stack.n else 0
	end
	return total
end

-- Fills matching stacks, then empty places. Returns how many did not fit.
function Items.add(store: Store, item: Stack, places: number): number
	local left = item.n
	local most = if Items.ALL[item.id].uses then 1 else Items.ALL[item.id].stack or 1
	for place = 1, places do
		local stack = store[place]
		if left > 0 and stack and stack.id == item.id and stack.n < most then
			local moved = math.min(left, most - stack.n)
			stack.n += moved
			left -= moved
		end
	end
	for place = 1, places do
		if left > 0 and not store[place] then
			local stack = table.clone(item)
			stack.n = math.min(left, most)
			store[place] = stack
			left -= stack.n
		end
	end
	return left
end

-- Takes up to n of an item and returns how many it got.
function Items.remove(store: Store, id: string, n: number): number
	local left = n
	for place, stack in table.clone(store) do
		if stack.id == id and left > 0 then
			local taken = math.min(left, stack.n)
			stack.n -= taken
			left -= taken
			if stack.n == 0 then
				store[place] = nil
			end
		end
	end
	return n - left
end

-- Remotes cut a list short at its first gap, so stores travel with text keys.
function Items.pack(store: Store): { [string]: Stack }
	local out = {}
	for place, stack in store do
		out[tostring(place)] = stack
	end
	return out
end
function Items.unpack(sent: { [string]: Stack }, into: Store)
	table.clear(into)
	for place, stack in sent do
		into[tonumber(place) :: number] = stack
	end
end

-- A new item as it is found or made. Tools get a condition.
function Items.new(id: string, n: number, wear: number?): Stack
	local item = Items.ALL[id]
	return { id = id, n = n, grade = if item.uses then 1 else nil, wear = if item.uses then wear or 1 else nil, clip = if item.clip then 0 else nil }
end

return Items
