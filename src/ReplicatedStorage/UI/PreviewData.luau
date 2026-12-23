--!strict
-- Made-up contents so the screens have something to show. The real game replaces this with server data.
local Data = {}

export type Stack = { id: string, n: number, grade: number?, wear: number? }
export type Recipe = { id: string, makes: number, seconds: number, kind: string, needs: { { any } }, locked: string? }

Data.ITEMS = {
	wood = { "Wood Planks", "Pulled off pallets and fences. Everything you build starts here." },
	stone = { "Rubble", "Broken concrete and rock. Packs into walls that take a beating." },
	scrap = { "Scrap Metal", "Bent pipe and plate. Rusted, but it still holds." },
	cloth = { "Rags", "Torn shirts and curtains, cut into strips." },
	bandage = { "Bandage", "Stops bleeding and gives back a little health." },
	can = { "Canned Stew", "The label is gone. Smells fine. Probably fine." },
	water = { "Jar of Water", "Boiled twice." },
	club = { "Nailed Bat", "Slow swing, heavy hit. Best aimed at the head." },
	hammer = { "Claw Hammer", "Repairs and upgrades anything you have built." },
	axe = { "Fire Axe", "Cuts wood fast. Cuts other things too." },
	pistol = { "Old Pistol", "Loud. Every shot tells them where you are." },
	bullets = { "9mm Rounds", "Count them twice." },
	nails = { "Nails", "Straightened by hand." },
	gas = { "Gas Can", "Runs the generator for one night." },
	spikes = { "Wood Spikes", "Anything that walks over them bleeds. They wear out." },
	lantern = { "Oil Lantern", "Light for one room." },
	tape = { "Duct Tape", "Fixes nearly everything." },
} :: { [string]: { string } }

Data.belt = {
	{ id = "club", n = 1, grade = 2, wear = 0.7 }, { id = "pistol", n = 1, grade = 3, wear = 0.45 }, { id = "axe", n = 1, grade = 1, wear = 0.9 },
	{ id = "hammer", n = 1, grade = 4, wear = 1 }, { id = "bandage", n = 3 }, { id = "spikes", n = 8 }, { id = "can", n = 2 }, { id = "water", n = 4 },
} :: { [number]: Stack }

Data.bag = {
	[1] = { id = "wood", n = 146 }, [2] = { id = "stone", n = 88 }, [3] = { id = "scrap", n = 37 }, [4] = { id = "nails", n = 62 }, [5] = { id = "cloth", n = 21 },
	[6] = { id = "bullets", n = 34 }, [7] = { id = "tape", n = 2 }, [8] = { id = "gas", n = 1 }, [9] = { id = "can", n = 5 },
	[10] = { id = "water", n = 3 }, [11] = { id = "lantern", n = 1 }, [12] = { id = "hammer", n = 1, grade = 1, wear = 0.25 }, [14] = { id = "bandage", n = 2 }, [16] = { id = "wood", n = 200 },
} :: { [number]: Stack }

Data.loot = {
	[1] = { id = "nails", n = 18 }, [2] = { id = "tape", n = 1 }, [3] = { id = "axe", n = 1, grade = 3, wear = 0.6 }, [5] = { id = "gas", n = 1 }, [6] = { id = "bullets", n = 9 }, [8] = { id = "scrap", n = 14 }, [9] = { id = "cloth", n = 6 },
} :: { [number]: Stack }

Data.KINDS = { { "hammer", "Basics" }, { "house", "Building" }, { "weapon", "Weapons" }, { "health", "Medical" }, { "food", "Food" } }

Data.RECIPES = {
	{ id = "spikes", makes = 2, seconds = 4, kind = "Building", needs = { { "wood", 20 }, { "nails", 6 } } },
	{ id = "bandage", makes = 1, seconds = 2, kind = "Medical", needs = { { "cloth", 4 } } },
	{ id = "club", makes = 1, seconds = 5, kind = "Weapons", needs = { { "wood", 12 }, { "nails", 10 }, { "tape", 1 } } },
	{ id = "lantern", makes = 1, seconds = 4, kind = "Building", needs = { { "scrap", 8 }, { "gas", 1 } } },
	{ id = "hammer", makes = 1, seconds = 5, kind = "Basics", needs = { { "wood", 6 }, { "scrap", 10 } } },
	{ id = "nails", makes = 12, seconds = 3, kind = "Basics", needs = { { "scrap", 4 } } },
	{ id = "axe", makes = 1, seconds = 6, kind = "Basics", needs = { { "wood", 10 }, { "scrap", 45 }, { "tape", 1 } } },
	{ id = "can", makes = 1, seconds = 6, kind = "Food", needs = { { "can", 2 }, { "water", 8 } } },
	{ id = "bullets", makes = 10, seconds = 6, kind = "Weapons", needs = { { "scrap", 12 } }, locked = "Needs Gunsmith 2" },
	{ id = "pistol", makes = 1, seconds = 12, kind = "Weapons", needs = { { "scrap", 60 }, { "tape", 3 } }, locked = "Needs Gunsmith 4" },
} :: { Recipe }

-- text, done, how far
Data.READY = {
	{ "Walls standing", true, "24/24" }, { "Spikes placed", false, "18/30" }, { "Rounds stocked", false, "43/150" },
	{ "Bandages packed", true, "5/4" }, { "Generator fuelled", false, "0/2" }, { "Back exit clear", true, "" },
} :: { { any } }

function Data.count(store: { [number]: Stack }, id: string): number
	local total = 0
	for _, stack in store do
		total += if stack.id == id then stack.n else 0
	end
	return total
end

-- Adds to a matching stack, else the first empty place. False when there is no room.
function Data.add(store: { [number]: Stack }, item: Stack, places: number): boolean
	if not item.grade then
		for _, stack in store do
			if stack.id == item.id and not stack.grade then
				stack.n += item.n
				return true
			end
		end
	end
	for place = 1, places do
		if not store[place] then
			store[place] = table.clone(item)
			return true
		end
	end
	return false
end

function Data.canMake(store: { [number]: Stack }, recipe: Recipe): boolean
	if recipe.locked then
		return false
	end
	for _, need in recipe.needs do
		if Data.count(store, need[1]) < need[2] then
			return false
		end
	end
	return true
end

-- Takes the ingredients, all or nothing.
function Data.spend(store: { [number]: Stack }, recipe: Recipe): boolean
	if not Data.canMake(store, recipe) then
		return false
	end
	for _, need in recipe.needs do
		local left = need[2]
		for place, stack in table.clone(store) do
			if stack.id == need[1] and left > 0 then
				local taken = math.min(left, stack.n)
				stack.n -= taken
				left -= taken
				if stack.n == 0 then
					store[place] = nil
				end
			end
		end
	end
	return true
end

return Data
