-- Paste in Studio's command bar after changing Servers.luau: every id and guid is used once and every rule is one the game knows.
local Game = game.ReplicatedStorage.Game
local Rules, Servers = require(Game.Rules:Clone()), require(Game.Servers)
local seen = {}
for _, entry in Servers.LIST do
	for _, name in { entry.id, entry.guid, entry.name } do
		assert(not seen[name], `{name} is used twice`)
		seen[name] = true
	end
	assert(#entry.guid == 36 and entry.guid == entry.guid:lower(), `{entry.id}: bad guid`)
	for key, value in Rules.clean(entry.rules) do
		assert(entry.rules[key] == value, `{entry.id}: {key} is not one of the choices`)
	end
end
print(`{#Servers.LIST} servers are fine`)
