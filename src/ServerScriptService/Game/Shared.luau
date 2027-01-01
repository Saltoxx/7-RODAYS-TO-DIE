--!strict
-- Which of the listed servers this one is, how to get to the others, and who is on them right now.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local Servers = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Servers"))

local Shared = {}

Shared.EVERY = 20 -- seconds between two looks at the list
local STALE = 70 -- a server that said nothing for this long is not running
local KEEP = 45 * 24 * 60 * 60 -- the longest Roblox allows, so the day still shows while nobody is on

Shared.here = nil :: Servers.Entry? -- nil on a server with somebody's own world

local function settle(entry: Servers.Entry?)
	Shared.here = entry
	ReplicatedStorage:SetAttribute("Server", entry and entry.id)
end
settle(Servers.find("guid", string.lower(game.PrivateServerId)))

-- Studio gives its test servers no PrivateServerId. Only there is the word of whoever arrives good enough, or the
-- attribute TestServer on ServerStorage: an id a test sets before Play and clears after.
function Shared.arrived(player: Player)
	if RunService:IsStudio() and not Shared.here then
		local sent = player:GetJoinData().TeleportData
		settle(Servers.find("id", if type(sent) == "table" then sent.server else ServerStorage:GetAttribute("TestServer")))
	end
end

-- Takes them to a listed server, or to one for their own world if there is no entry. False if Roblox would not.
function Shared.send(player: Player, entry: Servers.Entry?): boolean
	local options = Instance.new("TeleportOptions")
	if entry then
		options.ReservedServerId = entry.guid
		options:SetTeleportData({ server = entry.id })
	else
		options.ForcePublicServer = true
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, options)
	if not ok then
		warn(`Could not send {player.UserId} to {if entry then entry.id else "their own world"}: {err}`)
	end
	return ok
end

local function map(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap("Servers")
end

-- Tells the others how it stands here.
function Shared.report(day: number)
	local here = Shared.here
	if here then
		local ok, err = pcall(function()
			map():SetAsync(here.id, { n = #Players:GetPlayers(), day = day, at = os.time() }, KEEP)
		end)
		if not ok then
			warn(`Could not report this server: {err}`)
		end
	end
end

-- For the menu: { [id]: { n: players, day: number } }. What was read last stays if it cannot be reached.
function Shared.read()
	local ok, items = pcall(function()
		return map():GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok then
		return warn(`Could not read the servers: {items}`)
	end
	local list = {}
	for _, item in items do
		local v = item.value
		list[item.key] = { n = if os.time() - v.at < STALE then v.n else 0, day = v.day }
	end
	ReplicatedStorage:SetAttribute("Servers", HttpService:JSONEncode(list))
end

return Shared
