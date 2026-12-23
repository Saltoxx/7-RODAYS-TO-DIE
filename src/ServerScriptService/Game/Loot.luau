--!strict
-- What turns up where. Each line: item, share, least, most.
local Items = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Items"))

local TABLES: { [string]: { { any } } } = {
	kitchen = { { "can", 10, 1, 2 }, { "water", 9, 1, 2 }, { "knife", 1, 1, 1 }, { "cloth", 3, 1, 3 } },
	medical = { { "bandage", 10, 1, 3 }, { "pills", 6, 1, 1 }, { "cloth", 3, 2, 4 } },
	ammo = { { "bullets", 10, 8, 24 }, { "rounds", 6, 6, 18 }, { "shells", 6, 4, 10 } },
	guns = { { "pistol", 5, 1, 1 }, { "shotgun", 3, 1, 1 }, { "rifle", 3, 1, 1 }, { "ar", 1, 1, 1 }, { "bullets", 8, 10, 30 }, { "rounds", 6, 8, 24 }, { "shells", 6, 5, 12 } },
	tools = { { "nails", 9, 8, 30 }, { "tape", 6, 1, 2 }, { "hammer", 4, 1, 1 }, { "wrench", 3, 1, 1 }, { "crowbar", 3, 1, 1 }, { "axe", 2, 1, 1 }, { "sledge", 1, 1, 1 }, { "scrap", 7, 6, 18 }, { "gas", 2, 1, 1 } },
	locker = { { "cloth", 8, 2, 6 }, { "bandage", 5, 1, 2 }, { "can", 5, 1, 2 }, { "water", 5, 1, 2 }, { "club", 2, 1, 1 }, { "machete", 2, 1, 1 }, { "pistol", 1, 1, 1 }, { "bullets", 4, 5, 14 }, { "tape", 3, 1, 1 } },
	shop = { { "can", 9, 1, 3 }, { "water", 8, 1, 2 }, { "nails", 4, 6, 20 }, { "tape", 3, 1, 1 }, { "lantern", 1, 1, 1 }, { "cloth", 3, 1, 4 } },
	car = { { "scrap", 8, 4, 12 }, { "battery", 2, 1, 1 }, { "gas", 3, 1, 1 }, { "cloth", 4, 1, 3 }, { "bullets", 2, 4, 10 }, { "crowbar", 1, 1, 1 } },
	junk = { { "cloth", 8, 1, 4 }, { "scrap", 8, 2, 8 }, { "nails", 5, 3, 10 }, { "stone", 5, 3, 10 }, { "can", 2, 1, 1 }, { "tape", 1, 1, 1 }, { "wood", 5, 3, 10 } },
	-- left lying on tables and benches
	lying = { { "knife", 4, 1, 1 }, { "hammer", 4, 1, 1 }, { "woodclub", 3, 1, 1 }, { "club", 3, 1, 1 }, { "machete", 3, 1, 1 }, { "axe", 2, 1, 1 }, { "crowbar", 3, 1, 1 }, { "pistol", 2, 1, 1 }, { "bullets", 5, 6, 18 }, { "shotgun", 1, 1, 1 }, { "torch", 3, 1, 1 }, { "tape", 3, 1, 1 }, { "lantern", 2, 1, 1 } },
}

local Loot = {}

function Loot.one(kind: string, r: Random): Items.Stack
	local list, total = TABLES[kind], 0
	for _, line in list do
		total += line[2]
	end
	local pick = r:NextNumber() * total
	for _, line in list do
		pick -= line[2]
		if pick <= 0 then
			return Items.new(line[1], r:NextInteger(line[3], line[4]), r:NextNumber(0.25, 0.85))
		end
	end
	error("empty loot table " .. kind)
end

function Loot.fill(kind: string, rolls: { number }, r: Random): Items.Store
	local store = {}
	for _ = 1, r:NextInteger(rolls[1], rolls[2]) do
		Items.add(store, Loot.one(kind, r), Items.LOOT)
	end
	return store
end

return Loot
