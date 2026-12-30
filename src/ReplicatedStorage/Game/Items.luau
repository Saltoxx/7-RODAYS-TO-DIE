--!strict
-- Every item, recipe and searchable thing in the world, shared by server and client. Change numbers here.
local Items = {}

export type Stack = { id: string, n: number, grade: number?, wear: number?, clip: number?, mods: { string }?, fuel: number?,
	uid: string?, skin: string? } -- uid: only things that can have a skin; skin: an id from Cosmetics.Registry, nothing for Default
export type Store = { [number]: Stack }
export type Recipe = {
	id: string,
	makes: number,
	seconds: number,
	kind: string,
	needs: { { any } },
	locked: string?,
	station: string?, -- "campfire" | "forge" | "workbench" | "cementmixer" | "chemstation"
	stationUpgrade: string?, -- "pot" | "crucible"
	magReq: { any }?, -- { magId, minRank }
}
export type Item = {
	name: string, text: string, model: string,
	scale: number?, tint: Color3?,
	stack: number?, -- most in one place; tools never stack
	value: number?, -- Scrip trade value
	-- tools and weapons
	uses: number?, damage: number?, wood: number?, stone: number?, metal: number?, dig: number?, rock: number?, upgradePower: number?, -- damage to bodies, materials, soil and rock in the ground, and base repair/upgrade speed
	tank: number?, -- it runs on gas: how many blows a full tank gives
	fills: boolean?, -- goes back into dug ground
	seconds: number?, reach: number?, effort: number?, -- one swing or shot; stamina it costs
	thrust: boolean?, light: Color3?, silent: boolean?,
	-- placeable building piece id (in Building.PIECES)
	place: string?,
	-- guns & archery
	ammo: string?, clip: number?, pellets: number?, spread: number?, reload: number?, auto: boolean?, sound: string?, muzzle: Vector3?, optic: string?, aimFov: number?, explosive: boolean?,
	-- throwables & vehicles & magazines & armor & mods
	throwable: string?, -- "molotov" | "pipebomb" | "grenade" | "c4"
	vehicle: string?, -- "bicycle" | "minibike" | "motorcycle" | "truck" | "gyrocopter"
	mag: string?, -- Crafting Skill Magazine series id
	armorSlot: string?, -- "head" | "chest" | "gloves" | "boots"
	armorSet: string?,
	armorDR: number?,
	modEffect: string?, -- "suppressor" | "extmag" | "grip" | "radremover" | "burningshaft" | "weightedhead"
	stationUpgrade: string?, -- "pot" | "crucible"
	plantCrop: string?, -- "corn" | "yucca" | "herbs"
	lockpick: boolean?,
	repairVeh: boolean?,
	-- food, first aid & status cures/buffs
	food: number?, water: number?, health: number?, said: string?,
	cureBleed: boolean?, cureInfect: number?, cureLeg: boolean?, buff: string?, buffDur: number?,
	-- how it is held, from Holds
	hold: CFrame?, aim: CFrame?, left: CFrame?, hand: CFrame?, body: CFrame?, bodyAim: CFrame?, twist: number?, size: number?, bulk: number?, leftBody: CFrame?, mag: CFrame?, style: string?, load: string?, kick: number?,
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

Items.ALL = {
	-- melee and tools (each individually posed for first-person clarity, blade angle, and grip seat)
	stoneaxe = { name = "Stone Axe", text = "A sharp rock tied to a stick. Chops, digs, and upgrades frames.", model = "StoneAxe", uses = 120, damage = 14, wood = 22, stone = 20, metal = 9, dig = 25, rock = 20, upgradePower = 1, seconds = 0.85, reach = 7, effort = 7, value = 18 },
	woodclub = { name = "Wooden Club", text = "A heavy branch with the bark still on it.", model = "WoodenClub", uses = 110, damage = 22, wood = 7, stone = 4, metal = 3, seconds = 0.88, reach = 7.5, effort = 8, value = 25 },
	club = { name = "Nailed Bat", text = "Heavy melee club. Hits hard and staggers cleanly.", model = "NailBat", uses = 180, damage = 36, wood = 9, stone = 4, metal = 4, seconds = 0.92, reach = 7.5, effort = 10, value = 110 },
	axe = { name = "Fire Axe", text = "Cuts wood fast. Reliable backup in a pinch.", model = "FireAxe", uses = 260, damage = 30, wood = 48, stone = 12, metal = 12, dig = 12, rock = 6, seconds = 1.05, reach = 7.5, effort = 12, value = 140 },
	sledge = { name = "Sledgehammer", text = "Slow, crushing blows that shatter skulls, stone, and doors.", model = "Sledgehammer", uses = 280, damage = 64, wood = 20, stone = 55, metal = 24, dig = 18, rock = 40, seconds = 1.3, reach = 7.5, effort = 16, value = 280 },
	shovel = { name = "Shovel", text = "Digs soil, sand and snow fast. Rock needs a pickaxe.", model = "Shovel", uses = 260, damage = 22, wood = 6, stone = 6, metal = 4, dig = 40, rock = 8, seconds = 0.8, reach = 8.5, effort = 6, thrust = true, value = 110 },
	pickaxe = { name = "Pickaxe", text = "Breaks rock in the ground and out of it. Slow in soil.", model = "Pickaxe", uses = 260, damage = 26, wood = 12, stone = 46, metal = 18, dig = 20, rock = 55, seconds = 1, reach = 8.5, effort = 9, value = 135 },
	auger = { name = "Auger", text = "Drills soil and rock while you hold attack. Runs on gas: press R to fill it. Loud.", model = "Auger", uses = 1600, damage = 11, wood = 18, stone = 24, metal = 14, dig = 30, rock = 34, seconds = 0.25, reach = 8.5, effort = 0.5, tank = 300, value = 480 },
	chainsaw = { name = "Chainsaw", text = "Gas-powered logging saw. Tears through trees, wood, and infected. Press R to refuel.", model = "Auger", tint = Color3.fromRGB(214, 72, 42), uses = 1600, damage = 20, wood = 58, stone = 6, metal = 8, seconds = 0.22, reach = 7.5, effort = 0.5, tank = 320, value = 520 },
	hammer = { name = "Claw Hammer", text = "Aim it at any base block to repair or upgrade it fast.", model = "ClawHammer", scale = 1.24, uses = 200, damage = 15, wood = 16, stone = 10, metal = 12, upgradePower = 2, seconds = 0.65, reach = 6.5, effort = 5, value = 95 },
	wrench = { name = "Wrench", text = "Takes cars and machines apart for more than a hammer will.", model = "Wrench", scale = 1.26, uses = 260, damage = 14, wood = 6, stone = 4, metal = 42, upgradePower = 1, seconds = 0.8, reach = 6.5, effort = 6, value = 125 },
	crowbar = { name = "Crowbar", text = "Pries open doors and digs stubborn dirt.", model = "Crowbar", uses = 300, damage = 24, wood = 20, stone = 8, metal = 24, dig = 18, rock = 8, seconds = 0.85, reach = 7, effort = 8, value = 105 },
	knife = { name = "Hunting Knife", text = "Quick and quiet. You have to be close.", model = "HuntingKnife", scale = 1.22, uses = 160, damage = 16, wood = 4, stone = 2, metal = 2, seconds = 0.52, reach = 6, effort = 5, thrust = true, value = 55 },
	machete = { name = "Machete", text = "Clears brush, clears a doorway.", model = "Machete", uses = 220, damage = 32, wood = 14, stone = 3, metal = 3, seconds = 0.68, reach = 7, effort = 7, value = 175 },
	spear = { name = "Spear", text = "Keeps them a body length away.", model = "Spear", uses = 140, damage = 30, wood = 6, stone = 3, metal = 3, seconds = 0.9, reach = 10.5, effort = 8, thrust = true, value = 48 },
	torch = { name = "Torch", text = "Light, heat, and a bad idea indoors.", model = "Torch", uses = 90, damage = 11, wood = 4, stone = 2, metal = 2, seconds = 0.85, reach = 6.5, effort = 6, light = Color3.fromRGB(255, 196, 132), value = 12 },
	lantern = { name = "Oil Lantern", text = "Light for one room. Carry it, set it down or hang it on a wall.", model = "OilLantern", stack = 5, place = "lantern", light = Color3.fromRGB(255, 190, 110), value = 65 },
	-- guns (pistol untouched; long guns tucked into right shoulder pocket at chest-ready height)
	pistol = { name = "Old Pistol", text = "Loud. Every shot tells them where you are.", model = "Pistol", scale = 1.24, uses = 320, damage = 34, wood = 3, stone = 2, metal = 3, seconds = 0.28, reach = 260, ammo = "bullets", clip = 15, pellets = 1, spread = 0.9, reload = 1.7, sound = "pistol", muzzle = Vector3.new(0, 0.32, -0.68), aimFov = 0.82, value = 240 },
	rifle = { name = "Hunting Rifle", text = "One heavy round at a time. Make headshots count.", model = "HuntingRifle", uses = 300, damage = 115, wood = 8, stone = 5, metal = 8, seconds = 1.15, reach = 700, ammo = "rounds", clip = 5, pellets = 1, spread = 0.25, reload = 2.4, sound = "rifle", muzzle = Vector3.new(0, 0.2, -3.05), optic = "scope", aimFov = 0.3, value = 580 },
	ar = { name = "Assault Rifle", text = "Eats rounds faster than you can find them.", model = "AssaultRifle", uses = 500, damage = 34, wood = 4, stone = 3, metal = 5, seconds = 0.19, reach = 450, ammo = "rounds", clip = 30, pellets = 1, spread = 1.35, reload = 2.5, auto = true, sound = "ar", muzzle = Vector3.new(0, 0.22, -2.14), optic = "holo", aimFov = 0.66, value = 840 },
	shotgun = { name = "Shotgun", text = "Clears a hallway. Then you had better be moving.", model = "Shotgun", uses = 280, damage = 18, wood = 3, stone = 2, metal = 3, seconds = 0.95, reach = 110, ammo = "shells", clip = 8, pellets = 9, spread = 4.2, reload = 2.6, sound = "shotgun", muzzle = Vector3.new(0, 0.16, -2.78), aimFov = 0.8, value = 420 },
	bow = { name = "Wooden Bow", text = "Silent stealth weapon. Crouch for 2.5x sneak headshots.", model = "Bow", scale = 0.72, uses = 180, damage = 44, wood = 2, stone = 1, metal = 1, seconds = 0.82, reach = 220, ammo = "arrows", clip = 1, pellets = 1, spread = 0.45, reload = 0.7, sound = "swing", silent = true, aimFov = 0.82, value = 55 },
	crossbow = { name = "Heavy Crossbow", text = "Heavy silent bolt launcher. Devastating sneak damage.", model = "Crossbow", scale = 0.78, uses = 280, damage = 88, wood = 4, stone = 2, metal = 3, seconds = 1.0, reach = 360, ammo = "bolts", clip = 1, pellets = 1, spread = 0.2, reload = 1.25, sound = "swing", silent = true, aimFov = 0.68, value = 195 },
	magnum = { name = ".44 Magnum", text = "Heavy chrome hand cannon. Punches clean through armored skulls.", model = "Pistol", scale = 1.38, tint = Color3.fromRGB(198, 204, 212), uses = 340, damage = 88, wood = 6, stone = 5, metal = 6, seconds = 0.48, reach = 360, ammo = "ammo44", clip = 6, pellets = 1, spread = 0.45, reload = 2.1, sound = "rifle", muzzle = Vector3.new(0, 0.28, -1.02), aimFov = 0.72, value = 620 },
	smg5 = { name = "SMG-5", text = "Compact high-rate 9mm submachine gun for close-quarters horde clearing.", model = "AssaultRifle", scale = 0.84, tint = Color3.fromRGB(62, 66, 72), uses = 520, damage = 28, wood = 3, stone = 2, metal = 4, seconds = 0.12, reach = 320, ammo = "bullets", clip = 30, pellets = 1, spread = 1.45, reload = 2.0, auto = true, sound = "pistol", muzzle = Vector3.new(0, 0.28, -1.75), optic = "holo", aimFov = 0.72, value = 680 },
	rocketlauncher = { name = "Rocket Launcher", text = "Endgame anti-horde launcher. Fires high-explosive warheads.", model = "Shotgun", scale = 1.25, tint = Color3.fromRGB(86, 102, 72), uses = 140, damage = 280, wood = 40, stone = 40, metal = 40, seconds = 1.8, reach = 420, ammo = "rockets", clip = 1, pellets = 1, spread = 0.35, reload = 3.2, sound = "boom", explosive = true, muzzle = Vector3.new(0, 0.31, -2.61), aimFov = 0.68, value = 1350 },
	bullets = { name = "9mm Rounds", text = "Count them twice.", model = "AmmoBox", scale = 0.34, stack = 150, value = 4 },
	ammo44 = { name = ".44 Magnum Rounds", text = "Heavy high-caliber revolver ammunition.", model = "AmmoBox", scale = 0.36, tint = Color3.fromRGB(228, 186, 86), stack = 120, value = 9 },
	rounds = { name = "Rifle Rounds", text = "For the hunting rifle and the assault rifle.", model = "AmmoBox", scale = 0.42, tint = Color3.fromRGB(196, 206, 170), stack = 150, value = 7 },
	shells = { name = "Shotgun Shells", text = "Buckshot. Two still have price tags on.", model = "AmmoBox", scale = 0.38, tint = Color3.fromRGB(236, 150, 128), stack = 100, value = 6 },
	arrows = { name = "Stone Arrows", text = "Silent ammunition for the Wooden Bow.", model = "AmmoBox", scale = 0.34, tint = Color3.fromRGB(168, 138, 96), stack = 100, value = 3 },
	bolts = { name = "Iron Bolts", text = "Armor-piercing bolts for the Heavy Crossbow.", model = "AmmoBox", scale = 0.36, tint = Color3.fromRGB(132, 148, 166), stack = 100, value = 7 },
	rockets = { name = "HE Rockets", text = "High-explosive warheads for the Rocket Launcher.", model = "AmmoBox", scale = 0.48, tint = Color3.fromRGB(146, 168, 96), stack = 20, value = 95 },
	-- throwables & explosives
	molotov = { name = "Fire Jar", text = "Hold it and attack to throw. Ignites a burning fire pool on impact.", model = "WaterJar", scale = 0.85, tint = Color3.fromRGB(255, 116, 40), stack = 10, throwable = "molotov", light = Color3.fromRGB(255, 190, 122), value = 55 },
	pipebomb = { name = "Pipe Bomb", text = "Hold it and attack to throw. 2.4s fuse blasting nearby infected.", model = "FoodCan", scale = 0.82, tint = Color3.fromRGB(142, 146, 154), stack = 10, throwable = "pipebomb", value = 68 },
	grenade = { name = "Frag Grenade", text = "Hold it and attack to throw. High-explosive military fragmentation blast.", model = "FoodCan", scale = 0.6, tint = Color3.fromRGB(82, 112, 74), stack = 10, throwable = "grenade", value = 115 },
	timedcharge = { name = "Timed Charge (C4)", text = "Throw onto Locked Safes, Stashes, or fortified walls. 3s countdown breach blast.", model = "CarBattery", scale = 0.42, tint = Color3.fromRGB(196, 66, 52), stack = 10, throwable = "c4", value = 185 },
	-- food, drinks and first aid
	can = { name = "Canned Stew", text = "The label is gone. Smells fine. Probably fine.", model = "FoodCan", stack = 10, food = 30, water = 4, said = "You ate cold stew", value = 18 },
	stew = { name = "Meat Stew", text = "Hot campfire stew. Restores heavy hunger and health.", model = "FoodCan", tint = Color3.fromRGB(224, 152, 92), stack = 10, food = 65, water = 18, health = 25, said = "Ate hearty Meat Stew", value = 55 },
	water = { name = "Boiled Water", text = "Boiled clean over a campfire.", model = "WaterJar", stack = 10, water = 38, said = "You drank clean water", value = 10 },
	bandage = { name = "Bandage", text = "Treats an injury straight away and restores a little health.", model = "BandageRoll", stack = 10, health = 20, cureBleed = true, said = "Bandaged up", value = 16 },
	firstaid = { name = "First Aid Kit", text = "Treats an injury and restores most of your health.", model = "BandageRoll", tint = Color3.fromRGB(236, 92, 84), stack = 5, health = 75, cureBleed = true, said = "Applied First Aid Kit", value = 95 },
	wrap = { name = "Cloth Bandage", text = "Clean cloth strips, wound tight. Restores a good amount of health.", model = "BandageRoll", tint = Color3.fromRGB(206, 190, 150), stack = 5, health = 45, said = "Wrapped up tight", value = 32 },
	honey = { name = "Jar of Honey", text = "Harvested from stumps & kitchens. Lowers Zombie Infection by 6%.", model = "WaterJar", tint = Color3.fromRGB(246, 194, 62), stack = 10, food = 12, cureInfect = 6, said = "Ate Honey (-6% Infection)", value = 40 },
	broth = { name = "Hot Broth", text = "Slow-cooked over a campfire. Lowers Zombie Infection by 15%.", model = "FoodCan", tint = Color3.fromRGB(196, 160, 96), stack = 5, food = 10, water = 10, cureInfect = 15, said = "Drank Hot Broth (-15% Infection)", value = 75 },
	honeysoup = { name = "Honey Soup", text = "Thick, sweet and scalding. Lowers Zombie Infection by 35%.", model = "FoodCan", tint = Color3.fromRGB(236, 180, 72), stack = 5, food = 20, water = 10, cureInfect = 35, said = "Ate Honey Soup (-35% Infection)", value = 160 },
	splint = { name = "Splint", text = "Stabilizes a Sprained or Broken Leg so you can move again.", model = "PlankBundle", scale = 0.35, tint = Color3.fromRGB(218, 212, 196), stack = 5, cureLeg = true, said = "Applied Splint to injured leg", value = 28 },
	dustmask = { name = "Dust Mask", text = "Wear it to keep Zombie Infection out. The filter lasts 3 minutes.", model = "BandageRoll", tint = Color3.fromRGB(150, 160, 164), stack = 5, buff = "mask", buffDur = 180, said = "Dust Mask on (Infection blocked)", value = 65 },
	trailmix = { name = "Trail Mix", text = "Nuts, oats and dried fruit. Run faster and carry a full bag easily for 2 minutes.", model = "ClothPile", scale = 0.5, tint = Color3.fromRGB(186, 140, 88), stack = 5, food = 8, buff = "snack", buffDur = 120, said = "Ate Trail Mix (+Speed & Carry)", value = 85 },
	coffee = { name = "Black Coffee", text = "Boosts Stamina regeneration by +50% for 3 minutes.", model = "WaterJar", tint = Color3.fromRGB(102, 72, 52), stack = 10, water = 22, buff = "coffee", buffDur = 180, said = "Drank Black Coffee (+Stamina Regen)", value = 42 },
	yucca = { name = "Cactus Cooler", text = "Refreshing desert drink. Heavy hydration and cools desert heat.", model = "WaterJar", tint = Color3.fromRGB(198, 114, 134), stack = 10, water = 55, food = 8, buff = "cool", buffDur = 240, said = "Drank Cactus Cooler (+Desert Cooling)", value = 36 },
	rawmeat = { name = "Raw Meat", text = "Fresh game meat from hunting. Cook over a Campfire for real nutrition.", model = "FoodCan", scale = 0.82, tint = Color3.fromRGB(186, 68, 62), stack = 30, food = 10, said = "Ate raw meat (cook it at a campfire!)", value = 12 },
	grilledmeat = { name = "Grilled Meat", text = "Seared over a campfire. Restores heavy hunger and health.", model = "FoodCan", scale = 0.84, tint = Color3.fromRGB(156, 88, 52), stack = 20, food = 42, health = 16, said = "Ate hot Grilled Meat", value = 34 },
	boiledmeat = { name = "Boiled Meat", text = "Simmered in a Cooking Pot. Hydrates, warms, and heals.", model = "FoodCan", scale = 0.86, tint = Color3.fromRGB(196, 134, 92), stack = 20, food = 46, water = 18, health = 24, buff = "warm", buffDur = 180, said = "Ate Boiled Meat (+Warmth)", value = 48 },
	corn = { name = "Ear of Corn", text = "Farm-grown sweet corn. Eat raw or turn into Corn Seeds and Stew.", model = "FoodCan", scale = 0.72, tint = Color3.fromRGB(236, 206, 72), stack = 40, food = 16, water = 4, said = "Ate fresh Corn", value = 10 },
	corn_seed = { name = "Corn Seed", text = "Hold and use [E] on a Farm Plot to grow Corn.", model = "ClothPile", scale = 0.44, tint = Color3.fromRGB(224, 194, 62), stack = 40, plantCrop = "corn", value = 14 },
	yuccafruit = { name = "Yucca Fruit", text = "Sweet desert fruit. Press into Cactus Cooler or plant on Farm Plots.", model = "FoodCan", scale = 0.7, tint = Color3.fromRGB(212, 112, 138), stack = 40, food = 10, water = 16, said = "Ate Yucca Fruit", value = 10 },
	yucca_seed = { name = "Yucca Seed", text = "Hold and use [E] on a Farm Plot to grow Yucca Fruit.", model = "ClothPile", scale = 0.44, tint = Color3.fromRGB(198, 98, 126), stack = 40, plantCrop = "yucca", value = 14 },
	herbs = { name = "Goldenrod Herbs", text = "Medicinal herbs. Brew into Goldenrod Tea or plant on Farm Plots.", model = "ClothPile", scale = 0.56, tint = Color3.fromRGB(146, 198, 74), stack = 40, food = 4, cureInfect = 3, said = "Chewed Goldenrod Herbs (-3% Infection)", value = 12 },
	herbs_seed = { name = "Herb Seed", text = "Hold and use [E] on a Farm Plot to grow Goldenrod Herbs.", model = "ClothPile", scale = 0.44, tint = Color3.fromRGB(118, 178, 66), stack = 40, plantCrop = "herbs", value = 14 },
	herbaltea = { name = "Goldenrod Tea", text = "Steaming herbal brew. Hydrates, warms in snow, and lowers Infection by 8%.", model = "WaterJar", scale = 0.88, tint = Color3.fromRGB(224, 186, 68), stack = 10, water = 42, health = 10, cureInfect = 8, buff = "warm", buffDur = 240, said = "Drank Goldenrod Tea (+Warmth & -8% Infection)", value = 48 },
	-- materials & smelted metals
	leather = { name = "Leather", text = "Tanned hide from hunted wildlife. Essential for armor and saddles.", model = "ClothPile", scale = 0.92, tint = Color3.fromRGB(124, 78, 46), stack = 100, value = 12 },
	concrete_mix = { name = "Concrete Mix", text = "Mixed in a Cement Mixer. Crafts solid 5,000-HP Concrete Blocks directly.", model = "StonePile", scale = 0.55, tint = Color3.fromRGB(164, 166, 162), stack = 500, value = 6 },
	lockpick = { name = "Lockpick", text = "Use [E] on Locked Safes and End-Loot Stashes to crack them quietly.", model = "NailPile", scale = 0.55, tint = Color3.fromRGB(174, 180, 190), stack = 50, lockpick = true, value = 26 },
	repairkit = { name = "Repair Kit", text = "Repairs damaged vehicle hulls ([R] or [E] on vehicle) and restores worn gear.", model = "ToolChest", scale = 0.24, tint = Color3.fromRGB(206, 92, 54), stack = 15, repairVeh = true, value = 68 },
	cookingpot = { name = "Cooking Pot", text = "Station Upgrade: hold and press [E] on a Campfire to unlock Boiled Meat & Stew.", model = "OilDrum", scale = 0.24, tint = Color3.fromRGB(72, 74, 80), stack = 2, stationUpgrade = "pot", value = 110 },
	crucible = { name = "Crucible", text = "Station Upgrade: hold and press [E] on a Forge to unlock bulk Forged Steel smelting.", model = "SteelBlock", scale = 0.16, tint = Color3.fromRGB(196, 114, 58), stack = 2, stationUpgrade = "crucible", value = 420 },
	wood = { name = "Wood Planks", text = "Pulled off pallets and fences. Everything you build starts here.", model = "PlankBundle", scale = 0.5, stack = 500, value = 2 },
	stone = { name = "Rubble", text = "Broken concrete and rock. Packs into walls that take a beating.", model = "StonePile", scale = 0.6, stack = 500, value = 2 },
	dirt = { name = "Dirt", text = "Dug out of the ground. Hold it and aim into a hole to fill it again.", model = "StonePile", scale = 0.6, tint = Color3.fromRGB(122, 92, 62), stack = 500, value = 1, fills = true },
	scrap = { name = "Scrap Metal", text = "Bent pipe and plate. Smelt in a Forge into Forged Iron.", model = "ScrapMetalPile", scale = 0.5, stack = 500, value = 4 },
	forgediron = { name = "Forged Iron", text = "Smelted in a Forge. Used for workbenches, vehicles, and heavy gear.", model = "ScrapMetalPile", scale = 0.45, tint = Color3.fromRGB(146, 152, 162), stack = 250, value = 14 },
	forgedsteel = { name = "Forged Steel", text = "High-grade alloy forged from iron and coal/stone. Endgame gear & steel walls.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(168, 178, 192), stack = 250, value = 36 },
	gunpowder = { name = "Gunpowder", text = "Volatile propellant for crafting bullets, shells, and explosives.", model = "StonePile", scale = 0.45, tint = Color3.fromRGB(64, 64, 68), stack = 250, value = 5 },
	cloth = { name = "Rags", text = "Torn shirts and curtains, cut into strips.", model = "ClothPile", stack = 100, value = 3 },
	nails = { name = "Nails", text = "Straightened by hand.", model = "NailPile", scale = 0.6, stack = 250, value = 3 },
	gas = { name = "Gas Can", text = "Fuels vehicles, generators, and Fire Jars.", model = "FuelCan", scale = 0.7, stack = 20, value = 45 },
	tape = { name = "Duct Tape", text = "Fixes nearly everything. Use a worn tool to patch it up.", model = "TapeRoll", stack = 25, value = 18 },
	battery = { name = "Car Battery", text = "Heavy lead battery for vehicles and electrical rigs.", model = "CarBattery", scale = 0.7, stack = 5, value = 95 },
	-- crafting skill magazines ("Learn by Reading")
	mag_forge = { name = "The Smith's Almanac", text = "Crafting Magazine. Read it to unlock Forge, Workbench & Forged Steel.", model = "Schematic", tint = Color3.fromRGB(236, 148, 74), stack = 20, mag = "forge", said = "Read The Smith's Almanac", value = 60 },
	mag_guns = { name = "Powder & Brass", text = "Crafting Magazine. Read it to unlock ammo, crossbows & firearms.", model = "Schematic", tint = Color3.fromRGB(232, 92, 82), stack = 20, mag = "guns", said = "Read Powder & Brass", value = 75 },
	mag_vehicles = { name = "Backroad Mechanic", text = "Crafting Magazine. Read it to unlock Bicycle, Minibike, Motorcycle & Pickup.", model = "Schematic", tint = Color3.fromRGB(102, 194, 240), stack = 20, mag = "vehicles", said = "Read Backroad Mechanic", value = 80 },
	mag_cooking = { name = "Camp Kitchen", text = "Crafting Magazine. Read it to unlock Meat Stew, Coffee & Cactus Cooler.", model = "Schematic", tint = Color3.fromRGB(152, 214, 102), stack = 20, mag = "cooking", said = "Read Camp Kitchen", value = 50 },
	mag_medical = { name = "Field Care", text = "Crafting Magazine. Read it to unlock Hot Broth, First Aid Kits & Honey Soup.", model = "Schematic", tint = Color3.fromRGB(242, 126, 162), stack = 20, mag = "medical", said = "Read Field Care", value = 65 },
	mag_traps = { name = "Live Wire", text = "Crafting Magazine. Read it to unlock Generators, Shock Fences & Turrets.", model = "Schematic", tint = Color3.fromRGB(246, 214, 78), stack = 20, mag = "traps", said = "Read Electrical Traps", value = 75 },
	-- placeable workstations, building blocks, defences & claims (LMB to place, R to rotate)
	forge = { name = "Forge", text = "Smelts scrap & stone into Forged Iron, Forged Steel, and Gunpowder.", model = "Forge", scale = 0.1, stack = 2, place = "forge", value = 180 },
	workbench = { name = "Workbench", text = "Assembles firearms, vehicles, armor, and powered traps.", model = "Workbench", scale = 0.12, stack = 2, place = "workbench", value = 240 },
	cementmixer = { name = "Cement Mixer", text = "Mixes bulk Concrete Mix and pours solid 5,000-HP Concrete Blocks.", model = "Generator", scale = 0.14, tint = Color3.fromRGB(214, 168, 54), stack = 2, place = "cementmixer", value = 320 },
	chemstation = { name = "Chemistry Station", text = "Half-cost Gunpowder, Gas Cans, First Aid Kits, and Goldenrod Tea.", model = "Workbench", scale = 0.12, tint = Color3.fromRGB(118, 184, 212), stack = 2, place = "chemstation", value = 440 },
	dewcollector = { name = "Dew Collector", text = "Outdoor water trap. Passively condenses up to 4 Boiled Water over time.", model = "StorageCrate", scale = 0.18, tint = Color3.fromRGB(116, 174, 218), stack = 5, place = "dewcollector", value = 160 },
	farmplot = { name = "Farm Plot", text = "Place outdoors and plant Corn, Yucca, or Herb Seeds for renewable base crops.", model = "PlankBlock", scale = 0.2, tint = Color3.fromRGB(98, 72, 46), stack = 20, place = "farmplot", value = 32 },
	concreteblock = { name = "Concrete Block", text = "Pre-poured 5,000-HP fortified concrete cube from a Cement Mixer.", model = "ConcreteBlock", scale = 0.2, stack = 50, place = "concrete", value = 28 },
	frame = { name = "Wood Frame", text = "Place it on any ground, then upgrade it with a Claw Hammer or Stone Axe.", model = "WoodFrame", scale = 0.2, stack = 100, place = "frame" },
	panel = { name = "Wood Wall Panel", text = "Thin timber cover. Upgrades to concrete.", model = "PlankPanel", scale = 0.2, stack = 50, place = "panel" },
	stairs = { name = "Wood Stairs", text = "Walkable ramp or staircase. Upgrades to concrete.", model = "PlankStairs", scale = 0.2, stack = 50, place = "stairs" },
	door = { name = "Wood Door", text = "Goes in a gap between two blocks or a doorway in town. Upgrade to steel before Horde Night.", model = "WoodDoor", scale = 0.14, stack = 10, place = "door" },
	bars = { name = "Iron Bars", text = "Shoot through them, nothing walks through. Fits window frames and the windows in town.", model = "IronBars", scale = 0.2, stack = 25, place = "bars" },
	barricade = { name = "Window Barricade", text = "Quick boards. Fits window frames and the windows in town.", model = "Barricade", scale = 0.2, stack = 25, place = "barricade" },
	window = { name = "Window Frame", text = "A block with a window through it. Bars, boards and shutters fit inside. Upgrades to concrete.", model = "WindowFrame", scale = 0.2, stack = 50, place = "window" },
	shutters = { name = "Window Shutters", text = "Fits a window frame or a window in town. Opens and shuts.", model = "Shutters", scale = 0.2, stack = 25, place = "shutters" },
	walltorch = { name = "Wall Torch", text = "Burns on a wall and never goes out. Good in tunnels.", model = "WallTorch", scale = 0.5, stack = 25, place = "walltorch" },
	ladder = { name = "Wood Ladder", text = "Climb straight up walls and watchtowers.", model = "Ladder", scale = 0.2, stack = 20, place = "ladder" },
	spikes = { name = "Wood Spikes", text = "Anything that walks into them gets hurt. Lasts about 6 hits.", model = "SpikeTrap", scale = 0.2, stack = 50, place = "spikes" },
	wire = { name = "Barbed Wire", text = "Snags and slows the horde inside your kill lane.", model = "BarbedWire", scale = 0.14, stack = 20, place = "wire" },
	sandbag = { name = "Sandbag Wall", text = "Low heavy firing cover.", model = "SandbagWall", scale = 0.14, stack = 15, place = "sandbag" },
	palisade = { name = "Wood Palisade", text = "Tall spiked log perimeter wall.", model = "Palisade", scale = 0.12, stack = 15, place = "palisade" },
	crate = { name = "Storage Crate", text = "Placeable chest for stashing ammo and spare materials.", model = "StorageCrate", scale = 0.2, stack = 10, place = "crate" },
	campfire = { name = "Campfire", text = "Warm firelight for camp, cooking, and boiling water.", model = "Campfire", scale = 0.18, stack = 5, place = "campfire" },
	floodlight = { name = "Floodlight", text = "High-beam spotlight for Horde Night. Wire it to a generator.", model = "Floodlight", scale = 0.14, stack = 5, place = "floodlight" },
	bedroll = { name = "Bedroll", text = "Sets your respawn point and keeps ambient zombies from spawning nearby.", model = "Rug", scale = 0.16, tint = Color3.fromRGB(118, 146, 104), stack = 1, place = "bedroll" },
	claimblock = { name = "Base Marker", text = "Protects your base: within 110 studs only you and your friends can build, dig or break things, and no strays appear.", model = "SteelBlock", scale = 0.2, tint = Color3.fromRGB(122, 198, 134), stack = 1, place = "claimblock" },
	-- electricity grid & powered traps
	wiretool = { name = "Wire Tool", text = "Hit a Generator with it, then a trap or post, to connect a power wire.", model = "Wrench", scale = 1.15, tint = Color3.fromRGB(246, 206, 66), stack = 1, value = 65 },
	generator = { name = "Generator", text = "Burns Gas Cans to output 300W to wired traps & lights. Use it to refuel or switch it on.", model = "Generator", scale = 0.14, stack = 1, place = "generator", value = 340 },
	efence = { name = "Shock Fence Post", text = "Wire two powered posts together to create a shocking stun-arc fence!", model = "IronBars", scale = 0.2, tint = Color3.fromRGB(96, 178, 236), stack = 10, place = "efence", value = 160 },
	bladetrap = { name = "Floor Saw", text = "Powered rotary steel blades that shred zombies stepping over it.", model = "SpikeTrap", scale = 0.2, tint = Color3.fromRGB(174, 182, 194), stack = 10, place = "bladetrap", value = 280 },
	darttrap = { name = "Wall Darts", text = "Powered corridor trap firing high-damage darts down its facing lane.", model = "StorageCrate", scale = 0.2, tint = Color3.fromRGB(132, 140, 152), stack = 10, place = "darttrap", value = 260 },
	turret = { name = "Sentry Gun", text = "Powered automated defense turret that tracks & shoots zombies within 56 studs.", model = "Floodlight", scale = 0.14, tint = Color3.fromRGB(118, 134, 114), stack = 4, place = "turret", value = 520 },
	-- deployable drivable vehicles (Left-click while held to deploy in front of you!)
	bicycle = { name = "Bicycle", text = "Hold it and attack to set it down. Silent human-powered ride with 9-slot basket.", model = "CarBattery", scale = 0.75, tint = Color3.fromRGB(108, 146, 98), stack = 1, vehicle = "bicycle", value = 320 },
	minibike = { name = "Minibike", text = "Hold it and attack to set it down. Fast gas-powered scooter with headlight & 15-slot basket.", model = "CarBattery", scale = 0.85, tint = Color3.fromRGB(224, 126, 48), stack = 1, vehicle = "minibike", value = 720 },
	motorcycle = { name = "Motorcycle", text = "Hold it and attack to set it down. High-speed road runner with 18-slot saddlebags.", model = "CarBattery", scale = 0.92, tint = Color3.fromRGB(186, 54, 46), stack = 1, vehicle = "motorcycle", value = 1450 },
	truck = { name = "Pickup Truck", text = "Hold it and attack to set it down. 2-seat heavy off-roader with massive 21-slot trunk.", model = "CarBattery", scale = 1.05, tint = Color3.fromRGB(106, 114, 92), stack = 1, vehicle = "truck", value = 2800 },
	gyrocopter = { name = "Gyrocopter", text = "Hold it and attack to set it down. 2-seat flying endgame rotorcraft. Space/E ascend, C/Q descend.", model = "CarBattery", scale = 1.12, tint = Color3.fromRGB(228, 184, 52), stack = 1, vehicle = "gyrocopter", value = 4600 },
	-- 4-slot armor sets (Head / Chest / Gloves / Boots + 4-piece Set Bonuses)
	armor_rogue_head = { name = "Prowler Hood", text = "Light Armor (Head). 4/4 Prowler: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.85, tint = Color3.fromRGB(58, 66, 74), armorSlot = "head", armorSet = "rogue", armorDR = 0.05, value = 120 },
	armor_rogue_chest = { name = "Prowler Vest", text = "Light Armor (Chest). 4/4 Prowler: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.95, tint = Color3.fromRGB(58, 66, 74), armorSlot = "chest", armorSet = "rogue", armorDR = 0.07, value = 150 },
	armor_rogue_gloves = { name = "Prowler Gloves", text = "Light Armor (Gloves). 4/4 Prowler: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.72, tint = Color3.fromRGB(58, 66, 74), armorSlot = "gloves", armorSet = "rogue", armorDR = 0.04, value = 100 },
	armor_rogue_boots = { name = "Prowler Boots", text = "Light Armor (Boots). 4/4 Prowler: +25% Sneak Damage & +15% Speed.", model = "ClothPile", scale = 0.8, tint = Color3.fromRGB(58, 66, 74), armorSlot = "boots", armorSet = "rogue", armorDR = 0.05, value = 110 },
	armor_scav_head = { name = "Forager Mask", text = "Medium Armor (Head). 4/4 Forager: +25% Loot Level & +15% XP.", model = "ScrapMetalPile", scale = 0.55, tint = Color3.fromRGB(162, 134, 88), armorSlot = "head", armorSet = "scav", armorDR = 0.08, value = 190 },
	armor_scav_chest = { name = "Forager Jacket", text = "Medium Armor (Chest). 4/4 Forager: +25% Loot Level & +15% XP.", model = "ScrapMetalPile", scale = 0.65, tint = Color3.fromRGB(162, 134, 88), armorSlot = "chest", armorSet = "scav", armorDR = 0.11, value = 230 },
	armor_scav_gloves = { name = "Forager Gloves", text = "Medium Armor (Gloves). 4/4 Forager: +25% Loot Level & +15% XP.", model = "ScrapMetalPile", scale = 0.48, tint = Color3.fromRGB(162, 134, 88), armorSlot = "gloves", armorSet = "scav", armorDR = 0.07, value = 160 },
	armor_scav_boots = { name = "Forager Boots", text = "Medium Armor (Boots). 4/4 Forager: +25% Loot Level & +15% XP.", model = "ScrapMetalPile", scale = 0.52, tint = Color3.fromRGB(162, 134, 88), armorSlot = "boots", armorSet = "scav", armorDR = 0.08, value = 175 },
	armor_miner_head = { name = "Quarry Helmet", text = "Heavy Armor (Head). 4/4 Quarry: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(224, 184, 58), armorSlot = "head", armorSet = "miner", armorDR = 0.11, value = 290 },
	armor_miner_chest = { name = "Quarry Outfit", text = "Heavy Armor (Chest). 4/4 Quarry: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.16, tint = Color3.fromRGB(224, 184, 58), armorSlot = "chest", armorSet = "miner", armorDR = 0.14, value = 340 },
	armor_miner_gloves = { name = "Quarry Gloves", text = "Heavy Armor (Gloves). 4/4 Quarry: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.12, tint = Color3.fromRGB(224, 184, 58), armorSlot = "gloves", armorSet = "miner", armorDR = 0.10, value = 250 },
	armor_miner_boots = { name = "Quarry Boots", text = "Heavy Armor (Boots). 4/4 Quarry: +35% Harvest/Dig & -20% Tool Wear.", model = "SteelBlock", scale = 0.13, tint = Color3.fromRGB(224, 184, 58), armorSlot = "boots", armorSet = "miner", armorDR = 0.11, value = 265 },
	armor_cmd_head = { name = "Trooper Helmet", text = "Heavy Military Armor (Head). 4/4 Trooper: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.14, tint = Color3.fromRGB(78, 96, 74), armorSlot = "head", armorSet = "cmd", armorDR = 0.13, value = 420 },
	armor_cmd_chest = { name = "Trooper Plate", text = "Heavy Military Armor (Chest). 4/4 Trooper: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.16, tint = Color3.fromRGB(78, 96, 74), armorSlot = "chest", armorSet = "cmd", armorDR = 0.17, value = 520 },
	armor_cmd_gloves = { name = "Trooper Gloves", text = "Heavy Military Armor (Gloves). 4/4 Trooper: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.12, tint = Color3.fromRGB(78, 96, 74), armorSlot = "gloves", armorSet = "cmd", armorDR = 0.11, value = 360 },
	armor_cmd_boots = { name = "Trooper Boots", text = "Heavy Military Armor (Boots). 4/4 Trooper: +20% Gun Damage & +15% Stamina Regen.", model = "SteelBlock", scale = 0.13, tint = Color3.fromRGB(78, 96, 74), armorSlot = "boots", armorSet = "cmd", armorDR = 0.13, value = 390 },
	-- slottable weapon & tool mods (install onto held weapon from Inventory / Gear tab!)
	mod_suppressor = { name = "Silencer Mod", text = "Weapon Mod. Reduces gunshot zombie alert & noise by 75%.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(54, 56, 62), stack = 5, modEffect = "suppressor", value = 240 },
	mod_extmag = { name = "Extended Mag Mod", text = "Weapon Mod. Increases firearm magazine capacity by +50%.", model = "AmmoBox", scale = 0.36, tint = Color3.fromRGB(224, 168, 56), stack = 5, modEffect = "extmag", value = 260 },
	mod_grip = { name = "Ergonomic Grip Mod", text = "Weapon Mod. Cuts melee stamina cost & weapon fire cooldown by 18%.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(88, 152, 212), stack = 5, modEffect = "grip", value = 220 },
	mod_radremover = { name = "Neutralizer Mod", text = "Weapon Mod. Stops Toxic zombie HP regeneration for 12s on hit.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(92, 242, 86), stack = 5, modEffect = "radremover", value = 340 },
	mod_burningshaft = { name = "Burning Shaft Mod", text = "Melee Mod. Ignites struck infected for 5s fire DoT and emits warm torch light.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(255, 134, 42), stack = 5, modEffect = "burningshaft", value = 280 },
	mod_weightedhead = { name = "Weighted Head Mod", text = "Melee Mod. +15% melee damage and heavy stun/knockdown proc on swings.", model = "TapeRoll", scale = 0.8, tint = Color3.fromRGB(142, 148, 160), stack = 5, modEffect = "weightedhead", value = 290 },
} :: { [string]: Item }
local Holds = require(script.Parent.Holds) :: any
local HEAVY = { gas = true, battery = true, concrete_mix = true, cookingpot = true, crucible = true }
for id, item in Items.ALL :: any do
	local kind = if item.vehicle then "ride"
		elseif item.place or HEAVY[id] then "carried"
		elseif item.armorSlot == "chest" then "vest"
		elseif item.armorSlot then "clothes"
		elseif type(item.mag) == "string" then "magazine"
		else "loose"
	for key, at in Holds[id] or Holds[kind] do
		item[key] = at
	end
end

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
	{ id = "water", makes = 1, seconds = 4, kind = "Food", needs = { { "wood", 4 }, { "stone", 1 } }, station = "campfire" },
	{ id = "coffee", makes = 1, seconds = 4, kind = "Food", needs = { { "water", 1 }, { "wood", 2 } }, station = "campfire", magReq = { "cooking", 1 } },
	{ id = "yucca", makes = 1, seconds = 4, kind = "Food", needs = { { "water", 1 }, { "yuccafruit", 2 } }, station = "campfire", magReq = { "cooking", 2 } },
	{ id = "grilledmeat", makes = 1, seconds = 4, kind = "Food", needs = { { "rawmeat", 2 }, { "wood", 2 } }, station = "campfire" },
	{ id = "boiledmeat", makes = 1, seconds = 5, kind = "Food", needs = { { "rawmeat", 2 }, { "water", 1 } }, station = "campfire", stationUpgrade = "pot", magReq = { "cooking", 1 } },
	{ id = "herbaltea", makes = 1, seconds = 4, kind = "Food", needs = { { "herbs", 2 }, { "water", 1 } }, station = "campfire", stationUpgrade = "pot", magReq = { "cooking", 2 } },
	{ id = "stew", makes = 1, seconds = 6, kind = "Food", needs = { { "rawmeat", 2 }, { "corn", 2 }, { "water", 1 } }, station = "campfire", stationUpgrade = "pot", magReq = { "cooking", 4 } },
	{ id = "corn_seed", makes = 2, seconds = 2, kind = "Food", needs = { { "corn", 1 } }, magReq = { "cooking", 3 } },
	{ id = "yucca_seed", makes = 2, seconds = 2, kind = "Food", needs = { { "yuccafruit", 1 } }, magReq = { "cooking", 3 } },
	{ id = "herbs_seed", makes = 2, seconds = 2, kind = "Food", needs = { { "herbs", 1 } }, magReq = { "cooking", 3 } },
	{ id = "dewcollector", makes = 1, seconds = 7, kind = "Building", needs = { { "wood", 24 }, { "scrap", 12 }, { "tape", 4 }, { "cloth", 8 } }, magReq = { "forge", 1 } },
	{ id = "farmplot", makes = 1, seconds = 4, kind = "Building", needs = { { "wood", 12 }, { "dirt", 8 }, { "rawmeat", 1 } }, magReq = { "cooking", 3 } },
	{ id = "cookingpot", makes = 1, seconds = 6, kind = "Basics", needs = { { "forgediron", 6 }, { "scrap", 8 } }, station = "forge", magReq = { "forge", 1 } },
	{ id = "crucible", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgediron", 24 }, { "stone", 30 }, { "gas", 2 } }, station = "workbench", magReq = { "forge", 5 } },
	{ id = "lockpick", makes = 3, seconds = 3, kind = "Basics", needs = { { "forgediron", 2 }, { "nails", 4 } }, magReq = { "forge", 2 } },
	{ id = "repairkit", makes = 2, seconds = 5, kind = "Basics", needs = { { "forgediron", 4 }, { "tape", 2 }, { "leather", 2 } }, magReq = { "vehicles", 2 } },
	{ id = "cementmixer", makes = 1, seconds = 12, kind = "Building", needs = { { "forgediron", 20 }, { "scrap", 24 }, { "battery", 1 }, { "tape", 4 } }, station = "workbench", magReq = { "forge", 3 } },
	{ id = "chemstation", makes = 1, seconds = 14, kind = "Building", needs = { { "forgediron", 24 }, { "water", 6 }, { "gas", 2 }, { "tape", 6 } }, station = "workbench", magReq = { "forge", 4 } },
	{ id = "concrete_mix", makes = 20, seconds = 5, kind = "Building", needs = { { "stone", 12 }, { "dirt", 4 } }, station = "cementmixer" },
	{ id = "concreteblock", makes = 2, seconds = 4, kind = "Building", needs = { { "concrete_mix", 10 } }, station = "cementmixer" },
	{ id = "gunpowder", makes = 20, seconds = 4, kind = "Basics", needs = { { "stone", 8 }, { "wood", 4 } }, station = "chemstation" },
	{ id = "gas", makes = 4, seconds = 5, kind = "Basics", needs = { { "stone", 10 }, { "wood", 8 }, { "cloth", 2 } }, station = "chemstation" },
	{ id = "firstaid", makes = 2, seconds = 5, kind = "Medical", needs = { { "bandage", 2 }, { "wrap", 1 }, { "tape", 1 } }, station = "chemstation", magReq = { "medical", 3 } },
	{ id = "forgedsteel", makes = 6, seconds = 6, kind = "Basics", needs = { { "forgediron", 6 }, { "stone", 8 } }, station = "forge", stationUpgrade = "crucible" },
	{ id = "chainsaw", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgedsteel", 12 }, { "forgediron", 14 }, { "gas", 2 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 5 } },
	{ id = "ammo44", makes = 12, seconds = 5, kind = "Weapons", needs = { { "forgediron", 3 }, { "gunpowder", 6 } }, station = "forge", magReq = { "guns", 4 } },
	{ id = "rockets", makes = 2, seconds = 8, kind = "Weapons", needs = { { "forgedsteel", 4 }, { "gunpowder", 16 }, { "tape", 2 } }, station = "workbench", magReq = { "guns", 8 } },
	{ id = "timedcharge", makes = 2, seconds = 8, kind = "Weapons", needs = { { "forgediron", 6 }, { "gunpowder", 14 }, { "battery", 1 }, { "tape", 3 } }, station = "workbench", magReq = { "guns", 5 } },
	{ id = "magnum", makes = 1, seconds = 12, kind = "Weapons", needs = { { "forgedsteel", 6 }, { "forgediron", 12 }, { "leather", 4 }, { "tape", 3 } }, station = "workbench", magReq = { "guns", 4 } },
	{ id = "smg5", makes = 1, seconds = 14, kind = "Weapons", needs = { { "forgedsteel", 10 }, { "forgediron", 14 }, { "tape", 5 } }, station = "workbench", magReq = { "guns", 6 } },
	{ id = "rocketlauncher", makes = 1, seconds = 18, kind = "Weapons", needs = { { "forgedsteel", 20 }, { "forgediron", 22 }, { "battery", 1 }, { "tape", 8 } }, station = "workbench", magReq = { "guns", 8 } },
	{ id = "gyrocopter", makes = 1, seconds = 30, kind = "Basics", needs = { { "forgedsteel", 48 }, { "forgediron", 45 }, { "battery", 2 }, { "gas", 6 }, { "leather", 12 }, { "tape", 14 } }, station = "workbench", magReq = { "vehicles", 10 } },
	{ id = "mod_burningshaft", makes = 1, seconds = 8, kind = "Weapons", needs = { { "forgediron", 8 }, { "gas", 1 }, { "cloth", 6 }, { "tape", 3 } }, station = "workbench", magReq = { "guns", 3 } },
	{ id = "mod_weightedhead", makes = 1, seconds = 8, kind = "Weapons", needs = { { "forgedsteel", 6 }, { "forgediron", 8 }, { "tape", 3 } }, station = "workbench", magReq = { "guns", 3 } },
	{ id = "nails", makes = 12, seconds = 3, kind = "Basics", needs = { { "scrap", 4 } } },
	{ id = "tape", makes = 1, seconds = 3, kind = "Basics", needs = { { "cloth", 3 }, { "water", 1 } } },
	{ id = "forge", makes = 1, seconds = 8, kind = "Building", needs = { { "stone", 40 }, { "wood", 16 }, { "scrap", 12 } }, magReq = { "forge", 1 } },
	{ id = "workbench", makes = 1, seconds = 10, kind = "Building", needs = { { "forgediron", 12 }, { "wood", 30 }, { "nails", 20 }, { "tape", 2 } }, magReq = { "forge", 3 } },
	{ id = "forgediron", makes = 4, seconds = 4, kind = "Basics", needs = { { "scrap", 8 }, { "wood", 4 } }, station = "forge" },
	{ id = "forgedsteel", makes = 2, seconds = 6, kind = "Basics", needs = { { "forgediron", 4 }, { "stone", 6 } }, station = "forge", magReq = { "forge", 5 } },
	{ id = "gunpowder", makes = 8, seconds = 4, kind = "Basics", needs = { { "stone", 8 }, { "wood", 4 } }, station = "forge" },
	{ id = "hammer", makes = 1, seconds = 5, kind = "Basics", needs = { { "wood", 6 }, { "scrap", 10 } } },
	{ id = "shovel", makes = 1, seconds = 5, kind = "Basics", needs = { { "wood", 10 }, { "scrap", 12 } } },
	{ id = "pickaxe", makes = 1, seconds = 6, kind = "Basics", needs = { { "wood", 10 }, { "scrap", 20 }, { "stone", 10 } } },
	{ id = "auger", makes = 1, seconds = 12, kind = "Basics", needs = { { "forgedsteel", 12 }, { "forgediron", 16 }, { "battery", 1 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 5 } },
	{ id = "club", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 12 }, { "nails", 10 }, { "tape", 1 } } },
	{ id = "axe", makes = 1, seconds = 6, kind = "Basics", needs = { { "wood", 10 }, { "scrap", 45 }, { "tape", 1 } } },
	{ id = "wrench", makes = 1, seconds = 6, kind = "Basics", needs = { { "scrap", 40 } } },
	{ id = "machete", makes = 1, seconds = 6, kind = "Weapons", needs = { { "wood", 4 }, { "scrap", 38 }, { "tape", 1 } } },
	{ id = "sledge", makes = 1, seconds = 9, kind = "Weapons", needs = { { "forgedsteel", 8 }, { "forgediron", 12 }, { "wood", 10 }, { "tape", 3 } }, station = "workbench", magReq = { "forge", 5 } },
	{ id = "frame", makes = 2, seconds = 2, kind = "Building", needs = { { "wood", 6 } } },
	{ id = "panel", makes = 2, seconds = 2, kind = "Building", needs = { { "wood", 6 } } },
	{ id = "stairs", makes = 1, seconds = 3, kind = "Building", needs = { { "wood", 8 } } },
	{ id = "door", makes = 1, seconds = 4, kind = "Building", needs = { { "wood", 12 }, { "nails", 4 } } },
	{ id = "bars", makes = 2, seconds = 4, kind = "Building", needs = { { "scrap", 14 } } },
	{ id = "barricade", makes = 2, seconds = 3, kind = "Building", needs = { { "wood", 8 }, { "nails", 4 } } },
	{ id = "window", makes = 1, seconds = 3, kind = "Building", needs = { { "wood", 8 } } },
	{ id = "shutters", makes = 1, seconds = 3, kind = "Building", needs = { { "wood", 8 }, { "nails", 4 } } },
	{ id = "walltorch", makes = 2, seconds = 2, kind = "Building", needs = { { "wood", 4 }, { "cloth", 2 } } },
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
	{ words = "Ammo carried", want = 100, ids = { "bullets", "ammo44", "rounds", "shells", "arrows", "bolts", "rockets" } },
	{ words = "Bandages carried", want = 4, ids = { "bandage", "firstaid" } },
	{ words = "Food and water carried", want = 6, ids = { "can", "stew", "grilledmeat", "boiledmeat", "water", "yucca", "herbaltea", "coffee", "honey", "corn", "yuccafruit" } },
	{ words = "Fire bombs and grenades", want = 3, ids = { "molotov", "pipebomb", "grenade", "timedcharge" } },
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
take("BlackCoffee", "coffee", 1)
take("TrailMix", "trailmix", 1)
take("HoneyJar", "honey", 1)
take("HotBroth", "broth", 1)
take("MeatStew", "stew", 1)
take("FirstAidKit", "firstaid", 1)
take("WireTool", "wiretool", 1)
take("ForgedIron", "forgediron", 4)
take("Gunpowder", "gunpowder", 6)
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
			stack.skin = if type(stack.skin) == "string" then stack.skin else nil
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
		fuel = if item.tank then item.tank / 3 else nil,
	}
end

return Items
