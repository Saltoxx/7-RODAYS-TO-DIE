--!strict
-- Shared zombie archetypes, stats, and fallback R15 appearance profiles (used until upload_zombies/*.glb are imported into ServerStorage.Zombies).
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

Zombies.ORDER = { "drifter", "farmer", "neighbor", "bloater" }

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
			shirt = rgb(92, 42, 36),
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
		name = "Bloater",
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
} :: { [string]: Spec }

function Zombies.pick(r: Random, horde: boolean?): string
	local total = 0
	for _, id in Zombies.ORDER do
		local w = Zombies.ALL[id].weight
		if horde and (id == "neighbor" or id == "bloater") then
			w = math.floor(w * 1.6)
		end
		total += w
	end
	local roll = r:NextNumber(0, total)
	local acc = 0
	for _, id in Zombies.ORDER do
		local w = Zombies.ALL[id].weight
		if horde and (id == "neighbor" or id == "bloater") then
			w = math.floor(w * 1.6)
		end
		acc += w
		if roll <= acc then
			return id
		end
	end
	return "drifter"
end

return Zombies
