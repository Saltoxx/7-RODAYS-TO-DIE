--!strict
-- Every item, recipe and searchable thing in the world, shared by server and client. Change numbers here.
local Items = {}

export type Stack = { id: string, n: number, grade: number?, wear: number?, clip: number?, mods: { string }?, fuel: number? }
export type Store = { [number]: Stack }
export type Recipe = {
	id: string,
	makes: number,
	seconds: number,
	kind: string,
	needs: { { any } },
	locked: string?,
	station: string?, -- "campfire" | "forge" | "workbench"
	magReq: { any }?, -- { magId, minRank }
}
export type Item = {
	name: string, text: string, model: string,
	scale: number?, tint: Color3?,
	stack: number?, -- most in one place; tools never stack
	value: number?, -- Duke's Token trade value
	-- tools and weapons
	uses: number?, damage: number?, wood: number?, stone: number?, metal: number?, dig: number?, upgradePower: number?, -- damage to bodies, materials, terrain, and base repair/upgrade speed
	seconds: number?, reach: number?, effort: number?, -- one swing or shot; stamina it costs
	thrust: boolean?, light: Color3?, silent: boolean?,
	-- placeable building piece id (in Building.PIECES)
	place: string?,
	-- guns & archery
	ammo: string?, clip: number?, pellets: number?, spread: number?, reload: number?, auto: boolean?, sound: string?, muzzle: Vector3?, optic: string?, aimFov: number?,
	-- throwables & vehicles & magazines & armor & mods
	throwable: string?, -- "molotov" | "pipebomb" | "grenade"
	vehicle: string?, -- "bicycle" | "minibike" | "motorcycle" | "truck"
	mag: string?, -- Crafting Skill Magazine series id
	armorSlot: string?, -- "head" | "chest" | "gloves" | "boots"
	armorSet: string?,
	armorDR: number?,
	modEffect: string?, -- "suppressor" | "extmag" | "grip" | "radremover"
	-- food, first aid & status cures/buffs
	food: number?, water: number?, health: number?, said: string?,
	cureBleed: boolean?, cureInfect: number?, cureLeg: boolean?, buff: string?, buffDur: number?,
	-- how it is held: where the model's grip sits from the eye, and the second hand from the grip
	hold: CFrame?, aim: CFrame?, left: CFrame?, hand: CFrame?,
}
export type Thing = {
	name: string,
	take: { any }?, -- picked up whole: item, amount
	takeMag: boolean?, -- grants a random crafting magazine
	station: string?, -- interactive workstation ("campfire" | "forge" | "workbench")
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
	bow = { name = "Wooden Bow", text = "Silent stealth weapon. Crouch [C/Ctrl] for 2.5x sneak headshots.", model = "Bow", scale = 0.72, uses = 180, damage = 40, wood = 2, stone = 1, metal = 1, seconds = 0.85, reach = 220, ammo = "arrows", clip = 1, pellets = 1, spread = 0.45, reload = 0.8, sound = "swing", silent = true, aimFov = 0.82, hold = pose(0.32, -0.32, -1.35, 0, 12, -8), aim = pose(0.08, -0.20, -1.25, 0, 4, -5), hand = CFrame.new(0, 0, 0), left = pose(-0.22, 0.04, 0.24, 0, 0, 0), value = 48 },
	crossbow = { name = "Iron Crossbow", text = "Heavy silent bolt launcher. Devastating sneak damage.", model = "Crossbow", scale = 0.78, uses = 280, damage = 78, wood = 4, stone = 2, metal = 3, seconds = 1.05, reach = 360, ammo = "bolts", clip = 1, pellets = 1, spread = 0.2, reload = 1.35, sound = "swing", silent = true, aimFov = 0.68, hold = pose(0.42, -0.46, -1.06, 2, 5, 0), aim = pose(0, -0.32, -0.96), hand = CFrame.new(0.02, -0.06, 0.24), left = pose(-0.02, -0.04, -0.52, 0, -14, 0) * UNDER, value = 185 },
	bullets = { name = "9mm Rounds", text = "Count them twice.", model = "AmmoBox", scale = 0.34, stack = 150, value = 4 },
	rounds = { name = "Rifle Rounds", text = "For the hunting rifle and the assault rifle.", model = "AmmoBox", scale = 0.42, tint = Color3.fromRGB(196, 206, 170), stack = 150, value = 7 },
	shells = { name = "Shotgun Shells", text = "Buckshot. Two still have price tags on.", model = "AmmoBox", scale = 0.38, tint = Color3.fromRGB(236, 150, 128), stack = 100, value = 6 },
	arrows = { name = "Stone Arrows", text = "Silent ammunition for the Wooden Bow.", model = "AmmoBox", scale = 0.34, tint = Color3.fromRGB(168, 138, 96), stack = 100, value = 3 },
	bolts = { name = "Iron Bolts", text = "Armor-piercing bolts for the Iron Crossbow.", model = "AmmoBox", scale = 0.36, tint = Color3.fromRGB(132, 148, 166), stack = 100, value = 7 },
	-- throwables & explosives
	molotov = { name = "Fire Jar", text = "Left-click to throw. Ignites a burning fire pool on impact.", model = "WaterJar", scale = 0.85, tint = Color3.fromRGB(255, 116, 40), stack = 10, throwable = "molotov", light = Color3.fromRGB(255, 136, 48), value = 55 },
	pipebomb = { name = "Pipe Bomb", text = "Left-click to throw. 2.4s fuse blasting nearby infected.", model = "FoodCan", scale = 0.82, tint = Color3.fromRGB(142, 146, 154), stack = 10, throwable = "pipebomb", value = 68 },
	grenade = { name = "Frag Grenade", text = "Left-click to throw. High-explosive military fragmentation blast.", model = "FoodCan", scale = 0.6, tint = Color3.fromRGB(82, 112, 74), stack = 10, throwable = "grenade", value = 115 },
	-- food, drinks and first aid
	can = { name = "Canned Stew", text = "The label is gone. Smells fine. Probably fine.", model = "FoodCan", stack = 10, food = 30, water = 4, said = "You ate cold stew", value = 18 },
	stew = { name = "Meat Stew", text = "Hot campfire stew. Restores heavy hunger and health.", model = "FoodCan", tint = Color3.fromRGB(224, 152, 92), stack = 10, food = 65, water = 18, health = 25, said = "Ate hearty Meat Stew", value = 55 },
	water = { name = "Boiled Water", text = "Boiled clean over a campfire.", model = "WaterJar", stack = 10, water = 38, said = "You drank clean water", value = 14 },
	bandage = { name = "Bandage", text = "Treats an injury straight away and restores a little health.", model = "BandageRoll", stack = 10, health = 20, cureBleed = true, said = "Bandaged up", value = 16 },
	firstaid = { name = "First Aid Kit", text = "Treats an injury and restores most of your health.", model = "BandageRoll", tint = Color3.fromRGB(236, 92, 84), stack = 5, health = 75, cureBleed = true, said = "Applied First Aid Kit", value = 95 },
	wrap = { name = "Wound Wrap", text = "Clean cloth strips, wound tight. Restores a good amount of health.", model = "BandageRoll", tint = Color3.fromRGB(206, 190, 150), stack = 5, health = 45, said = "Wrapped up tight", value = 32 },
	honey = { name = "Jar of Honey", text = "Harvested from stumps & kitchens. Lowers Zombie Infection by 5%.", model = "WaterJar", tint = Color3.fromRGB(246, 194, 62), stack = 10, food = 12, cureInfect = 5, said = "Ate Honey (-5% Infection)", value = 40 },
	broth = { name = "Hot Broth", text = "Slow-cooked over a campfire. Lowers Zombie Infection by 12%.", model = "FoodCan", tint = Color3.fromRGB(196, 160, 96), stack = 5, food = 10, water = 10, cureInfect = 12, said = "Drank Hot Broth (-12% Infection)", value = 75 },
	honeysoup = { name = "Honey Soup", text = "Thick, sweet and scalding. Lowers Zombie Infection by 28%.", model = "FoodCan", tint = Color3.fromRGB(236, 180, 72), stack = 5, food = 20, water = 10, cureInfect = 28, said = "Ate Honey Soup (-28% Infection)", value = 160 },
	splint = { name = "Splint", text = "Stabilizes a Sprained or Broken Leg so you can move again.", model = "PlankBundle", scale = 0.35, tint = Color3.fromRGB(218, 212, 196), stack = 5, cureLeg = true, said = "Applied Splint to injured leg", value = 28 },
	dustmask = { name = "Dust Mask", text = "Wear it to keep Zombie Infection out. The filter lasts 3 minutes.", model = "BandageRoll", tint = Color3.fromRGB(150, 160, 164), stack = 5, buff = "mask", buffDur = 180, said = "Dust Mask on (Infection blocked)", value = 65 },
	trailmix = { name = "Trail Mix", text = "Nuts, oats and dried fruit. Run faster and carry a full bag easily for 2 minutes.", model = "ClothPile", scale = 0.5, tint = Color3.fromRGB(186, 140, 88), stack = 5, food = 8, buff = "snack", buffDur = 120, said = "Ate Trail Mix (+Speed & Carry)", value = 85 },
	coffee = { name = "Black Coffee", text = "Boosts Stamina regeneration by +50% for 3 minutes.", model = "WaterJar", tint = Color3.fromRGB(102, 72, 52), stack = 10, water = 22, buff = "coffee", buffDur = 180, said = "Drank Black Coffee (+Stamina Regen)", value = 42 },
	yucca = { name = "Yucca Juice", text = "Refreshing desert drink. Heavy hydration.", model = "WaterJar", tint = Color3.fromRGB(198, 114, 134), stack = 10, water = 55, food = 8, said = "Drank Yucca Juice", value = 36 },
	-- materials & smelted metals
	wood = { name = "Wood Planks", text = "Pulled off pallets and fences. Everything you build starts here.", model = "PlankBundle", scale = 0.5, stack = 500, value = 2 },
	stone = { name = "Rubble", text = "Broken concrete and rock. Packs into walls that take a beating.", model = "StonePile", scale = 0.6, stack = 500, value = 2 },
	scrap = { name = "Scrap Metal", text = "Bent pipe and plate. Smelt in a Forge into Forged Iron.", model = "ScrapMetalPile", scale = 0.5, stack = 500, value = 4 },
	forgediron = { name = "Forged Iron", text = "Smelted in a Forge. Used for workbenches, vehicles, and heavy gear.", model = "ScrapMetalPile", scale = 0.45, tint = Color3.fromRGB(146, 152, 162), stack = 250, value = 14 },
	forgedsteel = { name = "Forged Steel", text = "High-grade alloy forged from iron and coal/stone. Endgame gear & steel walls.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(168, 178, 192), stack = 250, value = 36 },
	gunpowder = { name = "Gunpowder", text = "Volatile propellant for crafting bullets, shells, and explosives.", model = "StonePile", scale = 0.45, tint = Color3.fromRGB(64, 64, 68), stack = 250, value = 10 },
	cloth = { name = "Rags", text = "Torn shirts and curtains, cut into strips.", model = "ClothPile", stack = 100, value = 3 },
	nails = { name = "Nails", text = "Straightened by hand.", model = "NailPile", scale = 0.6, stack = 250, value = 3 },
	gas = { name = "Gas Can", text = "Fuels vehicles, generators, and Fire Jars.", model = "FuelCan", scale = 0.7, stack = 20, value = 45 },
	tape = { name = "Duct Tape", text = "Fixes nearly everything. Use a worn tool to patch it up.", model = "TapeRoll", stack = 25, value = 18 },
	battery = { name = "Car Battery", text = "Heavy lead battery for vehicles and electrical rigs.", model = "CarBattery", scale = 0.7, stack = 5, value = 95 },
	-- crafting skill magazines ("Learn by Reading")
	mag_forge = { name = "Forge Ahead", text = "Crafting Magazine. Read [USE] to unlock Forge, Workbench & Forged Steel.", model = "Schematic", tint = Color3.fromRGB(236, 148, 74), stack = 20, mag = "forge", said = "Read Forge Ahead", value = 60 },
	mag_guns = { name = "Gunsmith Weekly", text = "Crafting Magazine. Read [USE] to unlock ammo, crossbows & firearms.", model = "Schematic", tint = Color3.fromRGB(232, 92, 82), stack = 20, mag = "guns", said = "Read Gunsmith Weekly", value = 75 },
	mag_vehicles = { name = "Vehicle Adventures", text = "Crafting Magazine. Read [USE] to unlock Bicycle, Minibike, Motorcycle & 4x4.", model = "Schematic", tint = Color3.fromRGB(102, 194, 240), stack = 20, mag = "vehicles", said = "Read Vehicle Adventures", value = 80 },
	mag_cooking = { name = "Home Cooking", text = "Crafting Magazine. Read [USE] to unlock Meat Stew, Coffee & Yucca Juice.", model = "Schematic", tint = Color3.fromRGB(152, 214, 102), stack = 20, mag = "cooking", said = "Read Home Cooking", value = 50 },
	mag_medical = { name = "Field Care", text = "Crafting Magazine. Read [USE] to unlock Hot Broth, First Aid Kits & Honey Soup.", model = "Schematic", tint = Color3.fromRGB(242, 126, 162), stack = 20, mag = "medical", said = "Read Field Care", value = 65 },
	mag_traps = { name = "Electrical Traps", text = "Crafting Magazine. Read [USE] to unlock Generators, Electric Fences & Turrets.", model = "Schematic", tint = Color3.fromRGB(246, 214, 78), stack = 20, mag = "traps", said = "Read Electrical Traps", value = 75 },
	-- placeable workstations, building blocks, defences & claims (LMB to place, R to rotate)
	forge = { name = "Forge", text = "Smelts scrap & stone into Forged Iron, Forged Steel, and Gunpowder. Press E to use.", model = "Forge", scale = 0.1, stack = 2, place = "forge", value = 180 },
	workbench = { name = "Workbench", text = "Assembles firearms, vehicles, armor, and powered traps. Press E to use.", model = "Workbench", scale = 0.12, stack = 2, place = "workbench", value = 240 },
	frame = { name = "Wood Frame", text = "Place on the 4-stud grid, then upgrade with a Claw Hammer or Stone Axe.", model = "WoodFrame", scale = 0.2, stack = 100, place = "frame" },
	panel = { name = "Wood Wall Panel", text = "Thin timber cover. Upgrades to concrete.", model = "PlankPanel", scale = 0.2, stack = 50, place = "panel" },
	stairs = { name = "Wood Stairs", text = "Walkable ramp or staircase. Upgrades to concrete.", model = "PlankStairs", scale = 0.2, stack = 50, place = "stairs" },
	door = { name = "Wood Door", text = "Press E to open or shut. Upgrade to steel before Horde Night.", model = "WoodDoor", scale = 0.14, stack = 10, place = "door" },
	bars = { name = "Iron Bars", text = "Fire through the grate while keeping the infected back.", model = "IronBars", scale = 0.2, stack = 25, place = "bars" },
	barricade = { name = "Window Barricade", text = "Quick boards for sealing a breach or window.", model = "Barricade", scale = 0.2, stack = 25, place = "barricade" },
	ladder = { name = "Wood Ladder", text = "Climb straight up walls and watchtowers.", model = "Ladder", scale = 0.2, stack = 20, place = "ladder" },
	spikes = { name = "Wood Spikes", text = "Anything that walks into them gets hurt. Lasts about 4 hits.", model = "SpikeTrap", scale = 0.2, stack = 50, place = "spikes" },
	wire = { name = "Barbed Wire", text = "Snags and slows the horde inside your kill lane.", model = "BarbedWire", scale = 0.14, stack = 20, place = "wire" },
	sandbag = { name = "Sandbag Wall", text = "Low heavy firing cover.", model = "SandbagWall", scale = 0.14, stack = 15, place = "sandbag" },
	palisade = { name = "Wood Palisade", text = "Tall spiked log perimeter wall.", model = "Palisade", scale = 0.12, stack = 15, place = "palisade" },
	crate = { name = "Storage Crate", text = "Placeable chest for stashing ammo and spare materials.", model = "StorageCrate", scale = 0.2, stack = 10, place = "crate" },
	campfire = { name = "Campfire", text = "Warm firelight for camp, cooking, and boiling water.", model = "Campfire", scale = 0.18, stack = 5, place = "campfire" },
	floodlight = { name = "Floodlight", text = "High-beam spotlight for Horde Night. Wire it to a generator.", model = "Floodlight", scale = 0.14, stack = 5, place = "floodlight" },
	bedroll = { name = "Bedroll", text = "Sets your respawn point and keeps ambient zombies from spawning nearby.", model = "Rug", scale = 0.16, tint = Color3.fromRGB(118, 146, 104), stack = 1, place = "bedroll" },
	claimblock = { name = "Land Claim Block", text = "Claims your base (110-stud safe zone from ambient spawns & PvP protection).", model = "SteelBlock", scale = 0.2, tint = Color3.fromRGB(122, 198, 134), stack = 1, place = "claimblock" },
	-- electricity grid & powered traps
	wiretool = { name = "Wire Tool", text = "Left-click a Generator then Left-click traps or posts to connect power wires.", model = "Wrench", scale = 1.15, tint = Color3.fromRGB(246, 206, 66), stack = 1, value = 65, hold = pose(0.62, -0.44, -1.22, -12, 34, 12), hand = CFrame.new(0, -0.28, 0) },
	generator = { name = "Generator Bank", text = "Burns Gas Cans to output 300W to wired traps & lights. Press [E] to toggle/refuel.", model = "Generator", scale = 0.14, stack = 2, place = "generator", value = 340 },
	efence = { name = "Electric Fence Post", text = "Wire two powered posts together to create a shocking stun-arc fence!", model = "IronBars", scale = 0.2, tint = Color3.fromRGB(96, 178, 236), stack = 10, place = "efence", value = 160 },
	bladetrap = { name = "Spinning Blade Trap", text = "Powered rotary steel blades that shred zombies stepping over it.", model = "SpikeTrap", scale = 0.2, tint = Color3.fromRGB(174, 182, 194), stack = 10, place = "bladetrap", value = 280 },
	darttrap = { name = "Dart Trap", text = "Powered corridor trap firing high-damage darts down its facing lane.", model = "StorageCrate", scale = 0.2, tint = Color3.fromRGB(132, 140, 152), stack = 10, place = "darttrap", value = 260 },
	turret = { name = "Auto Turret", text = "Powered automated defense turret that tracks & shoots zombies within 72 studs.", model = "Floodlight", scale = 0.14, tint = Color3.fromRGB(118, 134, 114), stack = 4, place = "turret", value = 520 },
	-- deployable drivable vehicles (Left-click while held to deploy in front of you!)
	bicycle = { name = "Bicycle", text = "Left-click to deploy. Silent human-powered ride with 9-slot basket.", model = "CarBattery", scale = 0.75, tint = Color3.fromRGB(108, 146, 98), stack = 1, vehicle = "bicycle", value = 320 },
	minibike = { name = "Minibike", text = "Left-click to deploy. Fast gas-powered scooter with headlight & 15-slot basket.", model = "CarBattery", scale = 0.85, tint = Color3.fromRGB(224, 126, 48), stack = 1, vehicle = "minibike", value = 720 },
	motorcycle = { name = "Motorcycle", text = "Left-click to deploy. High-speed road runner with 18-slot saddlebags.", model = "CarBattery", scale = 0.92, tint = Color3.fromRGB(186, 54, 46), stack = 1, vehicle = "motorcycle", value = 1450 },
	truck = { name = "4x4 Truck", text = "Left-click to deploy. 2-seat heavy off-roader with massive 21-slot trunk.", model = "CarBattery", scale = 1.05, tint = Color3.fromRGB(106, 114, 92), stack = 1, vehicle = "truck", value = 2800 },
	-- 4-slot armor sets (Head / Chest / Gloves / Boots + 4-piece Set Bonuses)
	armor_rogue_head = { name = "Rogue Hood", text = "Light Armor (Head). 4/4 Rogue: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.85, tint = Color3.fromRGB(58, 66, 74), armorSlot = "head", armorSet = "rogue", armorDR = 0.05, value = 120 },
	armor_rogue_chest = { name = "Rogue Vest", text = "Light Armor (Chest). 4/4 Rogue: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.95, tint = Color3.fromRGB(58, 66, 74), armorSlot = "chest", armorSet = "rogue", armorDR = 0.07, value = 150 },
	armor_rogue_gloves = { name = "Rogue Gloves", text = "Light Armor (Gloves). 4/4 Rogue: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.72, tint = Color3.fromRGB(58, 66, 74), armorSlot = "gloves", armorSet = "rogue", armorDR = 0.04, value = 100 },
	armor_rogue_boots = { name = "Rogue Boots", text = "Light Armor (Boots). 4/4 Rogue: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.8, tint = Color3.fromRGB(58, 66, 74), armorSlot = "boots", armorSet = "rogue", armorDR = 0.05, value = 110 },
	armor_scav_head = { name = "Scavenger Mask", text = "Medium Armor (Head). 4/4 Scavenger: +25% Loot Stage & +15% XP.", model = "ScrapMetalPile", scale = 0.55, tint = Color3.fromRGB(162, 134, 88), armorSlot = "head", armorSet = "scav", armorDR = 0.08, value = 190 },
	armor_scav_chest = { name = "Scavenger Jacket", text = "Medium Armor (Chest). 4/4 Scavenger: +25% Loot Stage & +15% XP.", model = "ScrapMetalPile", scale = 0.65, tint = Color3.fromRGB(162, 134, 88), armorSlot = "chest", armorSet = "scav", armorDR = 0.11, value = 230 },
	armor_scav_gloves = { name = "Scavenger Gloves", text = "Medium Armor (Gloves). 4/4 Scavenger: +25% Loot Stage & +15% XP.", model = "ScrapMetalPile", scale = 0.48, tint = Color3.fromRGB(162, 134, 88), armorSlot = "gloves", armorSet = "scav", armorDR = 0.07, value = 160 },
	armor_scav_boots = { name = "Scavenger Boots", text = "Medium Armor (Boots). 4/4 Scavenger: +25% Loot Stage & +15% XP.", model = "ScrapMetalPile", scale = 0.52, tint = Color3.fromRGB(162, 134, 88), armorSlot = "boots", armorSet = "scav", armorDR = 0.08, value = 175 },
	armor_miner_head = { name = "Miner Helmet", text = "Heavy Armor (Head). 4/4 Miner: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(224, 184, 58), armorSlot = "head", armorSet = "miner", armorDR = 0.11, value = 290 },
	armor_miner_chest = { name = "Miner Outfit", text = "Heavy Armor (Chest). 4/4 Miner: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.16, tint = Color3.fromRGB(224, 184, 58), armorSlot = "chest", armorSet = "miner", armorDR = 0.14, value = 340 },
	armor_miner_gloves = { name = "Miner Gloves", text = "Heavy Armor (Gloves). 4/4 Miner: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.12, tint = Color3.fromRGB(224, 184, 58), armorSlot = "gloves", armorSet = "miner", armorDR = 0.10, value = 250 },
	armor_miner_boots = { name = "Miner Boots", text = "Heavy Armor (Boots). 4/4 Miner: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.13, tint = Color3.fromRGB(224, 184, 58), armorSlot = "boots", armorSet = "miner", armorDR = 0.11, value = 265 },
	armor_cmd_head = { name = "Commando Helmet", text = "Heavy Military Armor (Head). 4/4 Commando: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(78, 96, 74), armorSlot = "head", armorSet = "cmd", armorDR = 0.13, value = 420 },
	armor_cmd_chest = { name = "Commando Plate", text = "Heavy Military Armor (Chest). 4/4 Commando: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.16, tint = Color3.fromRGB(78, 96, 74), armorSlot = "chest", armorSet = "cmd", armorDR = 0.17, value = 520 },
	armor_cmd_gloves = { name = "Commando Gloves", text = "Heavy Military Armor (Gloves). 4/4 Commando: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.12, tint = Color3.fromRGB(78, 96, 74), armorSlot = "gloves", armorSet = "cmd", armorDR = 0.11, value = 360 },
	armor_cmd_boots = { name = "Commando Boots", text = "Heavy Military Armor (Boots). 4/4 Commando: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.13, tint = Color3.fromRGB(78, 96, 74), armorSlot = "boots", armorSet = "cmd", armorDR = 0.13, value = 390 },
	-- slottable weapon & tool mods (install onto held weapon from Inventory / Gear tab!)
	mod_suppressor = { name = "Silencer Mod", text = "Weapon Mod. Reduces gunshot zombie alert & chunk heat by 75%.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(54, 56, 62), stack = 5, modEffect = "suppressor", value = 240 },
	mod_extmag = { name = "Extended Mag Mod", text = "Weapon Mod. Increases firearm magazine capacity by +50%.", model = "AmmoBox", scale = 0.36, tint = Color3.fromRGB(224, 168, 56), stack = 5, modEffect = "extmag", value = 260 },
	mod_grip = { name = "Ergonomic Grip Mod", text = "Weapon Mod. Cuts melee stamina cost & weapon fire cooldown by 18%.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(88, 152, 212), stack = 5, modEffect = "grip", value = 220 },
	mod_radremover = { name = "Rad Remover Mod", text = "Weapon Mod. Stops Radiated zombie HP regeneration for 12s on hit.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(92, 242, 86), stack = 5, modEffect = "radremover", value = 340 },
} :: { [string]: Item }

Items.BELT, Items.BAG, Items.LOOT = 10, 45, 21

Items.KINDS = { { "hammer", "Basics" }, { "house", "Building" }, { "weapon", "Weapons" }, { "health", "Medical" }, { "food", "Food" } }

Items.RECIPES = {
	{ id = "stoneaxe", makes = 1, seconds = 4, kind = "Basics", needs = { { "wood", 6 }, { "stone", 6 }, { "cloth", 1 } } },
	{ id = "woodclub", makes = 1, seconds = 4, kind = "Weapons", needs = { { "wood", 14 } } },
	{ id = "torch", makes = 1, seconds = 2, kind = "Basics", needs = { { "wood", 4 }, { "cloth", 2 } } },
	{ id = "spear", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 12 }, { "stone", 6 }, { "cloth", 1 } } },
	{ id = "bow", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 10 }, { "cloth", 4 } } },
	{ id = "arrows", makes = 8, seconds = 3, kind = "Weapons", needs = { { "wood", 6 }, { "stone", 4 }, { "cloth", 2 } } },
	{ id = "molotov", makes = 2, seconds = 4, kind = "Weapons", needs = { { "gas", 1 }, { "cloth", 4 }, { "water", 1 } } },
	{ id = "bandage", makes = 1, seconds = 2, kind = "Medical", needs = { { "cloth", 4 } } },
	{ id = "splint", makes = 1, seconds = 3, kind = "Medical", needs = { { "wood", 4 }, { "cloth", 2 } } },
	{ id = "firstaid", makes = 1, seconds = 5, kind = "Medical", needs = { { "bandage", 2 }, { "wrap", 1 }, { "tape", 1 } }, magReq = { "medical", 3 } },
	{ id = "broth", makes = 1, seconds = 6, kind = "Food", needs = { { "can", 1 }, { "water", 1 }, { "wood", 4 } }, station = "campfire", magReq = { "medical", 2 } },
	{ id = "honeysoup", makes = 1, seconds = 8, kind = "Food", needs = { { "broth", 2 }, { "honey", 1 } }, station = "campfire", magReq = { "medical", 4 } },
	{ id = "water", makes = 1, seconds = 3, kind = "Food", needs = { { "wood", 2 } }, station = "campfire" },
	{ id = "coffee", makes = 1, seconds = 4, kind = "Food", needs = { { "water", 1 }, { "wood", 2 } }, station = "campfire", magReq = { "cooking", 1 } },
	{ id = "yucca", makes = 1, seconds = 4, kind = "Food", needs = { { "water", 1 }, { "cloth", 2 } }, station = "campfire", magReq = { "cooking", 2 } },
	{ id = "stew", makes = 1, seconds = 6, kind = "Food", needs = { { "can", 2 }, { "water", 1 } }, station = "campfire", magReq = { "cooking", 4 } },
	{ id = "nails", makes = 12, seconds = 3, kind = "Basics", needs = { { "scrap", 4 } } },
	{ id = "tape", makes = 1, seconds = 3, kind = "Basics", needs = { { "cloth", 3 }, { "water", 1 } } },
	{ id = "forge", makes = 1, seconds = 8, kind = "Building", needs = { { "stone", 40 }, { "wood", 16 }, { "scrap", 12 } }, magReq = { "forge", 1 } },
	{ id = "workbench", makes = 1, seconds = 10, kind = "Building", needs = { { "forgediron", 12 }, { "wood", 30 }, { "nails", 20 }, { "tape", 2 } }, magReq = { "forge", 3 } },
	{ id = "forgediron", makes = 4, seconds = 4, kind = "Basics", needs = { { "scrap", 8 }, { "wood", 4 } }, station = "forge" },
	{ id = "forgedsteel", makes = 2, seconds = 6, kind = "Basics", needs = { { "forgediron", 4 }, { "stone", 6 } }, station = "forge", magReq = { "forge", 5 } },
	{ id = "gunpowder", makes = 8, seconds = 4, kind = "Basics", needs = { { "stone", 8 }, { "wood", 4 } }, station = "forge" },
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
	{ id = "bedroll", makes = 1, seconds = 3, kind = "Basics", needs = { { "cloth", 8 } } },
	{ id = "claimblock", makes = 1, seconds = 6, kind = "Building", needs = { { "stone", 25 }, { "scrap", 15 } } },
	{ id = "floodlight", makes = 1, seconds = 5, kind = "Building", needs = { { "scrap", 14 }, { "battery", 1 } } },
	{ id = "lantern", makes = 1, seconds = 4, kind = "Building", needs = { { "scrap", 8 }, { "gas", 1 } } },
	{ id = "bullets", makes = 16, seconds = 5, kind = "Weapons", needs = { { "forgediron", 2 }, { "gunpowder", 4 } }, station = "forge", magReq = { "guns", 2 } },
	{ id = "shells", makes = 10, seconds = 5, kind = "Weapons", needs = { { "forgediron", 2 }, { "gunpowder", 4 }, { "cloth", 2 } }, station = "forge", magReq = { "guns", 2 } },
	{ id = "rounds", makes = 14, seconds = 6, kind = "Weapons", needs = { { "forgediron", 3 }, { "gunpowder", 6 } }, station = "forge", magReq = { "guns", 2 } },
	{ id = "bolts", makes = 10, seconds = 4, kind = "Weapons", needs = { { "forgediron", 3 }, { "wood", 4 } }, station = "forge", magReq = { "guns", 2 } },
	{ id = "crossbow", makes = 1, seconds = 9, kind = "Weapons", needs = { { "forgediron", 10 }, { "wood", 14 }, { "tape", 2 } }, station = "workbench", magReq = { "guns", 2 } },
	{ id = "pipebomb", makes = 2, seconds = 5, kind = "Weapons", needs = { { "scrap", 12 }, { "gunpowder", 8 }, { "cloth", 2 } }, station = "workbench", magReq = { "guns", 2 } },
	{ id = "grenade", makes = 2, seconds = 7, kind = "Weapons", needs = { { "forgediron", 6 }, { "gunpowder", 12 }, { "tape", 2 } }, station = "workbench", magReq = { "guns", 5 } },
	{ id = "pistol", makes = 1, seconds = 10, kind = "Weapons", needs = { { "forgediron", 12 }, { "tape", 3 }, { "scrap", 20 } }, station = "workbench", magReq = { "guns", 4 } },
	{ id = "shotgun", makes = 1, seconds = 12, kind = "Weapons", needs = { { "forgediron", 16 }, { "wood", 14 }, { "tape", 4 } }, station = "workbench", magReq = { "guns", 6 } },
	{ id = "rifle", makes = 1, seconds = 14, kind = "Weapons", needs = { { "forgedsteel", 8 }, { "forgediron", 12 }, { "wood", 12 }, { "tape", 4 } }, station = "workbench", magReq = { "guns", 6 } },
	{ id = "ar", makes = 1, seconds = 16, kind = "Weapons", needs = { { "forgedsteel", 16 }, { "forgediron", 16 }, { "tape", 6 } }, station = "workbench", magReq = { "guns", 8 } },
	{ id = "bicycle", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgediron", 14 }, { "scrap", 20 }, { "tape", 4 }, { "cloth", 6 } }, station = "workbench", magReq = { "vehicles", 2 } },
	{ id = "minibike", makes = 1, seconds = 16, kind = "Basics", needs = { { "forgediron", 24 }, { "battery", 1 }, { "gas", 2 }, { "tape", 6 } }, station = "workbench", magReq = { "vehicles", 4 } },
	{ id = "motorcycle", makes = 1, seconds = 20, kind = "Basics", needs = { { "forgedsteel", 18 }, { "forgediron", 24 }, { "battery", 1 }, { "gas", 3 }, { "tape", 8 } }, station = "workbench", magReq = { "vehicles", 6 } },
	{ id = "truck", makes = 1, seconds = 26, kind = "Basics", needs = { { "forgedsteel", 36 }, { "forgediron", 40 }, { "battery", 2 }, { "gas", 5 }, { "tape", 12 } }, station = "workbench", magReq = { "vehicles", 8 } },
	{ id = "wiretool", makes = 1, seconds = 4, kind = "Building", needs = { { "forgediron", 4 }, { "tape", 2 } }, magReq = { "traps", 2 } },
	{ id = "generator", makes = 1, seconds = 12, kind = "Building", needs = { { "forgediron", 18 }, { "battery", 1 }, { "scrap", 20 }, { "tape", 4 } }, station = "workbench", magReq = { "traps", 2 } },
	{ id = "efence", makes = 2, seconds = 6, kind = "Building", needs = { { "forgediron", 8 }, { "scrap", 12 }, { "tape", 2 } }, station = "workbench", magReq = { "traps", 3 } },
	{ id = "bladetrap", makes = 1, seconds = 10, kind = "Building", needs = { { "forgedsteel", 8 }, { "forgediron", 14 }, { "tape", 3 } }, station = "workbench", magReq = { "traps", 5 } },
	{ id = "darttrap", makes = 1, seconds = 10, kind = "Building", needs = { { "forgediron", 16 }, { "gunpowder", 12 }, { "tape", 3 } }, station = "workbench", magReq = { "traps", 5 } },
	{ id = "turret", makes = 1, seconds = 16, kind = "Building", needs = { { "forgedsteel", 16 }, { "forgediron", 20 }, { "battery", 1 }, { "tape", 6 } }, station = "workbench", magReq = { "traps", 7 } },
	-- Armor Sets & Weapon Mods
	{ id = "armor_rogue_head", makes = 1, seconds = 6, kind = "Basics", needs = { { "cloth", 14 }, { "tape", 2 } }, station = "workbench" },
	{ id = "armor_rogue_chest", makes = 1, seconds = 7, kind = "Basics", needs = { { "cloth", 18 }, { "tape", 3 } }, station = "workbench" },
	{ id = "armor_rogue_gloves", makes = 1, seconds = 5, kind = "Basics", needs = { { "cloth", 10 }, { "tape", 2 } }, station = "workbench" },
	{ id = "armor_rogue_boots", makes = 1, seconds = 6, kind = "Basics", needs = { { "cloth", 12 }, { "tape", 2 } }, station = "workbench" },
	{ id = "armor_scav_head", makes = 1, seconds = 8, kind = "Basics", needs = { { "forgediron", 6 }, { "cloth", 10 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 2 } },
	{ id = "armor_scav_chest", makes = 1, seconds = 9, kind = "Basics", needs = { { "forgediron", 10 }, { "cloth", 12 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 2 } },
	{ id = "armor_scav_gloves", makes = 1, seconds = 7, kind = "Basics", needs = { { "forgediron", 5 }, { "cloth", 8 }, { "tape", 2 } }, station = "workbench", magReq = { "forge", 2 } },
	{ id = "armor_scav_boots", makes = 1, seconds = 8, kind = "Basics", needs = { { "forgediron", 6 }, { "cloth", 10 }, { "tape", 2 } }, station = "workbench", magReq = { "forge", 2 } },
	{ id = "armor_miner_head", makes = 1, seconds = 10, kind = "Basics", needs = { { "forgediron", 14 }, { "tape", 4 } }, station = "workbench", magReq = { "forge", 4 } },
	{ id = "armor_miner_chest", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgediron", 18 }, { "tape", 4 } }, station = "workbench", magReq = { "forge", 4 } },
	{ id = "armor_miner_gloves", makes = 1, seconds = 9, kind = "Basics", needs = { { "forgediron", 10 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 4 } },
	{ id = "armor_miner_boots", makes = 1, seconds = 10, kind = "Basics", needs = { { "forgediron", 12 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 4 } },
	{ id = "armor_cmd_head", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgedsteel", 10 }, { "cloth", 10 }, { "tape", 4 } }, station = "workbench", magReq = { "forge", 6 } },
	{ id = "armor_cmd_chest", makes = 1, seconds = 14, kind = "Basics", needs = { { "forgedsteel", 16 }, { "cloth", 12 }, { "tape", 5 } }, station = "workbench", magReq = { "forge", 6 } },
	{ id = "armor_cmd_gloves", makes = 1, seconds = 10, kind = "Basics", needs = { { "forgedsteel", 8 }, { "cloth", 8 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 6 } },
	{ id = "armor_cmd_boots", makes = 1, seconds = 11, kind = "Basics", needs = { { "forgedsteel", 10 }, { "cloth", 10 }, { "tape", 4 } }, station = "workbench", magReq = { "forge", 6 } },
	{ id = "mod_suppressor", makes = 1, seconds = 8, kind = "Weapons", needs = { { "forgediron", 10 }, { "tape", 4 } }, station = "workbench", magReq = { "guns", 3 } },
	{ id = "mod_extmag", makes = 1, seconds = 8, kind = "Weapons", needs = { { "forgediron", 10 }, { "scrap", 14 }, { "tape", 3 } }, station = "workbench", magReq = { "guns", 3 } },
	{ id = "mod_grip", makes = 1, seconds = 7, kind = "Weapons", needs = { { "forgediron", 6 }, { "cloth", 8 }, { "tape", 4 } }, station = "workbench", magReq = { "guns", 2 } },
	{ id = "mod_radremover", makes = 1, seconds = 12, kind = "Weapons", needs = { { "forgedsteel", 10 }, { "battery", 1 }, { "tape", 4 } }, station = "workbench", magReq = { "guns", 5 } },
} :: { Recipe }

-- The horde page's checklist: what it says, how many are enough, and which carried items or base counts add up to it.
Items.READY = {
	{ words = "Base pieces built", want = 24, stat = "baseBlocks" },
	{ words = "Spikes placed", want = 12, stat = "baseSpikes" },
	{ words = "Ammo carried", want = 100, ids = { "bullets", "rounds", "shells", "arrows", "bolts" } },
	{ words = "Bandages carried", want = 4, ids = { "bandage", "firstaid" } },
	{ words = "Food and water carried", want = 6, ids = { "can", "stew", "water", "yucca", "coffee", "honey" } },
	{ words = "Fire bombs and grenades", want = 3, ids = { "molotov", "pipebomb", "grenade" } },
} :: { { words: string, want: number, stat: string?, ids: { string }? } }

-- WORLD: a model's name decides what can be done with it. --------------------------------------------------------------------------------
local THINGS: { [string]: Thing } = {}
Items.THINGS = THINGS
local function take(model: string, id: string, n: number)
	THINGS[model] = { name = Items.ALL[id].name, take = { id, n } }
end
take("FoodCan", "can", 1)
take("WaterJar", "water", 1)
take("BandageRoll", "bandage", 1)
take("FuelCan", "gas", 1)
take("CarBattery", "battery", 1)
take("PlankBundle", "wood", 24)
take("StonePile", "stone", 18)
take("ScrapMetalPile", "scrap", 20)
take("ClothPile", "cloth", 6)
take("Wrench", "wrench", 1)
THINGS.Schematic = { name = "Crafting Magazine", takeMag = true }
THINGS.Forge = { name = "Forge", station = "forge" }
THINGS.Campfire = { name = "Campfire", station = "campfire" }

local function search(models: { string }, name: string, loot: string, low: number, high: number)
	for _, model in models do
		THINGS[model] = { name = name, loot = loot, rolls = { low, high } }
	end
end
search({ "Fridge" }, "Fridge", "kitchen", 1, 4)
search({ "Stove" }, "Stove", "kitchen", 0, 2)
search({ "KitchenSinkUnit" }, "Kitchen Sink", "kitchen", 0, 3)
search({ "KitchenCupboard" }, "Cupboard", "kitchen", 1, 3)
search({ "FirstAidCabinet" }, "First Aid Cabinet", "medical", 1, 4)
search({ "AmmoBox" }, "Ammo Box", "ammo", 2, 4)
search({ "WeaponCrate" }, "Weapon Crate", "guns", 3, 5)
search({ "Safe" }, "Safe", "guns", 2, 3)
search({ "ToolChest" }, "Tool Chest", "tools", 3, 5)
search({ "Workbench" }, "Workbench", "tools", 1, 3)
THINGS.Workbench.station = "workbench"
search({ "Locker" }, "Locker", "locker", 1, 4)
search({ "Backpack" }, "Backpack", "locker", 2, 4)
search({ "DuffelBag" }, "Duffel Bag", "locker", 2, 4)
search({ "StorageCrate" }, "Storage Crate", "tools", 2, 5)
search({ "AirdropCrate" }, "Supply Airdrop Crate", "airdrop", 5, 7)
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

-- Items that older saves know by another name.
Items.RENAMED = { pills = "wrap", herbal = "broth", antibiotics = "honeysoup", vitamins = "dustmask", steroids = "trailmix" } :: { [string]: string }

-- A saved store, without anything the game no longer has.
function Items.load(sent: any, places: number): Store
	local store = {}
	for place, stack in if type(sent) == "table" then sent else {} do
		local at = tonumber(place)
		if type(stack) == "table" then
			stack.id = Items.RENAMED[stack.id] or stack.id
		end
		if at and at <= places and type(stack) == "table" and Items.ALL[stack.id] then
			store[at] = stack
		end
	end
	return store
end

-- A new item as it is found or made. Tools get a Q1-Q6 quality grade and wear condition.
function Items.new(id: string, n: number, wear: number?, grade: number?): Stack
	local item = Items.ALL[id]
	return {
		id = id,
		n = n,
		grade = if item.uses or item.armorSlot then math.clamp(math.floor(grade or 1), 1, 6) else nil,
		wear = if item.uses then wear or 1 else nil,
		clip = if item.clip then 0 else nil,
	}
end

return Items
