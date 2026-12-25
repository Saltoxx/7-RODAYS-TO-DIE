--!strict
-- Shared 7DtD-style progression: XP & Leveling, 5 Attributes/Perks, 6 Crafting Magazine series,
-- Q1-Q6 item quality scaling, and Biome Loot Stage formulas.
local Progression = {}

export type PerkDef = {
	id: string,
	name: string,
	attr: string,
	maxRank: number,
	desc: string,
}
export type MagDef = {
	id: string,
	itemId: string,
	name: string,
	color: Color3,
	milestones: { { rank: number, label: string } },
}
export type State = {
	xp: number,
	level: number,
	points: number,
	dukes: number,
	perks: { [string]: number },
	mags: { [string]: number },
	first: { [string]: boolean }, -- first steps already taken
}

local rgb = Color3.fromRGB

Progression.PERK_ORDER = { "miner", "looter", "brawler", "marksman", "engineer" }
Progression.PERKS = {
	miner = {
		id = "miner",
		name = "Miner 69'er",
		attr = "STR",
		maxRank = 5,
		desc = "+18% harvesting, mining & terrain digging power per rank.",
	},
	looter = {
		id = "looter",
		name = "Lucky Looter",
		attr = "PER",
		maxRank = 5,
		desc = "+18% Loot Stage bonus for higher Q1-Q6 gear & rare drops.",
	},
	brawler = {
		id = "brawler",
		name = "Heavy Hitter",
		attr = "STR",
		maxRank = 5,
		desc = "+14% melee damage and -8% melee stamina cost per rank.",
	},
	marksman = {
		id = "marksman",
		name = "Dead Eye",
		attr = "AGI",
		maxRank = 5,
		desc = "+12% firearm & bow damage and +10% reload speed per rank.",
	},
	engineer = {
		id = "engineer",
		name = "Adv. Engineering",
		attr = "INT",
		maxRank = 5,
		desc = "+15% crafting speed, +10% XP, and +4% chance of an extra magazine in each box, per rank.",
	},
} :: { [string]: PerkDef }

Progression.MAG_ORDER = { "forge", "guns", "vehicles", "cooking", "medical", "traps" }
Progression.MAGS = {
	forge = {
		id = "forge",
		itemId = "mag_forge",
		name = "Forge Ahead",
		color = rgb(224, 134, 62),
		milestones = {
			{ rank = 1, label = "Forge" },
			{ rank = 2, label = "Scavenger Armor" },
			{ rank = 3, label = "Workbench" },
			{ rank = 4, label = "Miner Armor" },
			{ rank = 5, label = "Forged Steel" },
			{ rank = 6, label = "Commando Armor" },
		},
	},
	guns = {
		id = "guns",
		itemId = "mag_guns",
		name = "Gunsmith Weekly",
		color = rgb(214, 78, 66),
		milestones = {
			{ rank = 2, label = "Ammo, Crossbow & Pipe Bomb" },
			{ rank = 3, label = "Silencer & Extended Mag" },
			{ rank = 4, label = "Old Pistol" },
			{ rank = 5, label = "Frag Grenade & Rad Remover" },
			{ rank = 6, label = "Shotgun & Hunting Rifle" },
			{ rank = 8, label = "Assault Rifle" },
		},
	},
	vehicles = {
		id = "vehicles",
		itemId = "mag_vehicles",
		name = "Vehicle Adventures",
		color = rgb(88, 178, 224),
		milestones = {
			{ rank = 2, label = "Bicycle" },
			{ rank = 4, label = "Minibike" },
			{ rank = 6, label = "Motorcycle" },
			{ rank = 8, label = "4x4 Truck" },
		},
	},
	cooking = {
		id = "cooking",
		itemId = "mag_cooking",
		name = "Home Cooking",
		color = rgb(138, 198, 86),
		milestones = {
			{ rank = 1, label = "Black Coffee" },
			{ rank = 2, label = "Yucca Juice" },
			{ rank = 4, label = "Meat Stew" },
		},
	},
	medical = {
		id = "medical",
		itemId = "mag_medical",
		name = "Field Care",
		color = rgb(232, 108, 146),
		milestones = {
			{ rank = 2, label = "Hot Broth" },
			{ rank = 3, label = "First Aid Kit" },
			{ rank = 4, label = "Honey Soup" },
		},
	},
	traps = {
		id = "traps",
		itemId = "mag_traps",
		name = "Electrical Traps",
		color = rgb(234, 198, 64),
		milestones = {
			{ rank = 2, label = "Generator & Wire Tool" },
			{ rank = 3, label = "Electric Fence Post" },
			{ rank = 5, label = "Blade & Dart Traps" },
			{ rank = 7, label = "Auto Turret" },
		},
	},
} :: { [string]: MagDef }

