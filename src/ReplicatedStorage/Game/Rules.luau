--!strict
-- What a new world can be set to. The menu draws this list and the server checks against it. `start` is the usual choice.
local Rules = {}

export type Choice = { key: string, name: string, values: { any }, words: { string }, start: number, help: string }
export type Set = { difficulty: number, every: number, size: number, length: number, loot: number }

Rules.LIST = {
	{ key = "difficulty", name = "Difficulty", values = { 1, 2, 3, 4 }, words = { "Drifter", "Survivor", "Hardened", "Last one left" }, start = 2, help = "How hard they hit, and how much it takes to drop one." },
	{ key = "every", name = "Horde comes every", values = { 3, 5, 7, 10, 14 }, words = { "3 days", "5 days", "7 days", "10 days", "14 days" }, start = 3, help = "Fewer days means less time to loot and build." },
	{ key = "size", name = "Horde size", values = { 8, 16, 24, 32 }, words = { "8 each", "16 each", "24 each", "32 each" }, start = 1, help = "How many come at once for every survivor." },
	{ key = "length", name = "Length of a day", values = { 30, 60, 90 }, words = { "30 minutes", "60 minutes", "90 minutes" }, start = 2, help = "Real minutes from one morning to the next." },
	{ key = "loot", name = "Loot comes back", values = { 0, 7, 14, 30 }, words = { "Never", "After 7 days", "After 14 days", "After 30 days" }, start = 3, help = "Searched buildings fill up again after this long." },
} :: { Choice }

-- Each player's own, kept with their survivor.
Rules.SETTINGS = {
	{ key = "fov", name = "Field of view", values = { 60, 70, 80, 90, 100 }, words = { "60", "70", "80", "90", "100" }, start = 2, help = "Wider shows more to each side. You will see it once you are in the world." },
	{ key = "grass", name = "Undergrowth", values = { 0, 60, 100, 150, 200 }, words = { "Off", "Near", "Medium", "Far", "Very far" }, start = 4, help = "Tall grass, ferns and weeds around you. Bring this down first if the game runs slowly." },
	{ key = "map", name = "Mini-map", values = { 0, 0.8, 1, 1.3 }, words = { "Off", "Small", "Normal", "Large" }, start = 3, help = "The small map in the corner. The big one is always there." },
	{ key = "music", name = "Menu music", values = { 0, 0.15, 0.3, 0.5, 0.8 }, words = { "Off", "Quiet", "Low", "Normal", "Loud" }, start = 4, help = "How loud the song on this menu plays." },
	{ key = "mouse", name = "Mouse speed", values = { 0.4, 0.7, 1, 1.4, 2 }, words = { "Slowest", "Slow", "Normal", "Fast", "Fastest" }, start = 3, help = "How far you turn when the mouse moves." },
} :: { Choice }

-- by difficulty: how much they can take, how hard they hit
Rules.TOUGH = { { 0.75, 0.6 }, { 1, 1 }, { 1.4, 1.5 }, { 1.9, 2.2 } }

-- Every choice from `sent` that is one of the listed values, the usual one for the rest.
function Rules.pick(list: { Choice }, sent: any): { [string]: any }
	local set: { [string]: any } = {}
	for _, c in list do
		local want = if type(sent) == "table" then sent[c.key] else nil
		set[c.key] = if want ~= nil and table.find(c.values, want) then want else c.values[c.start]
	end
	return set
end

function Rules.clean(sent: any): Set
	return Rules.pick(Rules.LIST, sent) :: any
end

-- A world's rules in one line, for the menu.
function Rules.words(set: any): string
	local said = {}
	for _, c in Rules.LIST do
		said[c.key] = c.words[table.find(c.values, set[c.key]) or c.start]
	end
	return `{said.difficulty}. Horde every {said.every}, {said.size}. {said.length} a day. Loot comes back: {string.lower(said.loot)}`
end

function Rules.hoursToHorde(day: number, clock: number, every: number): number
	local left = (every - day % every) % every * 24 + 22 - clock
	return math.max(0, math.floor(if left < 0 then left + every * 24 else left))
end

return Rules
