--!strict
-- The servers everybody can pick on the menu. Each has one world of its own that is saved and goes on for whoever comes in.
-- guid: the reserved Roblox server behind it. Never change an id or a guid: the world is saved under the id.
local Rules = require(script.Parent.Rules)

local Servers = {}

export type Entry = { id: string, guid: string, name: string, rules: Rules.Set }

Servers.LIST = {
	{ id = "firstlight", guid = "6d7815c5-d0ce-4e63-a012-f03b898e64c8", name = "First Light", rules = { difficulty = 1, every = 14, size = 8, length = 60, loot = 7 } },
	{ id = "commons", guid = "20e5795d-0095-4240-ac39-bbdff4a32c5e", name = "The Commons", rules = { difficulty = 1, every = 7, size = 8, length = 60, loot = 7 } },
	{ id = "rustbelt", guid = "be521d78-d880-4504-9bfd-6f9b0afd6178", name = "Rust Belt", rules = { difficulty = 2, every = 7, size = 8, length = 60, loot = 14 } },
	{ id = "longshadows", guid = "3ff4964d-ed54-4415-aa32-e33f28f67bf1", name = "Long Shadows", rules = { difficulty = 2, every = 7, size = 8, length = 90, loot = 14 } },
	{ id = "ashroad", guid = "65039d25-9101-4458-abda-af2b49d39911", name = "Ash Road", rules = { difficulty = 2, every = 7, size = 16, length = 60, loot = 14 } },
	{ id = "quickdusk", guid = "3b3a063e-1a90-4b98-9ce0-35dacf419a9f", name = "Quick Dusk", rules = { difficulty = 2, every = 3, size = 8, length = 30, loot = 7 } },
	{ id = "coldwater", guid = "5f2ae68b-9621-499c-bee6-3042a8712bd4", name = "Coldwater", rules = { difficulty = 3, every = 7, size = 16, length = 60, loot = 14 } },
	{ id = "deadharvest", guid = "e5421288-9ac3-4e0a-bfa0-4fca1f572ded", name = "Dead Harvest", rules = { difficulty = 3, every = 5, size = 24, length = 60, loot = 14 } },
	{ id = "bleakridge", guid = "4b684011-43a3-47f8-a683-68027e1604be", name = "Bleak Ridge", rules = { difficulty = 4, every = 7, size = 24, length = 60, loot = 30 } },
	{ id = "laststand", guid = "5f96206c-84c1-43d0-aeeb-5c0e33109932", name = "Last Stand", rules = { difficulty = 4, every = 3, size = 32, length = 30, loot = 30 } },
} :: { Entry }

function Servers.find(field: string, value: any): Entry?
	for _, entry in Servers.LIST :: { any } do
		if entry[field] == value then
			return entry
		end
	end
	return nil
end

return Servers
