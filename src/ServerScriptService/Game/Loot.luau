--!strict
-- What turns up where. Each line: item, share, least, most.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Progression = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Progression"))

local MAG_IDS = { "mag_forge", "mag_guns", "mag_vehicles", "mag_cooking", "mag_medical", "mag_traps" }

local TABLES: { [string]: { { any } } } = {
	kitchen = { { "can", 10, 1, 2 }, { "water", 9, 1, 2 }, { "corn", 5, 1, 3 }, { "yuccafruit", 4, 1, 3 }, { "herbs", 4, 1, 3 }, { "cookingpot", 2, 1, 1 }, { "honey", 4, 1, 1 }, { "coffee", 3, 1, 1 }, { "knife", 1, 1, 1 }, { "cloth", 3, 1, 3 }, { "mag_cooking", 2, 1, 1 } },
	medical = { { "bandage", 10, 1, 3 }, { "wrap", 6, 1, 1 }, { "splint", 4, 1, 1 }, { "broth", 4, 1, 1 }, { "honeysoup", 2, 1, 1 }, { "herbaltea", 4, 1, 2 }, { "dustmask", 4, 1, 1 }, { "firstaid", 2, 1, 1 }, { "trailmix", 2, 1, 1 }, { "cloth", 3, 2, 4 }, { "mag_medical", 3, 1, 1 } },
	ammo = { { "bullets", 10, 8, 24 }, { "ammo44", 5, 6, 14 }, { "rounds", 6, 6, 18 }, { "shells", 6, 4, 10 }, { "arrows", 7, 6, 14 }, { "bolts", 5, 5, 12 }, { "gunpowder", 4, 4, 12 }, { "pipebomb", 2, 1, 2 }, { "rockets", 1, 1, 2 } },
	guns = { { "pistol", 5, 1, 1 }, { "magnum", 2, 1, 1 }, { "shotgun", 3, 1, 1 }, { "smg5", 2, 1, 1 }, { "rifle", 3, 1, 1 }, { "ar", 2, 1, 1 }, { "rocketlauncher", 0.6, 1, 1 }, { "bow", 4, 1, 1 }, { "crossbow", 3, 1, 1 }, { "bullets", 8, 10, 30 }, { "ammo44", 4, 6, 16 }, { "rounds", 6, 8, 24 }, { "shells", 6, 5, 12 }, { "arrows", 5, 8, 16 }, { "bolts", 4, 6, 14 }, { "rockets", 1, 1, 2 }, { "grenade", 2, 1, 2 }, { "timedcharge", 1.5, 1, 2 }, { "mod_suppressor", 2, 1, 1 }, { "mod_extmag", 2, 1, 1 }, { "mod_grip", 2, 1, 1 }, { "mod_radremover", 2, 1, 1 }, { "mod_burningshaft", 2, 1, 1 }, { "mod_weightedhead", 2, 1, 1 }, { "mag_guns", 4, 1, 1 } },
	tools = { { "nails", 9, 8, 30 }, { "tape", 6, 1, 2 }, { "lockpick", 5, 2, 4 }, { "repairkit", 4, 1, 2 }, { "hammer", 4, 1, 1 }, { "wrench", 3, 1, 1 }, { "crowbar", 3, 1, 1 }, { "axe", 2, 1, 1 }, { "sledge", 1, 1, 1 }, { "shovel", 3, 1, 1 }, { "pickaxe", 2, 1, 1 }, { "auger", 0.3, 1, 1 }, { "chainsaw", 0.3, 1, 1 }, { "crucible", 0.4, 1, 1 }, { "scrap", 7, 6, 18 }, { "forgediron", 3, 2, 6 }, { "gas", 2, 1, 1 }, { "mag_forge", 3, 1, 1 }, { "mag_traps", 2, 1, 1 } },
	locker = { { "cloth", 8, 2, 6 }, { "leather", 5, 2, 5 }, { "lockpick", 3, 1, 3 }, { "bandage", 5, 1, 2 }, { "can", 5, 1, 2 }, { "water", 5, 1, 2 }, { "club", 2, 1, 1 }, { "machete", 2, 1, 1 }, { "bow", 2, 1, 1 }, { "arrows", 4, 6, 12 }, { "pistol", 1, 1, 1 }, { "bullets", 4, 5, 14 }, { "molotov", 2, 1, 2 }, { "armor_rogue_chest", 2, 1, 1 }, { "armor_rogue_boots", 2, 1, 1 }, { "armor_scav_head", 2, 1, 1 }, { "armor_scav_gloves", 2, 1, 1 }, { "tape", 3, 1, 1 }, { "mag_guns", 2, 1, 1 }, { "mag_vehicles", 2, 1, 1 } },
	shop = { { "can", 9, 1, 3 }, { "water", 8, 1, 2 }, { "corn_seed", 3, 1, 2 }, { "yucca_seed", 3, 1, 2 }, { "herbs_seed", 3, 1, 2 }, { "cookingpot", 2, 1, 1 }, { "coffee", 3, 1, 2 }, { "yucca", 3, 1, 2 }, { "nails", 4, 6, 20 }, { "tape", 3, 1, 1 }, { "lantern", 1, 1, 1 }, { "cloth", 3, 1, 4 }, { "mag_cooking", 2, 1, 1 }, { "mag_forge", 2, 1, 1 } },
	car = { { "scrap", 8, 4, 12 }, { "repairkit", 4, 1, 2 }, { "battery", 2, 1, 1 }, { "gas", 4, 1, 2 }, { "cloth", 4, 1, 3 }, { "leather", 4, 2, 4 }, { "bullets", 2, 4, 10 }, { "crowbar", 1, 1, 1 }, { "mag_vehicles", 4, 1, 1 } },
	junk = { { "cloth", 8, 1, 4 }, { "scrap", 8, 2, 8 }, { "nails", 5, 3, 10 }, { "stone", 5, 3, 10 }, { "can", 2, 1, 1 }, { "tape", 1, 1, 1 }, { "lockpick", 2, 1, 2 }, { "wood", 5, 3, 10 }, { "mag_forge", 2, 1, 1 }, { "mag_guns", 2, 1, 1 }, { "mag_vehicles", 2, 1, 1 }, { "mag_traps", 2, 1, 1 } },
	-- left lying on tables and benches
	lying = { { "knife", 4, 1, 1 }, { "hammer", 4, 1, 1 }, { "woodclub", 3, 1, 1 }, { "club", 3, 1, 1 }, { "machete", 3, 1, 1 }, { "axe", 2, 1, 1 }, { "crowbar", 3, 1, 1 }, { "shovel", 2, 1, 1 }, { "pickaxe", 1, 1, 1 }, { "pistol", 2, 1, 1 }, { "bullets", 5, 6, 18 }, { "shotgun", 1, 1, 1 }, { "torch", 3, 1, 1 }, { "tape", 3, 1, 1 }, { "lantern", 2, 1, 1 }, { "cookingpot", 2, 1, 1 }, { "lockpick", 3, 2, 4 } },
	-- high-tier aerial supply crate & infested POI end-loot stash
	airdrop = { { "ar", 4, 1, 1 }, { "smg5", 4, 1, 1 }, { "magnum", 4, 1, 1 }, { "rifle", 4, 1, 1 }, { "shotgun", 4, 1, 1 }, { "rocketlauncher", 2, 1, 1 }, { "chainsaw", 2, 1, 1 }, { "crossbow", 3, 1, 1 }, { "pistol", 3, 1, 1 }, { "rounds", 9, 20, 50 }, { "ammo44", 6, 14, 30 }, { "rockets", 4, 2, 4 }, { "shells", 8, 12, 28 }, { "bullets", 8, 24, 56 }, { "bolts", 5, 12, 24 }, { "grenade", 5, 2, 4 }, { "timedcharge", 4, 1, 3 }, { "molotov", 5, 2, 4 }, { "firstaid", 7, 1, 3 }, { "honeysoup", 6, 1, 2 }, { "stew", 6, 2, 4 }, { "herbaltea", 5, 2, 3 }, { "coffee", 5, 2, 3 }, { "repairkit", 6, 2, 4 }, { "lockpick", 5, 3, 6 }, { "crucible", 2, 1, 1 }, { "tape", 6, 2, 4 }, { "gas", 6, 2, 4 }, { "battery", 4, 1, 2 }, { "forgedsteel", 5, 4, 10 }, { "armor_cmd_chest", 3, 1, 1 }, { "armor_cmd_head", 3, 1, 1 }, { "armor_miner_chest", 3, 1, 1 }, { "mod_suppressor", 4, 1, 1 }, { "mod_extmag", 4, 1, 1 }, { "mod_radremover", 4, 1, 1 }, { "mod_burningshaft", 4, 1, 1 }, { "mod_weightedhead", 4, 1, 1 }, { "mag_guns", 5, 1, 2 }, { "mag_vehicles", 5, 1, 2 }, { "mag_forge", 4, 1, 2 }, { "mag_traps", 4, 1, 2 } },
}

