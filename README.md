# 7 RoDays to Survive

A Roblox zombie survival game: loot Harlow and the towns around it, build and power a base, and hold out against a horde every seventh day.

What is in it so far: melee, bows and guns, crafting and workstations, base building with traps and electricity, digging, four vehicles, five traders with jobs, perks and magazines, armour sets, airdrops, a world map, and saved worlds with their own rules.

This repo holds the game's scripts and the Blender sources of its models. The map, imported models and sounds live in the Roblox place.

## Working on it with Rojo

1. `rokit install` once, to get the right Rojo version (7.8.1).
2. `rojo plugin install` once, to put the matching plugin in Studio. Restart Studio if it does not show up.
3. `rojo serve` in this folder.
4. In Studio, open the game, then Plugins > Rojo > Connect. Check the list of changes before accepting: the files replace the scripts in Studio.

Do not connect while a playtest is running, and do not edit scripts in Studio while connected.

## Where things are

- `src/ServerScriptService/Game`: the server. `Main.server.luau` owns every inventory; `Save.luau` is the only code that touches data stores.
- `src/ReplicatedStorage/Game/Servers.luau`: the ten servers on the menu and their rules. Never change an `id` or `guid`, or that world is lost. Run `tools/check_servers.luau` after editing.
- `src/ReplicatedStorage/Game`: items, buildings, vehicles, perks and other data the server and players share.
- `src/ReplicatedStorage/UI`: the menu, HUD, map and trader screens.
- `src/ReplicatedStorage/World`: `TerrainGen` and `Town` build the map. `require(game.ReplicatedStorage.World.TerrainGen:Clone()).run(5120)` replaces all terrain (about a minute). Lone buildings along the highways are listed in `TerrainGen.ROADSIDE`; `tools/place_roadside.luau` builds them.
- `tools`: checks to run on the item list, trader prices and the map.
