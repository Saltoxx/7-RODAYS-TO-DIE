--!strict
-- Shared zombie archetypes, stats, and fallback R15 appearance profiles (used by the blocky zombies, and by any realistic one with no model in ServerStorage.Zombies).
local Zombies = {}

export type Profile = {
	skin: Color3,
	shirt: Color3,
	pants: Color3,
	height: number,
	width: number,
	depth: number,
	head: number,
}

export type Spec = {
	id: string,
	name: string,
	model: string,
	health: number,
	damage: number,
	walk: number,
	run: number,
	attackRange: number,
	attackRate: number,
	windup: number,
	stagger: number, -- stagger duration when hit
	scale: number,
	pitch: number, -- vocal pitch multiplier
	weight: number, -- relative spawn weight
	lootChance: number,
	hunch: number, -- torso forward lean in degrees
	stride: number, -- procedural walk cadence multiplier
	profile: Profile,
}

local rgb = Color3.fromRGB

Zombies.ORDER = { "drifter", "farmer", "neighbor", "bloater", "cop", "spider", "screamer", "demolisher" }

Zombies.ALL = {
	drifter = {
		id = "drifter",
		name = "Drifter",
		model = "ZombieDrifter",
		health = 95,
		damage = 14,
		walk = 6.5,
		run = 14.0,
		attackRange = 5.4,
		attackRate = 1.25,
		windup = 0.32,
		stagger = 0.24,
		scale = 1.0,
		pitch = 0.86,
		weight = 40,
		lootChance = 0.24,
		hunch = 16,
		stride = 1.0,
		profile = {
			skin = rgb(126, 128, 114),
			shirt = rgb(94, 88, 76),
			pants = rgb(54, 60, 68),
			height = 1.0,
			width = 0.88,
			depth = 0.86,
			head = 0.98,
		},
	},
	farmer = {
		id = "farmer",
		name = "Farmer",
		model = "ZombieFarmer",
		health = 140,
		damage = 19,
		walk = 6.0,
		run = 13.0,
		attackRange = 5.6,
		attackRate = 1.35,
		windup = 0.36,
		stagger = 0.18,
		scale = 1.04,
		pitch = 0.76,
		weight = 30,
		lootChance = 0.32,
		hunch = 13,
		stride = 0.94,
		profile = {
			skin = rgb(120, 110, 98),
			shirt = rgb(84, 92, 62),
			pants = rgb(88, 76, 58),
			height = 1.05,
			width = 1.06,
			depth = 1.04,
			head = 1.02,
		},
	},
	neighbor = {
		id = "neighbor",
		name = "Runner",
		model = "ZombieNeighbor",
		health = 75,
		damage = 12,
		walk = 8.4,
		run = 17.5,
		attackRange = 5.0,
		attackRate = 0.95,
		windup = 0.24,
		stagger = 0.28,
		scale = 0.96,
		pitch = 1.12,
		weight = 20,
		lootChance = 0.22,
		hunch = 20,
		stride = 1.22,
		profile = {
			skin = rgb(128, 126, 116),
			shirt = rgb(104, 114, 112),
			pants = rgb(48, 52, 60),
			height = 0.95,
			width = 0.82,
			depth = 0.82,
			head = 0.96,
		},
	},
	bloater = {
		id = "bloater",
		name = "Burster",
		model = "ZombieBloater",
		health = 280,
		damage = 30,
		walk = 5.2,
		run = 10.6,
		attackRange = 6.2,
		attackRate = 1.65,
		windup = 0.44,
		stagger = 0.08,
		scale = 1.16,
		pitch = 0.62,
		weight = 10,
		lootChance = 0.65,
		hunch = 10,
		stride = 0.82,
		profile = {
			skin = rgb(118, 118, 102),
			shirt = rgb(108, 106, 92),
			pants = rgb(68, 70, 64),
			height = 1.12,
			width = 1.38,
			depth = 1.42,
			head = 1.08,
		},
	},
	cop = {
		id = "cop",
		name = "Patrolman",
		model = "ZombieCop",
		health = 340,
		damage = 28,
		walk = 5.8,
		run = 12.2,
		attackRange = 6.0,
		attackRate = 1.5,
		windup = 0.4,
		stagger = 0.1,
		scale = 1.14,
		pitch = 0.66,
		weight = 7,
		lootChance = 0.7,
		hunch = 12,
		stride = 0.88,
		profile = {
			skin = rgb(114, 146, 96),
			shirt = rgb(36, 48, 74),
			pants = rgb(32, 38, 52),
			height = 1.1,
			width = 1.34,
			depth = 1.36,
			head = 1.06,
		},
	},
	spider = {
		id = "spider",
		name = "Leaper",
		model = "ZombieSpider",
		health = 115,
		damage = 16,
		walk = 9.2,
		run = 18.5,
		attackRange = 5.2,
		attackRate = 0.9,
		windup = 0.22,
		stagger = 0.24,
		scale = 0.92,
		pitch = 1.28,
		weight = 9,
		lootChance = 0.3,
		hunch = 36,
		stride = 1.4,
		profile = {
			skin = rgb(118, 122, 118),
			shirt = rgb(72, 74, 68),
			pants = rgb(44, 46, 48),
			height = 0.86,
			width = 0.78,
			depth = 0.82,
			head = 0.92,
		},
	},
	screamer = {
		id = "screamer",
		name = "Howler",
		model = "ZombieScreamer",
		health = 125,
		damage = 15,
		walk = 7.4,
		run = 15.8,
		attackRange = 5.0,
		attackRate = 1.05,
		windup = 0.26,
		stagger = 0.28,
		scale = 0.96,
		pitch = 1.48,
		weight = 2,
		lootChance = 0.55,
		hunch = 14,
		stride = 1.15,
		profile = {
			skin = rgb(186, 190, 184),
			shirt = rgb(198, 196, 190),
			pants = rgb(172, 170, 164),
			height = 0.95,
			width = 0.8,
			depth = 0.8,
			head = 0.96,
		},
	},
	demolisher = {
		id = "demolisher",
		name = "Breacher",
		model = "ZombieDemolisher",
		health = 650,
		damage = 40,
		walk = 6.2,
		run = 13.8,
		attackRange = 6.6,
		attackRate = 1.55,
		windup = 0.42,
		stagger = 0.04,
		scale = 1.24,
		pitch = 0.56,
		weight = 3,
		lootChance = 0.9,
		hunch = 10,
		stride = 0.85,
		profile = {
			skin = rgb(116, 118, 106),
			shirt = rgb(62, 74, 58),
			pants = rgb(48, 52, 46),
			height = 1.22,
			width = 1.32,
			depth = 1.28,
			head = 1.05,
		},
	},
} :: { [string]: Spec }

function Zombies.pick(r: Random, horde: boolean?, skulls: number?): string
	local sk = skulls or 2
	local total = 0
	local function weightOf(id: string): number
		local w = Zombies.ALL[id].weight
		if id == "screamer" then
			return 0 -- Howlers spawn via Chunk Heatmap or Admin
		end
		if id == "demolisher" then
			if not horde and sk < 5 then
				return 0
			end
			return if horde then w * 2 else w
		end
		if id == "cop" and not horde and sk < 3 then
			return math.max(1, math.floor(w * 0.3))
		end
		if horde and (id == "neighbor" or id == "bloater" or id == "cop" or id == "spider") then
			return math.floor(w * 1.8)
		end
		return w
	end
	for _, id in Zombies.ORDER do
		total += weightOf(id)
	end
	local roll = r:NextNumber(0, total)
	local acc = 0
	for _, id in Zombies.ORDER do
		acc += weightOf(id)
		if roll <= acc then
			return id
		end
	end
	return "drifter"
end

return Zombies