-- Magazines set the pace of the whole game: at these shares a new survivor is still unlocking things in the second week.
-- First aid cabinets are rare enough already.
for _, list in TABLES do
	for _, line in list do
		if Items.ALL[line[1]].mag and line[1] ~= "mag_medical" then
			line[2] *= 0.5
		end
	end
end

local Loot = {}

function Loot.randomMag(r: Random): string
	return MAG_IDS[r:NextInteger(1, #MAG_IDS)]
end

function Loot.one(kind: string, r: Random, lootStage: number?): Items.Stack
	local list, total = TABLES[kind] or TABLES.junk, 0
	for _, line in list do
		total += line[2]
	end
	local pick = r:NextNumber() * total
	for _, line in list do
		pick -= line[2]
		if pick <= 0 then
			local id = line[1] :: string
			local lo, hi = line[3] :: number, line[4] :: number
			local stage = lootStage or 5
			-- Biome/Loot Level bonus adds extra ammo/resource yield on high stages
			local bonusMult = if Items.ALL[id].uses or Items.ALL[id].mag or Items.ALL[id].armorSlot or Items.ALL[id].modEffect then 1 else 1 + math.min(1.0, stage / 110)
			local n = math.max(1, math.round(r:NextInteger(lo, hi) * bonusMult))
			local grade = if Items.ALL[id].uses or Items.ALL[id].armorSlot then Progression.rollGrade(stage, r) else nil
			local wear = r:NextNumber(if stage >= 40 then 0.55 else 0.3, 0.95)
			return Items.new(id, n, wear, grade)
		end
	end
	error("empty loot table " .. kind)
end

function Loot.fill(kind: string, rolls: { number }, r: Random, lootStage: number?): Items.Store
	local store = {}
	local stage = lootStage or 5
	local extraRoll = if stage >= 55 and r:NextNumber() < 0.45 then 1 else 0
	for _ = 1, r:NextInteger(rolls[1], rolls[2]) + extraRoll do
		local stack = Loot.one(kind, r, stage)
		for _ = 1, 4 do -- three of the same chest plate in one crate is no find
			local item = Items.ALL[stack.id]
			if not (item.uses or item.armorSlot) or Items.count(store, stack.id) == 0 then
				break
			end
			stack = Loot.one(kind, r, stage)
		end
		Items.add(store, stack, Items.LOOT)
	end
	return store
end

return Loot
