--!strict
-- Every cosmetic skin, and what each one fits. Shared by server and client. Looks only: nothing in here may touch how a thing works.
-- To add a skin, add a line to ALL. Never reuse or rename an id: saves know skins by it. To retire one, set enabled = false.
local Registry = {}

export type Layer = { -- what changes on one component; whatever is left out stays as it was made
	tint: Color3?, -- multiplies the texture, so it can only darken
	color: Color3?, material: Enum.Material?, -- instead of the texture
	surface: string?, -- name of a ready-made SurfaceAppearance; scripts cannot change the maps of one
}
export type Skin = {
	name: string, text: string, rarity: string,
	category: string, -- "finish" | "camo"
	groups: { string }?, items: { string }?, -- fits anything in one of these groups, and these items
	thumb: string?, -- asset id; without one the real model is shown
	paint: { [string]: Layer }, -- by component: "body" is all of a weapon, or the painted shell of a vehicle
	effect: string?,
	unlock: { kind: string, [string]: any }, -- "dev" | "achievement" | "blueprint" | "quest" | "event" | "pass" | "admin"
	enabled: boolean,
	dev: boolean?, -- for testing: refused in the live game unless an admin asks
}

Registry.DEFAULT = "default" -- how a thing was made. Everybody has it, it is never saved, and it is not in ALL
Registry.DEFAULT_NAME = "Default"

Registry.RARITIES = {
	Common = { order = 1, color = Color3.fromRGB(158, 158, 154) },
	Uncommon = { order = 2, color = Color3.fromRGB(96, 168, 82) },
	Rare = { order = 3, color = Color3.fromRGB(74, 132, 204) },
	Epic = { order = 4, color = Color3.fromRGB(152, 88, 196) },
	Legendary = { order = 5, color = Color3.fromRGB(222, 170, 58) },
	Mythic = { order = 6, color = Color3.fromRGB(206, 56, 46) },
} :: { [string]: { order: number, color: Color3 } }

-- The cosmetic groups of each item. An item that is not here cannot have a skin.
Registry.GROUPS = {
	pistol = { "weapon", "firearm", "pistol" },
	rifle = { "weapon", "firearm", "rifle" },
	ar = { "weapon", "firearm", "rifle" },
	shotgun = { "weapon", "firearm", "shotgun" },
	bow = { "weapon", "bow" },
	crossbow = { "weapon", "bow" },
	woodclub = { "weapon", "melee" },
	club = { "weapon", "melee" },
	axe = { "weapon", "melee" },
	sledge = { "weapon", "melee" },
	crowbar = { "weapon", "melee" },
	knife = { "weapon", "melee" },
	machete = { "weapon", "melee" },
	spear = { "weapon", "melee" },
	bicycle = { "vehicle", "bicycle" },
	minibike = { "vehicle", "motorcycle" },
	motorcycle = { "vehicle", "motorcycle" },
	truck = { "vehicle", "truck" },
} :: { [string]: { string } }

local rgb = Color3.fromRGB
local EVERYTHING = { "weapon", "vehicle" }
Registry.ALL = {
	blackout = {
		name = "Blackout", text = "Matte black, for people who would rather not be seen.", rarity = "Uncommon", category = "finish", groups = EVERYTHING,
		paint = { body = { tint = rgb(52, 52, 56) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	woodland = {
		name = "Woodland", text = "Forest green, a little faded.", rarity = "Uncommon", category = "camo", groups = EVERYTHING,
		paint = { body = { tint = rgb(108, 128, 78) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	desert = {
		name = "Desert Warfare", text = "Sand and dust. Mostly dust.", rarity = "Rare", category = "camo", groups = EVERYTHING,
		paint = { body = { tint = rgb(226, 194, 140) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	crimson = {
		name = "Crimson", text = "Deep red. Hides stains well.", rarity = "Epic", category = "finish", groups = EVERYTHING,
		paint = { body = { tint = rgb(176, 34, 36) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	gold = {
		name = "Gold Plated", text = "Worth nothing now. Still shines.", rarity = "Legendary", category = "finish", groups = EVERYTHING,
		paint = { body = { color = rgb(214, 168, 62), material = Enum.Material.Metal } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	toxic = {
		name = "Toxic", text = "The green of something you should not touch.", rarity = "Mythic", category = "finish", groups = EVERYTHING,
		paint = { body = { tint = rgb(132, 224, 58) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	crystal_white = {
		name = "White Crystal", text = "Cold, bright and a little too clean for this world.", rarity = "Epic", category = "camo", items = { "axe" },
		paint = { body = { surface = "Crystal", tint = rgb(255, 255, 255) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	crystal_gold = {
		name = "Gold Crystal", text = "Molten gold that never quite set.", rarity = "Legendary", category = "camo", items = { "axe" },
		paint = { body = { surface = "Crystal", tint = rgb(255, 181, 0) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	crystal_green = {
		name = "Green Crystal", text = "Deep green, glowing from somewhere inside.", rarity = "Epic", category = "camo", items = { "axe" },
		paint = { body = { surface = "Crystal", tint = rgb(61, 142, 58) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
	crystal_red = {
		name = "Red Crystal", text = "Looks warm. Do not touch.", rarity = "Epic", category = "camo", items = { "axe" },
		paint = { body = { surface = "Crystal", tint = rgb(219, 0, 56) } }, unlock = { kind = "dev" }, enabled = true, dev = true,
	},
} :: { [string]: Skin }

-- May this kind of item have skins at all?
function Registry.supports(item: any): boolean
	return type(item) == "string" and Registry.GROUPS[item] ~= nil
end

function Registry.fits(id: any, item: any): boolean
	local skin = if type(id) == "string" then Registry.ALL[id] else nil
	local groups = if type(item) == "string" then Registry.GROUPS[item] else nil
	if not skin or not groups then
		return false
	elseif skin.items and table.find(skin.items, item) then
		return true
	end
	for _, group in skin.groups or {} do
		if table.find(groups, group) then
			return true
		end
	end
	return false
end

-- The skin to draw on an item, or nil for its own look. A skin that is gone, switched off or does not fit draws as Default.
function Registry.shown(id: any, item: any): Skin?
	local skin = if Registry.fits(id, item) then Registry.ALL[id] else nil
	return if skin and skin.enabled then skin else nil
end

-- Ids of what can be shown in a list for an item, plainest first. dev: with the test skins.
function Registry.list(item: string, dev: boolean?): { string }
	local out = {}
	for id, skin in Registry.ALL do
		if skin.enabled and (dev or not skin.dev) and Registry.fits(id, item) then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a, b)
		local one, two = Registry.ALL[a], Registry.ALL[b]
		local x, y = Registry.RARITIES[one.rarity].order, Registry.RARITIES[two.rarity].order
		return if x == y then one.name < two.name else x < y
	end)
	return out
end

return Registry