Progression.QUALITY_COLORS = {
	[1] = rgb(172, 168, 160), -- Q1 Poor (grey)
	[2] = rgb(206, 148, 62), -- Q2 Fair (amber)
	[3] = rgb(104, 194, 78), -- Q3 Good (green)
	[4] = rgb(74, 158, 232), -- Q4 Great (blue)
	[5] = rgb(172, 98, 226), -- Q5 Excellent (purple)
	[6] = rgb(246, 206, 66), -- Q6 Legendary (gold)
}

Progression.QUALITY_NAMES = { "Poor", "Fair", "Good", "Great", "Excellent", "Legendary" }

function Progression.defaultState(): State
	return {
		xp = 0,
		level = 1,
		points = 1, -- start with 1 free skill point
		dukes = 100, -- starter pocket tokens
		perks = { miner = 0, looter = 0, brawler = 0, marksman = 0, engineer = 0 },
		mags = { forge = 0, guns = 0, vehicles = 0, cooking = 0, medical = 0, traps = 0 },
		first = {},
	}
end

-- What a new survivor is shown to do, in this order. Doing one early counts.
Progression.FIRST_STEPS = {
	{ "wood", "Hit a tree or old furniture for wood" },
	{ "search", "Search a car, crate or cupboard" },
	{ "stoneaxe", "Make a Stone Axe from your bag" },
	{ "frame", "Make a Wood Frame and place it" },
	{ "bedroll", "Make a Bedroll and place it" },
	{ "trader", "Find a trader on your map" },
}

function Progression.nextStep(prog: State): string?
	for _, step in Progression.FIRST_STEPS do
		if not prog.first[step[1]] then
			return step[2]
		end
	end
	return nil
end

function Progression.xpForNext(level: number): number
	return math.floor(120 * (level ^ 1.28))
end

function Progression.damageMult(grade: number?): number
	local g = math.clamp(math.floor(grade or 1), 1, 6)
	local mults = { 1.0, 1.12, 1.24, 1.36, 1.48, 1.64 }
	return mults[g]
end

function Progression.wearMult(grade: number?): number
	local g = math.clamp(math.floor(grade or 1), 1, 6)
	local mults = { 1.0, 1.25, 1.55, 1.9, 2.35, 2.9 }
	return mults[g]
end

function Progression.modSlots(grade: number?): number
	local g = math.clamp(math.floor(grade or 1), 1, 6)
	if g >= 6 then
		return 4
	elseif g >= 5 then
		return 3
	elseif g >= 3 then
		return 2
	end
	return 1
end

function Progression.craftedGrade(magRank: number): number
	return math.clamp(1 + math.floor(magRank / 2), 1, 6)
end

-- Biome Loot Stage scaling: Pine Forest 1.0x -> Burnt 1.3x -> Desert 1.6x -> Snow 2.0x -> Wasteland 2.5x
local BIOME_STAGE: { [string]: { mult: number, flat: number } } = {
	forest = { mult = 1.0, flat = 0 },
	burnt = { mult = 1.3, flat = 10 },
	desert = { mult = 1.6, flat = 20 },
	snow = { mult = 2.0, flat = 30 },
	waste = { mult = 2.5, flat = 45 },
}

function Progression.lootStage(level: number, day: number, region: string, looterRank: number): number
	local base = math.max(1, level * 2 + day * 2)
	local bm = BIOME_STAGE[region] or BIOME_STAGE.forest
	local perkMult = 1 + (looterRank or 0) * 0.18
	return math.floor((base * bm.mult + bm.flat) * perkMult)
end

-- Rolls a Q1-Q6 quality tier for looted tools/weapons based on current Loot Stage.
function Progression.rollGrade(lootStage: number, rng: Random): number
	local maxQ = if lootStage >= 95 then 6 elseif lootStage >= 68 then 5 elseif lootStage >= 44 then 4 elseif lootStage >= 24 then 3 elseif lootStage >= 12 then 2 else 1
	local minQ = math.max(1, maxQ - 2)
	local roll = rng:NextNumber()
	if roll > 0.78 then
		return maxQ
	elseif roll > 0.38 then
		return math.max(minQ, maxQ - 1)
	end
	return minQ
end

function Progression.magazineName(magId: string): string
	local def = Progression.MAGS[magId]
	return if def then def.name else magId
end

Progression.ARMOR_SLOTS = { "head", "chest", "gloves", "boots" }
Progression.ARMOR_SETS = {
	rogue = { name = "Rogue Set (Light)", bonus = "+25% Sneak Damage & +15% Move Speed" },
	scav = { name = "Scavenger Set (Med)", bonus = "+25% Loot Stage & +15% XP Gain" },
	miner = { name = "Miner Set (Heavy)", bonus = "+35% Harvest/Dig & -20% Tool Wear" },
	cmd = { name = "Commando Set (Heavy)", bonus = "+20% Firearm Damage & +15% Stamina Regen" },
}

return Progression